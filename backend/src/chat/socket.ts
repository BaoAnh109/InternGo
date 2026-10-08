import type { Server as HttpServer } from 'node:http';
import { Server as SocketIOServer, type Socket } from 'socket.io';
import { z } from 'zod';
import type { PrismaClient } from '../generated/prisma/client.js';
import type { FirebaseTokenVerifier } from '../auth/types.js';
import { authorizeConversationRead } from './router.js';

const ChatAuthorizeInput = z.object({ conversationId: z.uuid() }).strict();

export interface ChatSocketOptions {
  prisma: PrismaClient | undefined;
  identityVerifier: FirebaseTokenVerifier | undefined;
  allowedOrigins: string[];
}

export interface SocketAck {
  success: boolean;
  error?: { code: string; message: string };
  data?: Record<string, unknown>;
}

export function userSocketRoom(userId: string): string {
  return `user:${userId}`;
}

function bearerToken(socket: Socket): string | undefined {
  const authToken = socket.handshake.auth.token;
  if (typeof authToken === 'string' && authToken.trim()) return authToken.trim();
  const authorization = socket.handshake.headers.authorization;
  if (typeof authorization !== 'string') return undefined;
  const match = /^Bearer\s+(\S+)$/i.exec(authorization.trim());
  return match?.[1];
}

export function createChatSocketServer(httpServer: HttpServer, options: ChatSocketOptions): SocketIOServer {
  const io = new SocketIOServer(httpServer, {
    serveClient: false,
    cors: {
      origin: (origin, callback) => callback(null, !origin || options.allowedOrigins.includes(origin)),
      credentials: true,
    },
  });

  io.use(async (socket, next) => {
    if (!options.prisma || !options.identityVerifier) {
      next(new Error('SERVICE_NOT_CONFIGURED'));
      return;
    }
    const token = bearerToken(socket);
    if (!token) {
      next(new Error('AUTHENTICATION_REQUIRED'));
      return;
    }
    try {
      const identity = await options.identityVerifier.verify(token);
      const user = await options.prisma.user.findUnique({
        where: { firebaseUid: identity.uid },
        select: { id: true, role: true, status: true },
      });
      if (!user || user.status !== 'ACTIVE') {
        next(new Error(user?.status === 'LOCKED' ? 'ACCOUNT_LOCKED' : 'AUTHENTICATION_REQUIRED'));
        return;
      }
      socket.data.user = { id: user.id, role: user.role };
      next();
    } catch {
      next(new Error('AUTHENTICATION_REQUIRED'));
    }
  });

  io.on('connection', (socket) => {
    const user = socket.data.user as { id: string; role: 'CANDIDATE' | 'RECRUITER' | 'ADMIN' };
    socket.join(userSocketRoom(user.id));

    socket.on('chat:authorize', async (input: unknown, acknowledge?: (ack: SocketAck) => void) => {
      const reply = typeof acknowledge === 'function' ? acknowledge : () => undefined;
      const parsed = ChatAuthorizeInput.safeParse(input);
      if (!parsed.success) {
        reply({ success: false, error: { code: 'VALIDATION_ERROR', message: 'The conversation request is invalid.' } });
        return;
      }
      if (user.role === 'ADMIN') {
        reply({ success: false, error: { code: 'FORBIDDEN', message: 'Admin Chat requires the case-based read route.' } });
        return;
      }
      try {
        const currentUser = await options.prisma?.user.findUnique({
          where: { id: user.id },
          select: { role: true, status: true },
        });
        if (!currentUser || currentUser.status !== 'ACTIVE') {
          reply({ success: false, error: { code: currentUser?.status === 'LOCKED' ? 'ACCOUNT_LOCKED' : 'AUTHENTICATION_REQUIRED', message: 'A current active account is required.' } });
          socket.disconnect(true);
          return;
        }
        const authorized = await authorizeConversationRead(options.prisma!, parsed.data.conversationId, user);
        reply({ success: true, data: authorized });
      } catch (error) {
        const code = typeof error === 'object' && error !== null && 'code' in error
          ? String(error.code)
          : 'RESOURCE_NOT_FOUND';
        reply({ success: false, error: { code, message: 'The conversation is not available.' } });
      }
    });
  });

  return io;
}

export function disconnectUserSockets(io: SocketIOServer, userId: string): void {
  io.in(userSocketRoom(userId)).disconnectSockets(true);
}
