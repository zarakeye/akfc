#!/usr/bin/env node
// Seed DÉDIÉ à la sandbox recruteurs — identifiants CONNUS, idempotent.
// La production n'a pas de seed : ses données sont saisies sur le site. Lancé par le service `seeder`.

import { PrismaClient } from "@prisma/client";
import bcrypt from "bcryptjs";

import { seedDroitImageDecor, seedGalerieDecor, seedEspaceDecor, seedLibraryDecor, seedMediathequeDecor, seedTicketsDecor } from "./seed.sandbox.decor.mjs";
import { seedDemoPack, storageClient } from "./seed.sandbox.pack.mjs";

const prisma = new PrismaClient();
const DEMO_PASSWORD = "sandbox-demo";
// Lancé par le seeder de la sandbox (DEMO_MODE=1) : des adresses @sandbox.local, auxquelles le site
// écrit (les e-mails arrivent dans Mailpit), et le décor des parcours. Lancé en développement
// (pnpm db:seed:dev) : les comptes @akfc.demo habituels
// (le site ne leur envoie ni bienvenue, ni réponse aux demandes), et rien d'autre.
const IN_SANDBOX = process.env.DEMO_MODE === "1";
const DOMAIN = IN_SANDBOX ? "sandbox.local" : "akfc.demo";
// Dans la sandbox, les comptes portent des noms inventés : le site les affiche comme ceux d'un vrai
// club (aucun ne correspond à un membre réel). La pastille du panneau de la démo dit, elle, quel
// type de session est ouverte. En développement, les noms restent ceux qui disent le rôle.
// Avec le paquet de démo, l'admin prend l'identité du premier instructeur (seed.sandbox.pack.mjs) :
// le nom ci-dessous ne sert que dans une sandbox sans paquet, où l'admin donne déjà tous les cours.
const NAMES = IN_SANDBOX
  ? {
      admin: { firstName: "Hélène", lastName: "Rousseau" },
      membre: { firstName: "Nicolas", lastName: "Fontaine" },
      mineur: { firstName: "Léo", lastName: "Mercier" },
      parent: "Nathalie Mercier",
    }
  : {
      admin: { firstName: "Admin", lastName: null },
      membre: { firstName: "Membre", lastName: "Démo" },
      mineur: { firstName: "Mineur", lastName: "Démo" },
      parent: "Parent Démo",
    };

async function ensureAdminGroup() {
  let group = await prisma.memberGroup.findFirst({
    where: { isAdminGroup: true },
    select: { id: true },
  });
  if (!group) {
    group = await prisma.memberGroup.create({
      data: { name: "Administrateurs", isCollaborative: true, isAdminGroup: true },
      select: { id: true },
    });
  }
  return group.id;
}

/**
 * Un compte de démo, remis à son état connu à chaque passage. `legal` : nom, majorité et, pour un
 * mineur, son parent référent (le parent n'a pas de compte : ses e-mails arrivent dans Mailpit).
 */
async function ensureUser({ email, firstName, hash, admin, adminGroupId, legal = {} }) {
  const user = await prisma.user.upsert({
    where: { email },
    // Dans la sandbox, le nom aussi est remis à son état connu ; en développement, on garde ce que
    // le développeur a pu changer.
    update: { ...(IN_SANDBOX ? { firstName } : {}), password: hash, emailVerified: true, isFirstLogin: false, ...legal },
    create: {
      email,
      firstName,
      password: hash,
      emailVerified: true,
      isFirstLogin: false,
      ...legal,
    },
    select: { id: true },
  });
  if (admin) {
    await prisma.memberGroupMembership.upsert({
      where: { groupId_userId: { groupId: adminGroupId, userId: user.id } },
      update: {},
      create: { groupId: adminGroupId, userId: user.id, access: "EDITOR" },
    });
  }
  return user.id;
}

async function main() {
  console.log("🌱 Seed sandbox…");
  const hash = await bcrypt.hash(DEMO_PASSWORD, 12);

  const adminGroupId = await ensureAdminGroup();

  const adminId = await ensureUser({
    email: `admin@${DOMAIN}`,
    firstName: NAMES.admin.firstName,
    hash,
    admin: true,
    adminGroupId,
    legal: NAMES.admin.lastName ? { lastName: NAMES.admin.lastName } : {},
  });
  const memberId = await ensureUser({
    email: `membre@${DOMAIN}`,
    firstName: NAMES.membre.firstName,
    hash,
    admin: false,
    adminGroupId,
    // Majeur : il donne lui-même son autorisation de droit à l'image, en ligne.
    legal: { lastName: NAMES.membre.lastName, legalAge: "ADULT" },
  });
  await ensureUser({
    email: `mineur@${DOMAIN}`,
    firstName: NAMES.mineur.firstName,
    hash,
    admin: false,
    adminGroupId,
    // Mineur, fiche complète : il indique ses souhaits, le lien part à « son parent ».
    legal: {
      lastName: NAMES.mineur.lastName,
      legalAge: "MINOR",
      birthDate: new Date("2012-05-04T00:00:00.000Z"),
      birthDateVerified: true,
      guardianName: NAMES.parent,
      guardianRelation: "mère",
      guardianEmail: `parent@${DOMAIN}`,
    },
  });
  console.log("✅ Comptes de démo prêts");

  // Catégorie « Cours » — physique `courses` via categoryStorageSegment.
  const coursCategory = await prisma.category.upsert({
    where: { key: "course" },
    update: {},
    create: { key: "course", type: "Cours" },
    select: { id: true },
  });

  console.log("✅ Catégorie « Cours » prête");

  // Dans la sandbox, le paquet de démo apporte les disciplines du club (avec leurs familles, leurs
  // descriptions, leurs galeries) ; la liste ci-dessous ne sert que sans paquet.
  // Photos, avatars et bios du paquet, sur des personnes fictives (seed.sandbox.pack.mjs).
  const pack = IN_SANDBOX ? await seedDemoPack({ prisma, adminId, adminGroupId, hash }) : null;

  // Disciplines (les « cours »). Le NOM porte accents/espaces ; le dossier
  // physique est slugifié à l'upload par le code → `courses/<slug>`. Le `slug`
  // sert aux URLs publiques. Instructeur = l'admin (champ requis).
  const DISCIPLINES = [
    { name: "Kali Escrima", slug: "kali-escrima" },
    { name: "Taolu multi-styles", slug: "taolu-multi-styles" },
    { name: "Tchoy Lee Fut", slug: "tchoy-lee-fut" },
    { name: "Taïchi Chuan", slug: "taichi-chuan" },
  ];
  for (const d of pack ? [] : DISCIPLINES) {
    await prisma.discipline.upsert({
      where: { categoryId_name: { categoryId: coursCategory.id, name: d.name } },
      update: { slug: d.slug },
      create: {
        name: d.name,
        slug: d.slug,
        type: "MARTIAL_ART",
        categoryId: coursCategory.id,
        instructorId: adminId,
      },
    });
  }

  console.log("✅ Disciplines prêtes");

  if (IN_SANDBOX) {
    // Les demandes au club, dans tous leurs états, et le bénévole du support (seed.sandbox.decor.mjs).
    await seedTicketsDecor({ prisma, hash, domain: DOMAIN, adminId, adminGroupId, memberId });
    // Un espace partagé où le membre dépose (seed.sandbox.decor.mjs).
    await seedEspaceDecor({ prisma, memberId });
    // Droits à l'image, tags, une ancienne version, une page en construction (seed.sandbox.decor.mjs).
    if (pack) await seedLibraryDecor({ prisma, storage: storageClient(), adminId, memberId, pack });
    // Le dossier d'exercice des parcours de la médiathèque, aux noms connus d'avance.
    if (pack) await seedMediathequeDecor({ prisma, storage: storageClient(), appRoot: process.env.NEXT_PUBLIC_APP_SHORT_NAME || "AKFC", adminId, pack });
    // La galerie du parcours « Droits à l'image et tags » : une photo à taguer, une autre à relancer.
    if (pack) await seedDroitImageDecor({ prisma, storage: storageClient(), appRoot: process.env.NEXT_PUBLIC_APP_SHORT_NAME || "AKFC", adminId, hash, domain: DOMAIN, pack });
    // Le dossier du parcours « Créer une galerie » : trois photos, trois réponses du droit à l'image.
    if (pack) await seedGalerieDecor({ prisma, storage: storageClient(), appRoot: process.env.NEXT_PUBLIC_APP_SHORT_NAME || "AKFC", adminId, domain: DOMAIN, pack });
  }

  console.log("");
  console.log(`   Admin  : admin@${DOMAIN}  /  ${DEMO_PASSWORD}`);
  console.log(`   Membre : membre@${DOMAIN} /  ${DEMO_PASSWORD}  (majeur)`);
  console.log(`   Mineur : mineur@${DOMAIN} /  ${DEMO_PASSWORD}  (parent : parent@${DOMAIN}, sans compte, e-mails dans Mailpit)`);
  console.log("🌱 Seed sandbox terminé");
}

main()
  .catch((e) => {
    console.error("❌ Seed sandbox échoué :", e);
    process.exit(1);
  })
  .finally(() => prisma.$disconnect());
