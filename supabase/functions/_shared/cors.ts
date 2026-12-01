// supabase/functions/_shared/cors.ts
// CORS محدد يفشل مغلقاً (fail-closed): لا يوجد Access-Control-Allow-Origin wildcard.

export function allowedOrigins(): string[] {
  return (Deno.env.get('ALLOWED_ORIGINS') ?? '')
    .split(',')
    .map((v) => v.trim())
    .filter((v) => v.length > 0);
}

export function resolveCors(req: Request): Record<string, string> {
  const headers: Record<string, string> = {
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
    'Access-Control-Allow-Methods': 'POST, GET, OPTIONS',
    'Access-Control-Max-Age': '600',
    Vary: 'Origin',
  };
  const origin = req.headers.get('origin');
  if (!origin) {
    // طلبات الخادم/CLI ليست متصفحاً؛ لا نضيف ترويسة أصل.
    return headers;
  }
  const allowlist = allowedOrigins();
  const devWildcard =
    allowlist.includes('*') && Deno.env.get('ALLOW_DEV_CORS') === '1';
  if (devWildcard) {
    return { ...headers, 'Access-Control-Allow-Origin': origin };
  }
  if (allowlist.includes(origin)) {
    return { ...headers, 'Access-Control-Allow-Origin': origin };
  }
  return headers; // الأصل غير مسموح: المتصفح سيرفض الاستجابة
}

export function jsonResponse(
  data: unknown,
  status = 200,
  headers: Record<string, string> = {},
): Response {
  return new Response(JSON.stringify(data), {
    status,
    headers: { ...headers, 'Content-Type': 'application/json; charset=utf-8' },
  });
}

export function errorResponse(
  message: string,
  status = 400,
  headers: Record<string, string> = {},
  code?: string,
): Response {
  return jsonResponse(
    { success: false, error: message, ...(code ? { code } : {}) },
    status,
    headers,
  );
}

export function preflight(req: Request): Response | null {
  if (req.method !== 'OPTIONS') return null;
  return new Response('ok', { status: 204, headers: resolveCors(req) });
}
