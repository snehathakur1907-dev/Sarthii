const { resetEmail, sendPasswordResetOtp } = require('../../src/services/email.service');

const original = { ...process.env };

beforeEach(() => {
  process.env.EMAIL_PROVIDER = 'brevo';
  process.env.BREVO_API_KEY = 'test-restricted-key';
  process.env.EMAIL_FROM = 'helpdesk@example.com';
  process.env.EMAIL_FROM_NAME = 'SARTHI - Your Travel Guide';
  process.env.EMAIL_REQUEST_TIMEOUT_MS = '1000';
});

afterAll(() => {
  process.env = original;
});

test.each(['en', 'ne'])('builds accessible %s reset email without remote content', (locale) => {
  const email = resetEmail({ locale, otp: '012345' });
  expect(email.subject).toEqual(expect.any(String));
  expect(email.plainText).toContain('012345');
  expect(email.htmlContent).toContain(`lang="${locale}"`);
  expect(email.htmlContent).toContain('aria-label=');
  expect(email.htmlContent).not.toMatch(/<img|https?:\/\//i);
});

test('sends through Brevo HTTPS with the restricted key header', async () => {
  const fetchImpl = jest.fn().mockResolvedValue({
    ok: true,
    json: async () => ({ messageId: 'brevo-message-id' }),
  });
  const result = await sendPasswordResetOtp({
    toEmail: 'person@example.com',
    toName: 'Test Person',
    locale: 'en',
    otp: '123456',
    fetchImpl,
  });
  expect(result).toEqual({ providerId: 'brevo-message-id' });
  const [url, options] = fetchImpl.mock.calls[0];
  expect(url).toBe('https://api.brevo.com/v3/smtp/email');
  expect(options.headers['api-key']).toBe('test-restricted-key');
  expect(JSON.parse(options.body)).toEqual(expect.objectContaining({
    to: [{ email: 'person@example.com', name: 'Test Person' }],
  }));
});

test.each([
  ['provider rejection', jest.fn().mockResolvedValue({ ok: false })],
  ['timeout/network failure', jest.fn().mockRejectedValue(new Error('offline'))],
])('fails safely on %s', async (_label, fetchImpl) => {
  await expect(sendPasswordResetOtp({
    toEmail: 'person@example.com',
    toName: 'Test Person',
    locale: 'en',
    otp: '123456',
    fetchImpl,
  })).rejects.toEqual(expect.objectContaining({
    name: 'EmailDeliveryError',
  }));
});

test('fails safely when email configuration is unavailable', async () => {
  delete process.env.BREVO_API_KEY;
  await expect(sendPasswordResetOtp({
    toEmail: 'person@example.com',
    toName: 'Test Person',
    locale: 'en',
    otp: '123456',
    fetchImpl: jest.fn(),
  })).rejects.toEqual(expect.objectContaining({
    code: 'EMAIL_CONFIGURATION_UNAVAILABLE',
  }));
});
