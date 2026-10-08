import { loadRootEnvironment, parseRuntimeConfig } from './config/env.js';
import { createPrismaClient } from './db/prisma.js';
import { createLogger } from './shared/logger.js';
import { runScheduledPass } from './worker/scheduler.js';
import { createFirebasePushSender } from './notifications/firebase-push.js';
import { runNotificationOutboxPass } from './notifications/outbox.js';

let stopRequested = false;
let pendingDelay: NodeJS.Timeout | undefined;

function requestStop(signal: NodeJS.Signals): void {
  stopRequested = true;
  if (pendingDelay) clearTimeout(pendingDelay);
  process.stdout.write(`Received ${signal}; stopping scheduler after the current pass.\n`);
}

process.once('SIGINT', () => requestStop('SIGINT'));
process.once('SIGTERM', () => requestStop('SIGTERM'));

async function main(): Promise<void> {
  loadRootEnvironment();
  const config = parseRuntimeConfig();
  const logger = createLogger(config.logLevel);
  const prisma = createPrismaClient(config.databaseUrl);
  if (!prisma) throw new Error('DATABASE_URL is required for the scheduler worker.');
  const pushSender = createFirebasePushSender(config);

  logger.info(
    {
      intervalMs: config.schedulerIntervalMs,
      batchSize: config.schedulerBatchSize,
    },
    'InternGo scheduler worker started',
  );

  try {
    while (!stopRequested) {
      try {
        const result = await runScheduledPass(
          prisma,
          new Date(),
          config.schedulerBatchSize,
        );
        if (result.acquired && (result.jobsExpired > 0 || result.interviewsCancelled > 0)) {
          logger.info(result, 'Scheduled business transitions completed');
        }
        const outboxResult = await runNotificationOutboxPass(
          prisma,
          pushSender,
          new Date(),
          config.schedulerBatchSize,
        );
        if (outboxResult.acquired && outboxResult.processed > 0) {
          logger.info(outboxResult, 'Notification outbox events processed');
        }
      } catch (error) {
        logger.error({ err: error }, 'Scheduler pass failed; it will retry on the next interval');
      }

      if (stopRequested) break;
      await new Promise<void>((resolve) => {
        pendingDelay = setTimeout(resolve, config.schedulerIntervalMs);
      });
      pendingDelay = undefined;
    }
  } finally {
    await prisma.$disconnect();
    logger.info('InternGo scheduler worker stopped');
  }
}

main().catch((error: unknown) => {
  const logger = createLogger('error');
  logger.fatal({ err: error }, 'InternGo scheduler worker failed to start');
  process.exitCode = 1;
});
