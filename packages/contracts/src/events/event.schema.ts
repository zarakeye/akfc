import { z } from "zod";

import { pageContentSchemaV1 } from "#page/index.ts";
import { slugSchema } from "#slug/slug.schema.ts";
import { audienceSchema } from "#shared/audience.ts";

/**
 * Les règles d'un événement, écrites une fois et lues des deux côtés :
 *   - le serveur valide `eventInputSchema` à l'entrée de `event.create` ;
 *   - le formulaire du panneau de contrôle valide `eventFormSchema` avant d'envoyer.
 *
 * Mêmes champs, même règle « au moins un rattachement ». Deux différences seulement :
 *   - la date de publication : texte du champ `datetime-local` dans le formulaire (`""` =
 *     brouillon), date pour le serveur (`null` = brouillon) ;
 *   - le serveur accepte des listes et un résumé absents (une requête de l'application mobile
 *     peut les omettre) ; le formulaire, lui, les a toujours.
 */

/** Les champs et leurs règles. */
export const eventFields = {
  label: z.string().trim().min(1, "Le label est obligatoire.").max(255, "255 caractères au plus."),
  slug: slugSchema,
  audience: audienceSchema,
  organizerId: z
    .string({ error: "L'organisateur est obligatoire." })
    .trim()
    .min(1, "L'organisateur est obligatoire."),
  content: pageContentSchemaV1,
  // Résumé pour la carte d'agenda (vide = pas de carte), et son image.
  summary: pageContentSchemaV1,
  summaryMediaId: z.string().min(1).nullable(),
  // Rattachements : chacun facultatif, au moins un exigé (`hasAttachment`).
  // 0..N disciplines ENSEIGNÉES (forum des associations, démonstration multi-disciplines)…
  disciplineIds: z.array(z.number().int().positive()),
  // … 0..N disciplines non enseignées (« Calligraphie chinoise »)…
  externalDisciplineLabels: z.array(z.string().trim().min(1).max(120)),
  // … ou une origine culturelle.
  originId: z.number().int().positive().nullable(),
};

/** « Au moins un rattachement » : une discipline du club, une discipline extérieure ou une origine. */
export function hasAttachment(data: {
  disciplineIds?: number[];
  externalDisciplineLabels?: string[];
  originId?: number | null;
}): boolean {
  return (
    (data.disciplineIds ?? []).length > 0 ||
    (data.externalDisciplineLabels ?? []).length > 0 ||
    (data.originId !== null && data.originId !== undefined)
  );
}

/** L'erreur est rattachée aux disciplines : c'est sous les rattachements que le formulaire l'affiche. */
export const ATTACHMENT_ISSUE = {
  message: "Indiquez au moins une discipline (du club ou extérieure) ou une origine.",
  path: ["disciplineIds"],
};

/** Entrée de `event.create`. */
export const eventInputSchema = z
  .object({
    ...eventFields,
    summary: eventFields.summary.optional(),
    summaryMediaId: eventFields.summaryMediaId.optional(),
    disciplineIds: eventFields.disciplineIds.optional(),
    externalDisciplineLabels: eventFields.externalDisciplineLabels.optional(),
    originId: eventFields.originId.optional(),
    publicationDate: z.coerce.date().nullable().optional(),
  })
  .refine(hasAttachment, ATTACHMENT_ISSUE);

export type EventInput = z.infer<typeof eventInputSchema>;

/**
 * Valeurs du formulaire après validation, celles que reçoit `submitValid` : les mêmes champs, la
 * date comme texte du champ `datetime-local`. `toEventInput` les traduit ensuite en `EventInput`.
 */
export const eventFormSchema = z
  .object({
    ...eventFields,
    publicationDateValue: z.string(),
  })
  .refine(hasAttachment, ATTACHMENT_ISSUE);

export type EventFormValues = z.infer<typeof eventFormSchema>;
