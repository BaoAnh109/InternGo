import { createServer } from 'node:http';
import { createApp } from './app.js';
import { loadRootEnvironment, parseRuntimeConfig } from './config/env.js';
import { createDatabaseReadinessProbe } from './db/health.js';
import { createPrismaClient } from './db/prisma.js';
import { createLogger } from './shared/logger.js';
import { createAuthRouter } from './auth/router.js';
import { createFirebaseAdminServices } from './auth/firebase-admin.js';
import { createConfiguredPasswordResetService } from './auth/create-password-reset.js';
import { Router } from 'express';
import { createCatalogsRouter } from './catalogs/router.js';
import { createProfileRouter } from './profile/router.js';
import { createCompaniesRouter } from './companies/router.js';
import { createJobsRouter } from './jobs/router.js';
import { createApplicationsRouter } from './applications/router.js';
import { createFilesRouter } from './files/router.js';
import { createFirebasePrivateObjectStore } from './files/firebase-object-store.js';
import { createInterviewsRouter } from './interviews/router.js';
import { createChatRouter } from './chat/router.js';
import { createChatSocketServer, disconnectUserSockets, userSocketRoom } from './chat/socket.js';
import { createNotificationsRouter } from './notifications/router.js';
import { createReportsRouter } from './reports/router.js';
import { createAdminRouter } from './admin/router.js';

async function main(): Promise<void> {
  loadRootEnvironment();
  const config = parseRuntimeConfig();
  const logger = createLogger(config.logLevel);
  const prisma = createPrismaClient(config.databaseUrl);
  const firebase = createFirebaseAdminServices(config);
  const objectStore = createFirebasePrivateObjectStore(config);
  const apiRouter = Router();
  apiRouter.use(createAuthRouter({
    prisma,
    identityVerifier: firebase,
    adminAccountProvisioner: firebase,
    passwordResetService: createConfiguredPasswordResetService({ config, prisma, firebase, logger }),
  }));
  apiRouter.use(createCatalogsRouter({
    prisma,
    identityVerifier: firebase,
    catalogs: config.catalogs,
  }));
  apiRouter.use(createProfileRouter({
    prisma,
    identityVerifier: firebase,
    catalogs: config.catalogs,
  }));
  apiRouter.use(createFilesRouter({
    prisma,
    identityVerifier: firebase,
    objectStore,
    catalogs: config.catalogs,
    cvMaxBytes: config.cvMaxBytes,
    companyImageMaxBytes: config.companyImageMaxBytes,
  }));
  apiRouter.use(createCompaniesRouter({
    prisma,
    identityVerifier: firebase,
    catalogs: config.catalogs,
  }));
  apiRouter.use(createJobsRouter({
    prisma,
    identityVerifier: firebase,
    catalogs: config.catalogs,
    editableStatuses: config.jobEditableStatuses,
    ...(config.recommendationLocationMatchMode
      ? { recommendationLocationMatchMode: config.recommendationLocationMatchMode }
      : {}),
  }));
  apiRouter.use(createApplicationsRouter({
    prisma,
    identityVerifier: firebase,
    objectStore,
    catalogs: config.catalogs,
    cvMaxBytes: config.cvMaxBytes,
    applicationConsent: config.applicationConsent,
    idempotencyTtlSeconds: config.idempotencyTtlSeconds,
  }));
  apiRouter.use(createInterviewsRouter({
    prisma,
    identityVerifier: firebase,
  }));
  let socketServer: ReturnType<typeof createChatSocketServer> | undefined;
  apiRouter.use(createChatRouter({
    prisma,
    identityVerifier: firebase,
    catalogs: config.catalogs,
    publishMessage: async (_conversationId, message, recipientUserId) => {
      if (!socketServer || !prisma) return;
      const recipient = await prisma.user.findUnique({ where: { id: recipientUserId }, select: { status: true } });
      if (recipient?.status === 'ACTIVE') {
        socketServer.to(userSocketRoom(recipientUserId)).emit('chat:message', message);
      }
      const sender = await prisma.user.findUnique({ where: { id: message.senderUserId }, select: { status: true } });
      if (sender?.status === 'ACTIVE' && message.senderUserId !== recipientUserId) {
        socketServer.to(userSocketRoom(message.senderUserId)).emit('chat:message', message);
      }
    },
  }));
  apiRouter.use(createNotificationsRouter({ prisma, identityVerifier: firebase }));
  apiRouter.use(createReportsRouter({
    prisma,
    identityVerifier: firebase,
    objectStore,
    evidenceLimits: config.evidenceLimits,
    idempotencyTtlSeconds: config.idempotencyTtlSeconds,
  }));
  apiRouter.use(createAdminRouter({
    prisma,
    identityVerifier: firebase,
    ...(firebase ? { revokeRefreshTokens: (firebaseUid: string) => firebase.revokeRefreshTokens(firebaseUid) } : {}),
    disconnectUserSockets: (userId) => {
      if (socketServer) disconnectUserSockets(socketServer, userId);
    },
  }));
  const app = createApp({
    allowedOrigins: config.corsOrigins,
    trustProxyHops: config.trustProxyHops,
    logger,
    apiRouter,
    readinessProbe: createDatabaseReadinessProbe(
      prisma ? () => prisma.$queryRaw`SELECT 1` : undefined,
    ),
  });
  const server = createServer(app);
  socketServer = createChatSocketServer(server, {
    prisma,
    identityVerifier: firebase,
    allowedOrigins: config.corsOrigins,
  });
  let isShuttingDown = false;

  server.listen(config.port, () => {
    logger.info({ port: config.port, databaseConfigured: Boolean(config.databaseUrl) }, 'InternGo API started');
  });

  const shutdown = (signal: NodeJS.Signals): void => {
    if (isShuttingDown) return;
    isShuttingDown = true;
    logger.info({ signal }, 'InternGo API shutting down');
    const onServerClosed = (error?: Error): void => {
      if (error) logger.error({ err: error }, 'HTTP server shutdown failed');
      void prisma?.$disconnect().finally(() => {
        process.exitCode = error ? 1 : 0;
      });
    };
    socketServer?.close(() => {
      if (server.listening) server.close(onServerClosed);
      else onServerClosed();
    });
  };

  process.once('SIGINT', shutdown);
  process.once('SIGTERM', shutdown);
}

main().catch((error: unknown) => {
  const logger = createLogger('error');
  logger.fatal({ err: error }, 'InternGo API failed to start');
  process.exitCode = 1;
});
