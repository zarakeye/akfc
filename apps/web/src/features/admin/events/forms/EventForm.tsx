"use client";

import { useId, useState, type FormEvent } from "react";
import { Controller, FormProvider, useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import type { Event } from "@prisma/client";

import { AUDIENCE_VALUES, type AudienceValue } from "@akfc/contracts/shared/audience.ts";
import { AUDIENCE_LABELS, optionsOf } from "#lib/format/index.ts";
import { fromDatetimeLocalValue, toDatetimeLocalValue } from "#lib/time/datetimeLocal.ts";

import { PageBuilder } from "#features/page-builder/index.ts";
import { SummaryFormFields, useSummaryLimitCheck } from "#features/admin/common/SummaryFormFields.tsx";
import { useAutoSlug } from "#features/admin/common/hooks/useAutoSlug.ts";
import { finderStorageAdapter } from "#features/finder-adapters/storage/finderStorage.adapter.ts";
import { APP_ROOT } from "@akfc/config/app.ts";
import { FormRow } from "#components/ui/FormRow.tsx";

import { trpc } from "#core/trpc/trpcClient.ts";
import { OriginSelect } from "#features/admin/common/components/OriginSelect.tsx";
import { InstructorSelect } from "#features/admin/common/components/InstructorSelect.tsx";

import {
  emptyPageContentV1,
  parsePageContentV1,
  type PageContentV1,
} from "@akfc/contracts/page/index.ts";
import {
  eventFormSchema,
  type EventInput,
  type EventFormValues,
} from "@akfc/contracts/events/event.schema.ts";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Types                                                                  */
/* ─────────────────────────────────────────────────────────────────────── */

export interface EventFormProps {
  /**
   * Pré-remplissage en mode édition. Absent en création.
   * `disciplineLinks` vient de `event.getByIdAdmin` (0..N disciplines).
   */
  initial?: Event & {
    disciplineLinks?: { disciplineId: number }[];
  };
  /**
   * Fournie par la page : reçoit l'entrée du serveur (`EventInput`) et appelle la mutation tRPC,
   * `create` en création, `update` en édition. Le formulaire ne sait pas lequel des deux.
   */
  onSubmit: (input: EventInput) => Promise<void>;
  /** Libellé du bouton d'envoi. Par défaut : « Enregistrer ». */
  submitLabel?: string;
}

/* ─────────────────────────────────────────────────────────────────────── */
/*  Constantes & helpers                                                   */
/* ─────────────────────────────────────────────────────────────────────── */

const AUDIENCES = optionsOf(AUDIENCE_VALUES, AUDIENCE_LABELS);

/** Les valeurs de départ : celles de l'événement en édition, sinon un brouillon vide. */
function defaultValuesFor(initial?: EventFormProps["initial"]): EventFormValues {
  return {
    label: initial?.label ?? "",
    slug: initial?.slug ?? "",
    audience: initial?.audience ?? "ALL_AGES",
    // "" = aucun organisateur choisi : le schéma le refuse avec son message.
    organizerId: initial?.organizerId ?? "",
    publicationDateValue: toDatetimeLocalValue(initial?.publicationDate ?? null),
    // 0..N disciplines enseignées, depuis la jointure (seule vérité).
    disciplineIds: initial?.disciplineLinks?.map((l) => l.disciplineId) ?? [],
    externalDisciplineLabels: initial?.externalDisciplineLabels ?? [],
    originId: initial?.originId ?? null,
    // Un contenu invalide ou ancien en base devient un contenu vide plutôt que de casser le formulaire.
    content: initial ? parsePageContentV1(initial.content) : emptyPageContentV1(),
    summary: initial ? parsePageContentV1(initial.summary) : emptyPageContentV1(),
    summaryMediaId: initial?.summaryMediaId ?? null,
  };
}

/**
 * Les valeurs du formulaire deviennent l'entrée du serveur : le texte du champ date devient une date.
 *
 * Le trajet des valeurs :
 *   le magasin de React Hook Form (avant validation)
 *     → validation par `eventFormSchema` → `EventFormValues` (reçu par `submitValid`)
 *     → `toEventInput` → `EventInput` (envoyé au serveur par `onSubmit`)
 */
function toEventInput({ publicationDateValue, ...rest }: EventFormValues): EventInput {
  return { ...rest, publicationDate: fromDatetimeLocalValue(publicationDateValue) };
}

const inputClass = "rounded border border-input bg-background px-2 py-1 text-sm";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Composant                                                              */
/* ─────────────────────────────────────────────────────────────────────── */

/**
 * Formulaire d'un évènement (`Event`) : React Hook Form + mutation tRPC, sur le modèle du
 * formulaire des cours.
 *
 *   1. **Identité et publication** — label, slug, public, organisateur, date de publication
 *      (vide = brouillon, future = programmée)
 *   2. **Rattachement** — au moins un des trois (discipline du club, discipline extérieure,
 *      origine) : la règle `hasAttachment` du schéma partagé, la même que le serveur
 *   3. **Contenu** — un constructeur de pages, et la présentation synthétique de l'agenda
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React : taper ne relance pas de rendu. Le composant ne refait son rendu que pour ce à quoi il
 *   est abonné : `errors` et `isSubmitting` (lus dans `formState`).
 * - **Les règles** viennent du schéma partagé `eventFormSchema` (packages/contracts) : les mêmes
 *   que le serveur applique à l'entrée de `event.create`. `zodResolver` les branche sur le
 *   formulaire ; chaque erreur s'affiche sous son champ (`FormRow`).
 * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
 *   aide, son erreur et ses attributs d'accessibilité). Chaque champ étale `a11y` sur son élément de
 *   saisie. Les groupes (les disciplines à cocher, le contenu) sont branchés par un `Controller`
 *   seul ; la présentation synthétique, bloc partagé, retrouve le formulaire par `FormProvider`.
 * - **L'envoi** passe par la page, qui appelle la mutation tRPC (`onSubmit`). Pas de server
 *   action ici : le contenu du constructeur de pages est un objet, qu'un `FormData` ne sait pas
 *   transporter.
 * - **Un vrai `<form>`.** Il s'envoie par son bouton `type="submit"` ou par la touche Entrée dans un
 *   champ, et les lecteurs d'écran le reconnaissent comme formulaire. Les autres boutons déclarent
 *   `type="button"` : ils ne l'envoient pas (règle ESLint `react/button-has-type`). `noValidate` :
 *   la validation est celle du schéma, affichée sous chaque champ ; le navigateur n'y ajoute pas ses
 *   propres bulles.
 *
 * Le slug suit le label tant que l'administrateur n'y a pas touché (`useAutoSlug`), puis devient
 * indépendant : stable au renommage. Il alimente `/evenements/[slug]`. L'organisateur se choisit
 * parmi les instructeurs (`InstructorSelect`).
 */
export function EventForm({
  initial,
  onSubmit,
  submitLabel = "Enregistrer",
}: EventFormProps) {
  // Hors du React Compiler. Ce composant lit `form.formState` (erreurs, envoi en cours), un objet
  // espion : React Hook Form le modifie en place, et le lire y abonne le composant. Le compilateur
  // suppose l'inverse (un changement crée un nouvel objet, une lecture ne fait rien) : mémorisé, le
  // rendu resservirait d'anciennes valeurs. Les abonnements, eux, continuent de fonctionner.
  "use no memo";

  // React Hook Form : valeurs, erreurs, envoi en cours, validation par le schéma partagé.
  // Ses types sont déduits du résolveur : les valeurs avant validation (le magasin, `field.value`)
  // et après validation (`EventFormValues`, reçu par `submitValid`).
  const form = useForm({
    resolver: zodResolver(eventFormSchema),
    defaultValues: defaultValuesFor(initial),
    // Erreurs au premier envoi, puis corrigées à la frappe.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  // Lire ces deux propriétés y abonne le composant : parmi tout `formState`, seuls leurs changements
  // relancent son rendu.
  const { errors, isSubmitting } = form.formState;
  const autoSlug = useAutoSlug(form, "label", "slug", !!initial);

  const disciplinesHelpId = useId();
  const disciplinesQuery = trpc.discipline.getAll.useQuery();
  const allDisciplines = disciplinesQuery.data ?? [];

  // Le libellé en cours de saisie, avant « Ajouter » : un état de l'interface, pas une valeur.
  const [labelDraft, setLabelDraft] = useState("");
  const addDraftLabel = () => {
    const value = labelDraft.trim();
    if (!value) return;
    const labels = form.getValues("externalDisciplineLabels");
    if (!labels.includes(value)) {
      form.setValue("externalDisciplineLabels", [...labels, value], {
        shouldValidate: form.formState.isSubmitted,
      });
    }
    setLabelDraft("");
  };

  const summaryTooLong = useSummaryLimitCheck("le contenu complet");

  // N'est appelée que si le schéma est respecté. Une erreur du serveur (slug déjà pris, droits…)
  // est rangée dans `errors.root.server` et affichée sous le formulaire.
  const submitValid = async (values: EventFormValues): Promise<void> => {
    // La limite du résumé est un réglage du site, lu au chargement : pas une règle du schéma.
    const tooLong = summaryTooLong(values.summary as PageContentV1);
    if (tooLong) {
      form.setError("summary", { message: tooLong });
      return;
    }
    try {
      await onSubmit(toEventInput(values));
    } catch (err) {
      form.setError("root.server", {
        message: err instanceof Error ? err.message : String(err),
      });
    }
  };

  const submit = (event: FormEvent<HTMLFormElement>) => {
    // Un libellé encore dans le champ de saisie (pas « Ajouté ») compte quand même : ne pas perdre
    // silencieusement ce qui est tapé. Il rejoint la liste AVANT la validation.
    addDraftLabel();
    void form.handleSubmit(submitValid)(event);
  };

  return (
    // `FormProvider` : pour la présentation synthétique seule, qui y retrouve le formulaire.
    <FormProvider {...form}>
      <form onSubmit={submit} noValidate className="flex flex-col gap-6">
        {/* ── Identité et publication ─────────────────────────────────── */}
        <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="events.form.identity">
          <legend className="px-2 text-sm font-medium">Identité et publication</legend>

          <FormRow
            control={form.control}
            name="label"
            label="Label *"
            className="sm:col-span-2"
            renderField={(field, a11y) => (
              <input
                {...a11y}
                type="text"
                {...field}
                onChange={(e) => {
                  field.onChange(e);
                  autoSlug.onSourceChange(e.target.value);
                }}
                placeholder="Repas de fin d'année, Conférence sur le zen…"
                className={inputClass}
              />
            )}
          />

          <FormRow
            control={form.control}
            name="slug"
            label="Slug *"
            className="sm:col-span-2"
            labelAction={
              <button
                type="button"
                onClick={autoSlug.regenerate}
                className="text-xs font-normal text-muted-foreground underline hover:text-foreground"
              >
                régénérer depuis le label
              </button>
            }
            renderField={(field, a11y) => (
              <input
                {...a11y}
                type="text"
                {...field}
                onChange={(e) => {
                  field.onChange(e);
                  autoSlug.onTargetChange();
                }}
                placeholder="repas-de-fin-d-annee"
                className={`${inputClass} font-mono text-xs`}
              />
            )}
          />

          <FormRow
            control={form.control}
            name="audience"
            label="Audience *"
            renderField={(field, a11y) => (
              <select
                {...a11y}
                value={field.value}
                onChange={(e) => field.onChange(e.target.value as AudienceValue)}
                onBlur={field.onBlur}
                className={inputClass}
              >
                {AUDIENCES.map((a) => (
                  <option key={a.value} value={a.value}>
                    {a.label}
                  </option>
                ))}
              </select>
            )}
          />

          <FormRow
            control={form.control}
            name="organizerId"
            label="Organisateur *"
            renderField={(field, a11y) => (
              // Le sélecteur parle en `null` (personne), le formulaire en `""`.
              <InstructorSelect
                {...a11y}
                value={field.value || null}
                onChange={(v) => field.onChange(v ?? "")}
              />
            )}
          />

          <FormRow
            control={form.control}
            name="publicationDateValue"
            label="Date de publication"
            description="Laisser vide = brouillon (non visible publiquement). Une date future programme la publication."
            className="sm:col-span-2"
            renderField={(field, a11y) => (
              <input {...a11y} type="datetime-local" {...field} className={inputClass} />
            )}
          />
        </fieldset>

        {/* ── Rattachement (au moins un des trois) ────────────────────── */}
        <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="events.form.attachment">
          <legend className="px-2 text-sm font-medium">Rattachement (au moins un requis)</legend>

          {/* Un groupe de cases, pas un champ unique : un `<fieldset>` nommé par sa légende, branché
              par un `Controller` seul. */}
          <Controller
            control={form.control}
            name="disciplineIds"
            render={({ field }) => (
              <fieldset className="flex flex-col gap-1 text-sm sm:col-span-2" aria-describedby={disciplinesHelpId}>
                <legend className="font-medium">Disciplines du club</legend>
                {disciplinesQuery.isLoading ? (
                  <span className="text-xs text-muted-foreground">Chargement…</span>
                ) : allDisciplines.length === 0 ? (
                  <span className="text-xs text-muted-foreground">Aucune discipline enregistrée.</span>
                ) : (
                  <div className="grid max-h-48 grid-cols-1 gap-1 overflow-y-auto rounded border border-input p-2 sm:grid-cols-2">
                    {allDisciplines.map((d) => (
                      <label key={d.id} className="flex items-center gap-2">
                        <input
                          type="checkbox"
                          checked={field.value.includes(d.id)}
                          onChange={() =>
                            field.onChange(
                              field.value.includes(d.id)
                                ? field.value.filter((x) => x !== d.id)
                                : [...field.value, d.id],
                            )
                          }
                        />
                        <span>{d.name}</span>
                      </label>
                    ))}
                  </div>
                )}
                <p id={disciplinesHelpId} className="text-xs text-muted-foreground">
                  Coche 0, une ou plusieurs disciplines — un événement peut en présenter plusieurs
                  (forum des associations, démonstration).
                </p>
              </fieldset>
            )}
          />

          {/* La valeur est la liste ; le champ de saisie, un état de l'interface (`labelDraft`),
              reçoit le libellé de la ligne et ses attributs d'accessibilité. */}
          <FormRow
            control={form.control}
            name="externalDisciplineLabels"
            label="Disciplines externes (libellés libres)"
            description="Pour les domaines que le club n’enseigne pas."
            className="sm:col-span-2"
            renderField={(field, a11y) => (
              <div className="flex flex-col gap-1">
                <div className="flex gap-2">
                  <input
                    {...a11y}
                    type="text"
                    value={labelDraft}
                    onChange={(e) => setLabelDraft(e.target.value)}
                    onKeyDown={(e) => {
                      if (e.key === "Enter") {
                        e.preventDefault();
                        addDraftLabel();
                      }
                    }}
                    placeholder="Calligraphie chinoise"
                    className={`flex-1 ${inputClass}`}
                  />
                  <button
                    type="button"
                    onClick={addDraftLabel}
                    disabled={labelDraft.trim() === ""}
                    className="rounded border border-input px-2 py-1 text-xs disabled:opacity-50"
                  >
                    Ajouter
                  </button>
                </div>
                {field.value.length > 0 && (
                  <ul className="mt-1 flex flex-wrap gap-1">
                    {field.value.map((lbl) => (
                      <li key={lbl} className="flex items-center gap-1 rounded bg-muted px-2 py-0.5 text-xs">
                        <span>{lbl}</span>
                        <button
                          type="button"
                          onClick={() => field.onChange(field.value.filter((x) => x !== lbl))}
                          aria-label={`Retirer ${lbl}`}
                          className="text-muted-foreground hover:text-foreground"
                        >
                          ✕
                        </button>
                      </li>
                    ))}
                  </ul>
                )}
              </div>
            )}
          />

          <FormRow
            control={form.control}
            name="originId"
            label="Origine culturelle"
            renderField={(field, a11y) => (
              <OriginSelect {...a11y} value={field.value} onChange={field.onChange} />
            )}
          />

          {/* « Au moins un rattachement » : l'erreur du schéma est rangée sur `disciplineIds`. */}
          {errors.disciplineIds?.message && (
            <p className="text-sm text-destructive sm:col-span-2">{errors.disciplineIds.message}</p>
          )}
        </fieldset>

        {/* ── Contenu (PageBuilder) ───────────────────────────────────── */}
        <fieldset className="rounded-lg border border-border p-4" data-tour="events.form.content">
          <legend className="px-2 text-sm font-medium">Contenu (PageBuilder)</legend>
          <p className="mb-3 text-xs text-muted-foreground">
            Présentation de l&apos;événement : de quoi il s&apos;agit, quand, où,
            comment participer. Format riche avec texte, images, documents.
          </p>
          <Controller
            control={form.control}
            name="content"
            render={({ field }) => (
              <PageBuilder
                // `field.value` est typé avant validation : des champs à valeur par défaut (le
                // `layout` d'une galerie) y sont encore facultatifs. Ici, la valeur vient toujours
                // du constructeur, donc complète.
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

        <SummaryFormFields
          legend="Présentation synthétique (page Agenda)"
          help={
            <>
              Quelques lignes et une image, affichées en carte sur la page Agenda
              avec un lien vers la fiche complète. Laissez vide pour que cet
              événement ne figure pas à l&apos;agenda.
            </>
          }
        />

        {/* ── Action ──────────────────────────────────────────────────── */}
        {errors.root?.server && (
          <pre className="whitespace-pre-wrap rounded-md border border-destructive/40 bg-destructive/5 p-3 text-sm text-destructive">
            {errors.root.server.message}
          </pre>
        )}

        <div className="flex justify-end" data-tour="events.form.submit">
          <button
            type="submit"
            disabled={isSubmitting}
            className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50"
          >
            {isSubmitting ? "Enregistrement…" : submitLabel}
          </button>
        </div>
      </form>
    </FormProvider>
  );
}
