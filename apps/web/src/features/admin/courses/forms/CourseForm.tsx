"use client";

import { Controller, useForm, useWatch } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import type { Course } from "@prisma/client";

import { PageBuilder } from "#features/page-builder/index.ts";
import { finderStorageAdapter } from "#features/finder-adapters/storage/finderStorage.adapter.ts";
import { APP_ROOT } from "@akfc/config/app.ts";

import { DisciplineSelect } from "#features/admin/common/components/DisciplineSelect.tsx";
import { InstructorSelect } from "#features/admin/common/components/InstructorSelect.tsx";
import { TimeInput } from "#features/admin/common/components/TimeInput.tsx";
import { DurationInput } from "#features/admin/common/components/DurationInput.tsx";
import { FormRow } from "#components/ui/FormRow.tsx";
import { AUDIENCE_LABELS, DAY_LABELS, optionsOf } from "#lib/format/index.ts";
import { formatHHMM } from "#lib/time/formatHHMM.ts";

import {
  emptyPageContentV1,
  parsePageContentV1,
  type PageContentV1,
} from "@akfc/contracts/page/index.ts";
import {
  courseFormSchema,
  type CourseFormValues,
  type CourseInput,
} from "@akfc/contracts/courses/course.schema.ts";
import { linesFromText, textFromLines } from "@akfc/contracts/shared/lines.ts";
import { AUDIENCE_VALUES, type AudienceValue } from "@akfc/contracts/shared/audience.ts";
import { DAY_VALUES, type DayValue } from "@akfc/contracts/shared/weekday.ts";
import { endTimeOf, endsBeforeMidnight } from "@akfc/contracts/time/timeSlot.ts";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Types                                                                  */
/* ─────────────────────────────────────────────────────────────────────── */

export interface CourseFormProps {
  /** Pré-remplissage en mode édition. Absent en création. */
  initial?: Course;
  /**
   * Fournie par la page : reçoit l'entrée du serveur (`CourseInput`) et appelle la mutation tRPC,
   * `create` en création, `update` en édition. Le formulaire ne sait pas lequel des deux.
   */
  onSubmit: (input: CourseInput) => Promise<void>;
  /** Libellé du bouton d'envoi. Par défaut : « Enregistrer ». */
  submitLabel?: string;
}

/* ─────────────────────────────────────────────────────────────────────── */
/*  Constantes — listes pour les selects                                   */
/* ─────────────────────────────────────────────────────────────────────── */

// Valeurs et libellés écrits une seule fois (packages/contracts/src/shared), assemblés en options.
const AUDIENCES = optionsOf(AUDIENCE_VALUES, AUDIENCE_LABELS);
const DAYS = optionsOf(DAY_VALUES, DAY_LABELS);

/** 
 * Les valeurs de départ : celles du cours en édition, sinon des valeurs par défaut.
 */
function defaultValuesFor(initial?: Course): CourseFormValues {
  return {
    disciplineId: initial?.disciplineId ?? 0,
    audience: initial?.audience ?? "ADULTS",
    day: initial?.day ?? "MONDAY",
    beginTime: initial?.beginTime ?? 1800,
    durationMinutes: initial?.durationMinutes ?? 90,
    instructorId: initial?.instructorId ?? null,
    requisitesText: textFromLines(initial?.requisites ?? []),
    // Un contenu invalide ou ancien en base devient un contenu vide plutôt que de casser le formulaire.
    content: initial ? parsePageContentV1(initial.content) : emptyPageContentV1(),
  };
}

/**
 * Les valeurs du formulaire deviennent l'entrée du serveur :
 * les prérequis passent du texte au tableau.
 *
 * Le trajet des valeurs :
 *   le magasin de React Hook Form (avant validation)
 *     → validation par `courseFormSchema` → `CourseFormValues` (reçu par `submitValid`)
 *     → `toCourseInput` → `CourseInput` (envoyé au serveur par `onSubmit`)
 */
function toCourseInput({
  requisitesText,
  ...rest
}: CourseFormValues): CourseInput {
  return {
    ...rest,
    requisites: linesFromText(requisitesText)
  };
}

/* ─────────────────────────────────────────────────────────────────────── */
/*  Composant                                                              */
/* ─────────────────────────────────────────────────────────────────────── */

/**
 * Formulaire d'un cours : React Hook Form + mutation tRPC.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React : taper ne relance pas de rendu. Le composant ne refait son rendu que pour ce à quoi il
 *   est abonné : `errors` et `isSubmitting` (lus dans `formState`), le début et la durée (`useWatch`).
 * - **Les règles** viennent du schéma partagé `courseFormSchema` (packages/contracts) : les mêmes
 *   que le serveur applique à l'entrée de `course.create`. `zodResolver` les branche sur le
 *   formulaire ; chaque erreur s'affiche sous son champ (`FormRow`).
 * - **Les champs** sont presque tous des composants maison contrôlés (`value` + `onChange`) :
 *   `FormRow` (un `Controller` de React Hook Form, avec son libellé, son erreur et ses attributs
 *   d'accessibilité) fait le lien. Chaque champ étale `a11y` sur son élément de saisie.
 * - **L'envoi** passe par la page, qui appelle la mutation tRPC (`onSubmit`). Pas de server
 *   action ici : le contenu du constructeur de pages est un objet, qu'un `FormData` ne sait pas
 *   transporter.
 * - **Un vrai `<form>`.** Il s'envoie par son bouton `type="submit"` ou par la touche Entrée dans un
 *   champ, et les lecteurs d'écran le reconnaissent comme formulaire. Les boutons du constructeur de
 *   pages déclarent `type="button"` : ils ne l'envoient pas (règle ESLint `react/button-has-type`).
 *   `noValidate` : la validation est celle du schéma, affichée sous chaque champ ; le navigateur
 *   n'y ajoute pas ses propres bulles.
 */
export function CourseForm({
  initial,
  onSubmit,
  submitLabel = "Enregistrer",
}: CourseFormProps) {
  // Hors du React Compiler. Ce composant lit `form.formState` (erreurs, envoi en cours), un objet
  // espion : React Hook Form le modifie en place, et le lire y abonne le composant. Le compilateur
  // suppose l'inverse (un changement crée un nouvel objet, une lecture ne fait rien) : mémorisé, le
  // rendu resservirait d'anciennes valeurs. Les abonnements, eux, continuent de fonctionner.
  "use no memo";

  // React Hook Form : valeurs, erreurs, envoi en cours, validation par le schéma partagé.
  // Ses types sont déduits du résolveur : les valeurs avant validation (le magasin, `field.value`)
  // et après validation (`CourseFormValues`, reçu par `submitValid`).
  const form = useForm({
    resolver: zodResolver(courseFormSchema), // `resolver` : le schéma partagé valide les valeurs et produit les erreurs.
    defaultValues: defaultValuesFor(initial), // `defaultValues` : les valeurs du cours en édition, sinon des valeurs par défaut.
    // Erreurs au premier envoi, puis corrigées à la frappe.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  // Lire ces deux propriétés y abonne le composant : parmi tout `formState`, seuls leurs changements
  // relancent son rendu.
  const { errors, isSubmitting } = form.formState;

  // La fin se déduit du créneau : elle s'affiche sous la durée, tant que le créneau finit avant minuit
  // (sinon, c'est l'erreur de la durée qui s'affiche). `useWatch` abonne le composant au début et à
  // la durée : sans lui, React Hook Form ne relancerait aucun rendu et l'heure de fin resterait figée.
  const [beginTime, durationMinutes] = useWatch({ control: form.control, name: ["beginTime", "durationMinutes"] });
  const slot = { beginTime, durationMinutes };
  const endHint = endsBeforeMidnight(slot) ? `Fin à ${formatHHMM(endTimeOf(slot))}` : undefined;

  // N'est appelée que si le schéma est respecté. Une erreur du serveur (doublon, droits…)
  // est rangée dans `errors.root.server` et affichée sous le formulaire.
  const submitValid = async (values: CourseFormValues): Promise<void> => {
    try {
      await onSubmit(toCourseInput(values));
    } catch (err) {
      form.setError("root.server", {
        message: err instanceof Error ? err.message : String(err),
      });
    }
  };

  return (
    <form onSubmit={form.handleSubmit(submitValid)} noValidate className="flex flex-col gap-6">
      {/* ── Métier ───────────────────────────────────────────────────── */}
      <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2 lg:grid-cols-3" data-tour="courses.form.slot">
        <legend className="px-2 text-sm font-medium">Métier</legend>

        <FormRow
          control={form.control}
          name="disciplineId"
          label="Discipline"
          renderField={(field, a11y) => (
            <DisciplineSelect {...a11y} value={field.value} onChange={field.onChange} />
          )}
        />

        <FormRow
          control={form.control}
          name="audience"
          label="Public"
          renderField={(field, a11y) => (
            <select
              {...a11y}
              value={field.value}
              onChange={(e) => field.onChange(e.target.value as AudienceValue)}
              onBlur={field.onBlur}
              className="rounded border border-input bg-background px-2 py-1 text-sm"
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
          name="day"
          label="Jour"
          renderField={(field, a11y) => (
            <select
              {...a11y}
              value={field.value}
              onChange={(e) => field.onChange(e.target.value as DayValue)}
              onBlur={field.onBlur}
              className="rounded border border-input bg-background px-2 py-1 text-sm"
            >
              {DAYS.map((d) => (
                <option key={d.value} value={d.value}>
                  {d.label}
                </option>
              ))}
            </select>
          )}
        />

        <FormRow
          control={form.control}
          name="beginTime"
          label="Début"
          renderField={(field, a11y) => (
            <TimeInput {...a11y} value={field.value} onChange={field.onChange} />
          )}
        />

        <FormRow
          control={form.control}
          name="durationMinutes"
          label="Durée"
          description={endHint}
          renderField={(field, a11y) => (
            <DurationInput {...a11y} value={field.value} onChange={field.onChange} />
          )}
        />

        <FormRow
          control={form.control}
          name="instructorId"
          label="Instructeur"
          renderField={(field, a11y) => (
            <InstructorSelect
              {...a11y}
              value={field.value ?? null}
              onChange={field.onChange}
              emptyLabel="— Celui de la discipline —"
            />
          )}
        />

        <FormRow
          control={form.control}
          name="requisitesText"
          label="Prérequis (un par ligne)"
          className="col-span-full"
          renderField={(field, a11y) => (
            <textarea
              {...a11y}
              rows={3}
              {...field}
              className="rounded border border-input bg-background px-2 py-1 font-mono text-xs"
            />
          )}
        />
      </fieldset>

      {/* ── Contenu (PageBuilder) ────────────────────────────────────── */}
      <fieldset className="rounded-lg border border-border p-4" data-tour="courses.form.content">
        <legend className="px-2 text-sm font-medium">Contenu de la page</legend>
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

      <div className="flex justify-end" data-tour="courses.form.submit">
        <button
          type="submit"
          disabled={isSubmitting}
          className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50"
        >
          {isSubmitting ? "Enregistrement…" : submitLabel}
        </button>
      </div>
    </form>
  );
}
