"use client";

import { Controller, useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import type { Post } from "@prisma/client";

import { PageBuilder } from "#features/page-builder/index.ts";
import { finderStorageAdapter } from "#features/finder-adapters/storage/finderStorage.adapter.ts";
import { APP_ROOT } from "@akfc/config/app.ts";
import { FormRow } from "#components/ui/FormRow.tsx";
import { fromDatetimeLocalValue, toDatetimeLocalValue } from "#lib/time/datetimeLocal.ts";

import {
  emptyPageContentV1,
  parsePageContentV1,
  type PageContentV1,
} from "@akfc/contracts/page/index.ts";
import {
  postFormSchema,
  type PostInput,
  type PostFormValues,
} from "@akfc/contracts/posts/post.schema.ts";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Types                                                                  */
/* ─────────────────────────────────────────────────────────────────────── */

export interface PostFormProps {
  /** Pré-remplissage en mode édition. Absent en création. */
  initial?: Post;
  /**
   * Fournie par la page : reçoit l'entrée du serveur (`PostInput`) et appelle la mutation tRPC,
   * `create` en création, `update` en édition. Le formulaire ne sait pas lequel des deux.
   */
  onSubmit: (input: PostInput) => Promise<void>;
  /** Libellé du bouton d'envoi. Par défaut : « Enregistrer ». */
  submitLabel?: string;
}

/** Les valeurs de départ : celles de l'actualité en édition, sinon un brouillon vide. */
function defaultValuesFor(initial?: Post): PostFormValues {
  return {
    title: initial?.title ?? "",
    publicationDateValue: toDatetimeLocalValue(initial?.publicationDate ?? null),
    // Un contenu invalide ou ancien en base devient un contenu vide plutôt que de casser le formulaire.
    content: initial ? parsePageContentV1(initial.content) : emptyPageContentV1(),
  };
}

/**
 * Les valeurs du formulaire deviennent l'entrée du serveur : le texte du champ date devient une date.
 *
 * Le trajet des valeurs :
 *   le magasin de React Hook Form (avant validation)
 *     → validation par `postFormSchema` → `PostFormValues` (reçu par `submitValid`)
 *     → `toPostInput` → `PostInput` (envoyé au serveur par `onSubmit`)
 */
function toPostInput({ publicationDateValue, ...rest }: PostFormValues): PostInput {
  return { ...rest, publicationDate: fromDatetimeLocalValue(publicationDateValue) };
}

/* ─────────────────────────────────────────────────────────────────────── */
/*  Composant                                                              */
/* ─────────────────────────────────────────────────────────────────────── */

/**
 * Formulaire d'une actualité (`Post`) : React Hook Form + mutation tRPC, sur le modèle du
 * formulaire des cours.
 *
 *   1. **Titre et publication** — titre + date de publication (vide = brouillon, future = programmée)
 *   2. **Contenu** — un constructeur de pages
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React : taper ne relance pas de rendu. Le composant ne refait son rendu que pour ce à quoi il
 *   est abonné : `errors` et `isSubmitting` (lus dans `formState`).
 * - **Les règles** viennent du schéma partagé `postFormSchema` (packages/contracts) : les mêmes
 *   que le serveur applique à l'entrée de `post.create`. `zodResolver` les branche sur le
 *   formulaire ; chaque erreur s'affiche sous son champ (`FormRow`).
 * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
 *   aide, son erreur et ses attributs d'accessibilité). Chaque champ étale `a11y` sur son élément de
 *   saisie. Le contenu, un groupe de blocs, est branché par un `Controller` seul.
 * - **L'envoi** passe par la page, qui appelle la mutation tRPC (`onSubmit`). Pas de server
 *   action ici : le contenu du constructeur de pages est un objet, qu'un `FormData` ne sait pas
 *   transporter. L'auteur n'apparaît pas : le serveur le fixe à l'utilisateur courant.
 * - **Un vrai `<form>`.** Il s'envoie par son bouton `type="submit"` ou par la touche Entrée dans un
 *   champ, et les lecteurs d'écran le reconnaissent comme formulaire. Les boutons du constructeur de
 *   pages déclarent `type="button"` : ils ne l'envoient pas (règle ESLint `react/button-has-type`).
 *   `noValidate` : la validation est celle du schéma, affichée sous chaque champ ; le navigateur
 *   n'y ajoute pas ses propres bulles.
 */
export function PostForm({
  initial,
  onSubmit,
  submitLabel = "Enregistrer",
}: PostFormProps) {
  // Hors du React Compiler. Ce composant lit `form.formState` (erreurs, envoi en cours), un objet
  // espion : React Hook Form le modifie en place, et le lire y abonne le composant. Le compilateur
  // suppose l'inverse (un changement crée un nouvel objet, une lecture ne fait rien) : mémorisé, le
  // rendu resservirait d'anciennes valeurs. Les abonnements, eux, continuent de fonctionner.
  "use no memo";

  // React Hook Form : valeurs, erreurs, envoi en cours, validation par le schéma partagé.
  // Ses types sont déduits du résolveur : les valeurs avant validation (le magasin, `field.value`)
  // et après validation (`PostFormValues`, reçu par `submitValid`).
  const form = useForm({
    resolver: zodResolver(postFormSchema),
    defaultValues: defaultValuesFor(initial),
    // Erreurs au premier envoi, puis corrigées à la frappe.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  // Lire ces deux propriétés y abonne le composant : parmi tout `formState`, seuls leurs changements
  // relancent son rendu.
  const { errors, isSubmitting } = form.formState;

  // N'est appelée que si le schéma est respecté. Une erreur du serveur (droits, réseau…)
  // est rangée dans `errors.root.server` et affichée sous le formulaire.
  const submitValid = async (values: PostFormValues): Promise<void> => {
    try {
      await onSubmit(toPostInput(values));
    } catch (err) {
      form.setError("root.server", {
        message: err instanceof Error ? err.message : String(err),
      });
    }
  };

  return (
    <form onSubmit={form.handleSubmit(submitValid)} noValidate className="flex flex-col gap-6">
      {/* ── Titre et publication ─────────────────────────────────────── */}
      <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4">
        <legend className="px-2 text-sm font-medium">Titre et publication</legend>

        <FormRow
          control={form.control}
          name="title"
          label="Titre *"
          renderField={(field, a11y) => (
            <input
              {...a11y}
              type="text"
              {...field}
              data-tour="posts.form.title"
              placeholder="Reprise des cours, Résultats de la compétition…"
              className="rounded border border-input bg-background px-2 py-1 text-sm"
            />
          )}
        />

        <FormRow
          control={form.control}
          name="publicationDateValue"
          label="Date de publication"
          description="Laisser vide = brouillon (non visible publiquement). Une date future programme la publication."
          renderField={(field, a11y) => (
            <input
              {...a11y}
              type="datetime-local"
              {...field}
              data-tour="posts.form.publicationDate"
              className="rounded border border-input bg-background px-2 py-1 text-sm"
            />
          )}
        />
      </fieldset>

      {/* ── Contenu (PageBuilder) ────────────────────────────────────── */}
      <fieldset className="rounded-lg border border-border p-4" data-tour="posts.form.content">
        <legend className="px-2 text-sm font-medium">Contenu (PageBuilder)</legend>
        <p className="mb-3 text-xs text-muted-foreground">
          Le corps de l&apos;article : texte, images, documents. Format riche.
        </p>
        <Controller
          control={form.control}
          name="content"
          render={({ field }) => (
            <PageBuilder
              // `field.value` est typé avant validation : des champs à valeur par défaut (le `layout`
              // d'une galerie) y sont encore facultatifs. Ici, la valeur vient toujours du
              // constructeur, donc complète.
              value={field.value as PageContentV1}
              onChange={field.onChange}
              adapter={finderStorageAdapter}
              appRoot={APP_ROOT}
            />
          )}
        />
        {/* Les erreurs du contenu portent sur un bloc précis (content.blocks.2…), pas sur le champ entier. */}
        {errors.content && (
          <p className="mt-2 text-sm text-destructive">Le contenu de la page contient un bloc invalide.</p>
        )}
      </fieldset>

      {/* ── Action ────────────────────────────────────────────────────── */}
      {errors.root?.server && (
        <pre className="whitespace-pre-wrap rounded-md border border-destructive/40 bg-destructive/5 p-3 text-sm text-destructive">
          {errors.root.server.message}
        </pre>
      )}

      <div className="flex justify-end">
        <button
          type="submit"
          disabled={isSubmitting}
          data-tour="posts.form.submit"
          className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50"
        >
          {isSubmitting ? "Enregistrement…" : submitLabel}
        </button>
      </div>
    </form>
  );
}
