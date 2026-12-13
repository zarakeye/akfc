import { z } from "zod";

import { pageContentSchemaV1 } from "#page/index.ts";
import { END_AFTER_BEGIN_MESSAGE, hhmmSchema } from "#time/hhmm.schema.ts";
import { audienceSchema } from "#shared/audience.ts";
import { daySchema } from "#shared/weekday.ts";

/**
 * Les règles d'un cours (un créneau hebdomadaire), écrites UNE fois et lues des deux côtés :
 *   - le serveur valide `courseInputSchema` à l'entrée de `course.create` ;
 *   - le formulaire du panneau de contrôle valide `courseFormSchema` avant d'envoyer, pour
 *     afficher chaque erreur sous son champ.
 *
 * Les deux schémas partagent les mêmes champs (`courseFields`) et la même règle « la fin suit
 * le début ». Ils ne diffèrent que par les prérequis : le formulaire les saisit en texte, une
 * ligne par prérequis (`requisitesText`), le serveur les reçoit en tableau (`requisites`).
 * `linesFromText` (`#shared/lines.ts`) fait le passage de l'un à l'autre.
 */

/** Les champs communs au formulaire et à l'entrée du serveur. */
const courseFields = {
  // 0 = « rien de sélectionné » dans `DisciplineSelect` : `positive()` le refuse.
  disciplineId: z.number().int().positive({ error: "Veuillez sélectionner une discipline." }),
  // Les jours et les publics sont partagés avec les stages et les événements (`#shared/…`).
  audience: audienceSchema,
  day: daySchema,
  beginTime: hhmmSchema,
  endTime: hhmmSchema,
  // null = l'instructeur de la discipline.
  instructorId: z.string().trim().min(1).nullable().optional(),
  content: pageContentSchemaV1,
};

/**
 * Règle « la fin suit le début ».
 *
 * - À la création, les deux heures sont toujours présentes : la fonction les compare.
 * - À la modification, on n'envoie que ce qui change. Si une seule heure est fournie, l'autre est
 *   en base : le schéma ne peut pas comparer. Il renvoie alors `true`, qui veut dire « pas
 *   d'objection », non pas « règle respectée ». La procédure `course.update` prend le relais et relit l'heure manquante
 *   en base et vérifie la combinaison qui sera réellement enregistrée.
 */
export function endAfterBegin(data: { beginTime?: number; endTime?: number }): boolean {
  return data.beginTime === undefined || data.endTime === undefined || data.endTime > data.beginTime;
}

/** L'erreur est rattachée au champ de fin : c'est sous lui que le formulaire l'affiche. */
export const END_AFTER_BEGIN_ISSUE = { message: END_AFTER_BEGIN_MESSAGE, path: ["endTime"] };

/** Un cours complet, tel que saisi : l'entrée de `course.create`, et ce que la page d'édition envoie à `course.update`. */
export const courseInputSchema = z
  .object({
    ...courseFields,
    requisites: z.array(z.string().trim().min(1)).default([]),
  })
  .refine(endAfterBegin, END_AFTER_BEGIN_ISSUE);

export type CourseInput = z.infer<typeof courseInputSchema>;

/** Valeurs du formulaire : les mêmes champs, les prérequis en texte. */
export const courseFormSchema = z
  .object({
    ...courseFields,
    requisitesText: z.string(),
  })
  .refine(endAfterBegin, END_AFTER_BEGIN_ISSUE);

export type CourseFormValues = z.infer<typeof courseFormSchema>;
