import type { Logger } from 'pino';
import type { PrismaClient } from '../generated/prisma/client.js';
import type { RuntimeConfig } from '../config/env.js';
import { HttpError } from '../shared/http-error.js';
import type { FirebaseAdminServices } from './firebase-admin.js';
import { createBrevoPasswordResetMailer } from './brevo-mailer.js';
import { createDevelopmentPasswordResetMailer } from './development-mailer.js';
import { createPasswordResetService } from './password-reset-service.js';
import { createPrismaOtpChallengeStore } from './prisma-otp-store.js';

export function createConfiguredPasswordResetService(input: {
  config: RuntimeConfig;
  prisma: PrismaClient | undefined;
  firebase: FirebaseAdminServices | undefined;
  logger: Logger;
}) {
  const store = createPrismaOtpChallengeStore(input.prisma);
  const mailer = input.config.nodeEnv === 'development'
    ? createDevelopmentPasswordResetMailer(input.logger)
    : createBrevoPasswordResetMailer({
        apiKey: input.config.brevoApiKey,
        senderEmail: input.config.brevoSenderEmail,
        senderName: input.config.brevoSenderName,
      });
  const secret = input.config.otpHmacSecret;
  const firebase = input.firebase;

  if (!store || !mailer || !secret || !firebase || secret.length < 32) return undefined;
  if (!input.prisma) return undefined;

  return createPasswordResetService({
    store,
    users: {
      async findByEmail(email) {
        const user = await input.prisma!.user.findUnique({
          where: { email },
          select: { firebaseUid: true, email: true },
        });
        return user ?? undefined;
      },
    },
    firebase,
    mailer,
    hmacSecret: secret,
    maxRequestsPerIp: input.config.otpIpMaxRequests,
    ipWindowSeconds: input.config.otpIpWindowSeconds,
    logger: input.logger,
  });
}

export function requirePasswordResetService(service: ReturnType<typeof createConfiguredPasswordResetService>) {
  if (!service) throw new HttpError(503, 'SERVICE_NOT_CONFIGURED', 'Password reset is not configured.');
  return service;
}
