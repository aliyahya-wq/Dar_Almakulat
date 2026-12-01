// supabase/functions/_shared/validation.ts
// تحقق مدخلات خالص من الشبكة حتى يمكن اختباره بدون Supabase.

export const MAX_BODY_BYTES = 64 * 1024;
export const VALID_SEVERITIES = ['low', 'medium', 'high', 'critical'] as const;
export const VALID_EVENT_TYPES = [
  'auth_failed', 'auth_success', 'auth_mfa_enrolled', 'auth_mfa_failed',
  'sqli_attempt', 'xss_detected', 'idor_attempt', 'admin_access_unauthorized',
  'brute_force_lockout', 'file_upload_blocked', 'path_traversal_probing',
  'rate_limit_exceeded', 'reauth_required', 'evidence_accessed',
] as const;
export const VALID_ACTIONS = [
  'ip_block', 'account_suspend', 'session_revoke', 'rate_limit_applied', 'mfa_required',
] as const;
export const SENSITIVE_METADATA_KEYS = [
  'password', 'token', 'access_token', 'refresh_token', 'secret', 'api_key',
  'apikey', 'cookie', 'authorization', 'otp', 'code', 'pin',
];

export function isOneOf<T extends string>(value: unknown, list: readonly T[]): value is T {
  return typeof value === 'string' && (list as readonly string[]).includes(value);
}

export function sanitizeMetadata(input: unknown): Record<string, unknown> {
  const out: Record<string, unknown> = {};
  if (!input || typeof input !== 'object' || Array.isArray(input)) return out;
  for (const [key, value] of Object.entries(input as Record<string, unknown>)) {
    if (SENSITIVE_METADATA_KEYS.includes(key.toLowerCase())) continue;
    if (typeof value === 'string' && value.length > 500) {
      out[key] = value.slice(0, 500);
    } else if (typeof value === 'number' || typeof value === 'boolean') {
      out[key] = value;
    }
  }
  return out;
}

export function isValidIp(value: unknown): boolean {
  if (typeof value !== 'string' || value.length > 64) return false;
  return /^(?:\d{1,3}\.){3}\d{1,3}$/.test(value) || value.includes(':');
}

export function isValidUuid(value: unknown): boolean {
  return typeof value === 'string' &&
    /^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(value);
}

export function normalizeEventType(value: unknown): string {
  if (isOneOf(value, VALID_EVENT_TYPES)) return value;
  return typeof value === 'string' && value.length >= 3 && value.length <= 80
    ? value.replace(/[^a-z0-9_]/gi, '_').slice(0, 80)
    : 'unknown_event';
}

export function normalizeSeverity(value: unknown): string {
  return isOneOf(value, VALID_SEVERITIES) ? value : 'medium';
}

export function validateAction(body: Record<string, unknown>): string | null {
  if (!isOneOf(body.action_type, VALID_ACTIONS)) return 'action_type غير مدعوم';
  if (!isValidIp(body.target_identifier) && typeof body.target_identifier !== 'string') {
    return 'target_identifier غير صالح';
  }
  if (typeof body.target_identifier !== 'string' || body.target_identifier.length < 3 || body.target_identifier.length > 200) {
    return 'طول target_identifier غير صالح';
  }
  if (typeof body.reason !== 'string' || body.reason.trim().length < 5) {
    return 'السبب مطلوب بوضوح (5 أحرف على الأقل)';
  }
  const duration = Number(body.duration_minutes ?? 60);
  if (!Number.isInteger(duration) || duration < 1 || duration > 10080) {
    return 'مدة الإجراء يجب أن تكون بين 1 و10080 دقيقة';
  }
  return null;
}

export async function readJsonBody(req: Request): Promise<Record<string, unknown>> {
  const raw = await req.text();
  if (new TextEncoder().encode(raw).byteLength > MAX_BODY_BYTES) {
    throw new Error('حجم الطلب يتجاوز الحد المسموح');
  }
  const parsed = JSON.parse(raw || '{}') as unknown;
  if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
    throw new Error('صيغة الطلب غير صالحة');
  }
  return parsed as Record<string, unknown>;
}
