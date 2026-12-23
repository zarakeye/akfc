import type { FormActionState } from "@akfc/contracts/forms/form-action.types.ts";
import type { ResetPasswordFormValues } from "@akfc/contracts/auth/auth.schema.ts";

/** Les champs saisis, ceux où une erreur peut se ranger : tous, sauf le jeton du lien (caché). */
export type ResetPasswordField = Exclude<keyof ResetPasswordFormValues, "token">;

export type ResetPasswordFormState = FormActionState<undefined, ResetPasswordField>;

/**
 * État initial du formulaire. Défini ICI (fichier de types, sans "use server") et NON dans
 * l'action : un module "use server" ne peut exporter que des fonctions async.
 */
export const initialResetPasswordFormState: ResetPasswordFormState = {
  status: "idle",
};
