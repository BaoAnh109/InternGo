import request from 'supertest';
import { describe, expect, it, vi } from 'vitest';
import { createApp } from '../src/app.js';
import { createProfileRouter } from '../src/profile/router.js';
import type { PrismaClient } from '../src/generated/prisma/client.js';

const catalogs = {
  jobTypes: [{ key: 'INTERNSHIP', label: 'Internship' }],
  workModes: [],
  industries: [{ key: 'TECH', label: 'Technology' }],
  educationLevels: [{ key: 'BACHELOR', label: 'Bachelor' }],
  salaryPeriods: [],
  interviewModes: [],
};

function makeProfilePrisma(role = 'CANDIDATE') {
  const profile = {
    userId: 'user-1',
    fullName: 'Nguyen Candidate',
    contactEmail: null,
    phone: '0900000000',
    introduction: null,
    desiredIndustryKey: null,
    desiredEducationKey: null,
    desiredLocation: null,
    desiredJobTypeKey: null,
    avatarFileId: null,
    primaryCvFile: {
      id: 'cv-1', purpose: 'CANDIDATE_CV', mediaType: 'application/pdf',
      byteSize: 2048n, createdAt: new Date('2026-01-01T00:00:00.000Z'), objectPath: 'private/cv.pdf',
    },
    educations: [{
      institution: 'University', program: null, degree: 'BSc',
      startDate: new Date('2022-09-01T00:00:00.000Z'), endDate: null, description: null,
    }],
    experiences: [],
    skills: [{ skill: { id: 'skill-1', name: 'TypeScript' } }],
    personalLinks: [],
  };
  const prisma = {
    user: {
      findUnique: vi.fn().mockResolvedValue({
        id: 'user-1', firebaseUid: 'firebase-1', email: 'account@example.test',
        displayName: 'Nguyen Candidate', role, status: 'ACTIVE',
      }),
      update: vi.fn().mockResolvedValue({}),
    },
    candidateProfile: {
      findUnique: vi.fn().mockResolvedValue(profile),
      update: vi.fn().mockResolvedValue({}),
    },
    storedFile: { findFirst: vi.fn().mockResolvedValue({ id: 'avatar-1' }) },
    skill: { count: vi.fn().mockResolvedValue(1), findMany: vi.fn().mockResolvedValue([]) },
    $transaction: vi.fn(async (callback: (tx: object) => unknown) => callback({
      candidateProfile: { update: vi.fn().mockResolvedValue({}) },
      user: { update: vi.fn().mockResolvedValue({}) },
      education: { deleteMany: vi.fn().mockResolvedValue({ count: 0 }), createMany: vi.fn() },
      experience: { deleteMany: vi.fn().mockResolvedValue({ count: 0 }), createMany: vi.fn() },
      candidateSkill: { deleteMany: vi.fn().mockResolvedValue({ count: 0 }), createMany: vi.fn() },
      personalLink: { deleteMany: vi.fn().mockResolvedValue({ count: 0 }), createMany: vi.fn() },
    })),
  };
  return { prisma: prisma as unknown as PrismaClient, profile };
}

function profileApp(prisma: PrismaClient, roleCatalogs = catalogs) {
  return createApp({
    apiRouter: createProfileRouter({
      prisma,
      identityVerifier: { verify: async () => ({ uid: 'firebase-1', email: 'account@example.test' }) },
      catalogs: roleCatalogs,
    }),
  });
}

describe('Candidate profile API', () => {
  it('returns only private file metadata and derives completeness from contact, education, and skills', async () => {
    const { prisma } = makeProfilePrisma();
    const response = await request(profileApp(prisma))
      .get('/api/v1/candidate/profile')
      .set('Authorization', 'Bearer valid-token');

    expect(response.status).toBe(200);
    expect(response.body.data).toMatchObject({
      userId: 'user-1',
      email: 'account@example.test',
      phone: '0900000000',
      isComplete: true,
      primaryCv: { id: 'cv-1', sizeBytes: 2048 },
      skills: [{ id: 'skill-1', name: 'TypeScript' }],
    });
    expect(JSON.stringify(response.body)).not.toContain('private/cv.pdf');
  });

  it('does not allow a Recruiter to read Candidate profile data', async () => {
    const { prisma } = makeProfilePrisma('RECRUITER');
    const response = await request(profileApp(prisma))
      .get('/api/v1/candidate/profile')
      .set('Authorization', 'Bearer valid-token');

    expect(response.status).toBe(403);
    expect(response.body.error.code).toBe('FORBIDDEN');
    expect(prisma.candidateProfile.findUnique).not.toHaveBeenCalled();
  });

  it('rejects a desired industry outside the configured catalog', async () => {
    const { prisma } = makeProfilePrisma();
    const response = await request(profileApp(prisma))
      .patch('/api/v1/candidate/profile')
      .set('Authorization', 'Bearer valid-token')
      .send({ desiredIndustryKey: 'UNCONFIGURED' });

    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
    expect(prisma.candidateProfile.update).not.toHaveBeenCalled();
  });

  it('rejects reversed education dates before replacing saved education', async () => {
    const { prisma } = makeProfilePrisma();
    const response = await request(profileApp(prisma))
      .put('/api/v1/candidate/profile/educations')
      .set('Authorization', 'Bearer valid-token')
      .send({ items: [{ startedAt: '2024-01-01', endedAt: '2023-12-31' }] });

    expect(response.status).toBe(400);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
    expect(prisma.$transaction).not.toHaveBeenCalled();
  });
});
