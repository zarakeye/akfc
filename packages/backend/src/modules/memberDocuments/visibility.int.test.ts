import { afterAll, beforeAll, describe, expect, it } from "vitest";

import { buildGroupWorld, integrationPrisma, type GroupWorld } from "#test/groupWorld.ts";
import { memberDocumentReadableBy, memberDocumentVisibleTo } from "./visibleTo";

/**
 * Qui voit un document des membres, et qui peut l'ouvrir. L'appartenance aux groupes est relue à
 * chaque fois : rien n'est recopié au moment de l'envoi.
 */
const prisma = integrationPrisma();
let w: GroupWorld;
const mediaIds: string[] = [];
const docs: Record<string, string> = {};

const document = async (key: string, audience: "ALL_MEMBERS" | "SPECIFIC", to: { userId?: string; groupId?: string } = {}) => {
  const media = await prisma.mediaAsset.create({
    data: { fullPath: `AKFC/common-repository/${w.tag}-${key}.pdf`, mimeType: "application/pdf", originalFileName: `${key}.pdf`, bytes: 1, appRoot: "AKFC", status: "published" },
    select: { id: true },
  });
  mediaIds.push(media.id);
  const doc = await prisma.memberDocument.create({
    data: {
      mediaAssetId: media.id,
      audience,
      ...(to.userId ? { recipients: { create: { userId: to.userId } } } : {}),
      ...(to.groupId ? { groups: { create: { groupId: to.groupId } } } : {}),
    },
    select: { id: true },
  });
  docs[key] = doc.id;
};

/** Les documents parmi les nôtres qu'un membre voit (liste) ou peut ouvrir. */
const seen = async (userId: string) =>
  (await prisma.memberDocument.findMany({ where: { AND: [memberDocumentVisibleTo(userId), { id: { in: Object.values(docs) } }] }, select: { id: true } })).map((d) => d.id);
const openable = async (userId: string) => {
  const { where } = await memberDocumentReadableBy(prisma, userId);
  return (await prisma.memberDocument.findMany({ where: { AND: [where, { id: { in: Object.values(docs) } }] }, select: { id: true } })).map((d) => d.id);
};

beforeAll(async () => {
  w = await buildGroupWorld(prisma);
  await document("tous", "ALL_MEMBERS");
  await document("leo", "SPECIFIC", { userId: w.users.leo });
  await document("tchoy", "SPECIFIC", { groupId: w.groups.tchoy });
  await document("ados", "SPECIFIC", { groupId: w.groups.ados });
});
afterAll(async () => {
  await prisma.memberDocument.deleteMany({ where: { id: { in: Object.values(docs) } } });
  await prisma.mediaAsset.deleteMany({ where: { id: { in: mediaIds } } });
  await w.cleanup();
  await prisma.$disconnect();
});

describe("les documents des membres", () => {
  it("un document « tous les membres » est vu de chacun", async () => {
    expect(await seen(w.users.ines)).toContain(docs.tous);
  });

  it("un document adressé à Léo n'est vu que de lui", async () => {
    expect(await seen(w.users.leo)).toContain(docs.leo);
    expect(await seen(w.users.ines)).not.toContain(docs.leo);
  });

  it("un document adressé à un groupe suit l'appartenance, relue à chaque fois", async () => {
    expect(await seen(w.users.ines)).not.toContain(docs.tchoy);
    await prisma.memberGroupMembership.create({ data: { groupId: w.groups.tchoy, userId: w.users.ines, access: "VIEWER" } });
    expect(await seen(w.users.ines)).toContain(docs.tchoy);
    await prisma.memberGroupMembership.deleteMany({ where: { groupId: w.groups.tchoy, userId: w.users.ines } });
    expect(await seen(w.users.ines)).not.toContain(docs.tchoy);
  });

  it("un document d'un espace s'ouvre par héritage, sans être destinataire direct", async () => {
    expect(await seen(w.users.helene)).not.toContain(docs.ados);
    expect(await openable(w.users.helene)).toContain(docs.ados);
    expect(await openable(w.users.camille)).not.toContain(docs.ados);
  });
});
