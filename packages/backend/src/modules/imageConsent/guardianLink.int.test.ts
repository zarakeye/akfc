import { randomUUID } from "node:crypto";

import { afterAll, beforeEach, describe, expect, it, vi } from "vitest";

import { integrationPrisma } from "#test/groupWorld.ts";
import { remindImageConsent } from "#modules/mediaPeople/mediaPeople.service.ts";
import { confirmGuardianConsent, hashToken, requestGuardianConsent } from "./imageConsentGuardian.service";

/**
 * Le lien envoyé au parent d'un membre mineur : un e-mail suffit à signer pour lui, sans compte ni
 * mot de passe. Toutes ses garanties se jouent en base, et c'est la base que l'on teste.
 *
 * L'e-mail et le stockage du PDF sont remplacés par des DOUBLURES (`vi.mock`) : la doublure de
 * l'e-mail garde le jeton que le parent aurait reçu, comme si on lisait sa boîte ; on peut aussi
 * lui demander d'échouer. Le PDF, lui, est vraiment fabriqué.
 */
const mail = vi.hoisted(() => ({ tokens: [] as string[], fail: false, reminders: 0 }));

vi.mock("#email/templates/imageConsentGuardian.ts", () => ({
  sendGuardianConsentLink: vi.fn(async (p: { token: string }) => {
    if (mail.fail) throw new Error("serveur de messagerie injoignable");
    mail.tokens.push(p.token);
  }),
  sendGuardianConsentResultToMember: vi.fn(async () => undefined),
}));
vi.mock("#email/templates/imageConsentNotice.ts", () => ({ sendImageConsentNotice: vi.fn(async () => undefined) }));
vi.mock("#email/templates/imageConsentReminder.ts", () => ({
  sendImageConsentReminder: vi.fn(async () => {
    mail.reminders += 1;
  }),
}));
vi.mock("#modules/imageConsent/imageConsentOnline.service.ts", async (importOriginal) => ({
  ...(await importOriginal<object>()),
  storeReceipt: vi.fn(async (userId: string) => `integration/${userId}/${randomUUID()}.pdf`),
  removeObject: vi.fn(async () => undefined),
}));

const prisma = integrationPrisma();
const tag = randomUUID().slice(0, 8);
const userIds: string[] = [];

/** Un membre mineur, fiche complète (le club a saisi son parent référent). */
const minor = async (overrides: Record<string, unknown> = {}) => {
  const u = await prisma.user.create({
    data: {
      email: `mineur-${userIds.length}-${tag}@integration.test`,
      password: "non-utilise",
      firstName: "Léo",
      lastName: "Mercier",
      legalAge: "MINOR",
      birthDate: new Date("2012-05-01T00:00:00Z"),
      guardianName: "Nathalie Mercier",
      guardianEmail: `parent-${tag}@integration.test`,
      guardianRelation: "mère",
      ...overrides,
    },
    select: { id: true },
  });
  userIds.push(u.id);
  return u.id;
};

/** Le mineur coche ses souhaits : le lien part au parent. Rend le jeton reçu. */
const ask = async (userId: string) => {
  await requestGuardianConsent({ prisma, userId, usages: ["MEMBER_SPACE"], keepAfterLeave: null });
  return mail.tokens.at(-1)!;
};
/** Fait comme si le dernier lien était parti il y a `minutes` minutes. */
const sentAgo = (userId: string, minutes: number) =>
  prisma.imageConsentRequest.update({ where: { userId }, data: { sentAt: new Date(Date.now() - minutes * 60_000) } });
/** Le parent valide, avec ses propres choix. */
const confirm = (token: string, extra: { birthDate?: string; confirmAdult?: boolean } = {}) =>
  confirmGuardianConsent({
    prisma,
    token,
    usages: ["MEMBER_SPACE", "PUBLIC_SITE"],
    keepAfterLeave: false,
    birthDate: extra.birthDate ?? null,
    confirmAdult: extra.confirmAdult,
  });
const LINK_INVALID = { code: "NOT_FOUND", message: expect.stringContaining("plus valable") };

beforeEach(() => {
  mail.fail = false;
});
afterAll(async () => {
  await prisma.imageConsentForm.deleteMany({ where: { userId: { in: userIds } } });
  await prisma.user.deleteMany({ where: { id: { in: userIds } } });
  await prisma.$disconnect();
});

describe("le lien lui-même", () => {
  it("la base garde le hash du jeton, jamais le jeton, et une date d'expiration à 7 jours", async () => {
    const id = await minor();
    const token = await ask(id);
    const req = await prisma.imageConsentRequest.findUniqueOrThrow({ where: { userId: id } });
    expect(req.tokenHash).toBe(hashToken(token));
    expect(JSON.stringify(req)).not.toContain(token);
    expect(req.expiresAt!.getTime() - req.sentAt!.getTime()).toBe(7 * 24 * 3600 * 1000);
  });

  it("un jeton mal formé est refusé comme un lien périmé", async () => {
    await expect(confirm("pas-un-jeton")).rejects.toMatchObject(LINK_INVALID);
  });
});

describe("un lien à la fois", () => {
  it("redemander dans les deux minutes est refusé", async () => {
    const id = await minor();
    await ask(id);
    await expect(ask(id)).rejects.toMatchObject({ code: "TOO_MANY_REQUESTS" });
  });

  it("un nouveau lien grille l'ancien", async () => {
    const id = await minor();
    const old = await ask(id);
    await sentAgo(id, 5);
    const fresh = await ask(id);
    await expect(confirm(old)).rejects.toMatchObject(LINK_INVALID);
    await expect(confirm(fresh)).resolves.toMatchObject({ becameAdult: false });
  });

  it("un lien expiré n'est plus valable", async () => {
    const id = await minor();
    const token = await ask(id);
    await prisma.imageConsentRequest.update({ where: { userId: id }, data: { expiresAt: new Date(Date.now() - 1000) } });
    await expect(confirm(token)).rejects.toMatchObject(LINK_INVALID);
  });
});

describe("usage unique", () => {
  it("valider crée le formulaire, met le statut à jour et supprime la demande ; une seconde fois, plus rien", async () => {
    const id = await minor();
    const token = await ask(id);
    await confirm(token);
    const forms = await prisma.imageConsentForm.findMany({ where: { userId: id }, select: { source: true, usages: true } });
    expect(forms).toEqual([{ source: "ONLINE_GUARDIAN", usages: ["MEMBER_SPACE", "PUBLIC_SITE"] }]);
    expect((await prisma.user.findUniqueOrThrow({ where: { id }, select: { imageConsent: true } })).imageConsent).toBe("GRANTED");
    expect(await prisma.imageConsentRequest.count({ where: { userId: id } })).toBe(0);
    await expect(confirm(token)).rejects.toMatchObject(LINK_INVALID);
  });

  it("deux validations en même temps : une seule passe, un seul formulaire", async () => {
    const id = await minor();
    const token = await ask(id);
    const results = await Promise.allSettled([confirm(token), confirm(token)]);
    expect(results.filter((r) => r.status === "fulfilled")).toHaveLength(1);
    expect(await prisma.imageConsentForm.count({ where: { userId: id } })).toBe(1);
  });
});

describe("la date de naissance donnée par le parent", () => {
  it("elle remplace celle de la fiche et devient vérifiée", async () => {
    const id = await minor();
    await confirm(await ask(id), { birthDate: "2012-06-15" });
    const u = await prisma.user.findUniqueOrThrow({ where: { id }, select: { birthDate: true, birthDateVerified: true } });
    expect(u).toEqual({ birthDate: new Date("2012-06-15T00:00:00Z"), birthDateVerified: true });
  });

  it("une date de majeur doit être confirmée ; confirmée, le membre passe majeur et rien n'est signé", async () => {
    const id = await minor();
    const token = await ask(id);
    await expect(confirm(token, { birthDate: "2000-01-01" })).rejects.toMatchObject({ code: "BAD_REQUEST" });
    await expect(confirm(token, { birthDate: "2000-01-01", confirmAdult: true })).resolves.toEqual({ changes: [], becameAdult: true });
    expect((await prisma.user.findUniqueOrThrow({ where: { id }, select: { legalAge: true } })).legalAge).toBe("ADULT");
    expect(await prisma.imageConsentForm.count({ where: { userId: id } })).toBe(0);
  });
});

describe("les refus d'entrée", () => {
  it("un membre majeur confirme lui-même : le circuit du parent lui est fermé", async () => {
    const id = await minor({ legalAge: "ADULT" });
    await expect(ask(id)).rejects.toMatchObject({ code: "FORBIDDEN" });
  });

  it("sans les coordonnées du parent, rien ne part", async () => {
    const id = await minor({ guardianRelation: null });
    await expect(ask(id)).rejects.toMatchObject({ code: "PRECONDITION_FAILED" });
  });

  it("si l'e-mail ne part pas, la demande est neutralisée : aucun lien n'attend le parent", async () => {
    const id = await minor();
    mail.fail = true;
    await expect(ask(id)).rejects.toMatchObject({ code: "INTERNAL_SERVER_ERROR" });
    const req = await prisma.imageConsentRequest.findUniqueOrThrow({ where: { userId: id } });
    expect(req).toMatchObject({ tokenHash: null, sentAt: null, expiresAt: null });
  });
});

describe("la relance de l'administrateur", () => {
  it("un mineur dont la demande existe : nouveau lien au parent ; puis plus de relance pendant 7 jours", async () => {
    const id = await minor();
    await ask(id);
    await sentAgo(id, 5);
    const before = mail.tokens.length;
    await expect(remindImageConsent(prisma, id)).resolves.toMatchObject({ channel: "GUARDIAN_LINK" });
    expect(mail.tokens.length).toBe(before + 1);
    await sentAgo(id, 5);
    await expect(remindImageConsent(prisma, id)).rejects.toMatchObject({ code: "TOO_MANY_REQUESTS" });
  });

  it("un mineur sans demande : c'est à lui qu'on écrit, pour qu'il indique ses souhaits", async () => {
    const id = await minor();
    const before = mail.reminders;
    await expect(remindImageConsent(prisma, id)).resolves.toMatchObject({ channel: "MEMBER_EMAIL" });
    expect(mail.reminders).toBe(before + 1);
  });
});
