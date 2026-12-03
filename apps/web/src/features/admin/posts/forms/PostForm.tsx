"use client";

import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import type { Post } from "@prisma/client";

import { PageBuilder } from "#features/page-builder/index.ts";
import { finderStorageAdapter } from "#features/finder-adapters/storage/finderStorage.adapter.ts";
import { APP_ROOT } from "@akfc/config/app.ts";
import {
  Form,
  FormControl,
  FormField,
  FormItem,
  FormLabel,
  FormMessage,
} from "#components/ui/form.tsx";
import { fromDatetimeLocalValue, toDatetimeLocalValue } from "#lib/time/datetimeLocal.ts";

import {
  emptyPageContentV1,
  parsePageContentV1,
  type PageContentV1,
} from "@akfc/contracts/page/index.ts";
import {
  postFormSchema,
  type CreatePostInput,
  type PostFormValues,
} from "@akfc/contracts/posts/post.schema.ts";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Types                                                                  */
/* ─────────────────────────────────────────────────────────────────────── */

/** Ce que le formulaire remet à la page : l'entrée de `post.create`. */
export type PostFormInput = CreatePostInput;

export interface PostFormProps {
  /** Pré-remplissage en mode édition. Absent en création. */
  initial?: Post;
  /** Appelée à la soumission. */
  onSubmit: (input: PostFormInput) => Promise<void>;
  /** Libellé du bouton de soumission. Default "Enregistrer". */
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

/** Les valeurs du formulaire deviennent l'entrée du serveur : le texte du champ date devient une date. */
function toPostInput({ publicationDateValue, ...rest }: PostFormValues): PostFormInput {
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
 * Les règles viennent du schéma partagé `postFormSchema` (packages/contracts), le même que le
 * serveur applique. L'auteur n'apparaît pas : le serveur le fixe à l'utilisateur courant.
 *
 * Pas de balise `<form>` : le constructeur de pages a ses propres boutons. Le bouton appelle
 * `form.handleSubmit(...)`.
 */
export function PostForm({
  initial,
  onSubmit,
  submitLabel = "Enregistrer",
}: PostFormProps) {
  // Hors du React Compiler : ce composant lit `form.formState` (erreurs, envoi en cours), un objet
  // espion que le compilateur ne sait pas suivre ; mémorisé, le rendu ne suivrait plus les erreurs.
  "use no memo";
  const form = useForm({
    resolver: zodResolver(postFormSchema),
    defaultValues: defaultValuesFor(initial),
    // Erreurs au premier envoi, puis corrigées à la frappe.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const { errors, isSubmitting } = form.formState;

  // N'est appelée que si le schéma est respecté. Une erreur du serveur est rangée dans
  // `errors.root.server` et affichée sous le formulaire.
  const submitValid = async (values: PostFormValues) => {
    try {
      await onSubmit(toPostInput(values));
    } catch (err) {
      form.setError("root.server", {
        message: err instanceof Error ? err.message : String(err),
      });
    }
  };

  return (
    <Form {...form}>
      <div className="flex flex-col gap-6">
        {/* ── Titre et publication ────────────────────────────────────── */}
        <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4">
          <legend className="px-2 text-sm font-medium">
            Titre et publication
          </legend>

          <FormField
            control={form.control}
            name="title"
            render={({ field }) => (
              <FormItem className="gap-1">
                <FormLabel>Titre *</FormLabel>
                <FormControl>
                  <input
                    type="text"
                    {...field}
                    data-tour="posts.form.title"
                    placeholder="Reprise des cours, Résultats de la compétition…"
                    className="rounded border border-input bg-background px-2 py-1 text-sm"
                  />
                </FormControl>
                <FormMessage />
              </FormItem>
            )}
          />

          <FormField
            control={form.control}
            name="publicationDateValue"
            render={({ field }) => (
              <FormItem className="gap-1" data-tour="posts.form.publicationDate">
                <FormLabel>Date de publication</FormLabel>
                <FormControl>
                  <input
                    type="datetime-local"
                    {...field}
                    className="rounded border border-input bg-background px-2 py-1 text-sm"
                  />
                </FormControl>
                <span className="text-xs text-muted-foreground">
                  Laisser vide = brouillon (non visible publiquement). Une date
                  future programme la publication.
                </span>
                <FormMessage />
              </FormItem>
            )}
          />
        </fieldset>

        {/* ── Contenu (PageBuilder) ───────────────────────────────────── */}
        <fieldset className="rounded-lg border border-border p-4" data-tour="posts.form.content">
          <legend className="px-2 text-sm font-medium">
            Contenu (PageBuilder)
          </legend>
          <p className="mb-3 text-xs text-muted-foreground">
            Le corps de l&apos;article : texte, images, documents. Format riche.
          </p>
          <FormField
            control={form.control}
            name="content"
            render={({ field }) => (
              <PageBuilder
                // Le schéma décrit le contenu « en entrée » (des champs à valeur par défaut encore
                // facultatifs) ; ici la valeur vient toujours du constructeur, donc complète.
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

        {/* ── Action ──────────────────────────────────────────────────── */}
        {errors.root?.server && (
          <pre className="whitespace-pre-wrap rounded-md border border-destructive/40 bg-destructive/5 p-3 text-sm text-destructive">
            {errors.root.server.message}
          </pre>
        )}

        <div className="flex justify-end">
          <button
            type="button"
            onClick={form.handleSubmit(submitValid)}
            disabled={isSubmitting}
            data-tour="posts.form.submit"
            className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50"
          >
            {isSubmitting ? "Enregistrement…" : submitLabel}
          </button>
        </div>
      </div>
    </Form>
  );
}
