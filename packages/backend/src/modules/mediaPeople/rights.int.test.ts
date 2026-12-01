import { afterAll, beforeAll, describe, expect, it } from "vitest";

import { parsePageContentV1 } from "@akfc/contracts/page/index.ts";
import { integrationPrisma } from "#test/groupWorld.ts";
import { buildMediaWorld, type MediaWorld } from "#test/mediaWorld.ts";
import { consentOf, galleryRightsError, refusedMediaIds, setMyMediaRefusal } from "./mediaPeople.service";
import { assertPublicContentRights } from "./publicContentRights.service";

/**
 * Le droit à l'image face à la base : quel droit fait foi, quelles photos sont masquées, ce qui
 * bloque l'enregistrement d'une galerie ou d'un contenu du site. Les règles pures sont testées à
 * part (`mediaPeople.test.ts`) ; ici, on vérifie ce que la base y ajoute.
 *
 *   Hélène   deux formulaires : le plus récent (par signature) n'autorise que l'espace membres
 *   Léo      pas de formulaire, statut « autorise » saisi par le club
 *   Inès     pas de formulaire, statut « refuse »
 *   Nicolas  rien du tout : sans réponse
 */
const prisma = integrationPrisma();
let w: MediaWorld;
const u: Record<string, string> = {};
const m: Record<string, string> = {};

beforeAll(async () => {
  w = await buildMediaWorld(prisma);
  u.helene = await w.member("helene");
  u.leo = await w.member("leo", "GRANTED");
  u.ines = await w.member("ines", "REFUSED");
  u.nicolas = await w.member("nicolas");

  await Promise.all([
    // Signé en septembre 2025 : l’espace membres seulement.
    w.form(u.helene, ["MEMBER_SPACE"], {
      signedAt: new Date("2025-09-15T10:00:00Z"),
      createdAt: new Date("2025-09-16T10:00:00Z"),
    }),
    // Un ancien papier de mars 2024, déposé APRÈS : il archive, il ne change pas les droits.
    w.form(u.helene, ["MEMBER_SPACE", "PUBLIC_SITE", "SOCIAL_NETWORKS"], {
      signedAt: new Date("2024-03-10T10:00:00Z"),
      createdAt: new Date("2026-10-01T10:00:00Z"),
    }),
  ]);

  m.helene = await w.photo("stage-helene");
  await w.tagOn(m.helene, u.helene);
  m.leo = await w.photo("cours-leo");
  await w.tagOn(m.leo, u.leo);
  m.ines = await w.photo("demo-ines");
  await w.tagOn(m.ines, u.ines);
  m.nicolas = await w.photo("salut-nicolas");
  await w.tagOn(m.nicolas, u.nicolas);
  m.personne = await w.photo("salle-vide");
  m.dos = await w.photo("ines-de-dos", { noRecognizablePerson: true });
  await w.tagOn(m.dos, u.ines);
});
afterAll(async () => {
  await w.cleanup();
  await prisma.$disconnect();
});

const hiddenOnPublicSite = async (...keys: string[]) =>
  [...(await refusedMediaIds(prisma, keys.map((k) => m[k]), "PUBLIC_SITE"))].map((id) =>
    Object.keys(m).find((k) => m[k] === id),
  );

describe("consentOf : quel droit fait foi", () => {
  it("le formulaire le plus récent par date de signature, pas le dernier déposé", async () => {
    const c = await consentOf(prisma, [u.helene]);
    expect(c.get(u.helene)).toEqual({ formUsages: ["MEMBER_SPACE"], status: "UNKNOWN" });
  });

  it("sans formulaire, le statut saisi par le club ; sans rien, « sans réponse »", async () => {
    const c = await consentOf(prisma, [u.leo, u.ines, u.nicolas]);
    expect(c.get(u.leo)).toEqual({ formUsages: null, status: "GRANTED" });
    expect(c.get(u.ines)).toEqual({ formUsages: null, status: "REFUSED" });
    expect(c.get(u.nicolas)).toEqual({ formUsages: null, status: "UNKNOWN" });
  });
});

describe("refusedMediaIds : masquer sans modifier", () => {
  it("une personne taguée qui refuse un usage masque la photo pour cet usage seulement", async () => {
    expect(await hiddenOnPublicSite("helene", "ines")).toEqual(expect.arrayContaining(["helene", "ines"]));
    expect(await refusedMediaIds(prisma, [m.helene], "MEMBER_SPACE")).toEqual(new Set());
  });

  it("une photo non taguée, ou sans personne reconnaissable, n'est jamais masquée", async () => {
    expect(await hiddenOnPublicSite("personne", "dos")).toEqual([]);
  });

  it("une personne sans réponse ne masque pas la photo", async () => {
    expect(await hiddenOnPublicSite("nicolas", "leo")).toEqual([]);
  });

  it("retirer le tag fait revenir la photo", async () => {
    await w.untag(m.ines, u.ines);
    expect(await hiddenOnPublicSite("ines")).toEqual([]);
    await w.tagOn(m.ines, u.ines);
    expect(await hiddenOnPublicSite("ines")).toEqual(["ines"]);
  });
});

describe("setMyMediaRefusal : le refus photo par photo", () => {
  it("refuser une photo la masque partout, même avec une autorisation générale ; annuler la fait revenir", async () => {
    await setMyMediaRefusal(prisma, u.leo, m.leo, true);
    expect(await hiddenOnPublicSite("leo")).toEqual(["leo"]);
    expect(await refusedMediaIds(prisma, [m.leo], "MEMBER_SPACE")).toEqual(new Set([m.leo]));
    await setMyMediaRefusal(prisma, u.leo, m.leo, false);
    expect(await hiddenOnPublicSite("leo")).toEqual([]);
  });

  it("on ne refuse qu'une photo où l'on est tagué", async () => {
    await expect(setMyMediaRefusal(prisma, u.leo, m.nicolas, true)).rejects.toMatchObject({ code: "NOT_FOUND" });
  });
});

describe("galleryRightsError : ce qui bloque une galerie", () => {
  const publique = { slug: "stage-ete", visibility: "PUBLIC" as const };
  const membres = { slug: "stage-ete", visibility: "MEMBERS" as const };

  it("une galerie publique avec une photo refusée pour le site public ne s'enregistre pas", async () => {
    const error = await galleryRightsError(prisma, publique, [m.personne, m.helene]);
    expect(error).toContain("a refusé « Site public »");
    expect(error).toContain("ou réserve la galerie aux membres");
  });

  it("la même photo passe dans une galerie réservée aux membres", async () => {
    expect(await galleryRightsError(prisma, membres, [m.personne, m.helene])).toBeNull();
  });

  it("une photo sans réponse avertit dans le tableau, mais ne bloque pas", async () => {
    expect(await galleryRightsError(prisma, publique, [m.nicolas])).toBeNull();
  });
});

describe("assertPublicContentRights : les contenus du site public", () => {
  let n = 0;
  const content = (...keys: string[]) =>
    parsePageContentV1({
      version: 1,
      blocks: [{ id: `b${(n += 1)}`, type: "image-gallery", items: keys.map((k) => ({ mediaId: m[k] })) }],
    });

  it("un contenu sans photo refusée s'enregistre, un contenu absent aussi", async () => {
    await expect(assertPublicContentRights(prisma, content("personne", "nicolas", "leo"), null)).resolves.toBeUndefined();
  });

  it("une photo refusée : BAD_REQUEST, avec le nom du fichier", async () => {
    await expect(assertPublicContentRights(prisma, content("personne", "helene"))).rejects.toMatchObject({
      code: "BAD_REQUEST",
      message: expect.stringContaining("L'image « stage-helene.jpg »"),
    });
  });

  it("plusieurs photos refusées, dans plusieurs contenus : le message passe au pluriel", async () => {
    await expect(assertPublicContentRights(prisma, content("helene"), content("ines"))).rejects.toMatchObject({
      code: "BAD_REQUEST",
      message: expect.stringMatching(/^Les images .*Retire-les/),
    });
  });
});
