import { z } from "zod";
import { slugSchema } from "#slug/slug.schema.ts";
import { visibilitySchema } from "#shared/visibility.ts";

// 🧩 Schéma — création d'une galerie (métadonnées seulement).
// `visibility` : valeurs partagées (`#shared/visibility.ts`), sans dépendre de Prisma.
//
// `date` et les cinq facettes arrivent du DOM en STRINGS (input type="date"
// et selects) — le contrat valide la forme, l'action convertit ("" = null).
// Les facettes sont CUMULABLES (décision 2026-07-03).
export const facetIdString = z.string().regex(/^\d*$/, "Identifiant invalide.");

export const createGalleryFormSchema = z.object({
  title: z.string().trim().min(1, "Le titre est obligatoire.").max(120),
  slug: slugSchema,
  visibility: visibilitySchema,
  sortOrder: z.number().int().min(0),
  /** "YYYY-MM-DD" ou "" (pas de date). */
  date: z.string(),
  disciplineId: facetIdString,
  categoryId: facetIdString,
  seminarId: facetIdString,
  eventId: facetIdString,
  originId: facetIdString,
});

export type CreateGalleryFormSchema = z.infer<typeof createGalleryFormSchema>;
