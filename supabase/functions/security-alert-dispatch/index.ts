// supabase/functions/security-alert-dispatch/index.ts
// المرحلة 4: تحديث حالة التنبيه + إرسال فعلي + سجل محاولات الإرسال.

import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.39.8';
import { errorResponse, jsonResponse, preflight, resolveCors } from '../_shared/cors.ts';
import { authenticate } from '../_shared/auth.ts';
import { consumeRateLimit, rateLimitKey } from '../_shared/rate-limit.ts';
import { readJsonBody, isOneOf, isValidUuid } from '../_shared/validation.ts';
import { deliverAlert } from '../_shared/notify.ts';

const STATUSES = ['acknowledged', 'investigating', 'resolved', 'dismissed'] as const;

serve(async (req: Request): Promise<Response> => {
  const cors = resolveCors(req);
  const pre = preflight(req);
  if (pre) return pre;
  try {
    if (req.method !== 'POST') return errorResponse('الطريقة غير مدعومة', 405, cors);

    const url = Deno.env.get('SUPABASE_URL') ?? '';
    const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
    if (!url || !key) return errorResponse('خطأ في إعداد الخادم', 500, cors, 'server_config');
    const supabase = createClient(url, key);

    const auth = await authenticate(req, supabase, cors);
    if (auth.response) return auth.response;
    const principal = auth.principal!;

    const rated = await consumeRateLimit(
      supabase, rateLimitKey('alert_dispatch', principal.sourceIp, principal.userId), 30, 60,
    );
    if (!rated.allowed) return errorResponse('معدل الطلبات مرتفع', 429, cors, 'rate_limit_exceeded');

    const body = await readJsonBody(req);
    if (!isValidUuid(body.alert_id)) return errorResponse('alert_id غير صالح', 400, cors, 'invalid_input');
    const requestedStatus = typeof body.status === 'string' ? body.status : null;
    const action = typeof body.action === 'string' ? body.action : null;
    const status = isOneOf(requestedStatus, STATUSES)
      ? requestedStatus
      : action === 'resolve' ? 'resolved'
      : action === 'dismiss' ? 'dismissed'
      : action === 'acknowledge' ? 'acknowledged'
      : null;
    if (!status) return errorResponse('حالة التنبيه غير صالحة', 400, cors, 'invalid_input');

    const { data: alert, error: fetchErr } = await supabase
      .from('security_alerts')
      .select('id,title,description,severity,threat_type,notification_sent')
      .eq('id', body.alert_id)
      .maybeSingle();
    if (fetchErr || !alert) return errorResponse('التنبيه غير موجود', 404, cors, 'not_found');

    const closed = status === 'resolved' || status === 'dismissed';
    const { error: updateErr } = await supabase
      .from('security_alerts')
      .update({
        status,
        resolved_at: closed ? new Date().toISOString() : null,
        resolved_by_id: principal.userId,
      })
      .eq('id', body.alert_id);
    if (updateErr) return errorResponse('تعذر تحديث التنبيه', 500, cors, 'update_failed');

    // الإرسال الفعلي عند الانتقال إلى حالة "قيد المعالجة" فقط، وبعد نجاح التحديث.
    let delivery = null;
    if (status === 'investigating' && !alert.notification_sent) {
      delivery = await deliverAlert({
        alertId: String(body.alert_id),
        title: String(alert.title ?? ''),
        description: String(alert.description ?? ''),
        severity: String(alert.severity ?? 'medium'),
        threatType: String(alert.threat_type ?? ''),
      });
      await supabase.rpc('mark_alert_notification', {
        p_alert_id: body.alert_id,
        p_success: delivery.success,
        p_channel: delivery.channel,
        p_destination: delivery.destination,
        p_http_status: delivery.httpStatus,
        p_error: delivery.error,
      });
    }

    await supabase.from('investigator_audit_logs').insert({
      investigator_id: principal.userId,
      action: 'alert_status_updated',
      resource_type: 'security_alert',
      resource_id: body.alert_id,
      details: {
        new_status: status,
        requested_action: body.action ?? null,
        notes: typeof body.notes === 'string' ? body.notes.slice(0, 500) : null,
        notification: delivery,
        aal: principal.aal,
      },
    });

    return jsonResponse({
      success: true,
      status,
      notification: delivery,
      message: delivery?.success
        ? 'تم تحديث التنبيه وإرسال الإشعار'
        : delivery
          ? 'تم تحديث التنبيه، لكن الإرسال فشل — راجع سجل محاولات الإرسال'
          : 'تم تحديث التنبيه دون إرسال إشعار',
    }, 200, cors);
  } catch (err) {
    console.error('[dispatch]', err instanceof Error ? err.message : String(err));
    return errorResponse('خطأ داخلي', 500, cors, 'internal_error');
  }
});
