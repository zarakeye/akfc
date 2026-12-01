import { afterAll, beforeAll, describe, expect, it } from "vitest";

import { buildGroupWorld, integrationPrisma, type GroupWorld } from "#test/groupWorld.ts";
import { assertCanReadPath } from "./assertCanReadPath.service";
import { assertCanTrashPaths } from "./assertCanTrashPaths.service";
import { assertCanWriteGroupSpace } from "./assertCanWriteGroupSpace.service";
import { assertCanWritePaths } from "./assertCanWritePaths.service";
import { isAdminByGroup } from "./isAdminByGroup.service";
import { resolveGroupAccessForUser } from "./resolveGroupAccessForUser.service";

/**
 * Les droits qu'un membre tient de ses groupes : ils se lisent dans la base, à chaque fois. Le jeu
 * de données (test/groupWorld.ts) est un petit club, construit pour ce fichier puis effacé.
 */
const prisma = integrationPrisma();
let w: GroupWorld;
beforeAll(async () => {
  w = await buildGroupWorld(prisma);
});
afterAll(async () => {
  await w.cleanup();
  await prisma.$disconnect();
});

const forbidden = { code: "FORBIDDEN" };

describe("resolveGroupAccessForUser : l’accès hérité", () => {
  const access = (user: keyof GroupWorld["users"], group: keyof GroupWorld["groups"]) =>
    resolveGroupAccessForUser(prisma, w.users[user], w.groups[group]);

  it("un membre direct a son niveau", async () => {
    expect(await access("leo", "tchoy")).toBe("VIEWER");
  });

  it("l'accès descend vers les sous-groupes, à toute profondeur", async () => {
    expect(await access("helene", "ados")).toBe("EDITOR");
  });

  it("l'accès ne remonte jamais vers un groupe parent", async () => {
    expect(await access("leo", "kungFu")).toBe("NONE");
  });

  it("le niveau le plus haut l'emporte (lecteur hérité, éditeur direct)", async () => {
    expect(await access("nicolas", "ados")).toBe("EDITOR");
    expect(await access("nicolas", "tchoy")).toBe("VIEWER");
  });

  it("un groupe sans lien n'ouvre rien", async () => {
    expect(await access("camille", "kungFu")).toBe("NONE");
  });

  it("une boucle de parents (impossible en pratique) ne bloque pas la remontée", async () => {
    const a = await prisma.memberGroup.create({ data: { name: `Boucle A ${w.tag}` }, select: { id: true } });
    const b = await prisma.memberGroup.create({ data: { name: `Boucle B ${w.tag}`, parentGroupId: a.id }, select: { id: true } });
    await prisma.memberGroup.update({ where: { id: a.id }, data: { parentGroupId: b.id } });
    try {
      expect(await resolveGroupAccessForUser(prisma, w.users.ines, a.id)).toBe("NONE");
    } finally {
      await prisma.memberGroup.updateMany({ where: { id: { in: [a.id, b.id] } }, data: { parentGroupId: null } });
      await prisma.memberGroup.deleteMany({ where: { id: { in: [a.id, b.id] } } });
    }
  });
});

describe("isAdminByGroup : l'administrateur se lit dans les groupes", () => {
  it("le membre d'Administrateurs l'est, pas les autres", async () => {
    expect(await isAdminByGroup(prisma, w.users.admin)).toBe(true);
    expect(await isAdminByGroup(prisma, w.users.helene)).toBe(false);
  });

  it("rien n'est mémorisé : ajoutée puis retirée, Hélène l'est puis ne l'est plus", async () => {
    await prisma.memberGroupMembership.create({ data: { groupId: w.groups.admins, userId: w.users.helene } });
    expect(await isAdminByGroup(prisma, w.users.helene)).toBe(true);
    await prisma.memberGroupMembership.deleteMany({ where: { groupId: w.groups.admins, userId: w.users.helene } });
    expect(await isAdminByGroup(prisma, w.users.helene)).toBe(false);
  });
});

describe("assertCanReadPath : lire un dossier", () => {
  const read = (user: keyof GroupWorld["users"], path: string) => assertCanReadPath({ prisma, userId: w.users[user], path });

  it("l'administrateur lit partout", async () => {
    await expect(read("admin", "AKFC")).resolves.toBeUndefined();
    await expect(read("admin", "AKFC/common-repository/statuts.pdf")).resolves.toBeUndefined();
    await expect(read("admin", w.personalSpace(w.users.leo))).resolves.toBeUndefined();
  });

  it("un membre lit son espace personnel, pas celui d'un autre", async () => {
    await expect(read("ines", w.personalSpace(w.users.ines, "/notes.pdf"))).resolves.toBeUndefined();
    await expect(read("ines", w.personalSpace(w.users.leo))).rejects.toMatchObject(forbidden);
  });

  it("un membre lit l'espace de son groupe et ceux des sous-groupes, pas celui du parent", async () => {
    await expect(read("leo", w.groupSpace(w.groups.tchoy))).resolves.toBeUndefined();
    await expect(read("leo", w.groupSpace(w.groups.ados, "/photos"))).resolves.toBeUndefined();
    await expect(read("leo", w.groupSpace(w.groups.kungFu))).rejects.toMatchObject(forbidden);
  });

  it("un chemin piégé n'ouvre rien : il est lu par position", async () => {
    await expect(read("leo", `AKFC/courses/collaborative-group-spaces/espace-${w.groups.tchoy}`)).rejects.toMatchObject(forbidden);
    await expect(read("ines", w.groupSpace(w.groups.tchoy, "/../../personal-space"))).rejects.toMatchObject(forbidden);
  });
});

describe("écrire et jeter : réservé aux éditeurs", () => {
  it("un lecteur n'écrit pas, un éditeur hérité écrit", async () => {
    await expect(assertCanWritePaths({ prisma, userId: w.users.leo, paths: [w.groupSpace(w.groups.tchoy, "/a.pdf")] })).rejects.toMatchObject(forbidden);
    await expect(assertCanWritePaths({ prisma, userId: w.users.helene, paths: [w.groupSpace(w.groups.ados, "/a.pdf")] })).resolves.toBeUndefined();
  });

  it("un éditeur ne sort pas un fichier de son espace (source et cible)", async () => {
    const paths = [w.groupSpace(w.groups.kungFu, "/a.pdf"), "AKFC/common-repository/a.pdf"];
    await expect(assertCanWritePaths({ prisma, userId: w.users.helene, paths })).rejects.toMatchObject(forbidden);
  });

  it("déposer dans un espace : là où l'on est éditeur seulement", async () => {
    await expect(assertCanWriteGroupSpace({ prisma, userId: w.users.nicolas, groupId: w.groups.ados })).resolves.toBeUndefined();
    await expect(assertCanWriteGroupSpace({ prisma, userId: w.users.nicolas, groupId: w.groups.tchoy })).rejects.toMatchObject(forbidden);
  });

  it("une sélection mêlée est refusée en entier", async () => {
    const paths = [w.groupSpace(w.groups.ados, "/a.pdf"), w.groupSpace(w.groups.tchoy, "/b.pdf")];
    await expect(assertCanTrashPaths({ prisma, userId: w.users.nicolas, paths })).rejects.toMatchObject(forbidden);
  });

  it("l'administrateur jette partout", async () => {
    await expect(assertCanTrashPaths({ prisma, userId: w.users.admin, paths: ["AKFC/common-repository/a.pdf"] })).resolves.toBeUndefined();
  });
});
