// supabase/functions/_shared/auth.ts
// مصادقة موحّدة لجميع الدوال الطرفية: JWT + دور + MFA + إعادة مصادقة حديثة.

import type { SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2.39.8';

export const SECURITY_ROLES = [
  'admin',
  'super_admin',
  'security_admin',
  'security_investigator',
  'soc_analyst',
] as const;

export type Role = (typeof SECURITY_ROLES)[number];

export interface Principal {
  userId: string;
  role: string;
  name: string;
  sourceIp: string;
  aal: string;
  authAgeMinutes: number;
}

export interface AuthResult {
  principal?: Principal;
  response?: Response;
  token?: string;
}

export function sourceIpFrom(headers: Headers): string {
  const forwarded = headers.get('x-forwarded-for');
  if (forwarded) {
    const first = forwarded.split(',')[0]?.trim();
    if (first) return first.slice(0, 64);
  }
  return (
    headers.get('cf-connecting-ip') ??
    headers.get('x-real-ip') ??
    '0.0.0.0'
  ).slice(0, 64);
}

function envBool(name: string, defaultValue: boolean): boolean {
  const raw = Deno.env.get(name);
  if (raw === undefined || raw === '') return defaultValue;
  return !['0', 'false', 'no', 'off'].includes(raw.toLowerCase());
}

export function parseMaxAgeMinutes(): number {
  const parsed = Number(Deno.env.get('MAX_AUTH_AGE_MINUTES') ?? '30');
  return Number.isFinite(parsed) && parsed > 0 ? Math.min(parsed, 480) : 30;
}

export async function aalForToken(
  supabaseUrl: string,
  token: string,
  apiKey: string,
): Promise<string> {
  try {
    const res = await fetch(`${supabaseUrl}/auth/v1/user/assurance`, {
      headers: {
        Authorization: `Bearer ${token}`,
        apikey: apiKey,
        'Content-Type': 'application/json',
      },
    });
    if (!res.ok) return 'unknown';
    const body = (await res.json()) as { current_level?: string };
    return body.current_level ?? 'unknown';
  } catch {
    return 'unknown';
  }
}

export async function authenticate(
  req: Request,
  supabase: SupabaseClient,
  corsHeaders: Record<string, string>,
  options: { requireMfa?: boolean; requireRecentAuth?: boolean } = {},
): Promise<AuthResult> {
  const header = req.headers.get('authorization') ?? '';
  const token = header.startsWith('Bearer ') ? header.slice(7).trim() : '';
  if (!token) {
    return {
      response: new Response(
        JSON.stringify({ success: false, error: 'مطلوب رمز مصادقة Bearer', code: 'unauthorized' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      ),
    };
  }

  const { data, error } = await supabase.auth.getUser(token);
  if (error || !data.user) {
    return {
      response: new Response(
        JSON.stringify({ success: false, error: 'الجلسة غير صالحة أو منتهية', code: 'unauthorized' }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      ),
    };
  }
  const user = data.user;

  const { data: profile } = await supabase
    .from('profiles')
    .select('role, name, "isBanned", "isDeleted"')
    .eq('id', user.id)
    .maybeSingle();

  const role = String(profile?.role ?? 'user');
  if (
    !profile ||
    !SECURITY_ROLES.includes(role as Role) ||
    profile.isBanned === true ||
    profile.isDeleted === true
  ) {
    return {
      response: new Response(
        JSON.stringify({ success: false, error: 'صلاحيات غير كافية', code: 'forbidden' }),
        { status: 403, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      ),
    };
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
  const apiKey = Deno.env.get('SUPABASE_ANON_KEY') ?? Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
  const aal = await aalForToken(supabaseUrl, token, apiKey);

  let forcedMfa = false;
  try {
    const { data: forced } = await supabase.rpc('is_mfa_required', { p_user_id: user.id });
    forcedMfa = forced === true;
  } catch {
    forcedMfa = false;
  }

  const needMfa =
    options.requireMfa !== false &&
    (envBool('REQUIRE_MFA_FOR_SECURITY', true) || forcedMfa);
  if (needMfa && aal !== 'aal2') {
    return {
      response: new Response(
        JSON.stringify({
          success: false,
          error: 'هذه العملية تتطلب التحقق الثنائي (MFA)',
          code: 'mfa_required',
          current_level: aal,
        }),
        { status: 403, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      ),
    };
  }

  const lastSignIn = user.last_sign_in_at
    ? Date.parse(user.last_sign_in_at)
    : Number.NaN;
  const authAgeMinutes = Number.isFinite(lastSignIn)
    ? Math.max(0, Math.floor((Date.now() - lastSignIn) / 60000))
    : Number.MAX_SAFE_INTEGER;

  const needRecent =
    options.requireRecentAuth !== false && envBool('REQUIRE_RECENT_AUTH', true);
  if (needRecent && authAgeMinutes > parseMaxAgeMinutes()) {
    return {
      response: new Response(
        JSON.stringify({
          success: false,
          error: 'انقضت مدة الجلسة الحساسة. يرجى إعادة تسجيل الدخول',
          code: 'reauth_required',
          auth_age_minutes: authAgeMinutes,
        }),
        { status: 401, headers: { ...corsHeaders, 'Content-Type': 'application/json' } },
      ),
    };
  }

  return {
    token,
    principal: {
      userId: user.id,
      role,
      name: String(profile.name ?? user.id),
      sourceIp: sourceIpFrom(req.headers),
      aal,
      authAgeMinutes,
    },
  };
}
