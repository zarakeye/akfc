"use client";

import { useForm } from "react-hook-form";
import { JSX, startTransition, useActionState, useEffect } from "react";
import { zodResolver } from "@hookform/resolvers/zod";
import type { z } from "zod";
import type { Category } from "@prisma/client";

import { saveCategoryFormSchema } from "@akfc/contracts/forms/saveCategoryForm.schema.ts";
import { CATEGORY_KEYS, CATEGORY_KEY_LABELS, type CategoryKey } from "@akfc/contracts/categories/categoryKey.ts";
import {
  saveCategoryFormAction,
  type SaveCategoryFormState,
} from "#features/admin/categories/actions/saveCategoryForm.action.ts";
import { FormRow } from "#components/ui/FormRow.tsx";
import { Input } from "#components/ui/Input.tsx";
import { Button } from "#components/ui/Button.tsx";
import { trpc } from "#core/trpc/trpcClient.ts";
import { SuccessRedirect } from "#features/admin/common/components/SuccessRedirect.tsx";

/** Les champs saisis, seuls validés dans le navigateur : tout le schéma, sauf l'`id` de l'input caché. */
const enteredFieldsSchema = saveCategoryFormSchema.omit({ id: true });

/**
 * Formulaire d'une catégorie, en création et en édition (`initial`) : le modèle hybride, React Hook
 * Form + `useActionState` + la server action `saveCategoryFormAction`.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
 *   champ. Il n'a donc pas besoin de `"use no memo"`.
 * - **Les règles** viennent du schéma partagé `saveCategoryFormSchema` (packages/contracts).
 *   Dans le navigateur, on ne valide que les champs saisis (`key`, `type`) ; la server action
 *   valide le schéma complet, `id` compris.
 * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
 *   erreur et ses attributs d'accessibilité). Chaque élément de saisie porte le `name` du champ :
 *   c'est lui que `FormData` transporte jusqu'à la server action.
 * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
 *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
 *   (`startTransition`). La réponse de l'action (`state`) dit le succès ou l'erreur du serveur.
 * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
 *   validation est celle du schéma, affichée sous chaque champ ; le navigateur n'y ajoute pas ses
 *   propres bulles.
 *
 * La distinction création / édition ne tient qu'à `initial` : les valeurs de départ, l'input caché
 * `id` (présent seulement en édition : l'action bascule alors sur la mise à jour) et les libellés.
 * L'action renvoyant toujours `categoryId`, le `SuccessRedirect` est le même dans les deux cas.
 *
 * La catégorie se choisit dans la liste fixe (`course`, `seminar`, `event`), parmi celles qui
 * n'existent pas encore ; une fois choisie, elle ne change plus (affichée, et renvoyée par un
 * input caché). Le libellé, lui, reste modifiable.
 */
export function CategoryForm({ initial }: { initial?: Category }): JSX.Element {
  // Resolver client : on ne valide QUE `key` et `type` (l'`id` vient de l'input caché).
  // Le type est écrit : sans lui, TypeScript le déduirait des valeurs de départ, où `key` peut
  // manquer (création), au lieu du schéma.
  const form = useForm<z.input<typeof enteredFieldsSchema>>({
    resolver: zodResolver(enteredFieldsSchema),
    defaultValues: { key: initial?.key ?? undefined, type: initial?.type ?? "" },
    // Erreurs au premier envoi, puis corrigées à la frappe ; pas en quittant le champ (onBlur) :
    // le message disparaîtrait au moment du clic, le bouton bougerait et le clic tomberait à côté.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });

  const utils = trpc.useUtils();
  const { data: categories } = trpc.category.getAll.useQuery();
  // Les clés encore libres (et celle de la ligne éditée, si elle en a une).
  const taken = new Set((categories ?? []).map((c) => c.key).filter((k) => k !== initial?.key));
  const freeKeys = CATEGORY_KEYS.filter((k) => !taken.has(k));
  const keyLocked = initial?.key != null;
  const [state, formAction, isPending] = useActionState<
    SaveCategoryFormState,
    FormData
  >(saveCategoryFormAction, {} as SaveCategoryFormState);

  useEffect(() => {
    if (state.success) {
      void utils.category.getAll.invalidate();
      if (initial) void utils.category.getById.invalidate({ id: initial.id });
    }
  }, [state.success, utils, initial]);

  if (state.success && state.categoryId != null) {
    return (
      <SuccessRedirect
        target={`/dashboard/categories/${state.categoryId}`}
        message={initial ? "Catégorie mise à jour." : "Catégorie créée."}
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
        name="key"
        label="Catégorie"
        description={keyLocked ? "Elle ne change plus une fois choisie." : undefined}
        renderField={(field, a11y) =>
          keyLocked ? (
            <>
              {/* Affichée sans nom de champ ; la valeur part par l'input caché. */}
              <input
                {...a11y}
                type="text"
                value={CATEGORY_KEY_LABELS[field.value]}
                disabled
                data-tour="categories.form.key"
                className="w-full cursor-not-allowed rounded border border-input bg-muted px-2 py-1.5 text-sm text-muted-foreground"
              />
              <input type="hidden" name={field.name} value={field.value} />
            </>
          ) : (
            <select
              {...a11y}
              name={field.name}
              value={field.value ?? ""}
              onBlur={field.onBlur}
              onChange={(e) => {
                const key = e.target.value as CategoryKey;
                field.onChange(key);
                // Libellé vide : on propose celui de la liste.
                if (!form.getValues("type").trim()) {
                  form.setValue("type", CATEGORY_KEY_LABELS[key], { shouldValidate: true });
                }
              }}
              data-tour="categories.form.key"
              className="w-full rounded border border-input bg-background px-2 py-1.5 text-sm"
            >
              <option value="" disabled>
                — Choisir —
              </option>
              {freeKeys.map((k) => (
                <option key={k} value={k}>
                  {CATEGORY_KEY_LABELS[k]}
                </option>
              ))}
            </select>
          )
        }
      />

      <FormRow
        control={form.control}
        name="type"
        label="Libellé"
        renderField={(field, a11y) => (
          <Input
            {...a11y}
            {...field}
            type="text"
            placeholder="Le nom affiché sur le site"
            data-tour="categories.form.type"
          />
        )}
      />

      {state.error && <p className="text-destructive">{state.error}</p>}

      <div className="flex justify-end" data-tour="categories.form.submit">
        <Button type="submit" disabled={isPending}>
          {isPending
            ? "Enregistrement…"
            : initial
              ? "Mettre à jour"
              : "Créer"}
        </Button>
      </div>
    </form>
  );
}
