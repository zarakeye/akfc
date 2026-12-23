"use client";

import { Controller, FormProvider, useForm, useWatch } from "react-hook-form";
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
import { FormRow } from "#components/ui/FormRow.tsx";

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
  type SeminarInput,
  type SeminarFormValues,
} from "@akfc/contracts/seminars/seminar.schema.ts";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Types                                                                  */
/* ─────────────────────────────────────────────────────────────────────── */

export interface SeminarFormProps {
  /** Pré-remplissage en mode édition. Absent en création. */
  initial?: Seminar & { animators?: { id: string }[] };
  /**
   * Fournie par la page : reçoit l'entrée du serveur (`SeminarInput`) et appelle la mutation tRPC,
   * `create` en création, `update` en édition. Le formulaire ne sait pas lequel des deux.
   */
  onSubmit: (input: SeminarInput) => Promise<void>;
  /** Libellé du bouton d'envoi. Par défaut : « Enregistrer ». */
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

/**
 * Les valeurs du formulaire deviennent l'entrée du serveur : trois champs passent du texte à leur type.
 *
 * Le trajet des valeurs :
 *   le magasin de React Hook Form (avant validation)
 *     → validation par `seminarFormSchema` → `SeminarFormValues` (reçu par `submitValid`)
 *     → `toSeminarInput` → `SeminarInput` (envoyé au serveur par `onSubmit`)
 */
function toSeminarInput({
  externalDisciplineLabel,
  preRegisteredText,
  publicationDateValue,
  ...rest
}: SeminarFormValues): SeminarInput {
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
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React : taper ne relance pas de rendu. Le composant ne refait son rendu que pour ce à quoi il
 *   est abonné : `errors` et `isSubmitting` (lus dans `formState`), l'animateur principal
 *   (`useWatch`).
 * - **Les règles** viennent du schéma partagé `seminarFormSchema` (packages/contracts) : les mêmes
 *   que le serveur applique à l'entrée de `seminar.create`. `zodResolver` les branche sur le
 *   formulaire ; chaque erreur s'affiche sous son champ (`FormRow`).
 * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
 *   aide, son erreur et ses attributs d'accessibilité). Chaque champ étale `a11y` sur son élément de
 *   saisie. Les groupes (les co-animateurs, les deux contenus, la publication) sont branchés par un
 *   `Controller` seul ; la présentation synthétique, bloc partagé, retrouve le formulaire par
 *   `FormProvider`.
 * - **L'envoi** passe par la page, qui appelle la mutation tRPC (`onSubmit`). Pas de server
 *   action ici : les contenus des constructeurs de pages sont des objets, qu'un `FormData` ne sait
 *   pas transporter.
 * - **Un vrai `<form>`.** Il s'envoie par son bouton `type="submit"` ou par la touche Entrée dans un
 *   champ, et les lecteurs d'écran le reconnaissent comme formulaire. Les autres boutons déclarent
 *   `type="button"` : ils ne l'envoient pas (règle ESLint `react/button-has-type`). `noValidate` :
 *   la validation est celle du schéma, affichée sous chaque champ ; le navigateur n'y ajoute pas ses
 *   propres bulles.
 *
 * Le slug suit le label tant que l'administrateur n'y a pas touché (`useAutoSlug`) ; il alimente
 * `/seminars/[slug]`. Le label est unique par discipline : une collision revient du serveur. Les
 * séances datées (`SeminarSession`) sont gérées à part, hors de ce formulaire.
 */
export function SeminarForm({
  initial,
  onSubmit,
  submitLabel = "Enregistrer",
}: SeminarFormProps) {
  // Hors du React Compiler. Ce composant lit `form.formState` (erreurs, envoi en cours), un objet
  // espion : React Hook Form le modifie en place, et le lire y abonne le composant. Le compilateur
  // suppose l'inverse (un changement crée un nouvel objet, une lecture ne fait rien) : mémorisé, le
  // rendu resservirait d'anciennes valeurs. Les abonnements, eux, continuent de fonctionner.
  "use no memo";

  // React Hook Form : valeurs, erreurs, envoi en cours, validation par le schéma partagé.
  // Ses types sont déduits du résolveur : les valeurs avant validation (le magasin, `field.value`)
  // et après validation (`SeminarFormValues`, reçu par `submitValid`).
  const form = useForm({
    resolver: zodResolver(seminarFormSchema),
    defaultValues: defaultValuesFor(initial),
    // Erreurs au premier envoi, puis corrigées à la frappe.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  // Lire ces deux propriétés y abonne le composant : parmi tout `formState`, seuls leurs changements
  // relancent son rendu.
  const { errors, isSubmitting } = form.formState;
  const autoSlug = useAutoSlug(form, "label", "slug", !!initial);
  const summaryTooLong = useSummaryLimitCheck("la description et le programme");
  // La liste des co-animateurs exclut l'animateur principal choisi. `useWatch` y abonne le
  // composant : sans lui, la liste ne suivrait pas le changement d'animateur principal.
  const primaryAnimatorId = useWatch({ control: form.control, name: "primaryAnimatorId" });

  // N'est appelée que si le schéma est respecté. Une erreur du serveur (slug ou label déjà pris,
  // droits…) est rangée dans `errors.root.server` et affichée sous le formulaire.
  const submitValid = async (values: SeminarFormValues): Promise<void> => {
    // La limite du résumé est un réglage du site, lu au chargement : pas une règle du schéma.
    const tooLong = summaryTooLong(values.summary as PageContentV1);
    if (tooLong) {
      form.setError("summary", { message: tooLong });
      return;
    }
    try {
      await onSubmit(toSeminarInput(values));
    } catch (err) {
      form.setError("root.server", {
        message: err instanceof Error ? err.message : String(err),
      });
    }
  };

  return (
    // `FormProvider` : pour la présentation synthétique seule, qui y retrouve le formulaire.
    <FormProvider {...form}>
      <form onSubmit={form.handleSubmit(submitValid)} noValidate className="flex flex-col gap-6">
        {/* ── Identité ─────────────────────────────────────────────────── */}
        <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-3" data-tour="seminars.form.identity">
          <legend className="px-2 text-sm font-medium">Identité</legend>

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
                placeholder="Stage Sensei Tanaka 2026"
                className={inputClass}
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
            name="slug"
            label="Slug *"
            className="sm:col-span-3"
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
                placeholder="stage-sensei-tanaka-2026"
                className={`${inputClass} font-mono text-xs`}
              />
            )}
          />

          <FormRow
            control={form.control}
            name="primaryAnimatorId"
            label="Animateur principal *"
            className="sm:col-span-3"
            renderField={(field, a11y) => (
              // Le sélecteur parle en `null` (personne), le formulaire en `""`.
              <InstructorSelect
                {...a11y}
                value={field.value || null}
                onChange={(v) => field.onChange(v ?? "")}
              />
            )}
          />
        </fieldset>

        {/* ── Rattachement (au moins un des trois) ────────────────────── */}
        <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="seminars.form.attachment">
          <legend className="px-2 text-sm font-medium">Rattachement (au moins un requis)</legend>

          {/* « Au moins un rattachement » : l'erreur du schéma est rangée sur `disciplineId`, et
              s'affiche donc sous cette ligne. */}
          <FormRow
            control={form.control}
            name="disciplineId"
            label="Discipline du club"
            description="Laisser sur « Aucune » pour un stage non rattaché à une discipline du club (intervenant externe, discipline non enseignée…)."
            className="sm:col-span-2"
            renderField={(field, a11y) => (
              // Le sélecteur parle en `0` (aucune), le formulaire et le serveur en `null`.
              <DisciplineSelect
                {...a11y}
                value={field.value ?? 0}
                onChange={(v) => field.onChange(v === 0 ? null : v)}
              />
            )}
          />

          <FormRow
            control={form.control}
            name="externalDisciplineLabel"
            label="Discipline externe (libellé libre)"
            renderField={(field, a11y) => (
              <input
                {...a11y}
                type="text"
                {...field}
                placeholder="Calligraphie chinoise"
                className={inputClass}
              />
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
        </fieldset>

        {/* ── Co-animateurs ──────────────────────────────────────────── */}
        <fieldset className="flex flex-col gap-2 rounded-lg border border-border p-4">
          <legend className="px-2 text-sm font-medium">Co-animateurs</legend>
          <p className="text-xs text-muted-foreground">
            Sélection des animateurs secondaires qui interviennent sur le
            stage. L&apos;animateur principal est automatiquement inclus côté
            backend — pas besoin de le cocher ici.
          </p>
          {/* Un groupe de cases, nommé par la légende : un `Controller` seul. */}
          <Controller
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
          <legend className="px-2 text-sm font-medium">Description (PageBuilder)</legend>
          <p className="mb-3 text-xs text-muted-foreground">
            Ce qu&apos;est ce stage : présentation, intervenants, contexte,
            public visé, prérequis. Format riche avec texte, images,
            documents.
          </p>
          <Controller
            control={form.control}
            name="description"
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
          {/* Les erreurs d'un contenu portent sur un bloc précis, pas sur le champ entier. */}
          {errors.description && (
            <p className="mt-2 text-sm text-destructive">La description contient un bloc invalide.</p>
          )}
        </fieldset>

        {/* ── Programme (PageBuilder) ─────────────────────────────────── */}
        <fieldset className="rounded-lg border border-border p-4">
          <legend className="px-2 text-sm font-medium">Programme (PageBuilder)</legend>
          <p className="mb-3 text-xs text-muted-foreground">
            Ce qui s&apos;y passera concrètement : déroulé des sessions,
            techniques abordées, matériel requis, etc.
          </p>
          <Controller
            control={form.control}
            name="program"
            render={({ field }) => (
              <PageBuilder
                // Même raison que pour la description : la valeur vient du constructeur, complète.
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
          <FormRow
            control={form.control}
            name="preRegisteredText"
            label="Un prérequis par ligne"
            description="Les lignes vides sont ignorées."
            renderField={(field, a11y) => (
              <textarea
                {...a11y}
                rows={4}
                {...field}
                placeholder={"Ceinture jaune minimum\nÂge ≥ 14 ans\nKeikogi obligatoire"}
                className={`${inputClass} font-mono`}
              />
            )}
          />
        </fieldset>

        {/* ── Publication ─────────────────────────────────────────────── */}
        <fieldset className="rounded-lg border border-border p-4" data-tour="seminars.form.publication">
          <legend className="px-2 text-sm font-medium">Publication</legend>

          {/* Deux boutons radio (un état de l'interface, sans nom de champ du formulaire) et la date :
              un groupe, nommé par la légende, branché par un `Controller` seul. */}
          <Controller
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
