// supabase/functions/security-incident-response/index.ts
// المرحلة 4: إجراءات استجابة حقيقية مع محاكاة/مدة/إلغاء/تدقيق كامل.

import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.39.8';
import { errorResponse, jsonResponse, preflight, resolveCors } from '../_shared/cors.ts';
import { authenticate } from '../_shared/auth.ts';
import { consumeRateLimit, rateLimitKey } from '../_shared/rate-limit.ts';
import { readJsonBody, validateAction, isValidUuid } from '../_shared/validation.ts';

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
      supabase, rateLimitKey('response', principal.sourceIp, principal.userId), 20, 60,
    );
    if (!rated.allowed) return errorResponse('معدل الطلبات مرتفع', 429, cors, 'rate_limit_exceeded');

    const body = await readJsonBody(req);

    if (body.action === 'revoke') {
      if (!isValidUuid(body.action_id)) {
        return errorResponse('action_id غير صالح', 400, cors, 'invalid_input');
      }
      const { data: revoked, error } = await supabase.rpc('revoke_security_action', {
        p_action_id: body.action_id,
        p_notes: typeof body.notes === 'string' ? body.notes.slice(0, 500) : 'إلغاء بأمر المحقق',
        p_actor_id: principal.userId,
      });
      if (error || revoked !== true) return errorResponse('تعذر إلغاء الإجراء', 400, cors, 'revoke_failed');
      return jsonResponse({ success: true, action_id: body.action_id, status: 'revoked' }, 200, cors);
    }

    const invalid = validateAction(body);
    if (invalid) return errorResponse(invalid, 400, cors, 'invalid_input');

    const target = String(body.target_identifier).trim();
    const isSimulation = body.is_simulation === true;
    const duration = Number(body.duration_minutes ?? 60);
    const actionType = String(body.action_type);

    if (!isSimulation && (actionType === 'account_suspend' || actionType === 'session_revoke')) {
      if (!isValidUuid(target)) {
        return errorResponse('معرف الحساب يجب أن يكون UUID صالحاً', 400, cors, 'invalid_input');
      }
    }

    const { data: actionId, error: rpcErr } = await supabase.rpc('execute_security_action', {
      p_action_type: actionType,
      p_target_identifier: target,
      p_reason: String(body.reason).trim(),
      p_duration_minutes: duration,
      p_is_simulation: isSimulation,
      p_notes: typeof body.notes === 'string' ? body.notes.slice(0, 500) : null,
      p_actor_id: principal.userId,
    });
    if (rpcErr || !actionId) {
      console.error('[response] rpc', rpcErr?.message);
      return errorResponse('تعذر تسجيل الإجراء', 500, cors, 'action_failed');
    }

    const effects: Record<string, unknown> = {};

    if (!isSimulation) {
      if (actionType === 'account_suspend') {
        const { error: banErr } = await supabase
          .from('profiles')
          .update({ isBanned: true })
          .eq('id', target);
        effects.account_banned = !banErr;
        const { error: signOutErr } = await supabase.auth.admin.signOut(target, 'global');
        effects.sessions_revoked = !signOutErr;
      }
      if (actionType === 'session_revoke') {
        const { error: signOutErr } = await supabase.auth.admin.signOut(target, 'global');
        effects.sessions_revoked = !signOutErr;
      }
      if (actionType === 'ip_block') {
        const webhook = Deno.env.get('IP_BLOCK_WEBHOOK_URL') ?? '';
        if (webhook) {
          try {
            const res = await fetch(webhook, {
              method: 'POST',
              headers: {
                'Content-Type': 'application/json',
                ...(Deno.env.get('IP_BLOCK_WEBHOOK_SECRET')
                  ? { Authorization: `Bearer ${Deno.env.get('IP_BLOCK_WEBHOOK_SECRET')}` }
                  : {}),
              },
              body: JSON.stringify({
                type: 'block_ip', ip: target, minutes: duration,
                reason: String(body.reason).slice(0, 300), action_id: actionId,
              }),
            });
            effects.waf_webhook_ok = res.ok;
            effects.waf_webhook_status = res.status;
          } catch (err) {
            effects.waf_webhook_ok = false;
            effects.waf_webhook_error = err instanceof Error ? err.message : String(err);
          }
        } else {
          // صادق: الحظر محفوظ ومطبّق على بوابتنا فقط؛ لا يوجد WAF/CDN خارجي مُهيّأ.
          effects.enforcement = 'application_gateway_only';
          effects.external_waf = 'not_configured';
        }
      }
      if (actionType === 'rate_limit_applied') {
        effects.enforcement = 'edge_rate_limiter';
      }
      if (actionType === 'mfa_required') {
        effects.enforcement = 'mfa_gate_on_security_functions';
      }
    } else {
      effects.enforcement = 'simulation_no_side_effects';
    }

    await supabase.from('investigator_audit_logs').insert({
      investigator_id: principal.userId,
      action: 'response_effects',
      resource_type: 'security_action',
      resource_id: String(actionId),
      details: { action_type: actionType, target, is_simulation: isSimulation, effects, aal: principal.aal },
    });

    return jsonResponse({
      success: true,
      action_id: actionId,
      action_type: actionType,
      target,
      duration_minutes: duration,
      is_simulation: isSimulation,
      expires_at: new Date(Date.now() + duration * 60000).toISOString(),
      effects,
      message: isSimulation
        ? 'محاكاة دون أثر فعلي'
        : 'تم تنفيذ الإجراء وتوثيقه',
    }, 200, cors);
  } catch (err) {
    console.error('[response]', err instanceof Error ? err.message : String(err));
    return errorResponse('خطأ داخلي', 500, cors, 'internal_error');
  }
});
