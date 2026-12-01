// supabase/functions/_shared/rate-limit.ts
import type { SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2.39.8';

export interface RateLimitResult {
  allowed: boolean;
  retryAfterSeconds: number;
}

export async function consumeRateLimit(
  supabase: SupabaseClient,
  key: string,
  limit: number,
  windowSeconds: number,
): Promise<RateLimitResult> {
  const { data, error } = await supabase.rpc('check_rate_limit', {
    p_key: key,
    p_limit: limit,
    p_window_seconds: windowSeconds,
  });
  if (error) {
    // الفشل المغلق: عند تعذر التحقق من الحد لا نسمح بالعملية الحساسة.
    return { allowed: false, retryAfterSeconds: windowSeconds };
  }
  return {
    allowed: data === true,
    retryAfterSeconds: windowSeconds,
  };
}

export function rateLimitKey(scope: string, ip: string, actor?: string | null): string {
  return `${scope}:${actor ?? 'anonymous'}:${ip}`.slice(0, 200);
}
