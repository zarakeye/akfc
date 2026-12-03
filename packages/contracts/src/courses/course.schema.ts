import { z } from "zod";

import { pageContentSchemaV1 } from "#page/index.ts";
import { END_AFTER_BEGIN_MESSAGE, hhmmSchema } from "#time/hhmm.schema.ts";

/**
 * Les règles d'un cours (un créneau hebdomadaire), écrites UNE fois et lues des deux côtés :
 *   - le serveur valide `createCourseSchema` à l'entrée de `course.create` ;
 *   - le formulaire du panneau de contrôle valide `courseFormSchema` avant d'envoyer, pour
 *     afficher chaque erreur sous son champ.
 *
 * Les deux schémas partagent les mêmes champs (`courseFields`) et la même règle « la fin suit
 * le début ». Ils ne diffèrent que par les prérequis : le formulaire les saisit en texte, une
 * ligne par prérequis (`requisitesText`), le serveur les reçoit en tableau (`requisites`).
 * `requisitesFromText` fait le passage de l'un à l'autre.
 */

export const COURSE_DAY_VALUES = [
  "MONDAY",
  "TUESDAY",
  "WEDNESDAY",
  "THURSDAY",
  "FRIDAY",
  "SATURDAY",
  "SUNDAY",
] as const;

export const COURSE_AUDIENCE_VALUES = ["KIDS", "TEENAGERS", "ADULTS", "ALL_AGES"] as const;

export const courseDaySchema = z.enum(COURSE_DAY_VALUES);
export const courseAudienceSchema = z.enum(COURSE_AUDIENCE_VALUES);

/** Les champs communs au formulaire et à l'entrée du serveur. */
const courseFields = {
  // 0 = « rien de sélectionné » dans `DisciplineSelect` : `positive()` le refuse.
  disciplineId: z.number().int().positive({ error: "Veuillez sélectionner une discipline." }),
  audience: courseAudienceSchema,
  day: courseDaySchema,
  beginTime: hhmmSchema,
  endTime: hhmmSchema,
  // null = l'instructeur de la discipline.
  instructorId: z.string().trim().min(1).nullable().optional(),
  content: pageContentSchemaV1,
};

/** « La fin suit le début », tolérante aux heures absentes (mise à jour partielle). */
export function endAfterBegin(data: { beginTime?: number; endTime?: number }): boolean {
  return data.beginTime === undefined || data.endTime === undefined || data.endTime > data.beginTime;
}

/** L'erreur est rattachée au champ de fin : c'est sous lui que le formulaire l'affiche. */
export const END_AFTER_BEGIN_ISSUE = { message: END_AFTER_BEGIN_MESSAGE, path: ["endTime"] };

/** Entrée de `course.create`. */
export const createCourseSchema = z
  .object({
    ...courseFields,
    requisites: z.array(z.string().trim().min(1)).default([]),
  })
  .refine(endAfterBegin, END_AFTER_BEGIN_ISSUE);

export type CreateCourseInput = z.infer<typeof createCourseSchema>;

/** Valeurs du formulaire : les mêmes champs, les prérequis en texte. */
export const courseFormSchema = z
  .object({
    ...courseFields,
    requisitesText: z.string(),
  })
  .refine(endAfterBegin, END_AFTER_BEGIN_ISSUE);

export type CourseFormValues = z.infer<typeof courseFormSchema>;

/** Le texte saisi (une ligne par prérequis) devient un tableau, sans lignes vides. */
export function requisitesFromText(text: string): string[] {
  return text
    .split("\n")
    .map((line) => line.trim())
    .filter((line) => line.length > 0);
}
