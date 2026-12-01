// supabase/functions/_shared/notify.ts
// إرسال تنبيه فعلي عبر webhook و/أو Resend. لا يدّعي الإرسال إن لم يُهيّأ.

export interface DeliveryResult {
  success: boolean;
  channel: 'webhook' | 'email' | 'none';
  destination: string | null;
  httpStatus: number | null;
  error: string | null;
}

export async function deliverAlert(payload: {
  alertId: string;
  title: string;
  description: string;
  severity: string;
  threatType: string;
}): Promise<DeliveryResult> {
  const webhookUrl = Deno.env.get('ALERT_WEBHOOK_URL') ?? '';
  const resendKey = Deno.env.get('RESEND_API_KEY') ?? '';
  const emailTo = Deno.env.get('ALERT_EMAIL_TO') ?? '';

  if (!webhookUrl && !(resendKey && emailTo)) {
    return {
      success: false,
      channel: 'none',
      destination: null,
      httpStatus: null,
      error: 'لم يُهيّأ مزوّد تنبيهات (ALERT_WEBHOOK_URL أو RESEND_API_KEY + ALERT_EMAIL_TO)',
    };
  }

  const body = JSON.stringify({
    type: 'security_alert',
    alert_id: payload.alertId,
    title: payload.title,
    description: payload.description,
    severity: payload.severity,
    threat_type: payload.threatType,
    timestamp: new Date().toISOString(),
  });

  if (webhookUrl) {
    try {
      const res = await fetch(webhookUrl, {
        method: 'POST',
        headers: {
          'Content-Type': 'application/json',
          ...(Deno.env.get('ALERT_WEBHOOK_SECRET')
            ? { Authorization: `Bearer ${Deno.env.get('ALERT_WEBHOOK_SECRET')}` }
            : {}),
        },
        body,
      });
      return {
        success: res.ok,
        channel: 'webhook',
        destination: new URL(webhookUrl).host,
        httpStatus: res.status,
        error: res.ok ? null : `Webhook استجاب بـ ${res.status}`,
      };
    } catch (err) {
      return {
        success: false, channel: 'webhook', destination: new URL(webhookUrl).host,
        httpStatus: null, error: err instanceof Error ? err.message : String(err),
      };
    }
  }

  try {
    const res = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${resendKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from: Deno.env.get('ALERT_EMAIL_FROM') ?? 'Dar Al-Makulat Security <alerts@daralmakulat.com>',
        to: emailTo.split(',').map((v) => v.trim()).filter(Boolean),
        subject: `[${payload.severity.toUpperCase()}] ${payload.title}`,
        text: `${payload.description}\n\nمعرّف التنبيه: ${payload.alertId}`,
      }),
    });
    return {
      success: res.ok,
      channel: 'email',
      destination: emailTo,
      httpStatus: res.status,
      error: res.ok ? null : `Resend استجاب بـ ${res.status}`,
    };
  } catch (err) {
    return {
      success: false, channel: 'email', destination: emailTo, httpStatus: null,
      error: err instanceof Error ? err.message : String(err),
    };
  }
}
