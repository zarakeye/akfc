import type { FormActionState } from "@akfc/contracts/forms/form-action.types.ts";
import type { ChangePasswordFormValues } from "@akfc/contracts/auth/auth.schema.ts";

/** Les champs du formulaire, ceux où une erreur peut se ranger. */
export type ChangePasswordField = keyof ChangePasswordFormValues;

export type ChangePasswordFormState = FormActionState<undefined, ChangePasswordField>;

/**
 * État initial du formulaire. Défini ICI (fichier de types, sans "use server") et NON dans
 * l'action : un module "use server" ne peut exporter que des fonctions async.
 */
export const initialChangePasswordFormState: ChangePasswordFormState = {
  status: "idle",
};
