// supabase/functions/security-event-ingest/index.ts
// المرحلة 3: استيعاب الأحداث مع CORS محدد، تحديد معدل، تحقق مدخلات، وتدقيق.

import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.39.8';
import { errorResponse, jsonResponse, preflight, resolveCors } from '../_shared/cors.ts';
import { sourceIpFrom } from '../_shared/auth.ts';
import { consumeRateLimit, rateLimitKey } from '../_shared/rate-limit.ts';
import {
  normalizeEventType, normalizeSeverity, readJsonBody, sanitizeMetadata,
} from '../_shared/validation.ts';

serve(async (req: Request): Promise<Response> => {
  const cors = resolveCors(req);
  const pre = preflight(req);
  if (pre) return pre;
  try {
    if (req.method !== 'POST') {
      return errorResponse('الطريقة غير مدعومة', 405, cors);
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL') ?? '';
    const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
    if (!supabaseUrl || !serviceKey) {
      return errorResponse('خطأ في إعداد الخادم', 500, cors, 'server_config');
    }
    const supabase = createClient(supabaseUrl, serviceKey);

    const sourceIp = sourceIpFrom(req.headers);
    const limit = Number(Deno.env.get('INGEST_RATE_LIMIT') ?? '60');
    const windowSeconds = Number(Deno.env.get('INGEST_RATE_WINDOW') ?? '60');
    const rated = await consumeRateLimit(
      supabase, rateLimitKey('ingest', sourceIp), limit, windowSeconds,
    );
    if (!rated.allowed) {
      return errorResponse('تم تجاوز معدل الإرسال المسموح', 429, cors, 'rate_limit_exceeded');
    }

    // الأثر الفعلي لإجراءات الحظر/تقييد المعدل المسجّلة من لوحة SOC
    const { data: blocked } = await supabase.rpc('is_target_blocked', { p_target: sourceIp });
    if (blocked === true) {
      return errorResponse('المصدر محظور بإجراء أمني نشط', 403, cors, 'target_blocked');
    }

    const body = await readJsonBody(req);
    const rawType = String(body.event_type ?? '');
    if (rawType.length === 0) {
      return errorResponse('event_type مطلوب', 400, cors, 'invalid_input');
    }

    let actorId: string | null = null;
    const authHeader = req.headers.get('authorization') ?? '';
    if (authHeader.startsWith('Bearer ')) {
      const { data } = await supabase.auth.getUser(authHeader.slice(7));
      if (data.user) actorId = data.user.id;
    }

    // لا يُسمح للعميل باختيار إجراء "blocked" أو "session_revoked".
    const { data: eventId, error } = await supabase.rpc('ingest_security_event', {
      p_event_type: normalizeEventType(rawType),
      p_severity: normalizeSeverity(body.severity),
      p_source_ip: sourceIp,
      p_session_id: typeof body.session_id === 'string' ? body.session_id.slice(0, 120) : null,
      p_request_method: typeof body.request_method === 'string'
        ? body.request_method.slice(0, 12).toUpperCase() : 'POST',
      p_request_path: typeof body.request_path === 'string'
        ? body.request_path.slice(0, 300) : null,
      p_status_code: Number.isInteger(body.status_code) ? Number(body.status_code) : 200,
      p_user_agent: (req.headers.get('user-agent') ?? 'unknown').slice(0, 500),
      p_device_type: typeof body.device_type === 'string' ? body.device_type.slice(0, 50) : null,
      p_country_code: typeof body.country_code === 'string' ? body.country_code.slice(0, 8) : null,
      p_detection_rule: typeof body.detection_rule === 'string'
        ? body.detection_rule.slice(0, 120) : null,
      p_action_taken: 'logged',
      p_metadata: sanitizeMetadata(body.metadata),
      p_actor_id: actorId,
    });

    if (error) {
      console.error('[ingest]', error.message);
      return errorResponse('تعذر تسجيل الحدث', 500, cors, 'ingest_failed');
    }
    return jsonResponse({ success: true, event_id: eventId, recorded_at: new Date().toISOString() }, 201, cors);
  } catch (err) {
    console.error('[ingest] exception', err instanceof Error ? err.message : String(err));
    return errorResponse('خطأ داخلي', 500, cors, 'internal_error');
  }
});
