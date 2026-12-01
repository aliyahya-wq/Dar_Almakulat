// supabase/functions/security-health-check/index.ts
// فحص صحة موثوق: لا يعرض حالة "HEALTHY" إلا بعد فحص فعلي، وبصلاحية محقق.

import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.39.8';
import { jsonResponse, preflight, resolveCors } from '../_shared/cors.ts';
import { authenticate } from '../_shared/auth.ts';
import { consumeRateLimit, rateLimitKey } from '../_shared/rate-limit.ts';

serve(async (req: Request): Promise<Response> => {
  const cors = resolveCors(req);
  const pre = preflight(req);
  if (pre) return pre;
  const startedAt = Date.now();
  try {
    if (req.method !== 'GET') {
      return jsonResponse({ status: 'UNHEALTHY', error: 'الطريقة غير مدعومة' }, 405, cors);
    }
    const url = Deno.env.get('SUPABASE_URL') ?? '';
    const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
    if (!url || !key) {
      return jsonResponse({ status: 'UNHEALTHY', error: 'إعداد الخادم ناقص' }, 500, cors);
    }
    const supabase = createClient(url, key);
    const auth = await authenticate(req, supabase, cors);
    if (auth.response) {
      return jsonResponse({
        status: 'UNAUTHORIZED',
        error: 'فحص الحالة متاح للمحققين المصرح لهم فقط',
      }, 401, cors);
    }
    const principal = auth.principal!;
    const rated = await consumeRateLimit(
      supabase, rateLimitKey('health', principal.sourceIp, principal.userId), 10, 60,
    );
    if (!rated.allowed) {
      return jsonResponse({ status: 'RATE_LIMITED' }, 429, cors);
    }

    const checks: Record<string, unknown> = {};
    const dbStart = Date.now();
    const { error: rulesErr } = await supabase.from('security_rules').select('id').limit(1);
    checks.database = {
      status: rulesErr ? 'DEGRADED' : 'HEALTHY',
      latency_ms: Date.now() - dbStart,
      error: rulesErr?.message ?? null,
    };

    const { count, error: countErr } = await supabase
      .from('security_events').select('*', { count: 'exact', head: true });
    checks.event_pipeline = {
      status: countErr ? 'DEGRADED' : 'HEALTHY',
      stored_events: count ?? null,
      error: countErr?.message ?? null,
    };

    const { data: buckets, error: bucketErr } = await supabase.storage.listBuckets();
    const evidenceBucket = (buckets ?? []).find((b: { id: string }) => b.id === 'security_evidence');
    checks.evidence_vault = {
      status: bucketErr ? 'DEGRADED' : evidenceBucket?.public === false ? 'HEALTHY' : 'ATTENTION_NEEDED',
      private: evidenceBucket?.public === false,
      error: bucketErr?.message ?? null,
    };

    const { error: mfaRpcErr } = await supabase.rpc('is_mfa_required', {
      p_user_id: principal.userId,
    });
    checks.mfa_gate = {
      status: mfaRpcErr ? 'DEGRADED' : 'HEALTHY',
      error: mfaRpcErr?.message ?? null,
    };

    const alertProviderConfigured = Boolean(
      Deno.env.get('ALERT_WEBHOOK_URL') ||
      (Deno.env.get('RESEND_API_KEY') && Deno.env.get('ALERT_EMAIL_TO')),
    );
    checks.alert_provider = {
      status: alertProviderConfigured ? 'HEALTHY' : 'NOT_CONFIGURED',
    };
    checks.waf_provider = {
      status: Deno.env.get('IP_BLOCK_WEBHOOK_URL') ? 'CONFIGURED' : 'NOT_CONFIGURED',
    };

    const degraded = Object.values(checks).some(
      (c) => (c as { status?: string }).status !== 'HEALTHY',
    );
    return jsonResponse({
      status: degraded ? 'DEGRADED' : 'HEALTHY',
      system: 'دار المأكولات - مركز العمليات والتحقيق الأمني',
      version: '3.0.0',
      uptime_probe_ms: Date.now() - startedAt,
      timestamp: new Date().toISOString(),
      checks,
    }, 200, cors);
  } catch (err) {
    return jsonResponse({
      status: 'UNHEALTHY',
      error: err instanceof Error ? err.message : String(err),
      timestamp: new Date().toISOString(),
    }, 500, cors);
  }
});
