import type { FormActionState } from "@akfc/contracts/forms/form-action.types.ts";
import type { LoginInput } from "@akfc/contracts/auth/auth.schema.ts";

/** Les champs du formulaire : ceux de l'entrée de la connexion, sans transformation. */
export type LoginField = keyof LoginInput;

export type LoginFormState = FormActionState<undefined, LoginField>;

/**
 * État initial du formulaire. Défini ICI (fichier de types, sans "use server") et NON dans
 * l'action : un module "use server" ne peut exporter que des fonctions async.
 */
export const initialLoginFormState: LoginFormState = { status: "idle" };
