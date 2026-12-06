"use client";

import { useForm, useWatch } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import type { Seminar } from "@prisma/client";

import { AUDIENCE_VALUES, type AudienceValue } from "@akfc/contracts/shared/audience.ts";
import { linesFromText, textFromLines } from "@akfc/contracts/shared/lines.ts";
import { AUDIENCE_LABELS, optionsOf } from "#lib/format/index.ts";
import { fromDatetimeLocalValue, toDatetimeLocalValue } from "#lib/time/datetimeLocal.ts";

import { PageBuilder } from "#features/page-builder/index.ts";
import { SummaryFormFields, useSummaryLimitCheck } from "#features/admin/common/SummaryFormFields.tsx";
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
} from "#components/ui/Form.tsx";

import { DisciplineSelect } from "#features/admin/common/components/DisciplineSelect.tsx";
import { OriginSelect } from "#features/admin/common/components/OriginSelect.tsx";
import { InstructorSelect } from "#features/admin/common/components/InstructorSelect.tsx";
import { AnimatorsMultiSelect } from "#features/admin/common/components/AnimatorsMultiSelect.tsx";

import {
  emptyPageContentV1,
  parsePageContentV1,
  type PageContentV1,
} from "@akfc/contracts/page/index.ts";
import {
  seminarFormSchema,
  type CreateSeminarInput,
  type SeminarFormValues,
} from "@akfc/contracts/seminars/seminar.schema.ts";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Types                                                                  */
/* ─────────────────────────────────────────────────────────────────────── */

/** Ce que le formulaire remet à la page : l'entrée de `seminar.create`. */
export type SeminarFormInput = CreateSeminarInput;

export interface SeminarFormProps {
  /** Pré-remplissage en mode édition. Absent en création. */
  initial?: Seminar & { animators?: { id: string }[] };
  /** Appelée à la soumission. */
  onSubmit: (input: SeminarFormInput) => Promise<void>;
  /** Libellé du bouton de soumission. Default "Enregistrer". */
  submitLabel?: string;
}

/* ─────────────────────────────────────────────────────────────────────── */
/*  Constantes & helpers                                                   */
/* ─────────────────────────────────────────────────────────────────────── */

const AUDIENCES = optionsOf(AUDIENCE_VALUES, AUDIENCE_LABELS);

/** Les valeurs de départ : celles du stage en édition, sinon un brouillon vide. */
function defaultValuesFor(initial?: SeminarFormProps["initial"]): SeminarFormValues {
  return {
    label: initial?.label ?? "",
    slug: initial?.slug ?? "",
    audience: initial?.audience ?? "ADULTS",
    // "" = aucun animateur choisi : le schéma le refuse avec son message.
    primaryAnimatorId: initial?.primaryAnimatorId ?? "",
    // La relation `animators` contient aussi le principal : on le retire pour retrouver les seuls
    // co-animateurs.
    coAnimatorIds:
      initial?.animators?.map((a) => a.id).filter((id) => id !== initial?.primaryAnimatorId) ?? [],
    disciplineId: initial?.disciplineId ?? null,
    externalDisciplineLabel: initial?.externalDisciplineLabel ?? "",
    originId: initial?.originId ?? null,
    // Un contenu invalide ou ancien en base devient un contenu vide plutôt que de casser le formulaire.
    description: initial ? parsePageContentV1(initial.description) : emptyPageContentV1(),
    program: initial ? parsePageContentV1(initial.program) : emptyPageContentV1(),
    summary: initial ? parsePageContentV1(initial.summary) : emptyPageContentV1(),
    summaryMediaId: initial?.summaryMediaId ?? null,
    preRegisteredText: textFromLines(initial?.preRegistered ?? []),
    publicationDateValue: toDatetimeLocalValue(initial?.publicationDate ?? null),
  };
}

/** Les valeurs du formulaire deviennent l'entrée du serveur : trois champs passent du texte à leur type. */
function toSeminarInput({
  externalDisciplineLabel,
  preRegisteredText,
  publicationDateValue,
  ...rest
}: SeminarFormValues): SeminarFormInput {
  return {
    ...rest,
    externalDisciplineLabel: externalDisciplineLabel === "" ? null : externalDisciplineLabel,
    preRegistered: linesFromText(preRegisteredText),
    publicationDate: fromDatetimeLocalValue(publicationDateValue),
  };
}

const inputClass = "rounded border border-input bg-background px-2 py-1 text-sm";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Composant                                                              */
/* ─────────────────────────────────────────────────────────────────────── */

/**
 * Formulaire d'un stage (`Seminar`) : React Hook Form + mutation tRPC, sur le modèle du formulaire
 * des cours.
 *
 *   1. **Identité** — label, slug, public, animateur principal
 *   2. **Rattachement** — au moins un des trois : discipline du club, discipline extérieure, origine
 *   3. **Co-animateurs** — sans doublon, sans l'animateur principal
 *   4. **Description** et **Programme** — deux constructeurs de pages
 *   5. **Présentation synthétique**, **Prérequis** (un par ligne), **Publication**
 *
 * Les règles viennent du schéma partagé `seminarFormSchema`, les mêmes que le serveur applique.
 * Le slug suit le label tant que l'administrateur n'y a pas touché (`useAutoSlug`) ; il alimente
 * `/seminars/[slug]`. Le label est unique par discipline : une collision revient du serveur.
 *
 * Les séances datées (`SeminarSession`) sont gérées à part, hors de ce formulaire.
 */
export function SeminarForm({
  initial,
  onSubmit,
  submitLabel = "Enregistrer",
}: SeminarFormProps) {
  // Hors du React Compiler : ce composant lit `form.formState` (erreurs, envoi en cours), un objet
  // espion que le compilateur ne sait pas suivre ; mémorisé, le rendu ne suivrait plus les erreurs.
  "use no memo";
  const form = useForm({
    resolver: zodResolver(seminarFormSchema),
    defaultValues: defaultValuesFor(initial),
    // Erreurs au premier envoi, puis corrigées à la frappe.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const { errors, isSubmitting } = form.formState;
  const autoSlug = useAutoSlug(form, "label", "slug", !!initial);
  const summaryTooLong = useSummaryLimitCheck("la description et le programme");
  // Lu en direct : la liste des co-animateurs exclut l'animateur principal choisi.
  const primaryAnimatorId = useWatch({ control: form.control, name: "primaryAnimatorId" });

  // N'est appelée que si le schéma est respecté.
  const submitValid = async (values: SeminarFormValues) => {
    // La limite du résumé est un réglage du site, lu au chargement : pas une règle du schéma.
    const tooLong = summaryTooLong(values.summary as PageContentV1);
    if (tooLong) {
      form.setError("summary", { message: tooLong });
      return;
    }
    try {
      await onSubmit(toSeminarInput(values));
    } catch (err) {
      // Une erreur du serveur (slug ou label déjà pris, droits…) s'affiche sous le formulaire.
      form.setError("root.server", {
        message: err instanceof Error ? err.message : String(err),
      });
    }
  };

  return (
    <Form {...form}>
      <div className="flex flex-col gap-6">
        {/* ── Identité ─────────────────────────────────────────────────── */}
        <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-3" data-tour="seminars.form.identity">
          <legend className="px-2 text-sm font-medium">Identité</legend>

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
                    placeholder="Stage Sensei Tanaka 2026"
                    className={inputClass}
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
            name="slug"
            render={({ field }) => (
              <FormItem className="gap-1 sm:col-span-3">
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
                    placeholder="stage-sensei-tanaka-2026"
                    className={`${inputClass} font-mono text-xs`}
                  />
                </FormControl>
                <FormMessage />
              </FormItem>
            )}
          />

          <FormField
            control={form.control}
            name="primaryAnimatorId"
            render={({ field }) => (
              <FormItem className="gap-1 sm:col-span-3">
                <FormLabel>Animateur principal *</FormLabel>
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
        </fieldset>

        {/* ── Rattachement (au moins un des trois) ────────────────────── */}
        <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="seminars.form.attachment">
          <legend className="px-2 text-sm font-medium">
            Rattachement (au moins un requis)
          </legend>

          <FormField
            control={form.control}
            name="disciplineId"
            render={({ field }) => (
              <FormItem className="gap-1 sm:col-span-2">
                <FormLabel>Discipline du club</FormLabel>
                <FormControl>
                  {/* Le sélecteur parle en `0` (aucune), le formulaire et le serveur en `null`. */}
                  <DisciplineSelect
                    value={field.value ?? 0}
                    onChange={(v) => field.onChange(v === 0 ? null : v)}
                  />
                </FormControl>
                <span className="text-xs text-muted-foreground">
                  Laisser sur « Aucune » pour un stage non rattaché à une
                  discipline du club (intervenant externe, discipline non
                  enseignée…).
                </span>
                {/* « Au moins un rattachement » : l'erreur du schéma est rangée ici. */}
                <FormMessage />
              </FormItem>
            )}
          />

          <FormField
            control={form.control}
            name="externalDisciplineLabel"
            render={({ field }) => (
              <FormItem className="gap-1">
                <FormLabel>Discipline externe (libellé libre)</FormLabel>
                <FormControl>
                  <input
                    type="text"
                    {...field}
                    placeholder="Calligraphie chinoise"
                    className={inputClass}
                  />
                </FormControl>
                <FormMessage />
              </FormItem>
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
        </fieldset>

        {/* ── Co-animateurs ──────────────────────────────────────────── */}
        <fieldset className="flex flex-col gap-2 rounded-lg border border-border p-4">
          <legend className="px-2 text-sm font-medium">Co-animateurs</legend>
          <p className="text-xs text-muted-foreground">
            Sélection des animateurs secondaires qui interviennent sur le
            stage. L&apos;animateur principal est automatiquement inclus côté
            backend — pas besoin de le cocher ici.
          </p>
          <FormField
            control={form.control}
            name="coAnimatorIds"
            render={({ field }) => (
              <AnimatorsMultiSelect
                value={field.value}
                onChange={field.onChange}
                excludeId={primaryAnimatorId || null}
              />
            )}
          />
          {errors.coAnimatorIds?.message && (
            <p className="text-sm text-destructive">{errors.coAnimatorIds.message}</p>
          )}
        </fieldset>

        {/* ── Description (PageBuilder) ───────────────────────────────── */}
        <fieldset className="rounded-lg border border-border p-4" data-tour="seminars.form.description">
          <legend className="px-2 text-sm font-medium">
            Description (PageBuilder)
          </legend>
          <p className="mb-3 text-xs text-muted-foreground">
            Ce qu&apos;est ce stage : présentation, intervenants, contexte,
            public visé, prérequis. Format riche avec texte, images,
            documents.
          </p>
          <FormField
            control={form.control}
            name="description"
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
          {errors.description && (
            <p className="mt-2 text-sm text-destructive">La description contient un bloc invalide.</p>
          )}
        </fieldset>

        {/* ── Programme (PageBuilder) ─────────────────────────────────── */}
        <fieldset className="rounded-lg border border-border p-4">
          <legend className="px-2 text-sm font-medium">
            Programme (PageBuilder)
          </legend>
          <p className="mb-3 text-xs text-muted-foreground">
            Ce qui s&apos;y passera concrètement : déroulé des sessions,
            techniques abordées, matériel requis, etc.
          </p>
          <FormField
            control={form.control}
            name="program"
            render={({ field }) => (
              <PageBuilder
                value={field.value as PageContentV1}
                onChange={field.onChange}
                adapter={finderStorageAdapter}
                appRoot={APP_ROOT}
              />
            )}
          />
          {errors.program && (
            <p className="mt-2 text-sm text-destructive">Le programme contient un bloc invalide.</p>
          )}
        </fieldset>

        <SummaryFormFields
          legend="Présentation synthétique (page Agenda)"
          help={
            <>
              Quelques lignes et une image, affichées en carte sur la page Agenda
              avec un lien vers la fiche complète. Laissez vide pour que ce stage
              ne figure pas à l&apos;agenda.
            </>
          }
        />

        {/* ── Prérequis ───────────────────────────────────────────────── */}
        <fieldset className="rounded-lg border border-border p-4">
          <legend className="px-2 text-sm font-medium">Prérequis</legend>
          <FormField
            control={form.control}
            name="preRegisteredText"
            render={({ field }) => (
              <FormItem className="gap-1">
                <FormLabel className="text-xs font-normal text-muted-foreground">
                  Un prérequis par ligne. Lignes vides ignorées.
                </FormLabel>
                <FormControl>
                  <textarea
                    rows={4}
                    {...field}
                    placeholder={"Ceinture jaune minimum\nÂge ≥ 14 ans\nKeikogi obligatoire"}
                    className={`${inputClass} font-mono`}
                  />
                </FormControl>
              </FormItem>
            )}
          />
        </fieldset>

        {/* ── Publication ─────────────────────────────────────────────── */}
        <fieldset className="rounded-lg border border-border p-4" data-tour="seminars.form.publication">
          <legend className="px-2 text-sm font-medium">Publication</legend>

          <FormField
            control={form.control}
            name="publicationDateValue"
            render={({ field }) => (
              <div className="flex flex-col gap-3">
                <div className="flex items-center gap-4">
                  <label className="flex items-center gap-2 text-sm">
                    <input
                      type="radio"
                      name="publicationMode"
                      checked={field.value === ""}
                      onChange={() => field.onChange("")}
                    />
                    Brouillon
                  </label>
                  <label className="flex items-center gap-2 text-sm">
                    <input
                      type="radio"
                      name="publicationMode"
                      checked={field.value !== ""}
                      // Planifier propose « maintenant », que l'administrateur peut changer.
                      onChange={() => field.onChange(field.value || toDatetimeLocalValue(new Date()))}
                    />
                    Planifier la publication
                  </label>
                </div>

                {field.value !== "" && (
                  <label className="flex flex-col gap-1 text-sm">
                    <span className="text-xs text-muted-foreground">
                      Date et heure de publication. Une date future programme la
                      publication ; une date passée publie immédiatement.
                    </span>
                    <input type="datetime-local" {...field} className={inputClass} />
                  </label>
                )}
              </div>
            )}
          />
        </fieldset>

        {/* ── Action ──────────────────────────────────────────────────── */}
        {errors.root?.server && (
          <pre className="whitespace-pre-wrap rounded-md border border-destructive/40 bg-destructive/5 p-3 text-sm text-destructive">
            {errors.root.server.message}
          </pre>
        )}

        <div className="flex justify-end" data-tour="seminars.form.submit">
          <button
            type="button"
            onClick={form.handleSubmit(submitValid)}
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
