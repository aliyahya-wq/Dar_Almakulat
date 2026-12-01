// supabase/functions/security-event-export/index.ts
// تصدير أحداث موقّع بصمة SHA-256 محسوبة فعلياً على الخادم (لا ادعاءات ثابتة).

import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.39.8';
import { errorResponse, jsonResponse, preflight, resolveCors } from '../_shared/cors.ts';
import { authenticate } from '../_shared/auth.ts';
import { consumeRateLimit, rateLimitKey } from '../_shared/rate-limit.ts';
import { sanitizeMetadata } from '../_shared/validation.ts';

async function sha256Hex(text: string): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(text));
  return Array.from(new Uint8Array(digest)).map((b) => b.toString(16).padStart(2, '0')).join('');
}

serve(async (req: Request): Promise<Response> => {
  const cors = resolveCors(req);
  const pre = preflight(req);
  if (pre) return pre;
  try {
    if (req.method !== 'GET') return errorResponse('الطريقة غير مدعومة', 405, cors);
    const url = Deno.env.get('SUPABASE_URL') ?? '';
    const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
    if (!url || !key) return errorResponse('خطأ في إعداد الخادم', 500, cors, 'server_config');
    const supabase = createClient(url, key);

    const auth = await authenticate(req, supabase, cors);
    if (auth.response) return auth.response;
    const principal = auth.principal!;

    const rated = await consumeRateLimit(
      supabase, rateLimitKey('export', principal.sourceIp, principal.userId), 10, 60,
    );
    if (!rated.allowed) return errorResponse('معدل التصدير مرتفع', 429, cors, 'rate_limit_exceeded');

    const params = new URL(req.url).searchParams;
    const rawLimit = Number(params.get('limit') ?? '100');
    const limit = Number.isFinite(rawLimit) ? Math.min(Math.max(rawLimit, 1), 1000) : 100;

    let query = supabase
      .from('security_events')
      .select('id,event_type,severity,source_ip,actor_user_id,request_method,request_path,status_code,detection_rule,action_taken,occurred_at,metadata')
      .order('occurred_at', { ascending: false })
      .limit(limit);
    const severity = params.get('severity');
    const eventType = params.get('event_type');
    const sourceIp = params.get('source_ip');
    if (severity) query = query.eq('severity', severity.slice(0, 20));
    if (eventType) query = query.eq('event_type', eventType.slice(0, 80));
    if (sourceIp) query = query.eq('source_ip', sourceIp.slice(0, 64));

    const { data: events, error } = await query;
    if (error) return errorResponse('تعذر جلب الأحداث', 500, cors, 'query_failed');

    const sanitized = (events ?? []).map((e) => ({
      ...e,
      metadata: sanitizeMetadata(e.metadata),
    }));
    const canonical = JSON.stringify(sanitized);
    const snapshotHash = await sha256Hex(canonical);

    await supabase.from('investigator_audit_logs').insert({
      investigator_id: principal.userId,
      action: 'events_exported',
      resource_type: 'security_events',
      resource_id: `snapshot_${snapshotHash.slice(0, 12)}`,
      details: {
        exported_count: sanitized.length,
        filters_applied: { severity, event_type: eventType, source_ip: sourceIp, limit },
        snapshot_sha256: snapshotHash,
        aal: principal.aal,
      },
    });

    return jsonResponse({
      success: true,
      export_metadata: {
        total_records: sanitized.length,
        exported_at: new Date().toISOString(),
        exported_by: principal.name,
        snapshot_sha256: snapshotHash,
        integrity_method: 'server_side_sha256_of_exported_snapshot',
      },
      events: sanitized,
    }, 200, cors);
  } catch (err) {
    console.error('[export]', err instanceof Error ? err.message : String(err));
    return errorResponse('خطأ داخلي', 500, cors, 'internal_error');
  }
});
