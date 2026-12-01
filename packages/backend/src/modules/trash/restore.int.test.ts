import { afterAll, beforeAll, describe, expect, it } from "vitest";

import { buildGroupWorld, integrationPrisma, type GroupWorld } from "#test/groupWorld.ts";
import { assertCanRestoreEntries } from "./services/trashRetention.service";

/** Qui peut sortir un élément de la corbeille : l'éditeur de l'espace, ou celui qui l'a jeté. */
const prisma = integrationPrisma();
let w: GroupWorld;
const ids: string[] = [];

const trashed = async (previousPath: string, trashedById: string) => {
  const e = await prisma.trashEntry.create({
    data: { appRoot: "AKFC", kind: "file", displayName: "a.pdf", previousPath, storageRoot: `AKFC/bin/.trash/${ids.length}`, trashedById },
    select: { id: true },
  });
  ids.push(e.id);
  return e.id;
};
const restore = (userId: string, id: string) => assertCanRestoreEntries({ prisma, userId, appRoot: "AKFC", ids: [id] });

beforeAll(async () => {
  w = await buildGroupWorld(prisma);
});
afterAll(async () => {
  await prisma.trashEntry.deleteMany({ where: { id: { in: ids } } });
  await w.cleanup();
  await prisma.$disconnect();
});

describe("assertCanRestoreEntries : restaurer", () => {
  it("dans un espace de groupe : l'éditeur, même hérité, restaure ; le lecteur, non", async () => {
    const id = await trashed(w.groupSpace(w.groups.tchoy, "/a.pdf"), w.users.admin);
    await expect(restore(w.users.helene, id)).resolves.toBeUndefined();
    await expect(restore(w.users.leo, id)).rejects.toMatchObject({ code: "FORBIDDEN" });
  });

  it("hors espace de groupe : seulement ce que l'on a jeté soi-même", async () => {
    const mine = await trashed(w.personalSpace(w.users.ines, "/a.pdf"), w.users.ines);
    const other = await trashed(w.personalSpace(w.users.leo, "/a.pdf"), w.users.leo);
    await expect(restore(w.users.ines, mine)).resolves.toBeUndefined();
    await expect(restore(w.users.ines, other)).rejects.toMatchObject({ code: "FORBIDDEN" });
  });

  it("un élément introuvable n'est pas refusé ici : le service répondra « introuvable »", async () => {
    await expect(restore(w.users.ines, "00000000-0000-0000-0000-000000000000")).resolves.toBeUndefined();
  });
});
