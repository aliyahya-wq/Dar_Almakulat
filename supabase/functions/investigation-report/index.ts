// supabase/functions/investigation-report/index.ts
// المرحلة 5: تقارير جنائية مع تحقق SHA-256 فعلي على الخادم وسجل حيازة.

import { serve } from 'https://deno.land/std@0.177.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.39.8';
import type { SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2.39.8';
import { errorResponse, jsonResponse, preflight, resolveCors } from '../_shared/cors.ts';
import { authenticate } from '../_shared/auth.ts';
import { consumeRateLimit, rateLimitKey } from '../_shared/rate-limit.ts';
import { isValidUuid } from '../_shared/validation.ts';

async function sha256Hex(data: Uint8Array): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', data as BufferSource);
  return Array.from(new Uint8Array(digest)).map((b) => b.toString(16).padStart(2, '0')).join('');
}

async function computeEvidenceHash(
  supabase: SupabaseClient,
  evidence: Record<string, unknown>,
): Promise<{ hash: string | null; reason: string | null }> {
  const path = typeof evidence.storage_path === 'string' ? evidence.storage_path : '';
  if (path) {
    const { data, error } = await supabase.storage.from('security_evidence').download(path);
    if (error || !data) {
      return { hash: null, reason: `تعذر تنزيل الدليل من التخزين: ${error?.message ?? 'غير معروف'}` };
    }
    return { hash: await sha256Hex(new Uint8Array(await data.arrayBuffer())), reason: null };
  }
  const meta = evidence.metadata as Record<string, unknown> | null;
  if (meta && typeof meta.canonical_content === 'string') {
    return {
      hash: await sha256Hex(new TextEncoder().encode(meta.canonical_content)),
      reason: null,
    };
  }
  return {
    hash: null,
    reason: 'لا يوجد ملف مخزّن ولا محتوى قابل لإعادة التجزئة؛ البصمة المخزنة غير قابلة للتحقق آلياً',
  };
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
      supabase, rateLimitKey('report', principal.sourceIp, principal.userId), 10, 60,
    );
    if (!rated.allowed) return errorResponse('معدل التقارير مرتفع', 429, cors, 'rate_limit_exceeded');

    const params = new URL(req.url).searchParams;
    const caseId = params.get('case_id');
    const incidentId = params.get('incident_id');
    if ((!caseId && !incidentId) || (caseId && !isValidUuid(caseId)) || (incidentId && !isValidUuid(incidentId))) {
      return errorResponse('معرّف القضية أو الحادث غير صالح', 400, cors, 'invalid_input');
    }

    let reportData: Record<string, unknown>;

    if (caseId) {
      const { data: caseRecord, error: caseErr } = await supabase
        .from('investigation_cases').select('*').eq('id', caseId).maybeSingle();
      if (caseErr || !caseRecord) return errorResponse('القضية غير موجودة', 404, cors, 'not_found');

      const { data: evidence } = await supabase
        .from('digital_evidence').select('*').eq('case_id', caseId);
      const evidenceIds = (evidence ?? []).map((e: { id: string }) => e.id);
      const { data: accessLogs } = evidenceIds.length > 0
        ? await supabase.from('evidence_access_log').select('*').in('evidence_id', evidenceIds)
        : { data: [] };

      const verifications = [];
      for (const item of (evidence ?? []) as Record<string, unknown>[]) {
        const computed = await computeEvidenceHash(supabase, item);
        const stored = String(item.sha256_hash ?? '').toLowerCase();
        const verified = computed.hash !== null && computed.hash.toLowerCase() === stored;
        verifications.push({
          evidence_id: item.id,
          evidence_number: item.evidence_number,
          stored_sha256: stored,
          computed_sha256: computed.hash,
          result: computed.hash === null ? 'unverifiable' : verified ? 'verified' : 'mismatch',
          reason: computed.reason,
        });
        await supabase.from('evidence_access_log').insert({
          evidence_id: item.id,
          investigator_id: principal.userId,
          action: computed.hash ? 'hash_verified' : 'viewed',
          reason: `تقرير قضية ${String(caseRecord.case_number ?? '')} - ${computed.reason ?? 'تحقق آلي'}`,
        });
      }

      const verifiedCount = verifications.filter((v) => v.result === 'verified').length;
      const mismatchCount = verifications.filter((v) => v.result === 'mismatch').length;
      const unverifiableCount = verifications.filter((v) => v.result === 'unverifiable').length;

      reportData = {
        report_type: 'تقرير قضية تحقيق جنائي رقمي',
        report_id: `REP-${String(caseRecord.case_number ?? caseId).slice(0, 40)}-${Date.now().toString().slice(-6)}`,
        generated_at: new Date().toISOString(),
        investigator: { id: principal.userId, name: principal.name, aal: principal.aal },
        case_details: caseRecord,
        digital_evidence_inventory: evidence ?? [],
        chain_of_custody_logs: accessLogs ?? [],
        integrity_summary: {
          verification_algorithm: 'SHA-256',
          verification_method: 'server_side_recomputation',
          total_evidence: verifications.length,
          verified_count: verifiedCount,
          mismatch_count: mismatchCount,
          unverifiable_count: unverifiableCount,
          all_hashes_verified: verifications.length > 0 && verifiedCount === verifications.length,
          details: verifications,
        },
      };
    } else {
      const { data: incident, error: incidentErr } = await supabase
        .from('security_incidents').select('*').eq('id', incidentId).maybeSingle();
      if (incidentErr || !incident) return errorResponse('الحادث غير موجود', 404, cors, 'not_found');
      reportData = {
        report_type: 'تقرير حادث أمني رسمي',
        report_id: `INC-REP-${String(incident.incident_number ?? incidentId).slice(0, 40)}`,
        generated_at: new Date().toISOString(),
        investigator: { id: principal.userId, name: principal.name, aal: principal.aal },
        incident_details: incident,
        integrity_summary: { verification_performed: false, reason: 'تقرير الحادث لا يتضمن أدلة ملفات' },
      };
    }

    await supabase.from('investigator_audit_logs').insert({
      investigator_id: principal.userId,
      action: 'report_exported',
      resource_type: caseId ? 'investigation_case' : 'security_incident',
      resource_id: caseId ?? incidentId ?? '',
      details: {
        report_id: reportData.report_id,
        generated_at: reportData.generated_at,
        integrity_summary: reportData.integrity_summary,
        aal: principal.aal,
      },
    });

    return jsonResponse({ success: true, report: reportData }, 200, cors);
  } catch (err) {
    console.error('[report]', err instanceof Error ? err.message : String(err));
    return errorResponse('خطأ داخلي', 500, cors, 'internal_error');
  }
});
