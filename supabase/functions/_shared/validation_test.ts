// اختبارات وحدات نقية لدوال التحقق (تُشغّل: deno test --allow-env supabase/functions/_shared)
import {
  isValidIp, isValidUuid, normalizeEventType, normalizeSeverity,
  sanitizeMetadata, validateAction,
} from './validation.ts';
import { sourceIpFrom } from './auth.ts';
import { resolveCors } from './cors.ts';

Deno.test('normalizeEventType يمنع الحمولة ويبقي الأنواع المعروفة', () => {
  if (normalizeEventType('auth_failed') !== 'auth_failed') throw new Error('type lost');
  const cleaned = normalizeEventType('<script>x</script>');
  if (/[<>/]/.test(cleaned) || !cleaned.startsWith('_script')) {
    throw new Error(`payload was not sanitized: ${cleaned}`);
  }
  if (normalizeEventType(123) !== 'unknown_event') throw new Error('invalid type accepted');
});

Deno.test('normalizeSeverity يفشل مغلقاً إلى medium', () => {
  if (normalizeSeverity('critical') !== 'critical') throw new Error('critical lost');
  if (normalizeSeverity('drop table') !== 'medium') throw new Error('unsafe severity accepted');
});

Deno.test('sanitizeMetadata يزيل الأسرار ويقتطع النصوص الطويلة', () => {
  const out = sanitizeMetadata({
    password: 'p', token: 't', api_key: 'k', cookie: 'c',
    safe: 'x'.repeat(700), count: 3,
  });
  if ('password' in out || 'token' in out || 'api_key' in out || 'cookie' in out) {
    throw new Error('secret leaked');
  }
  if (String(out.safe).length !== 500 || out.count !== 3) throw new Error('sanitization broken');
});

Deno.test('isValidIp / isValidUuid', () => {
  if (!isValidIp('192.168.1.1') || isValidIp('not-an-ip')) throw new Error('IP check broken');
  if (!isValidUuid('00000000-0000-4000-8000-000000000001')) throw new Error('UUID check broken');
  if (isValidUuid('x')) throw new Error('bad UUID accepted');
});

Deno.test('validateAction يرفض الإجراءات الخطرة من العميل', () => {
  const bad = validateAction({ action_type: 'delete_all', target_identifier: '1.2.3.4', reason: 'test reason' });
  if (!bad) throw new Error('unknown action accepted');
  const short = validateAction({ action_type: 'ip_block', target_identifier: '1.2.3.4', reason: 'x' });
  if (!short) throw new Error('short reason accepted');
  const ok = validateAction({
    action_type: 'ip_block', target_identifier: '1.2.3.4',
    reason: 'هجوم متكرر مؤكد', duration_minutes: 60,
  });
  if (ok) throw new Error('valid action rejected');
});

Deno.test('sourceIpFrom يقرأ الترويسات الموثوقة فقط', () => {
  const h = new Headers({ 'x-forwarded-for': '203.0.113.4, 10.0.0.1' });
  if (sourceIpFrom(h) !== '203.0.113.4') throw new Error('forwarded IP parse failed');
  if (sourceIpFrom(new Headers()) !== '0.0.0.0') throw new Error('fallback failed');
});

Deno.test('CORS يفشل مغلقاً للأصل غير المسموح', () => {
  Deno.env.set('ALLOWED_ORIGINS', 'https://daralmakulat.com');
  Deno.env.delete('ALLOW_DEV_CORS');
  const evil = resolveCors(new Request('https://example.com', {
    headers: { origin: 'https://evil.example' },
  }));
  if (evil['Access-Control-Allow-Origin']) throw new Error('unexpected CORS allow');
  const good = resolveCors(new Request('https://example.com', {
    headers: { origin: 'https://daralmakulat.com' },
  }));
  if (good['Access-Control-Allow-Origin'] !== 'https://daralmakulat.com') {
    throw new Error('allowed origin blocked');
  }
  Deno.env.delete('ALLOWED_ORIGINS');
});
