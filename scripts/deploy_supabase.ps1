# Deploy Dar Al-Makulat security & forensics stack to Supabase.
# Never commit service_role keys or .env.supabase. This script never prints secret values.
#Requires -Version 7.0

[CmdletBinding()]
param(
    [switch]$SkipMigration,
    [switch]$SkipFunctions,
    [switch]$SkipSecrets,
    [switch]$Yes
)

$ErrorActionPreference = 'Stop'

function Fail($message) { throw $message }
function Info($message) { Write-Host "[deploy] $message" -ForegroundColor Cyan }

$projectRef = $env:SUPABASE_PROJECT_REF
if ([string]::IsNullOrWhiteSpace($projectRef)) {
    Fail 'SUPABASE_PROJECT_REF is required.'
}
if ([string]::IsNullOrWhiteSpace($env:SUPABASE_ACCESS_TOKEN)) {
    Fail 'SUPABASE_ACCESS_TOKEN is required (personal access token).'
}

$supabase = Get-Command supabase -ErrorAction SilentlyContinue
if (-not $supabase) {
    Fail 'Supabase CLI not found. Install it from https://supabase.com/docs/guides/local-development/cli/getting-started'
}

$root = Split-Path -Parent $PSScriptRoot
$projectDir = $root
$migration = Join-Path $projectDir 'supabase\migrations\20261125_security_and_forensics_final.sql'
if (-not (Test-Path $migration)) { Fail "Migration not found: $migration" }

$functionNames = @(
    'security-event-ingest',
    'security-incident-response',
    'security-alert-dispatch',
    'investigation-report',
    'security-evidence-vault',
    'security-event-export',
    'security-health-check'
)
foreach ($name in $functionNames) {
    if (-not (Test-Path (Join-Path $projectDir "supabase\functions\$name\index.ts"))) {
        Fail "Edge function missing: $name"
    }
}

if (-not $Yes) {
    $answer = Read-Host "Deploy to Supabase project $projectRef? Type YES to continue"
    if ($answer -ne 'YES') { Fail 'Aborted by user.' }
}

Info "Linking project $projectRef"
& supabase link --project-ref $projectRef
if ($LASTEXITCODE -ne 0) { Fail 'supabase link failed.' }

if (-not $SkipMigration) {
    Info 'Applying the idempotent security migration (supabase db push)'
    & supabase db push --linked --include-all
    if ($LASTEXITCODE -ne 0) { Fail 'supabase db push failed; stop and review before continuing.' }
}

if (-not $SkipSecrets) {
    $envFile = Join-Path $projectDir '.env.supabase'
    if (Test-Path $envFile) {
        Info 'Setting Edge Function secrets from local .env.supabase (values are never printed)'
        & supabase secrets set --env-file $envFile
        if ($LASTEXITCODE -ne 0) { Fail 'supabase secrets set failed.' }
    } else {
        Info '.env.supabase not found; using whitelisted environment variables only'
        $allowed = @(
            'ALLOWED_ORIGINS', 'ALLOW_DEV_CORS', 'REQUIRE_MFA_FOR_SECURITY',
            'REQUIRE_RECENT_AUTH', 'MAX_AUTH_AGE_MINUTES',
            'INGEST_RATE_LIMIT', 'INGEST_RATE_WINDOW',
            'ALERT_WEBHOOK_URL', 'ALERT_WEBHOOK_SECRET',
            'RESEND_API_KEY', 'ALERT_EMAIL_TO', 'ALERT_EMAIL_FROM',
            'IP_BLOCK_WEBHOOK_URL', 'IP_BLOCK_WEBHOOK_SECRET'
        )
        $pairs = @()
        foreach ($key in $allowed) {
            $value = [Environment]::GetEnvironmentVariable($key)
            if (-not [string]::IsNullOrWhiteSpace($value)) { $pairs += "$key=$value" }
        }
        if ($pairs.Count -gt 0) {
            & supabase secrets set @pairs 2>$null | Out-Null
            if ($LASTEXITCODE -ne 0) { Fail 'supabase secrets set failed.' }
            Info "Set $($pairs.Count) secrets from environment (values hidden)."
        } else {
            Info 'No optional secrets provided; fail-closed defaults remain in effect.'
        }
    }
}

if (-not $SkipFunctions) {
    foreach ($name in $functionNames) {
        Info "Deploying function $name"
        & supabase functions deploy $name --project-ref $projectRef
        if ($LASTEXITCODE -ne 0) { Fail "Failed to deploy $name." }
    }
}

Info 'Deployment finished. Run the post-deploy checks from docs/backup_restore.md before publishing a release.'
