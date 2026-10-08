import { spawn } from 'node:child_process';
import { createServer } from 'node:net';
import { setTimeout as delay } from 'node:timers/promises';
import { describe, expect, it } from 'vitest';

async function findAvailablePort(): Promise<number> {
  const probe = createServer();
  await new Promise<void>((resolve, reject) => {
    probe.once('error', reject);
    probe.listen(0, '127.0.0.1', resolve);
  });
  const address = probe.address();
  if (!address || typeof address === 'string') {
    throw new Error('Unable to determine the available API test port.');
  }
  await new Promise<void>((resolve, reject) => {
    probe.close((error) => error ? reject(error) : resolve());
  });
  return address.port;
}

describe('compiled API runtime', () => {
  it('starts on native Node and serves liveness without a database', async () => {
    const port = await findAvailablePort();
    const api = spawn(process.execPath, ['dist/server.js'], {
      cwd: process.cwd(),
      env: {
        ...process.env,
        NODE_ENV: 'development',
        PORT: String(port),
        LOG_LEVEL: 'silent',
        DATABASE_URL: '',
      },
      stdio: ['ignore', 'pipe', 'pipe'],
    });
    let stderr = '';
    api.stderr.setEncoding('utf8');
    api.stderr.on('data', (chunk: string) => { stderr += chunk; });

    try {
      const deadline = Date.now() + 10_000;
      let lastError: unknown;
      while (Date.now() < deadline) {
        if (api.exitCode !== null) {
          throw new Error(`API exited before serving liveness: ${stderr}`);
        }
        try {
          const response = await fetch(`http://127.0.0.1:${port}/api/health`, {
            signal: AbortSignal.timeout(200),
          });
          expect(response.status).toBe(200);
          await expect(response.json()).resolves.toEqual({ status: 'ok' });
          return;
        } catch (error) {
          lastError = error;
          await delay(25);
        }
      }
      throw new Error(`API did not serve liveness: ${String(lastError)} ${stderr}`);
    } finally {
      if (api.exitCode === null) {
        api.kill('SIGTERM');
        await Promise.race([
          new Promise<void>((resolve) => api.once('exit', () => resolve())),
          delay(1_000),
        ]);
      }
    }
  }, 12_000);
});
