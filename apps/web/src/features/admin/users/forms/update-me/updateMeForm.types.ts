import type { FormActionState } from "@akfc/contracts/forms/form-action.types.ts";
import type { UpdateMeFormValues } from "@akfc/contracts/forms/updateMeForm.schema.ts";

/** Les champs du formulaire, ceux où une erreur peut se ranger. */
export type UpdateMeField = keyof UpdateMeFormValues;

export type UpdateMeFormState = FormActionState<undefined, UpdateMeField>;

/**
 * État initial du formulaire. Défini ICI (fichier de types, sans
 * "use server") et NON dans l'action : un module "use server" ne peut
 * exporter que des fonctions async (sinon crash au submit).
 */
export const initialUpdateMeFormState: UpdateMeFormState = {
  status: "idle",
};
