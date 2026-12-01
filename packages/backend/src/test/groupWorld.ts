import { randomUUID } from "node:crypto";

import { PrismaClient, type MemberGroupAccess } from "@prisma/client";

import { INTEGRATION_DATABASE_URL } from "./integrationDb";

/** Un client Prisma branché sur la base des tests d'intégration, et sur elle seule. */
export function integrationPrisma(): PrismaClient {
  return new PrismaClient({ datasourceUrl: INTEGRATION_DATABASE_URL });
}

/**
 * La fabrique des tests de droits : un petit club, construit dans la base pour un fichier de
 * test, et effacé à la fin (`cleanup`).
 *
 *   Administrateurs
 *   └─ Kung-fu                Hélène (EDITOR), Nicolas (VIEWER)
 *      └─ Tchoy Lee Fut       Léo (VIEWER)
 *         └─ Ados du jeudi    Nicolas (EDITOR)
 *   Bureau                    Camille
 *   (aucun groupe)            Inès
 *
 * Les adresses portent un suffixe unique : deux fichiers ne se marchent jamais dessus.
 */
export async function buildGroupWorld(prisma: PrismaClient) {
  const tag = randomUUID().slice(0, 8);
  const userIds: string[] = [];
  const groupIds: string[] = [];

  const user = async (name: string) => {
    const u = await prisma.user.create({
      data: { email: `${name}-${tag}@integration.test`, password: "non-utilise", firstName: name },
      select: { id: true },
    });
    userIds.push(u.id);
    return u.id;
  };
  const group = async (name: string, parentGroupId: string | null, extra: { isAdminGroup?: boolean } = {}) => {
    const g = await prisma.memberGroup.create({
      data: { name: `${name} ${tag}`, parentGroupId, isCollaborative: true, ...extra },
      select: { id: true },
    });
    groupIds.push(g.id);
    return g.id;
  };
  const join = (groupId: string, userId: string, access: MemberGroupAccess) =>
    prisma.memberGroupMembership.create({ data: { groupId, userId, access } });

  const admins = await group("Administrateurs", null, { isAdminGroup: true });
  const kungFu = await group("Kung-fu", null);
  const tchoy = await group("Tchoy Lee Fut", kungFu);
  const ados = await group("Ados du jeudi", tchoy);
  const bureau = await group("Bureau", null);

  const admin = await user("admin");
  const helene = await user("helene");
  const nicolas = await user("nicolas");
  const leo = await user("leo");
  const camille = await user("camille");
  const ines = await user("ines");

  await join(admins, admin, "EDITOR");
  await join(kungFu, helene, "EDITOR");
  await join(kungFu, nicolas, "VIEWER");
  await join(tchoy, leo, "VIEWER");
  await join(ados, nicolas, "EDITOR");
  await join(bureau, camille, "EDITOR");

  /** L'espace d'un groupe et l'espace personnel d'un membre, à leurs vrais chemins. */
  const groupSpace = (groupId: string, rest = "") => `AKFC/collaborative-group-spaces/espace-${groupId}${rest}`;
  const personalSpace = (userId: string, rest = "") => `AKFC/personal-space/membre-${userId}${rest}`;

  return {
    tag,
    groups: { admins, kungFu, tchoy, ados, bureau },
    users: { admin, helene, nicolas, leo, camille, ines },
    groupSpace,
    personalSpace,
    /** Efface ce que le fichier a créé : les appartenances partent avec les groupes et les membres. */
    cleanup: async () => {
      await prisma.memberGroup.updateMany({ where: { id: { in: groupIds } }, data: { parentGroupId: null } });
      await prisma.memberGroup.deleteMany({ where: { id: { in: groupIds } } });
      await prisma.user.deleteMany({ where: { id: { in: userIds } } });
    },
  };
}

export type GroupWorld = Awaited<ReturnType<typeof buildGroupWorld>>;
