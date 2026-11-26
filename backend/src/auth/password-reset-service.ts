import { createHmac, randomInt, randomUUID } from 'node:crypto';
import { z } from 'zod';
import { HttpError } from '../shared/http-error.js';
import type { OtpPurpose } from './brevo-mailer.js';

const RequestBody = z.object({ email: z.string().trim().email().max(320) }).strict();
const CompleteBody = z.object({
  email: z.string().trim().email().max(320),
  code: z.string().regex(/^\d{6}$/),
  newPassword: z.string().min(8).max(256),
}).strict();

export interface OtpChallengeIssue {
  id: string;
  email: string;
  purpose?: OtpPurpose;
  codeHash: string;
  ipHash: string;
  issuedAt: Date;
  expiresAt: Date;
  nextResendAt: Date;
  maxRequestsPerIp: number;
  ipWindowSeconds: number;
}

export interface OtpChallengeStore {
  issue(challenge: OtpChallengeIssue): Promise<void>;
  invalidate(id: string, at: Date): Promise<void>;
  complete(input: {
    email: string;
    purpose?: OtpPurpose;
    code: string;
    secret: string;
    now: Date;
    maxAttempts: number;
    onValid: () => Promise<void>;
  }): Promise<boolean>;
}

export interface PasswordResetDependencies {
  store: OtpChallengeStore;
  users: { findByEmail(email: string): Promise<{ firebaseUid: string; email: string } | undefined> };
  firebase: {
    findUserByEmail(email: string): Promise<{ uid: string; email: string } | undefined>;
    updatePassword(uid: string, password: string): Promise<void>;
    revokeRefreshTokens(uid: string): Promise<void>;
  };
  mailer: { sendPasswordReset(email: string, code: string): Promise<void> };
  hmacSecret: string;
  maxRequestsPerIp: number;
  ipWindowSeconds: number;
  now?: () => Date;
  logger?: { warn(data: Record<string, unknown>, message: string): void };
}

export function hashOtpCode(secret: string, challengeId: string, code: string): string {
  return createHmac('sha256', secret).update(`${challengeId}:${code}`).digest('hex');
}

function hashIp(secret: string, ipAddress: string): string {
  return createHmac('sha256', secret).update(`otp-ip:${ipAddress}`).digest('hex');
}

function genericOtpFailure(): HttpError {
  return new HttpError(429, 'OTP_INVALID_OR_EXPIRED', 'The verification code is invalid or expired.');
}

export function createPasswordResetService(dependencies: PasswordResetDependencies) {
  const now = dependencies.now ?? (() => new Date());

  return {
    async request(input: { email: unknown; ipAddress: string }): Promise<{ accepted: true }> {
      const { email: rawEmail } = RequestBody.parse({ email: input.email });
      const email = rawEmail.toLowerCase();

      let eligibleUser = false;
      try {
        const user = await dependencies.users.findByEmail(email);
        if (user) {
          const firebaseUser = await dependencies.firebase.findUserByEmail(email);
          eligibleUser = firebaseUser?.uid === user.firebaseUid;
        }
      } catch {
        dependencies.logger?.warn({ code: 'OTP_EMAIL_DELIVERY_FAILED' }, 'Password reset user lookup failed');
        return { accepted: true };
      }

      if (!eligibleUser) {
        return { accepted: true };
      }

      const issuedAt = now();
      const id = randomUUID();
      const code = randomInt(0, 1_000_000).toString().padStart(6, '0');
      await dependencies.store.issue({
        id,
        email,
        codeHash: hashOtpCode(dependencies.hmacSecret, id, code),
        ipHash: hashIp(dependencies.hmacSecret, input.ipAddress),
        issuedAt,
        expiresAt: new Date(issuedAt.getTime() + 5 * 60 * 1000),
        nextResendAt: new Date(issuedAt.getTime() + 60 * 1000),
        maxRequestsPerIp: dependencies.maxRequestsPerIp,
        ipWindowSeconds: dependencies.ipWindowSeconds,
      });

      try {
        await dependencies.mailer.sendPasswordReset(email, code);
      } catch {
        await dependencies.store.invalidate(id, now()).catch(() => undefined);
        dependencies.logger?.warn({ code: 'OTP_EMAIL_DELIVERY_FAILED' }, 'Password reset email delivery failed');
      }

      return { accepted: true };
    },

    async complete(input: unknown): Promise<{ changed: true }> {
      const parsed = CompleteBody.parse(input);
      const email = parsed.email.toLowerCase();
      let account: { firebaseUid: string; email: string } | undefined;
      let firebaseUser: { uid: string; email: string } | undefined;
      try {
        account = await dependencies.users.findByEmail(email);
        if (account) firebaseUser = await dependencies.firebase.findUserByEmail(email);
      } catch {
        throw new HttpError(503, 'DEPENDENCY_UNAVAILABLE', 'The password reset service is temporarily unavailable.');
      }
      if (!account || !firebaseUser || firebaseUser.uid !== account.firebaseUid) throw genericOtpFailure();

      let valid: boolean;
      try {
        valid = await dependencies.store.complete({
          email,
          code: parsed.code,
          secret: dependencies.hmacSecret,
          now: now(),
          maxAttempts: 5,
          onValid: async () => {
            await dependencies.firebase.updatePassword(account.firebaseUid, parsed.newPassword);
            await dependencies.firebase.revokeRefreshTokens(account.firebaseUid);
          },
        });
      } catch {
        throw new HttpError(503, 'DEPENDENCY_UNAVAILABLE', 'The password reset service is temporarily unavailable.');
      }

      if (!valid) throw genericOtpFailure();
      return { changed: true };
    },
  };
}

export type PasswordResetService = ReturnType<typeof createPasswordResetService>;
