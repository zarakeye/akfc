"use client";

import { useForm } from "react-hook-form";
import { JSX, startTransition, useActionState, useEffect } from "react";
import { zodResolver } from "@hookform/resolvers/zod";
import type { z } from "zod";
import type { DisciplineFamily } from "@prisma/client";

import { saveFamilyFormSchema } from "@akfc/contracts/forms/saveFamilyForm.schema.ts";
import {
  saveFamilyFormAction,
  type SaveFamilyFormState,
} from "#features/admin/discipline-families/actions/saveFamilyForm.action.ts";
import { useAutoSlug } from "#features/admin/common/hooks/useAutoSlug.ts";
import { FormRow } from "#components/ui/FormRow.tsx";
import { Input } from "#components/ui/Input.tsx";
import { Button } from "#components/ui/Button.tsx";
import { trpc } from "#core/trpc/trpcClient.ts";
import { SuccessRedirect } from "#features/admin/common/components/SuccessRedirect.tsx";

/** Les champs saisis, seuls validés dans le navigateur : tout le schéma, sauf l'`id` de l'input caché. */
const enteredFieldsSchema = saveFamilyFormSchema.omit({ id: true });

/**
 * Formulaire d'une famille de disciplines, en création et en édition (`initial`) : le modèle
 * hybride, React Hook Form + `useActionState` + la server action `saveFamilyFormAction`.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
 *   champ. Il n'a donc pas besoin de `"use no memo"`.
 * - **Les règles** viennent du schéma partagé `saveFamilyFormSchema` (packages/contracts). Dans le
 *   navigateur, on ne valide que les champs saisis (`name`, `slug`, `sortOrder`) ; la server action
 *   valide le schéma complet, `id` compris.
 * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
 *   erreur et ses attributs d'accessibilité). Chaque élément de saisie porte le `name` du champ :
 *   c'est lui que `FormData` transporte jusqu'à la server action.
 * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
 *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
 *   (`startTransition`). La réponse de l'action (`state`) dit le succès ou l'erreur du serveur.
 * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. Le bouton
 *   « régénérer » déclare `type="button"`. `noValidate` : la validation est celle du schéma,
 *   affichée sous chaque champ ; le navigateur n'y ajoute pas ses propres bulles.
 *
 * Le slug suit le nom tant que l'administrateur n'y a pas touché (`useAutoSlug`), comme dans les
 * formulaires des disciplines, des stages et des évènements. L'input caché `id`, présent seulement
 * en édition, fait basculer l'action sur la mise à jour.
 */
export function FamilyForm({ initial }: { initial?: DisciplineFamily }): JSX.Element {
  // Resolver client : on ne valide que les champs saisis (l'`id` vient de l'input caché).
  const form = useForm<z.input<typeof enteredFieldsSchema>>({
    resolver: zodResolver(enteredFieldsSchema),
    defaultValues: {
      name: initial?.name ?? "",
      slug: initial?.slug ?? "",
      sortOrder: initial?.sortOrder ?? 0,
    },
    // Erreurs au premier envoi, puis corrigées à la frappe ; pas en quittant le champ (onBlur) :
    // le message disparaîtrait au moment du clic, le bouton bougerait et le clic tomberait à côté.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const autoSlug = useAutoSlug(form, "name", "slug", !!initial);

  const utils = trpc.useUtils();
  const [state, formAction, isPending] = useActionState<
    SaveFamilyFormState,
    FormData
  >(saveFamilyFormAction, {} as SaveFamilyFormState);

  useEffect(() => {
    if (state.success) {
      void utils.disciplineFamily.getAll.invalidate();
      if (initial)
        void utils.disciplineFamily.getById.invalidate({ id: initial.id });
    }
  }, [state.success, utils, initial]);

  if (state.success && state.familyId != null) {
    return (
      <SuccessRedirect
        target={`/dashboard/discipline-families/${state.familyId}`}
        message={initial ? "Famille mise à jour." : "Famille créée."}
      />
    );
  }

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
      className="max-w-md space-y-4"
    >
      {/* Présent uniquement en édition → fait basculer l'action sur update. */}
      {initial && <input type="hidden" name="id" value={initial.id} />}

      <FormRow
        control={form.control}
        name="name"
        label="Nom"
        renderField={(field, a11y) => (
          <Input
            {...a11y}
            {...field}
            type="text"
            placeholder="Kung-fu, Karaté, Kali…"
            onChange={(e) => {
              field.onChange(e);
              autoSlug.onSourceChange(e.target.value);
            }}
            data-tour="families.form.name"
          />
        )}
      />

      <FormRow
        control={form.control}
        name="slug"
        label="Slug"
        labelAction={
          <button type="button" className="text-xs font-normal underline" onClick={autoSlug.regenerate}>
            régénérer
          </button>
        }
        renderField={(field, a11y) => (
          <Input
            {...a11y}
            {...field}
            type="text"
            className="font-mono text-xs"
            onChange={(e) => {
              field.onChange(e);
              autoSlug.onTargetChange();
            }}
          />
        )}
      />

      <FormRow
        control={form.control}
        name="sortOrder"
        label="Ordre d'affichage"
        renderField={(field, a11y) => (
          <Input
            {...a11y}
            {...field}
            type="number"
            min={0}
            // Le champ donne un texte ; le schéma attend un nombre.
            onChange={(e) => field.onChange(e.target.valueAsNumber)}
            data-tour="families.form.sortOrder"
          />
        )}
      />

      {state.error && <p className="text-destructive">{state.error}</p>}

      <div className="flex justify-end" data-tour="families.form.submit">
        <Button type="submit" disabled={isPending}>
          {isPending ? "Enregistrement…" : initial ? "Mettre à jour" : "Créer"}
        </Button>
      </div>
    </form>
  );
}
