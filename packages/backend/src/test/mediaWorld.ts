import { randomUUID } from "node:crypto";

import type { ImageConsent, ImageUsage, PrismaClient } from "@prisma/client";

/**
 * La fabrique des tests du droit à l'image : des membres, des photos, des tags et des
 * formulaires, créés dans la base pour un fichier de test et effacés à la fin (`cleanup`).
 *
 * Pas de fichier réel : un média n'est ici qu'une ligne de `MediaAsset`, et un formulaire une
 * ligne d'`ImageConsentForm`. Les règles testées ne lisent que ces lignes.
 */
export async function buildMediaWorld(prisma: PrismaClient) {
  const tag = randomUUID().slice(0, 8);
  const userIds: string[] = [];
  const mediaIds: string[] = [];

  /** Un membre, avec le statut de droit à l'image saisi par le club. */
  const member = async (name: string, imageConsent: ImageConsent = "UNKNOWN") => {
    const u = await prisma.user.create({
      data: { email: `${name}-${tag}@integration.test`, password: "non-utilise", firstName: name, imageConsent },
      select: { id: true },
    });
    userIds.push(u.id);
    return u.id;
  };

  /** Une photo de la bibliothèque, sans personne taguée. */
  const photo = async (name: string, extra: { noRecognizablePerson?: boolean } = {}) => {
    const m = await prisma.mediaAsset.create({
      data: {
        fullPath: `AKFC/integration-${tag}/${name}.jpg`,
        appRoot: "AKFC",
        status: "READY",
        mimeType: "image/jpeg",
        originalFileName: `${name}.jpg`,
        bytes: 1000,
        ...extra,
      },
      select: { id: true },
    });
    mediaIds.push(m.id);
    return m.id;
  };

  /** Tague un membre sur une photo ; `untag` retire le tag. */
  const tagOn = (mediaAssetId: string, userId: string) =>
    prisma.mediaPerson.create({ data: { mediaAssetId, userId }, select: { id: true } });
  const untag = (mediaAssetId: string, userId: string) =>
    prisma.mediaPerson.deleteMany({ where: { mediaAssetId, userId } });

  /**
   * Un formulaire de droit à l'image. `signedAt` est la date des droits ; `createdAt`, la date
   * de dépôt (un papier signé en mars peut être déposé en octobre).
   */
  const form = (userId: string, usages: ImageUsage[], dates: { signedAt?: Date; createdAt?: Date } = {}) =>
    prisma.imageConsentForm.create({
      data: {
        userId,
        memberName: "Membre de test",
        storageKey: `integration/${tag}/${randomUUID()}.pdf`,
        mimeType: "application/pdf",
        fileName: "formulaire.pdf",
        size: 1000,
        usages,
        ...dates,
      },
      select: { id: true },
    });

  return {
    tag,
    member,
    photo,
    tagOn,
    untag,
    form,
    /** Les tags partent avec les médias ; les formulaires, détachés à la suppression d'un membre, sont effacés avant. */
    cleanup: async () => {
      await prisma.mediaAsset.deleteMany({ where: { id: { in: mediaIds } } });
      await prisma.imageConsentForm.deleteMany({ where: { userId: { in: userIds } } });
      await prisma.user.deleteMany({ where: { id: { in: userIds } } });
    },
  };
}

export type MediaWorld = Awaited<ReturnType<typeof buildMediaWorld>>;
