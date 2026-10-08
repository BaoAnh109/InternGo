import type { Logger } from 'pino';
import type { PasswordResetMailer } from './brevo-mailer.js';

/** Development-only OTP delivery for local use with synthetic accounts. */
export function createDevelopmentPasswordResetMailer(logger: Logger): PasswordResetMailer {
  return {
    async sendPasswordReset(email, code) {
      logger.info(
        { email, otpCode: code, mode: 'development-only' },
        'Development password reset code generated',
      );
    },
  };
}
