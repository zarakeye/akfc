import { z } from "zod";

import { pageContentSchemaV1 } from "#page/index.ts";
import { slugSchema } from "#slug/slug.schema.ts";
import { audienceSchema } from "#shared/audience.ts";

/**
 * Les règles d'un stage (`Seminar`), écrites une fois et lues des deux côtés :
 *   - le serveur valide `seminarInputSchema` à l'entrée de `seminar.create`, et réutilise les
 *     mêmes champs et les mêmes règles pour `seminar.update` ;
 *   - le formulaire du panneau de contrôle valide `seminarFormSchema` avant d'envoyer.
 *
 * Trois règles portent sur plusieurs champs : « au moins un rattachement », et deux sur les
 * animateurs. Ce sont des fonctions, tolérantes aux champs absents : une modification partielle ne
 * les déclenche que si elle fournit les champs concernés (le routeur vérifie le reste après fusion
 * avec la base).
 *
 * Le formulaire diffère du serveur par trois champs, tenus sous la forme qui convient à l'écran :
 *   - le libellé extérieur, en texte (`""` = aucun) ; le serveur reçoit `null` ;
 *   - les prérequis, en texte, une ligne par prérequis ; le serveur reçoit un tableau ;
 *   - la date de publication, en texte du champ `datetime-local` (`""` = brouillon).
 */

const userIdSchema = z.string().trim().min(1);

/** Les champs communs et leurs règles. */
export const seminarFields = {
  label: z.string().trim().min(1, "Le label est obligatoire.").max(255, "255 caractères au plus."),
  slug: slugSchema,
  audience: audienceSchema,
  primaryAnimatorId: z
    .string({ error: "L'animateur principal est obligatoire." })
    .trim()
    .min(1, "L'animateur principal est obligatoire."),
  // L'animateur principal n'en fait pas partie : le serveur l'ajoute lui-même à la liste.
  coAnimatorIds: z.array(userIdSchema),
  // Rattachements : chacun facultatif, au moins un exigé (`hasSeminarAttachment`).
  disciplineId: z.number().int().positive().nullable(),
  originId: z.number().int().positive().nullable(),
  // Deux contenus du constructeur de pages : ce qu'est le stage, ce qui s'y passe.
  description: pageContentSchemaV1,
  program: pageContentSchemaV1,
  // Résumé pour la carte d'agenda (vide = pas de carte), et son image.
  summary: pageContentSchemaV1,
  summaryMediaId: z.string().min(1).nullable(),
};

/** Le libellé d'une discipline non enseignée au club (« Calligraphie chinoise »). */
const externalLabelSchema = z.string().trim().max(120, "120 caractères au plus.");

/** « Au moins un rattachement » : une discipline du club, une discipline extérieure ou une origine. */
export function hasSeminarAttachment(data: {
  disciplineId?: number | null;
  externalDisciplineLabel?: string | null;
  originId?: number | null;
}): boolean {
  return (
    (data.disciplineId !== null && data.disciplineId !== undefined) ||
    (data.externalDisciplineLabel ?? "").trim() !== "" ||
    (data.originId !== null && data.originId !== undefined)
  );
}

export const SEMINAR_ATTACHMENT_ISSUE = {
  message: "Indiquez une discipline (du club ou extérieure) ou une origine.",
  path: ["disciplineId"],
};

/** L'animateur principal n'est pas aussi co-animateur (vérifié si les deux sont fournis). */
export function primaryIsNotCoAnimator(data: { primaryAnimatorId?: string; coAnimatorIds?: string[] }): boolean {
  if (data.primaryAnimatorId === undefined || data.coAnimatorIds === undefined) return true;
  return !data.coAnimatorIds.includes(data.primaryAnimatorId);
}

export const PRIMARY_IS_CO_ANIMATOR_ISSUE = {
  message: "L’animateur principal ne peut pas être aussi co-animateur.",
  path: ["coAnimatorIds"],
};

/** Aucun co-animateur n'est cité deux fois. */
export function noDuplicateCoAnimator(data: { coAnimatorIds?: string[] }): boolean {
  return data.coAnimatorIds === undefined || new Set(data.coAnimatorIds).size === data.coAnimatorIds.length;
}

export const DUPLICATE_CO_ANIMATOR_ISSUE = {
  message: "Un co-animateur est sélectionné deux fois.",
  path: ["coAnimatorIds"],
};

/** Entrée de `seminar.create`. */
export const seminarInputSchema = z
  .object({
    ...seminarFields,
    coAnimatorIds: seminarFields.coAnimatorIds.default([]),
    disciplineId: seminarFields.disciplineId.optional(),
    externalDisciplineLabel: externalLabelSchema.min(1).nullable().optional(),
    originId: seminarFields.originId.optional(),
    // Le résumé est facultatif : la colonne a un contenu vide par défaut.
    summary: seminarFields.summary.optional(),
    summaryMediaId: seminarFields.summaryMediaId.optional(),
    preRegistered: z.array(userIdSchema).default([]),
    // null/absent = brouillon ; une date = publié ou programmé.
    publicationDate: z.coerce.date().nullable().optional(),
  })
  .refine(primaryIsNotCoAnimator, PRIMARY_IS_CO_ANIMATOR_ISSUE)
  .refine(noDuplicateCoAnimator, DUPLICATE_CO_ANIMATOR_ISSUE)
  .refine(hasSeminarAttachment, SEMINAR_ATTACHMENT_ISSUE);

export type SeminarInput = z.infer<typeof seminarInputSchema>;

/**
 * Valeurs du formulaire après validation, celles que reçoit `submitValid` : les mêmes champs et les
 * mêmes règles, trois champs en texte. `toSeminarInput` les traduit ensuite en `SeminarInput`.
 */
export const seminarFormSchema = z
  .object({
    ...seminarFields,
    externalDisciplineLabel: externalLabelSchema,
    preRegisteredText: z.string(),
    publicationDateValue: z.string(),
  })
  .refine(primaryIsNotCoAnimator, PRIMARY_IS_CO_ANIMATOR_ISSUE)
  .refine(noDuplicateCoAnimator, DUPLICATE_CO_ANIMATOR_ISSUE)
  .refine(hasSeminarAttachment, SEMINAR_ATTACHMENT_ISSUE);

export type SeminarFormValues = z.infer<typeof seminarFormSchema>;
