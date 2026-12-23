import { z } from "zod";

import { pageContentSchemaV1 } from "#page/index.ts";
import { ENDS_BEFORE_MIDNIGHT_ISSUE, endsBeforeMidnight, timeSlotFields } from "#time/timeSlot.ts";
import { audienceSchema } from "#shared/audience.ts";
import { daySchema } from "#shared/weekday.ts";

/**
 * Les règles d'un cours (un créneau hebdomadaire), écrites UNE fois et lues des deux côtés :
 *   - le serveur valide `courseInputSchema` à l'entrée de `course.create` ;
 *   - le formulaire du panneau de contrôle valide `courseFormSchema` avant d'envoyer, pour
 *     afficher chaque erreur sous son champ.
 *
 * Les deux schémas partagent les mêmes champs (`courseFields`) et la même règle : le créneau
 * (un début et une durée) se termine avant minuit. Ils ne diffèrent que par les prérequis : le
 * formulaire les saisit en texte, une ligne par prérequis (`requisitesText`), le serveur les reçoit
 * en tableau (`requisites`).
 * `linesFromText` (`#shared/lines.ts`) fait le passage de l'un à l'autre.
 */

/** Les champs communs au formulaire et à l'entrée du serveur. */
const courseFields = {
  // 0 = « rien de sélectionné » dans `DisciplineSelect` : `positive()` le refuse.
  disciplineId: z.number().int().positive({ error: "Veuillez sélectionner une discipline." }),
  // Les jours et les publics sont partagés avec les stages et les événements (`#shared/…`).
  audience: audienceSchema,
  day: daySchema,
  // Un début et une durée : la fin se déduit (`endTimeOf`), elle suit toujours le début.
  ...timeSlotFields,
  // null = l'instructeur de la discipline.
  instructorId: z.string().trim().min(1).nullable().optional(),
  content: pageContentSchemaV1,
};

/** Un cours complet, tel que saisi : l'entrée de `course.create`, et ce que la page d'édition envoie à `course.update`. */
export const courseInputSchema = z
  .object({
    ...courseFields,
    requisites: z.array(z.string().trim().min(1)).default([]),
  })
  .refine(endsBeforeMidnight, ENDS_BEFORE_MIDNIGHT_ISSUE);

export type CourseInput = z.infer<typeof courseInputSchema>;

/**
 * Valeurs du formulaire après validation, celles que reçoit `submitValid` : les mêmes champs, les
 * prérequis en texte. `toCourseInput` les traduit ensuite en `CourseInput`.
 */
export const courseFormSchema = z
  .object({
    ...courseFields,
    requisitesText: z.string(),
  })
  .refine(endsBeforeMidnight, ENDS_BEFORE_MIDNIGHT_ISSUE);

export type CourseFormValues = z.infer<typeof courseFormSchema>;
