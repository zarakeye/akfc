"use client";

import { useState } from "react";
import { useForm, useWatch } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import type { Event } from "@prisma/client";

import { AUDIENCE_VALUES, type AudienceValue } from "@akfc/contracts/shared/audience.ts";
import { AUDIENCE_LABELS, optionsOf } from "#lib/format/index.ts";
import { fromDatetimeLocalValue, toDatetimeLocalValue } from "#lib/time/datetimeLocal.ts";

import { PageBuilder } from "#features/page-builder/index.ts";
import {
  SummaryFieldset,
  useSummaryLimits,
} from "#features/admin/common/SummaryFieldset.tsx";
import { useAutoSlug } from "#features/admin/common/hooks/useAutoSlug.ts";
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

import { trpc } from "#core/trpc/trpcClient.ts";
import { OriginSelect } from "#features/admin/common/components/OriginSelect.tsx";
import { InstructorSelect } from "#features/admin/common/components/InstructorSelect.tsx";

import {
  emptyPageContentV1,
  parsePageContentV1,
  plainTextFromPageContentV1,
  type PageContentV1,
} from "@akfc/contracts/page/index.ts";
import {
  eventFormSchema,
  type CreateEventInput,
  type EventFormValues,
} from "@akfc/contracts/events/event.schema.ts";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Types                                                                  */
/* ─────────────────────────────────────────────────────────────────────── */

/** Ce que le formulaire remet à la page : l'entrée de `event.create`. */
export type EventFormInput = CreateEventInput;

export interface EventFormProps {
  /**
   * Pré-remplissage en mode édition. Absent en création.
   * `disciplineLinks` vient de `event.getByIdAdmin` (0..N disciplines).
   */
  initial?: Event & {
    disciplineLinks?: { disciplineId: number }[];
  };
  /** Appelée à la soumission. */
  onSubmit: (input: EventFormInput) => Promise<void>;
  /** Libellé du bouton de soumission. Default "Enregistrer". */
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

/** Les valeurs du formulaire deviennent l'entrée du serveur : le texte du champ date devient une date. */
function toEventInput({ publicationDateValue, ...rest }: EventFormValues): EventFormInput {
  return { ...rest, publicationDate: fromDatetimeLocalValue(publicationDateValue) };
}

const inputClass = "rounded border border-input bg-background px-2 py-1 text-sm";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Composant                                                              */
/* ─────────────────────────────────────────────────────────────────────── */

/**
 * Formulaire d'un `Event` : React Hook Form + mutation tRPC, sur le modèle du formulaire des cours.
 *
 *   1. **Identité et publication** — label, slug, public, organisateur, date de publication
 *      (vide = brouillon, future = programmée)
 *   2. **Rattachement** — au moins un des trois (discipline du club, discipline extérieure,
 *      origine) : la règle `hasAttachment` du schéma partagé, la même que le serveur
 *   3. **Contenu** — un constructeur de pages, et la présentation synthétique de l'agenda
 *
 * Le slug suit le label tant que l'administrateur n'y a pas touché (`useAutoSlug`), puis devient
 * indépendant : stable au renommage. Il alimente `/evenements/[slug]`.
 *
 * Organisateur : `InstructorSelect`, qui ne liste que les instructeurs.
 */
export function EventForm({
  initial,
  onSubmit,
  submitLabel = "Enregistrer",
}: EventFormProps) {
  // Hors du React Compiler : ce composant lit `form.formState` (erreurs, envoi en cours), un objet
  // espion que le compilateur ne sait pas suivre ; mémorisé, le rendu ne suivrait plus les erreurs.
  "use no memo";
  const form = useForm({
    resolver: zodResolver(eventFormSchema),
    defaultValues: defaultValuesFor(initial),
    // Erreurs au premier envoi, puis corrigées à la frappe.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const { errors, isSubmitting } = form.formState;
  const autoSlug = useAutoSlug(form, "label", "slug", !!initial);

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

  // Le résumé et son image, lus en direct : pour la présentation synthétique et sa limite.
  const summary = useWatch({ control: form.control, name: "summary" }) as PageContentV1;
  const summaryMediaId = useWatch({ control: form.control, name: "summaryMediaId" });
  const { maxChars: summaryMaxChars } = useSummaryLimits();

  // N'est appelée que si le schéma est respecté.
  const submitValid = async (values: EventFormValues) => {
    // La limite du résumé est un réglage du site, lu au chargement : pas une règle du schéma.
    if (plainTextFromPageContentV1(values.summary as PageContentV1).length > summaryMaxChars) {
      form.setError("summary", {
        message: `La présentation synthétique dépasse la limite de ${summaryMaxChars} caractères. Raccourcissez-la — le détail a sa place dans le contenu complet.`,
      });
      return;
    }
    try {
      await onSubmit(toEventInput(values));
    } catch (err) {
      // Une erreur du serveur (slug déjà pris, droits…) s'affiche sous le formulaire.
      form.setError("root.server", {
        message: err instanceof Error ? err.message : String(err),
      });
    }
  };

  const submit = () => {
    // Un libellé encore dans le champ de saisie (pas « Ajouté ») compte quand même : ne pas perdre
    // silencieusement ce qui est tapé. Il rejoint la liste AVANT la validation.
    addDraftLabel();
    void form.handleSubmit(submitValid)();
  };

  return (
    <Form {...form}>
      <div className="flex flex-col gap-6">
        {/* ── Identité et publication ─────────────────────────────────── */}
        <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="events.form.identity">
          <legend className="px-2 text-sm font-medium">
            Identité et publication
          </legend>

          <FormField
            control={form.control}
            name="label"
            render={({ field }) => (
              <FormItem className="gap-1 sm:col-span-2">
                <FormLabel>Label *</FormLabel>
                <FormControl>
                  <input
                    type="text"
                    {...field}
                    onChange={(e) => {
                      field.onChange(e);
                      autoSlug.onSourceChange(e.target.value);
                    }}
                    placeholder="Repas de fin d'année, Conférence sur le zen…"
                    className={inputClass}
                  />
                </FormControl>
                <FormMessage />
              </FormItem>
            )}
          />

          <FormField
            control={form.control}
            name="slug"
            render={({ field }) => (
              <FormItem className="gap-1 sm:col-span-2">
                <div className="flex items-center justify-between">
                  <FormLabel>Slug *</FormLabel>
                  <button
                    type="button"
                    onClick={autoSlug.regenerate}
                    className="text-xs font-normal text-muted-foreground underline hover:text-foreground"
                  >
                    régénérer depuis le label
                  </button>
                </div>
                <FormControl>
                  <input
                    type="text"
                    {...field}
                    onChange={(e) => {
                      field.onChange(e);
                      autoSlug.onTargetChange();
                    }}
                    placeholder="repas-de-fin-d-annee"
                    className={`${inputClass} font-mono text-xs`}
                  />
                </FormControl>
                <FormMessage />
              </FormItem>
            )}
          />

          <FormField
            control={form.control}
            name="audience"
            render={({ field }) => (
              <FormItem className="gap-1">
                <FormLabel>Audience *</FormLabel>
                <FormControl>
                  <select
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
                </FormControl>
                <FormMessage />
              </FormItem>
            )}
          />

          <FormField
            control={form.control}
            name="organizerId"
            render={({ field }) => (
              <FormItem className="gap-1">
                <FormLabel>Organisateur *</FormLabel>
                <FormControl>
                  {/* Le sélecteur parle en `null` (personne), le formulaire en `""`. */}
                  <InstructorSelect
                    value={field.value || null}
                    onChange={(v) => field.onChange(v ?? "")}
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
              <FormItem className="gap-1 sm:col-span-2">
                <FormLabel>Date de publication</FormLabel>
                <FormControl>
                  <input type="datetime-local" {...field} className={inputClass} />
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

        {/* ── Rattachement (au moins un des trois) ────────────────────── */}
        <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="events.form.attachment">
          <legend className="px-2 text-sm font-medium">
            Rattachement (au moins un requis)
          </legend>

          <FormField
            control={form.control}
            name="disciplineIds"
            render={({ field }) => (
              <div className="flex flex-col gap-1 text-sm sm:col-span-2">
                <span className="font-medium">Disciplines du club</span>
                {disciplinesQuery.isLoading ? (
                  <span className="text-xs text-muted-foreground">Chargement…</span>
                ) : allDisciplines.length === 0 ? (
                  <span className="text-xs text-muted-foreground">
                    Aucune discipline enregistrée.
                  </span>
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
                <span className="text-xs text-muted-foreground">
                  Coche 0, une ou plusieurs disciplines — un événement peut en
                  présenter plusieurs (forum des associations, démonstration).
                </span>
              </div>
            )}
          />

          <FormField
            control={form.control}
            name="externalDisciplineLabels"
            render={({ field }) => (
              <div className="flex flex-col gap-1 text-sm sm:col-span-2">
                <span className="font-medium">
                  Disciplines externes (libellés libres)
                </span>
                <div className="flex gap-2">
                  <input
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
                      <li
                        key={lbl}
                        className="flex items-center gap-1 rounded bg-muted px-2 py-0.5 text-xs"
                      >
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
                <span className="text-xs text-muted-foreground">
                  Pour les domaines que le club n’enseigne pas.
                </span>
              </div>
            )}
          />

          <FormField
            control={form.control}
            name="originId"
            render={({ field }) => (
              <FormItem className="gap-1">
                <FormLabel>Origine culturelle</FormLabel>
                <FormControl>
                  <OriginSelect value={field.value} onChange={field.onChange} />
                </FormControl>
              </FormItem>
            )}
          />

          {/* « Au moins un rattachement » : l'erreur du schéma est rangée sur `disciplineIds`. */}
          {errors.disciplineIds?.message && (
            <p className="text-sm text-destructive sm:col-span-2">{errors.disciplineIds.message}</p>
          )}
        </fieldset>

        {/* ── Contenu (PageBuilder) ───────────────────────────────────── */}
        <fieldset className="rounded-lg border border-border p-4" data-tour="events.form.content">
          <legend className="px-2 text-sm font-medium">
            Contenu (PageBuilder)
          </legend>
          <p className="mb-3 text-xs text-muted-foreground">
            Présentation de l&apos;événement : de quoi il s&apos;agit, quand, où,
            comment participer. Format riche avec texte, images, documents.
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

        <SummaryFieldset
          legend="Présentation synthétique (page Agenda)"
          help={
            <>
              Quelques lignes et une image, affichées en carte sur la page Agenda
              avec un lien vers la fiche complète. Laissez vide pour que cet
              événement ne figure pas à l&apos;agenda.
            </>
          }
          summary={summary}
          onSummaryChange={(next) => form.setValue("summary", next, { shouldDirty: true })}
          mediaId={summaryMediaId}
          onMediaIdChange={(next) => form.setValue("summaryMediaId", next, { shouldDirty: true })}
        />
        {errors.summary?.message && (
          <p className="-mt-4 text-sm text-destructive">{errors.summary.message}</p>
        )}

        {/* ── Action ──────────────────────────────────────────────────── */}
        {errors.root?.server && (
          <pre className="whitespace-pre-wrap rounded-md border border-destructive/40 bg-destructive/5 p-3 text-sm text-destructive">
            {errors.root.server.message}
          </pre>
        )}

        <div className="flex justify-end" data-tour="events.form.submit">
          <button
            type="button"
            onClick={submit}
            disabled={isSubmitting}
            className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50"
          >
            {isSubmitting ? "Enregistrement…" : submitLabel}
          </button>
        </div>
      </div>
    </Form>
  );
}
