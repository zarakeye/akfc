"use client";

import { startTransition, useActionState, useEffect, type JSX } from "react";
import { useRouter } from "next/navigation";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import type { BreakingNews } from "@prisma/client";
import type { z } from "zod";

import { trpc } from "#core/trpc/trpcClient.ts";
import {
  saveBreakingNewsSchema,
  type SaveBreakingNewsInput,
} from "@akfc/contracts/breakingNews/breakingNews.schema.ts";
import { saveBreakingNewsFormAction } from "#features/admin/breaking-news/actions/saveBreakingNewsForm.action.ts";
import {
  initialSaveBreakingNewsFormState,
  type SaveBreakingNewsField,
  type SaveBreakingNewsFormState,
} from "#features/admin/breaking-news/actions/saveBreakingNewsForm.types.ts";
import { toDatetimeLocalValue } from "#lib/time/datetimeLocal.ts";
import { FormRow } from "#components/ui/FormRow.tsx";

/** Valeur `datetime-local` → date ISO, lue à l'heure du navigateur. "" si vide. */
function toIso(value: FormDataEntryValue | null): string {
  const text = String(value ?? "");
  return text === "" ? "" : new Date(text).toISOString();
}

const fieldClass = "rounded border border-input bg-background px-2 py-1";

/**
 * Formulaire d'un flash info, en création et en édition (`initial`) : le modèle hybride, React Hook
 * Form + `useActionState` + la server action `saveBreakingNewsFormAction`.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
 *   champ, et les erreurs de champ renvoyées par le serveur y sont rangées par `setError`. Il n'a
 *   donc pas besoin de `"use no memo"`.
 * - **Les règles** viennent du schéma partagé `saveBreakingNewsSchema` (packages/contracts), que
 *   la server action applique aussi. Avant validation, les dates sont du texte (`datetime-local`) ;
 *   après, des dates (`SaveBreakingNewsInput`) : les deux types sont écrits sur `useForm`.
 * - **Les champs** passent par `FormRow` (libellé relié, aide, erreur, attributs d'accessibilité) ;
 *   chaque élément de saisie porte le `name` que `FormData` transporte jusqu'à la server action.
 * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible et convertit les
 *   dates en ISO, à l'heure de l'administrateur ; `handleSubmit` arrête l'envoi natif et valide,
 *   puis l'action n'est relancée que si tout est valide (`startTransition`). Réussite → retour à la
 *   liste.
 * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
 *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
 *
 * L'input caché `id`, présent seulement en édition, fait basculer l'action sur la mise à jour.
 */
export function BreakingNewsForm({
  initial,
  submitLabel = "Enregistrer",
}: {
  initial?: BreakingNews;
  submitLabel?: string;
}): JSX.Element {
  const router = useRouter();
  const utils = trpc.useUtils();

  const [state, formAction, isPending] = useActionState<SaveBreakingNewsFormState, FormData>(
    saveBreakingNewsFormAction,
    initialSaveBreakingNewsFormState,
  );

  // Valeurs d'entrée du schéma (du texte, ici) ; valeurs de sortie validées (des dates).
  const form = useForm<z.input<typeof saveBreakingNewsSchema>, unknown, SaveBreakingNewsInput>({
    resolver: zodResolver(saveBreakingNewsSchema),
    defaultValues: {
      title: initial?.title ?? "",
      body: initial?.body ?? "",
      href: initial?.href ?? "",
      publicationDate: toDatetimeLocalValue(initial?.publicationDate ?? null),
      expiresAt: toDatetimeLocalValue(initial?.expiresAt ?? null),
    },
    // Erreurs au premier envoi, puis corrigées à la frappe (voir le chapitre sur React Hook Form).
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const { setError } = form;

  useEffect(() => {
    if (state.status === "success") {
      // refetchType "all" : la liste n'est pas montée pendant qu'on est ici ; son cache est
      // rafraîchi AVANT la navigation, pas seulement marqué périmé.
      void utils.breakingNews.invalidate(undefined, { refetchType: "all" }).then(() => {
        router.push("/dashboard/breaking-news");
      });
      return;
    }
    if (state.status !== "error" || !state.fieldErrors) return;
    for (const [name, message] of Object.entries(state.fieldErrors)) {
      if (message) setError(name as SaveBreakingNewsField, { type: "server", message });
    }
  }, [state, utils, router, setError]);

  const errMsg = state.status === "error" && !state.fieldErrors ? state.error : null;

  return (
    <form
      action={formAction}
      onSubmit={(e) => {
        // Lu tout de suite, tant que l'évènement est disponible.
        const formData = new FormData(e.currentTarget);
        // Les dates partent en ISO, converties ici, à l'heure de l'administrateur : lue sur le
        // serveur, une valeur `datetime-local` le serait à l'heure du serveur.
        formData.set("publicationDate", toIso(formData.get("publicationDate")));
        formData.set("expiresAt", toIso(formData.get("expiresAt")));
        // handleSubmit arrête l'envoi natif, valide, et ne relance l'action que si tout est valide.
        void form.handleSubmit(() => startTransition(() => formAction(formData)))(e);
      }}
      noValidate
      className="flex max-w-2xl flex-col gap-4"
    >
      {/* Présent uniquement en édition → l'action met à jour au lieu de créer. */}
      {initial && <input type="hidden" name="id" value={initial.id} />}

      <FormRow
        control={form.control}
        name="title"
        data-tour="breaking-news.form.title"
        label="Titre"
        className="text-sm"
        renderField={(field, a11y) => (
          <input
            {...a11y}
            {...field}
            type="text"
            placeholder="Fermeture exceptionnelle, Résultats du vote…"
            className={fieldClass}
          />
        )}
      />

      <FormRow
        control={form.control}
        name="body"
        data-tour="breaking-news.form.body"
        label="Corps"
        className="text-sm"
        renderField={(field, a11y) => (
          <textarea
            {...a11y}
            {...field}
            rows={4}
            placeholder="Texte court du flash info (600 caractères max)."
            className={fieldClass}
          />
        )}
      />

      <FormRow
        control={form.control}
        name="href"
        label="Lien (optionnel)"
        description="CTA de la fiche dans la sidebar — vers un post du mur, une page du site ou un lien externe."
        className="text-sm"
        renderField={(field, a11y) => (
          <input
            {...a11y}
            {...field}
            // Le schéma prend n'importe quelle entrée (vide → null) ; le champ, lui, tient du texte.
            value={String(field.value ?? "")}
            type="text"
            placeholder="/#post-12 (interne) ou https://… (externe)"
            className={fieldClass}
          />
        )}
      />

      <FormRow
        control={form.control}
        name="publicationDate"
        data-tour="breaking-news.form.publicationDate"
        label="Date de publication"
        description="Laisser vide = brouillon (non visible publiquement). Une date future programme la publication."
        className="text-sm"
        renderField={(field, a11y) => (
          <input {...a11y} {...field} value={String(field.value ?? "")} type="datetime-local" className={fieldClass} />
        )}
      />

      <FormRow
        control={form.control}
        name="expiresAt"
        data-tour="breaking-news.form.expiresAt"
        label="Date d'expiration"
        description="Passée cette date, le flash info disparaît du ruban et de la sidebar. Laisser vide = sans expiration."
        className="text-sm"
        renderField={(field, a11y) => (
          <input {...a11y} {...field} value={String(field.value ?? "")} type="datetime-local" className={fieldClass} />
        )}
      />

      {errMsg && <p className="text-sm text-destructive">{errMsg}</p>}

      <div data-tour="breaking-news.form.submit">
        <button
          type="submit"
          disabled={isPending || state.status === "success"}
          className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50"
        >
          {isPending ? "Enregistrement…" : submitLabel}
        </button>
      </div>
    </form>
  );
}
