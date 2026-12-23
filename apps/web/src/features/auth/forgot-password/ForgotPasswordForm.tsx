"use client";

import { JSX, startTransition, useActionState, useEffect } from "react";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";

import {
  requestPasswordResetSchema,
  type RequestPasswordResetInput,
} from "@akfc/contracts/auth/auth.schema.ts";
import { FormRow } from "#components/ui/FormRow.tsx";
import { requestPasswordResetFormAction } from "#features/auth/forgot-password/requestPasswordResetForm.action.ts";
import {
  initialRequestPasswordResetFormState,
  type RequestPasswordResetFormState,
} from "#features/auth/forgot-password/requestPasswordResetForm.types.ts";

/**
 * Formulaire « Mot de passe oublié » : le modèle hybride, React Hook Form + `useActionState` + la
 * server action `requestPasswordResetFormAction`.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React. Le composant ne lit pas `formState` : la ligne (`FormRow`) s'abonne elle-même à son
 *   champ, et une erreur de champ renvoyée par le serveur y est rangée par `setError`. Il n'a donc
 *   pas besoin de `"use no memo"`.
 * - **Les règles** viennent du schéma partagé `requestPasswordResetSchema` (packages/contracts),
 *   que la server action revalide avant d'appeler le service, qui fait foi. Le type des valeurs est
 *   l'entrée de la demande (`RequestPasswordResetInput`).
 * - **Le champ** passe par `FormRow` (libellé relié, erreur, attributs d'accessibilité) ; il porte
 *   le `name` que `FormData` transporte jusqu'à la server action.
 * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
 *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
 *   (`startTransition`). Sans JavaScript, le `<form>` s'envoie quand même à l'action : le serveur
 *   valide seul.
 * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
 *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
 */
export function ForgotPasswordForm(): JSX.Element {
  const [state, formAction, isPending] = useActionState<RequestPasswordResetFormState, FormData>(
    requestPasswordResetFormAction,
    initialRequestPasswordResetFormState,
  );

  const form = useForm<RequestPasswordResetInput>({
    resolver: zodResolver(requestPasswordResetSchema),
    defaultValues: { email: "" },
    // Erreurs au premier envoi, puis corrigées à la frappe ; pas en quittant le champ (onBlur) :
    // le message disparaîtrait au moment du clic, le bouton bougerait et le clic tomberait à côté.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const { setError } = form;

  // Une erreur de champ renvoyée par le serveur se range sous le champ, comme une erreur locale.
  useEffect(() => {
    if (state.status === "error" && state.fieldErrors?.email) {
      setError("email", { type: "server", message: state.fieldErrors.email });
    }
  }, [state, setError]);

  const otherError = state.status === "error" && !state.fieldErrors ? state.error : null;

  return (
    <>
      <form
        action={formAction}
        onSubmit={(e) => {
          // Lu tout de suite, tant que l'évènement est disponible.
          const formData = new FormData(e.currentTarget);
          // handleSubmit arrête l'envoi natif, valide, et ne relance l'action que si tout est valide.
          void form.handleSubmit(() => startTransition(() => formAction(formData)))(e);
        }}
        noValidate
        className="space-y-4"
      >
        <FormRow
          control={form.control}
          name="email"
          label="Email"
          renderField={(field, a11y) => (
            <input
              {...a11y}
              {...field}
              type="email"
              autoComplete="email"
              data-tour="auth.forgot.email"
              className="border rounded px-3 py-2"
              placeholder="toi@exemple.com"
            />
          )}
        />

        <button
          type="submit"
          data-tour="auth.forgot.submit"
          className="rounded bg-primary text-primary-foreground px-4 py-2 disabled:opacity-50"
          disabled={isPending}
        >
          {isPending ? "Envoi..." : "Envoyer le lien"}
        </button>

        {/* Jamais d'erreur « adresse inconnue » (anti-énumération) : seulement une panne technique. */}
        {otherError && <div className="text-sm text-destructive">{otherError}</div>}
      </form>

      {state.status === "success" && (
        <div className="rounded border p-4 text-sm">
          <p className="font-medium">Si un compte existe pour cet email, un lien a été envoyé.</p>
          <p className="text-muted-foreground mt-1">
            Pense à vérifier tes spams. Le lien expire au bout d’un certain temps.
          </p>
        </div>
      )}
    </>
  );
}
