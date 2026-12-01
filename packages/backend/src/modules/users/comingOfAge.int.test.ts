import { randomUUID } from "node:crypto";

import { afterAll, beforeAll, describe, expect, it } from "vitest";

import { integrationPrisma } from "#test/groupWorld.ts";
import { promoteNewAdults } from "./comingOfAge.service";

/**
 * La tâche de nuit qui fait passer un mineur à la majorité. La date du jour est passée en
 * paramètre : le test ne dépend pas du jour où il tourne.
 */
const prisma = integrationPrisma();
const tag = randomUUID().slice(0, 8);
const now = new Date("2026-12-01T03:00:00Z");
const ids: Record<string, string> = {};

const minor = async (key: string, birthDate: string, birthDateVerified: boolean) => {
  const u = await prisma.user.create({
    data: {
      email: `${key}-${tag}@integration.test`,
      password: "non-utilise",
      legalAge: "MINOR",
      birthDate: new Date(`${birthDate}T00:00:00Z`),
      birthDateVerified,
      guardianName: "Nathalie Mercier",
      guardianEmail: `parent-${tag}@integration.test`,
      guardianRelation: "mère",
    },
    select: { id: true },
  });
  ids[key] = u.id;
};

beforeAll(async () => {
  await minor("majeur", "2008-11-30", true);
  await minor("nonVerifie", "2008-11-30", false);
  await minor("dixSept", "2009-12-02", true);
  await prisma.birthDateRequest.create({
    data: { userId: ids.majeur, tokenHash: `hash-${tag}`, sentTo: `parent-${tag}@integration.test`, sentAt: now, expiresAt: new Date(now.getTime() + 7 * 24 * 3600 * 1000) },
  });
});
afterAll(async () => {
  await prisma.user.deleteMany({ where: { id: { in: Object.values(ids) } } });
  await prisma.$disconnect();
});

const legal = (key: string) =>
  prisma.user.findUniqueOrThrow({ where: { id: ids[key] }, select: { legalAge: true, guardianName: true, guardianEmail: true } });

describe("promoteNewAdults : le passage à la majorité", () => {
  it("un mineur dont la date vérifiée atteint 18 ans devient majeur, et son parent n'a plus de rôle", async () => {
    expect(await promoteNewAdults(prisma, now)).toBeGreaterThanOrEqual(1);
    expect(await legal("majeur")).toEqual({ legalAge: "ADULT", guardianName: null, guardianEmail: null });
    expect(await prisma.birthDateRequest.count({ where: { userId: ids.majeur } })).toBe(0);
  });

  it("une date non vérifiée ne suffit pas, 17 ans non plus", async () => {
    expect((await legal("nonVerifie")).legalAge).toBe("MINOR");
    expect((await legal("dixSept")).legalAge).toBe("MINOR");
  });

  it("relancée le même jour, la tâche ne change plus rien", async () => {
    expect(await promoteNewAdults(prisma, now)).toBe(0);
  });
});
