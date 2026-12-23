import type { FormActionState } from "@akfc/contracts/forms/form-action.types.ts";
import type { RequestPasswordResetInput } from "@akfc/contracts/auth/auth.schema.ts";

/** Les champs du formulaire : ceux de l'entrée de la demande, sans transformation. */
export type RequestPasswordResetField = keyof RequestPasswordResetInput;

export type RequestPasswordResetFormState = FormActionState<undefined, RequestPasswordResetField>;

/**
 * État initial du formulaire. Défini ICI (fichier de types, sans "use server") et NON dans
 * l'action : un module "use server" ne peut exporter que des fonctions async.
 */
export const initialRequestPasswordResetFormState: RequestPasswordResetFormState = {
  status: "idle",
};
