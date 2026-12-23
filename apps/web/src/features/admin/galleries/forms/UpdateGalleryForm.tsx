"use client";

import { useForm, useWatch, Controller } from "react-hook-form";
import { useRouter } from "next/navigation";
import { JSX, startTransition, useActionState, useEffect, useRef } from "react";
import { zodResolver } from "@hookform/resolvers/zod";
import type { z } from "zod";
import type { Gallery } from "@prisma/client";

import {
  updateGalleryFormAction,
  type UpdateGalleryFormState,
} from "#features/admin/galleries/actions/updateGalleryForm.action.ts";
import { updateGalleryFormSchema } from "@akfc/contracts/forms/updateGalleryForm.schema.ts";
import { FormRow } from "#components/ui/FormRow.tsx";
import { Button } from "#components/ui/Button.tsx";
import { Input } from "#components/ui/Input.tsx";
import { trpc } from "#core/trpc/trpcClient.ts";
import { useAutoSlug } from "#features/admin/common/hooks/useAutoSlug.ts";
import { VisibilityChoice } from "#features/admin/galleries/components/VisibilityChoice.tsx";

/** Date → valeur input type="date" (YYYY-MM-DD, locale). "" si null. */
function toDateInputValue(d: Date | null): string {
  if (!d) return "";
  const dt = new Date(d);
  const pad = (n: number) => String(n).padStart(2, "0");
  return `${dt.getFullYear()}-${pad(dt.getMonth() + 1)}-${pad(dt.getDate())}`;
}

/** Les champs saisis, seuls validés dans le navigateur : tout le schéma, sauf l'`id` de l'input caché. */
const enteredFieldsSchema = updateGalleryFormSchema.omit({ id: true });

/** Les facettes, cumulables : `""` = aucune, sinon l'id en texte (valeur du `<select>`). */
type FacetName = "disciplineId" | "categoryId" | "seminarId" | "eventId" | "originId";

interface UpdateGalleryFormProps {
  gallery: Gallery;
}

/**
 * Édition des métadonnées d'une galerie, pré-remplie depuis `gallery` : le modèle hybride, React
 * Hook Form + `useActionState` + la server action `updateGalleryFormAction`. Les images se gèrent
 * à part, sur la fiche de la galerie.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
 *   champ. Il n'a donc pas besoin de `"use no memo"`. Il s'abonne par `useWatch` à la catégorie et
 *   aux facettes Stage et Évènement, qui décident des facettes affichées.
 * - **Les règles** viennent du schéma partagé `updateGalleryFormSchema` (packages/contracts). Dans
 *   le navigateur, on valide tous les champs saisis ; la server action valide le schéma complet,
 *   `id` compris.
 * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
 *   erreur et ses attributs d'accessibilité). Chaque élément de saisie porte le `name` du champ :
 *   c'est lui que `FormData` transporte jusqu'à la server action. La visibilité, deux boutons radio,
 *   est un groupe nommé par sa légende, branché par un `Controller` seul.
 * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
 *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
 *   (`startTransition`). La réponse de l'action (`state`) dit le succès ou l'erreur du serveur.
 * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. Les autres boutons
 *   déclarent `type="button"`. `noValidate` : la validation est celle du schéma, affichée sous
 *   chaque champ ; le navigateur n'y ajoute pas ses propres bulles.
 *
 * Le slug est indépendant d'emblée (édition) ; « régénérer » le recalcule depuis le titre et le
 * refait suivre (`useAutoSlug`).
 */
export function UpdateGalleryForm({ gallery }: UpdateGalleryFormProps): JSX.Element {
  const router = useRouter();
  // Resolver client : on ne valide que les champs saisis (l'`id` vient de l'input caché).
  const form = useForm<z.input<typeof enteredFieldsSchema>>({
    resolver: zodResolver(enteredFieldsSchema),
    defaultValues: {
      title: gallery.title,
      slug: gallery.slug,
      visibility: gallery.visibility,
      sortOrder: gallery.sortOrder,
      date: toDateInputValue(gallery.date),
      disciplineId:
        gallery.disciplineId != null ? String(gallery.disciplineId) : "",
      categoryId: gallery.categoryId != null ? String(gallery.categoryId) : "",
      seminarId: gallery.seminarId != null ? String(gallery.seminarId) : "",
      eventId: gallery.eventId != null ? String(gallery.eventId) : "",
      originId: gallery.originId != null ? String(gallery.originId) : "",
    },
    // Erreurs au premier envoi, puis corrigées à la frappe ; pas en quittant le champ (onBlur) :
    // le message disparaîtrait au moment du clic, le bouton bougerait et le clic tomberait à côté.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const autoSlug = useAutoSlug(form, "title", "slug", true);

  const [state, formAction, isPending] = useActionState<
    UpdateGalleryFormState,
    FormData
  >(updateGalleryFormAction, {} as UpdateGalleryFormState);

  const utils = trpc.useUtils();

  // Options des facettes (cumulables) — les getAll publics suffisent.
  // Limite v1 assumée : stages/events listés = publiés uniquement.
  const { data: disciplines } = trpc.discipline.getAll.useQuery();
  const { data: categories } = trpc.category.getAll.useQuery();
  const { data: stages } = trpc.seminar.getAll.useQuery();
  const { data: events } = trpc.event.getAll.useQuery();
  const { data: origins } = trpc.origin.getAll.useQuery();

  // Catégorie sélectionnée → sa clé (jamais son libellé). Pilote l'affichage de Stage / Évènement.
  // useWatch plutôt que form.watch : `watch` renvoie des valeurs que le React Compiler ne sait pas
  // mémoïser (règle react-hooks/incompatible-library), ce qui le faisait renoncer à optimiser tout
  // le composant. useWatch est l'abonnement prévu pour cela.
  const selectedCategoryId = useWatch({ control: form.control, name: "categoryId" });
  const watchedSeminarId = useWatch({ control: form.control, name: "seminarId" });
  const watchedEventId = useWatch({ control: form.control, name: "eventId" });
  const selectedCategoryKey = (categories ?? []).find(
    (c) => String(c.id) === selectedCategoryId,
  )?.key;
  // On affiche la facette si la catégorie la justifie OU si une valeur est
  // déjà renseignée (galerie existante) — pour ne pas masquer/effacer une
  // donnée au simple affichage. Un changement de catégorie vers une valeur
  // non concernée réinitialise ensuite le champ (useEffect ci-dessous).
  const showStage =
    selectedCategoryKey === "seminar" ||
    Boolean(watchedSeminarId);
  const showEvent =
    selectedCategoryKey === "event" ||
    Boolean(watchedEventId);

  // Reset d'une facette quand la catégorie ne la justifie plus. On IGNORE le
  // montage initial (première valeur de categoryId) pour ne pas effacer une
  // donnée existante d'une galerie dont la catégorie serait incohérente ;
  // le reset ne s'applique qu'à un changement de catégorie par l'admin.
  const initialCategoryRef = useRef<string | null>(null);
  useEffect(() => {
    if (initialCategoryRef.current === null) {
      initialCategoryRef.current = selectedCategoryId;
      return;
    }
    if (selectedCategoryId === initialCategoryRef.current) return;
    if (
      selectedCategoryKey !== "seminar" &&
      form.getValues("seminarId")
    ) {
      form.setValue("seminarId", "");
    }
    if (
      selectedCategoryKey !== "event" &&
      form.getValues("eventId")
    ) {
      form.setValue("eventId", "");
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, [selectedCategoryId, selectedCategoryKey]);

  useEffect(() => {
    if (state.success) {
      void utils.gallery.getById.invalidate();
      void utils.gallery.getAll.invalidate();
    }
  }, [state.success, utils]);

  const facetField = <T extends { id: number }>(
    name: FacetName,
    label: string,
    options: T[] | undefined,
    display: (o: T) => string,
  ) => (
    <FormRow
      control={form.control}
      name={name}
      label={label}
      renderField={(field, a11y) => (
        <select
          {...a11y}
          {...field}
          className="w-full rounded border border-input bg-background px-2 py-1"
        >
          <option value="">— Aucun(e) —</option>
          {(options ?? []).map((o) => (
            <option key={o.id} value={o.id}>
              {display(o)}
            </option>
          ))}
        </select>
      )}
    />
  );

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
      className="space-y-4 w-80"
    >
      <input type="hidden" name="id" value={gallery.id} />

      <FormRow
        control={form.control}
        name="title"
        label="Titre"
        renderField={(field, a11y) => (
          <Input
            {...a11y}
            {...field}
            type="text"
            onChange={(e) => {
              field.onChange(e);
              autoSlug.onSourceChange(e.target.value);
            }}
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

      {/* Deux boutons radio : un groupe, nommé par sa légende, branché par un `Controller` seul. */}
      <Controller
        control={form.control}
        name="visibility"
        render={({ field }) => (
          <fieldset className="grid gap-1">
            <legend className="mb-1 text-sm font-medium">Visibilité</legend>
            <VisibilityChoice name={field.name} value={field.value} onChange={field.onChange} onBlur={field.onBlur} />
          </fieldset>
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
          />
        )}
      />

      <FormRow
        control={form.control}
        name="date"
        label="Date de la galerie"
        renderField={(field, a11y) => <Input {...a11y} {...field} type="date" />}
      />

      {/* Facettes cumulables — "" = aucune ; l'action convertit en null. */}
      {facetField("disciplineId", "Discipline", disciplines, (d) => d.name)}
      {facetField("categoryId", "Catégorie", categories, (c) => c.type)}
      {showStage && facetField("seminarId", "Stage", stages, (s) => s.label)}
      {showEvent && facetField("eventId", "Évènement", events, (e) => e.label)}
      {facetField("originId", "Origine", origins, (o) => o.name)}

      {state.error && <p className="text-destructive">{state.error}</p>}

      <div className="flex gap-3.5 justify-end">
        <Button type="button" onClick={() => router.push(`/dashboard/galleries/${gallery.id}`)}>
          Annuler
        </Button>
        <Button type="submit" disabled={isPending}>
          {isPending ? "Mise à jour..." : "Mettre à jour"}
        </Button>
      </div>
    </form>
  );
}
