import { z } from "zod";

import { pageContentSchemaV1 } from "#page/index.ts";
import { slugSchema } from "#slug/slug.schema.ts";
import { disciplineTypeSchema } from "#shared/disciplineType.ts";

/**
 * Les règles d'une discipline, écrites une fois et lues des deux côtés :
 *   - le serveur valide `disciplineInputSchema` à l'entrée de `discipline.create`, et réutilise
 *     les mêmes champs pour `discipline.update` ;
 *   - le formulaire du panneau de contrôle valide `disciplineFormSchema` avant d'envoyer.
 *
 * Le formulaire diffère du serveur par deux points :
 *   - l'école et la classification sont des textes (`""` = non renseigné) ; le serveur reçoit
 *     `null` ;
 *   - la date de publication n'est pas un champ : ce sont les deux boutons (« Enregistrer en
 *     brouillon », « Publier ») qui la décident à l'envoi.
 */

/** Un texte facultatif du formulaire, 120 caractères au plus. */
const optionalTextSchema = z.string().trim().max(120, "120 caractères au plus.");

/** Les champs communs et leurs règles. */
export const disciplineFields = {
  name: z.string().trim().min(1, "Le nom est obligatoire.").max(120, "120 caractères au plus."),
  slug: slugSchema,
  type: disciplineTypeSchema,
  // 0 = « rien de sélectionné » dans `CategorySelect` : `positive()` le refuse.
  categoryId: z.number().int().positive({ error: "Veuillez sélectionner une catégorie." }),
  instructorId: z
    .string({ error: "L'instructeur principal est obligatoire." })
    .trim()
    .min(1, "L'instructeur principal est obligatoire."),
  // Facultatifs : une discipline peut se créer progressivement.
  familyId: z.number().int().positive().nullable(),
  originId: z.number().int().positive().nullable(),
  // La page de la discipline (constructeur de pages).
  description: pageContentSchemaV1,
  // La carte de l'accueil (vide = la discipline n'y figure pas), et son image.
  summary: pageContentSchemaV1,
  summaryMediaId: z.string().min(1).nullable(),
};

/** Entrée de `discipline.create`. */
export const disciplineInputSchema = z.object({
  ...disciplineFields,
  familyId: disciplineFields.familyId.optional(),
  originId: disciplineFields.originId.optional(),
  school: optionalTextSchema.min(1).nullable().optional(),
  classification: optionalTextSchema.min(1).nullable().optional(),
  // Le résumé est facultatif : la colonne a un contenu vide par défaut.
  summary: disciplineFields.summary.optional(),
  summaryMediaId: disciplineFields.summaryMediaId.optional(),
  // null/absent = brouillon ; une date = publiée ou programmée.
  publicationDate: z.coerce.date().nullable().optional(),
});

export type DisciplineInput = z.infer<typeof disciplineInputSchema>;

/**
 * Valeurs du formulaire après validation, celles que reçoit `submitValid` : les mêmes champs,
 * l'école et la classification en texte. `toDisciplineInput` les traduit ensuite en
 * `DisciplineInput`, avec la décision de publication.
 */
export const disciplineFormSchema = z.object({
  ...disciplineFields,
  school: optionalTextSchema,
  classification: optionalTextSchema,
});

export type DisciplineFormValues = z.infer<typeof disciplineFormSchema>;
