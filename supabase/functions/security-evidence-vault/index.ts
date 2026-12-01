// supabase/functions/security-evidence-vault/index.ts
// المرحلة 5: روابط موقّعة قصيرة الأمد + تحقق خادمي للأدلة + سلسلة حيازة.

import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.39.8';
import { errorResponse, jsonResponse, preflight, resolveCors } from '../_shared/cors.ts';
import { authenticate } from '../_shared/auth.ts';
import { consumeRateLimit, rateLimitKey } from '../_shared/rate-limit.ts';
import { isValidUuid, readJsonBody } from '../_shared/validation.ts';

async function sha256Hex(data: Uint8Array): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', data as BufferSource);
  return Array.from(new Uint8Array(digest)).map((b) => b.toString(16).padStart(2, '0')).join('');
}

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
      supabase, rateLimitKey('evidence', principal.sourceIp, principal.userId), 20, 60,
    );
    if (!rated.allowed) return errorResponse('معدل الطلبات مرتفع', 429, cors, 'rate_limit_exceeded');

    const body = await readJsonBody(req);
    if (!isValidUuid(body.evidence_id)) {
      return errorResponse('evidence_id غير صالح', 400, cors, 'invalid_input');
    }
    const action = String(body.action ?? 'verify');
    if (!['verify', 'sign'].includes(action)) {
      return errorResponse('الإجراء غير مدعوم', 400, cors, 'invalid_input');
    }

    const { data: evidence, error: evErr } = await supabase
      .from('digital_evidence').select('*').eq('id', body.evidence_id).maybeSingle();
    if (evErr || !evidence) return errorResponse('الدليل غير موجود', 404, cors, 'not_found');
    const path = String(evidence.storage_path ?? '');
    if (!path) {
      return errorResponse('لا يوجد ملف مرفق بهذا الدليل', 400, cors, 'no_file');
    }

    let result: Record<string, unknown>;
    if (action === 'sign') {
      const seconds = Math.min(Math.max(Number(body.expires_in ?? 60), 30), 300);
      const { data: signed, error: signErr } = await supabase.storage
        .from('security_evidence').createSignedUrl(path, seconds);
      if (signErr || !signed?.signedUrl) {
        return errorResponse('تعذر إنشاء الرابط الموقّع', 500, cors, 'sign_failed');
      }
      result = { signed_url: signed.signedUrl, expires_in_seconds: seconds };
    } else {
      const { data: file, error: downloadErr } = await supabase.storage
        .from('security_evidence').download(path);
      if (downloadErr || !file) {
        return errorResponse('تعذر تنزيل الدليل', 500, cors, 'download_failed');
      }
      const computed = await sha256Hex(new Uint8Array(await file.arrayBuffer()));
      const stored = String(evidence.sha256_hash ?? '').toLowerCase();
      const valid = computed.toLowerCase() === stored;
      await supabase.rpc('verify_evidence_integrity', {
        p_evidence_id: body.evidence_id,
        p_computed_hash: computed,
        p_reason: 'تحقق خادمي من ملف الدليل المخزّن',
        p_actor_id: principal.userId,
      });
      result = {
        valid,
        computed_sha256: computed,
        stored_sha256: stored,
        method: 'server_side_sha256_of_stored_file',
      };
    }

    await supabase.from('evidence_access_log').insert({
      evidence_id: body.evidence_id,
      investigator_id: principal.userId,
      action: action === 'sign' ? 'exported' : 'hash_verified',
      reason: `وصول محقق إلى الدليل ${String(evidence.evidence_number ?? '')} (${principal.aal})`,
    });

    return jsonResponse({ success: true, ...result }, 200, cors);
  } catch (err) {
    console.error('[vault]', err instanceof Error ? err.message : String(err));
    return errorResponse('خطأ داخلي', 500, cors, 'internal_error');
  }
});
