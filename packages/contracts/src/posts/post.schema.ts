import { z } from "zod";

import { pageContentSchemaV1 } from "#page/index.ts";

/**
 * Les règles d'une actualité (`Post`), écrites une fois et lues des deux côtés :
 *   - le serveur valide `postInputSchema` à l'entrée de `post.create` ;
 *   - le formulaire du panneau de contrôle valide `postFormSchema` avant d'envoyer.
 *
 * Ils ne diffèrent que par la date de publication : le formulaire la tient comme le texte de son
 * champ `datetime-local` (`""` = brouillon), le serveur la reçoit en date (`null` = brouillon).
 */

/** Les champs communs au formulaire et à l'entrée du serveur. */
export const postFields = {
  title: z.string().trim().min(1, "Le titre est obligatoire.").max(255, "255 caractères au plus."),
  content: pageContentSchemaV1,
};

/** Entrée de `post.create`. Date de publication : `null` = brouillon, future = programmée. */
export const postInputSchema = z.object({
  ...postFields,
  publicationDate: z.coerce.date().nullable().optional(),
});

export type PostInput = z.infer<typeof postInputSchema>;

/**
 * Valeurs du formulaire après validation, celles que reçoit `submitValid` : les mêmes champs, la
 * date comme texte du champ `datetime-local`. `toPostInput` les traduit ensuite en `PostInput`.
 */
export const postFormSchema = z.object({
  ...postFields,
  publicationDateValue: z.string(),
});

export type PostFormValues = z.infer<typeof postFormSchema>;
