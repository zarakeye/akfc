"use client";

import { useForm } from "react-hook-form";
import { JSX, startTransition, useActionState, useEffect } from "react";
import { zodResolver } from "@hookform/resolvers/zod";
import type { z } from "zod";
import type { Origin } from "@prisma/client";

import { saveOriginFormSchema } from "@akfc/contracts/forms/saveOriginForm.schema.ts";
import {
  saveOriginFormAction,
  type SaveOriginFormState,
} from "#features/admin/origins/actions/saveOriginForm.action.ts";
import { useAutoSlug } from "#features/admin/common/hooks/useAutoSlug.ts";
import { FormRow } from "#components/ui/FormRow.tsx";
import { Input } from "#components/ui/Input.tsx";
import { Button } from "#components/ui/Button.tsx";
import { trpc } from "#core/trpc/trpcClient.ts";
import { SuccessRedirect } from "#features/admin/common/components/SuccessRedirect.tsx";

/** Les champs saisis, seuls validés dans le navigateur : tout le schéma, sauf l'`id` de l'input caché. */
const enteredFieldsSchema = saveOriginFormSchema.omit({ id: true });

/**
 * Formulaire d'une origine culturelle, en création et en édition (`initial`) : le modèle hybride,
 * React Hook Form + `useActionState` + la server action `saveOriginFormAction`.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
 *   champ. Il n'a donc pas besoin de `"use no memo"`.
 * - **Les règles** viennent du schéma partagé `saveOriginFormSchema` (packages/contracts). Dans le
 *   navigateur, on valide tous les champs saisis ; la server action valide le schéma complet, `id`
 *   compris.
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
 * Le slug suit le nom tant que l'administrateur n'y a pas touché (`useAutoSlug`). Les champs
 * facultatifs, `null` en base, sont des textes vides dans le formulaire ; l'action reconvertit
 * `""` en `null`. L'input caché `id`, présent seulement en édition, fait basculer l'action sur la
 * mise à jour.
 */
export function OriginForm({ initial }: { initial?: Origin }): JSX.Element {
  // Resolver client : on ne valide que les champs saisis (l'`id` vient de l'input caché).
  const form = useForm<z.input<typeof enteredFieldsSchema>>({
    resolver: zodResolver(enteredFieldsSchema),
    // Les champs nullables deviennent "" pour l'input contrôlé ; l'action reconvertit "" → null.
    defaultValues: {
      name: initial?.name ?? "",
      slug: initial?.slug ?? "",
      description: initial?.description ?? "",
      country: initial?.country ?? "",
      region: initial?.region ?? "",
      flag: initial?.flag ?? "",
      historicalPeriod: initial?.historicalPeriod ?? "",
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
    SaveOriginFormState,
    FormData
  >(saveOriginFormAction, {} as SaveOriginFormState);

  useEffect(() => {
    if (state.success) {
      void utils.origin.getAll.invalidate();
      if (initial) void utils.origin.getById.invalidate({ id: initial.id });
    }
  }, [state.success, utils, initial]);

  if (state.success && state.originId != null) {
    return (
      <SuccessRedirect
        target={`/dashboard/origins/${state.originId}`}
        message={initial ? "Origine mise à jour." : "Origine créée."}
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
      className="max-w-xl space-y-4"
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
            placeholder="Japon, Okinawa, Chine…"
            onChange={(e) => {
              field.onChange(e);
              autoSlug.onSourceChange(e.target.value);
            }}
            data-tour="origins.form.name"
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
        name="description"
        label="Description (optionnel)"
        renderField={(field, a11y) => (
          <textarea
            {...a11y}
            {...field}
            rows={3}
            className="w-full rounded border border-input bg-background px-2 py-1"
          />
        )}
      />

      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2" data-tour="origins.form.metadata">
        <FormRow
          control={form.control}
          name="country"
          label="Pays (optionnel)"
          renderField={(field, a11y) => <Input {...a11y} {...field} type="text" />}
        />

        <FormRow
          control={form.control}
          name="region"
          label="Région (optionnel)"
          renderField={(field, a11y) => <Input {...a11y} {...field} type="text" />}
        />

        <FormRow
          control={form.control}
          name="flag"
          label="Drapeau (optionnel)"
          renderField={(field, a11y) => <Input {...a11y} {...field} type="text" placeholder="🇯🇵" />}
        />

        <FormRow
          control={form.control}
          name="historicalPeriod"
          label="Période historique (optionnel)"
          renderField={(field, a11y) => <Input {...a11y} {...field} type="text" />}
        />
      </div>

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
          />
        )}
      />

      {state.error && <p className="text-destructive">{state.error}</p>}

      <div className="flex justify-end" data-tour="origins.form.submit">
        <Button type="submit" disabled={isPending}>
          {isPending ? "Enregistrement…" : initial ? "Mettre à jour" : "Créer"}
        </Button>
      </div>
    </form>
  );
}
