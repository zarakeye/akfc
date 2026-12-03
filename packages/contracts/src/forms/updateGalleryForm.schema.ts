import { z } from "zod";
import { slugSchema } from "#slug/slug.schema.ts";
import { visibilitySchema } from "#shared/visibility.ts";
import { facetIdString } from "#forms/createGalleryForm.schema.ts";

// 🧩 Schéma — édition d'une galerie (métadonnées). `id` via input caché.
// Mêmes conventions que la création : date/facettes en strings du DOM,
// converties par l'action ("" = null). Facettes CUMULABLES.

export const updateGalleryFormSchema = z.object({
  id: z.coerce.number().int().positive(),
  title: z.string().trim().min(1, "Le titre est obligatoire.").max(120),
  slug: slugSchema,
  visibility: visibilitySchema,
  sortOrder: z.number().int().min(0),
  date: z.string(),
  disciplineId: facetIdString,
  categoryId: facetIdString,
  seminarId: facetIdString,
  eventId: facetIdString,
  originId: facetIdString,
});

export type UpdateGalleryFormSchema = z.infer<typeof updateGalleryFormSchema>;
