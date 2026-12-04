const { loadEmailConfig } = require('../config/email');

class EmailDeliveryError extends Error {
  constructor(code = 'EMAIL_DELIVERY_FAILED') {
    super('Transactional email delivery failed.');
    this.name = 'EmailDeliveryError';
    this.code = code;
  }
}

function escapeHtml(value) {
  return String(value)
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&#039;');
}

function resetEmail({ locale, otp }) {
  const nepali = locale === 'ne';
  const subject = nepali
    ? 'SARTHI पासवर्ड रिसेट कोड'
    : 'Your SARTHI password reset code';
  const title = nepali ? 'आफ्नो पासवर्ड रिसेट गर्नुहोस्' : 'Reset your password';
  const intro = nepali
    ? 'SARTHI खाताको पासवर्ड रिसेट गर्न यो ६-अङ्कको कोड प्रयोग गर्नुहोस्।'
    : 'Use this 6-digit code to reset your SARTHI account password.';
  const expiry = nepali
    ? 'यो कोड ५ मिनेटमा समाप्त हुन्छ र एक पटक मात्र प्रयोग गर्न सकिन्छ।'
    : 'This code expires in 5 minutes and can be used only once.';
  const ignore = nepali
    ? 'तपाईंले यो अनुरोध गर्नुभएको होइन भने यो इमेल बेवास्ता गर्नुहोस्। आफ्नो कोड कसैलाई नदिनुहोस्।'
    : 'If you did not request this, ignore this email. Never share this code with anyone.';
  const plainText = `${title}\n\n${intro}\n\n${otp}\n\n${expiry}\n\n${ignore}\n\nSARTHI - Your Travel Guide`;
  const htmlContent = `<!doctype html>
<html lang="${nepali ? 'ne' : 'en'}"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width"></head>
<body style="margin:0;background:#f7e4db;color:#25282a;font-family:Arial,'Noto Sans Devanagari',sans-serif;">
<table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="background:#f7e4db;padding:24px 12px;"><tr><td align="center">
<table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:560px;background:#ffffff;border-radius:18px;border:1px solid #847a75;">
<tr><td style="padding:32px;"><p style="margin:0 0 12px;color:#671313;font-size:18px;font-weight:bold;">SARTHI - Your Travel Guide</p>
<h1 style="margin:0 0 20px;color:#671313;font-size:30px;line-height:1.3;">${escapeHtml(title)}</h1>
<p style="font-size:20px;line-height:1.5;">${escapeHtml(intro)}</p>
<p aria-label="${escapeHtml(nepali ? 'पासवर्ड रिसेट कोड' : 'Password reset code')}" style="margin:28px 0;padding:18px;text-align:center;background:#e2f3e9;color:#225338;border-radius:12px;font-size:36px;font-weight:bold;letter-spacing:8px;">${escapeHtml(otp)}</p>
<p style="font-size:18px;line-height:1.5;">${escapeHtml(expiry)}</p>
<p style="font-size:16px;line-height:1.5;">${escapeHtml(ignore)}</p></td></tr></table>
</td></tr></table></body></html>`;
  return { subject, plainText, htmlContent };
}

async function sendPasswordResetOtp({ toEmail, toName, locale, otp, fetchImpl = globalThis.fetch }) {
  let config;
  try {
    config = loadEmailConfig();
  } catch {
    throw new EmailDeliveryError('EMAIL_CONFIGURATION_UNAVAILABLE');
  }
  if (typeof fetchImpl !== 'function') {
    throw new EmailDeliveryError('EMAIL_TRANSPORT_UNAVAILABLE');
  }
  const content = resetEmail({ locale, otp });
  const controller = new AbortController();
  const timeout = setTimeout(() => controller.abort(), config.timeoutMs);
  let response;
  try {
    response = await fetchImpl('https://api.brevo.com/v3/smtp/email', {
      method: 'POST',
      headers: {
        accept: 'application/json',
        'api-key': config.apiKey,
        'content-type': 'application/json',
      },
      body: JSON.stringify({
        sender: { email: config.fromEmail, name: config.fromName },
        to: [{ email: toEmail, name: toName }],
        subject: content.subject,
        textContent: content.plainText,
        htmlContent: content.htmlContent,
      }),
      signal: controller.signal,
    });
  } catch {
    throw new EmailDeliveryError('EMAIL_PROVIDER_UNAVAILABLE');
  } finally {
    clearTimeout(timeout);
  }
  if (!response.ok) throw new EmailDeliveryError('EMAIL_PROVIDER_REJECTED');
  let body;
  try {
    body = await response.json();
  } catch {
    throw new EmailDeliveryError('EMAIL_PROVIDER_INVALID_RESPONSE');
  }
  if (typeof body?.messageId !== 'string' || body.messageId.length > 128) {
    throw new EmailDeliveryError('EMAIL_PROVIDER_INVALID_RESPONSE');
  }
  return Object.freeze({ providerId: body.messageId });
}

module.exports = { EmailDeliveryError, resetEmail, sendPasswordResetOtp };
