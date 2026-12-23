"use client";

import { startTransition, useActionState, useEffect, type JSX } from "react";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";

import {
  changePasswordFormSchema,
  type ChangePasswordFormValues,
} from "@akfc/contracts/auth/auth.schema.ts";
import { FormRow } from "#components/ui/FormRow.tsx";
import { PasswordInput } from "#features/auth/PasswordInput.tsx";
import { changePasswordFormAction } from "#features/auth/change-password/changePasswordForm.action.ts";
import {
  initialChangePasswordFormState,
  type ChangePasswordField,
  type ChangePasswordFormState,
} from "#features/auth/change-password/changePasswordForm.types.ts";

/**
 * Changement de mot de passe (membre connecté, page profil) : le modèle hybride, React Hook Form +
 * `useActionState` + la server action `changePasswordFormAction`.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
 *   champ, et les erreurs de champ renvoyées par le serveur y sont rangées par `setError`. Il n'a
 *   donc pas besoin de `"use no memo"`.
 * - **Les règles** viennent du schéma partagé `changePasswordFormSchema` (packages/contracts) :
 *   l'entrée de la procédure plus la confirmation. La server action le revalide, puis appelle le
 *   service, qui vérifie le mot de passe ACTUEL.
 * - **Les champs** passent par `FormRow` (libellé relié, erreur, attributs d'accessibilité) ; le
 *   champ lui-même est un `PasswordInput`, avec son bouton œil. Chacun porte le `name` que
 *   `FormData` transporte jusqu'à la server action.
 * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
 *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
 *   (`startTransition`).
 * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
 *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
 *
 * Succès → les champs se vident, les autres appareils sont déconnectés ; la session en cours est
 * conservée.
 */
export default function ChangePasswordForm(): JSX.Element {
  const [state, formAction, isPending] = useActionState<ChangePasswordFormState, FormData>(
    changePasswordFormAction,
    initialChangePasswordFormState,
  );

  const form = useForm<ChangePasswordFormValues>({
    resolver: zodResolver(changePasswordFormSchema),
    defaultValues: { currentPassword: "", newPassword: "", confirmPassword: "" },
    // Erreurs au premier envoi, puis corrigées à la frappe (voir le chapitre sur React Hook Form).
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const { reset, setError } = form;

  // Réussite : les champs se vident. Refus du serveur : chaque erreur se range sous son champ.
  useEffect(() => {
    if (state.status === "success") {
      reset();
      return;
    }
    if (state.status !== "error" || !state.fieldErrors) return;
    for (const [field, message] of Object.entries(state.fieldErrors)) {
      if (message) setError(field as ChangePasswordField, { type: "server", message });
    }
  }, [state, reset, setError]);

  const okMsg = state.status === "success" ? state.message : null;
  const errMsg = state.status === "error" && !state.fieldErrors ? state.error : null;

  return (
    <form
      action={formAction}
      onSubmit={(e) => {
        // Lu tout de suite, tant que l'évènement est disponible.
        const formData = new FormData(e.currentTarget);
        // handleSubmit arrête l'envoi natif, valide, et ne relance l'action que si tout est valide.
        void form.handleSubmit(() => startTransition(() => formAction(formData)))(e);
      }}
      noValidate
      className="max-w-xl space-y-4"
    >
      {okMsg && (
        <div className="rounded border border-success/40 bg-success-muted p-3 text-sm text-success">
          {okMsg}
        </div>
      )}
      {errMsg && (
        <div className="rounded border border-destructive/40 bg-destructive-muted p-3 text-sm text-destructive">
          {errMsg}
        </div>
      )}

      <div className="grid gap-2">
        <FormRow
          control={form.control}
          name="currentPassword"
          label="Mot de passe actuel"
          renderField={(field, a11y) => (
            <PasswordInput {...a11y} {...field} autoComplete="current-password" />
          )}
        />
        <FormRow
          control={form.control}
          name="newPassword"
          label="Nouveau mot de passe"
          renderField={(field, a11y) => (
            <PasswordInput {...a11y} {...field} autoComplete="new-password" />
          )}
        />
        <FormRow
          control={form.control}
          name="confirmPassword"
          label="Confirmer le nouveau mot de passe"
          renderField={(field, a11y) => (
            <PasswordInput {...a11y} {...field} autoComplete="new-password" />
          )}
        />
      </div>

      <button
        type="submit"
        disabled={isPending}
        className="inline-flex items-center gap-1.5 rounded-md bg-brand px-4 py-2 text-sm font-medium text-brand-foreground transition-colors hover:bg-brand/90 disabled:opacity-50"
      >
        {isPending ? "Modification…" : "Changer le mot de passe"}
      </button>
    </form>
  );
}
