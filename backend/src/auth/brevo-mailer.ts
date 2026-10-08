export interface PasswordResetMailer {
  sendPasswordReset(email: string, code: string): Promise<void>;
}

export interface BrevoMailerConfig {
  apiKey: string | undefined;
  senderEmail: string | undefined;
  senderName: string;
}

export function createBrevoPasswordResetMailer(config: BrevoMailerConfig): PasswordResetMailer | undefined {
  if (!config.apiKey || !config.senderEmail) return undefined;

  return {
    async sendPasswordReset(email, code) {
      const response = await fetch('https://api.brevo.com/v3/smtp/email', {
        method: 'POST',
        headers: {
          accept: 'application/json',
          'api-key': config.apiKey!,
          'content-type': 'application/json',
        },
        body: JSON.stringify({
          sender: { email: config.senderEmail, name: config.senderName },
          to: [{ email }],
          subject: 'Mã xác minh đặt lại mật khẩu InternGo',
          textContent: `Mã xác minh đặt lại mật khẩu của bạn là ${code}. Mã có hiệu lực trong 5 phút.`,
          htmlContent: `<p>Mã xác minh đặt lại mật khẩu của bạn là <strong>${code}</strong>.</p><p>Mã có hiệu lực trong 5 phút.</p>`,
        }),
        signal: AbortSignal.timeout(10_000),
      });
      if (!response.ok) throw new Error('Brevo rejected the password reset email.');
    },
  };
}
