"use client";

import { useForm, useWatch, Controller } from "react-hook-form";
import { JSX, startTransition, useActionState, useEffect, useState } from "react";
import { useRouter } from "next/navigation";
import { zodResolver } from "@hookform/resolvers/zod";
import type { z } from "zod";

import {
  createGalleryFormAction,
  type CreateGalleryFormState,
} from "#features/admin/galleries/actions/createGalleryForm.action.ts";
import { createGalleryFormSchema } from "@akfc/contracts/forms/createGalleryForm.schema.ts";
import { galleryDestinations } from "@akfc/contracts/legal/mediaPeople.ts";
import { FormRow } from "#components/ui/FormRow.tsx";
import { Button } from "#components/ui/Button.tsx";
import { Input } from "#components/ui/Input.tsx";
import { trpc } from "#core/trpc/trpcClient.ts";
import { useAutoSlug } from "#features/admin/common/hooks/useAutoSlug.ts";
import { MediaItemsEditor } from "#features/admin/galleries/components/MediaItemsEditor.tsx";
import { VisibilityChoice } from "#features/admin/galleries/components/VisibilityChoice.tsx";
import { SuccessRedirect } from "#features/admin/common/components/SuccessRedirect.tsx";

/** Les facettes, cumulables : `""` = aucune, sinon l'id en texte (valeur du `<select>`). */
type FacetName = "disciplineId" | "categoryId" | "seminarId" | "eventId" | "originId";

/**
 * Création d'une galerie en une étape, métadonnées et images : le modèle hybride, React Hook Form
 * + `useActionState` + la server action `createGalleryFormAction`.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
 *   champ. Il n'a donc pas besoin de `"use no memo"`. Il s'abonne par `useWatch` à la catégorie
 *   (qui décide des facettes affichées), à la visibilité et au slug (que le tableau des images
 *   confronte au droit à l'image).
 * - **Les règles** viennent du schéma partagé `createGalleryFormSchema` (packages/contracts), que
 *   la server action applique aussi. Les images choisies, un état local (`mediaIds`), partent dans
 *   l'input caché `items`, que l'action valide à part.
 * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
 *   erreur et ses attributs d'accessibilité). Chaque élément de saisie porte le `name` du champ :
 *   c'est lui que `FormData` transporte jusqu'à la server action. La visibilité, deux boutons radio,
 *   est un groupe nommé par sa légende, branché par un `Controller` seul.
 * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
 *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
 *   (`startTransition`). L'action crée la galerie et ses images en une transaction.
 * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. Les autres boutons
 *   déclarent `type="button"`. `noValidate` : la validation est celle du schéma, affichée sous
 *   chaque champ ; le navigateur n'y ajoute pas ses propres bulles.
 *
 * Le slug suit le titre tant que l'administrateur n'y a pas touché (`useAutoSlug`).
 */
export function CreateGalleryForm(): JSX.Element {
  const router = useRouter();
  const form = useForm<z.input<typeof createGalleryFormSchema>>({
    resolver: zodResolver(createGalleryFormSchema),
    defaultValues: {
      title: "",
      slug: "",
      visibility: "PUBLIC",
      sortOrder: 0,
      date: "",
      disciplineId: "",
      categoryId: "",
      seminarId: "",
      eventId: "",
      originId: "",
    },
    // Erreurs au premier envoi, puis corrigées à la frappe ; pas en quittant le champ (onBlur) :
    // le message disparaîtrait au moment du clic, le bouton bougerait et le clic tomberait à côté.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const autoSlug = useAutoSlug(form, "title", "slug", false);

  const [mediaIds, setMediaIds] = useState<string[]>([]);

  const utils = trpc.useUtils();

  // Options des facettes (cumulables) — les getAll publics suffisent.
  // Limite v1 assumée : stages/events listés = publiés uniquement.
  const { data: disciplines } = trpc.discipline.getAll.useQuery();
  const { data: categories } = trpc.category.getAll.useQuery();
  const { data: stages } = trpc.seminar.getAll.useQuery();
  const { data: events } = trpc.event.getAll.useQuery();
  const { data: origins } = trpc.origin.getAll.useQuery();
  const [state, formAction, isPending] = useActionState<
    CreateGalleryFormState,
    FormData
  >(createGalleryFormAction, {} as CreateGalleryFormState);

  // Catégorie sélectionnée → son `type`, qui pilote l'affichage conditionnel
  // des facettes Stage / Event.
  // useWatch plutôt que form.watch : `watch` renvoie des valeurs que le React Compiler ne sait pas
  // mémoïser (règle react-hooks/incompatible-library), ce qui le faisait renoncer à optimiser tout
  // le composant. useWatch est l'abonnement prévu pour cela.
  const selectedCategoryId = useWatch({ control: form.control, name: "categoryId" });
  // Destination de la future galerie : le tableau des images la confronte au droit à l'image.
  const visibility = useWatch({ control: form.control, name: "visibility" });
  const slug = useWatch({ control: form.control, name: "slug" });
  // La catégorie choisie se reconnaît à sa clé, jamais à son libellé (renommable).
  const selectedCategoryKey = (categories ?? []).find(
    (c) => String(c.id) === selectedCategoryId,
  )?.key;
  const showStage = selectedCategoryKey === "seminar";
  const showEvent = selectedCategoryKey === "event";

  // Quand une facette conditionnelle disparaît (changement de catégorie), on
  // réinitialise sa valeur — sinon on soumettrait un id fantôme incohérent
  // avec la catégorie choisie.
  useEffect(() => {
    if (!showStage && form.getValues("seminarId")) {
      form.setValue("seminarId", "");
    }
    if (!showEvent && form.getValues("eventId")) {
      form.setValue("eventId", "");
    }
  }, [showStage, showEvent, form]);

  // Rafraîchit la liste des galeries après une création réussie (la query
  // tRPC ne sait rien de la server action → il faut l'invalider).
  useEffect(() => {
    if (state.success) {
      void utils.gallery.getAll.invalidate();
    }
  }, [state.success, utils]);

  // Au succès, on redirige vers la fiche de la nouvelle galerie (countdown
  // 3 s ou clic « OK ») — cohérent avec les autres créations.
  if (state.success && state.galleryId != null) {
    return (
      <SuccessRedirect
        target={`/dashboard/galleries/${state.galleryId}`}
        message="Galerie créée."
      />
    );
  }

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
      className="space-y-4 w-full max-w-2xl"
    >
      <FormRow
        control={form.control}
        name="title"
        label="Titre"
        renderField={(field, a11y) => (
          <Input
            {...a11y}
            {...field}
            type="text"
            placeholder="Carousel d'accueil…"
            onChange={(e) => {
              field.onChange(e);
              autoSlug.onSourceChange(e.target.value);
            }}
            data-tour="galleries.form.title"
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
          <fieldset className="grid gap-1" data-tour="galleries.form.visibility">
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

      {/* Facettes cumulables — "" = aucune ; l'action convertit en null.
          Stage et Évènement ne s'affichent que si la catégorie choisie le
          justifie (clé `seminar` ou `event`). */}
      <div className="space-y-4" data-tour="galleries.form.facets">
        {facetField("disciplineId", "Discipline", disciplines, (d) => d.name)}
        {facetField("categoryId", "Catégorie", categories, (c) => c.type)}
        {showStage && facetField("seminarId", "Stage", stages, (s) => s.label)}
        {showEvent && facetField("eventId", "Évènement", events, (e) => e.label)}
        {facetField("originId", "Origine", origins, (o) => o.name)}
      </div>

      {/* Images — état local envoyé via l'input caché `items` */}
      <div data-tour="galleries.form.images">
        <input type="hidden" name="items" value={JSON.stringify(mediaIds)} />
        <MediaItemsEditor
          value={mediaIds}
          onChange={setMediaIds}
          destinations={galleryDestinations({ slug: slug ?? "", visibility: visibility ?? "PUBLIC" })}
        />
      </div>

      {state.error && <p className="text-destructive">{state.error}</p>}

      <div className="flex gap-3.5 justify-end" data-tour="galleries.form.submit">
        <Button type="button" onClick={() => router.push("/dashboard/galleries")}>
          Annuler
        </Button>
        <Button type="submit" disabled={isPending} data-tour="galleries.form.create">
          {isPending ? "Création..." : "Créer"}
        </Button>
      </div>
    </form>
  );
}
