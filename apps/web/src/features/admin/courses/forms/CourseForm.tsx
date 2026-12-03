"use client";

import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import type { Course } from "@prisma/client";

import { PageBuilder } from "#features/page-builder/index.ts";
import { finderStorageAdapter } from "#features/finder-adapters/storage/finderStorage.adapter.ts";
import { APP_ROOT } from "@akfc/config/app.ts";

import { DisciplineSelect } from "#features/admin/common/components/DisciplineSelect.tsx";
import { InstructorSelect } from "#features/admin/common/components/InstructorSelect.tsx";
import { TimeInput } from "#features/admin/common/components/TimeInput.tsx";
import {
  Form,
  FormControl,
  FormField,
  FormItem,
  FormLabel,
  FormMessage,
} from "#components/ui/form.tsx";
import { AUDIENCE_LABELS, DAY_LABELS, optionsOf } from "#lib/format/index.ts";

import {
  emptyPageContentV1,
  parsePageContentV1,
  type PageContentV1,
} from "@akfc/contracts/page/index.ts";
import {
  courseFormSchema,
  type CourseFormValues,
  type CreateCourseInput,
} from "@akfc/contracts/courses/course.schema.ts";
import { linesFromText, textFromLines } from "@akfc/contracts/shared/lines.ts";
import { AUDIENCE_VALUES, type AudienceValue } from "@akfc/contracts/shared/audience.ts";
import { DAY_VALUES, type DayValue } from "@akfc/contracts/shared/weekday.ts";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Types                                                                  */
/* ─────────────────────────────────────────────────────────────────────── */

/** Ce que le formulaire remet à la page : l'entrée de `course.create`. */
export type CourseFormInput = CreateCourseInput;

export interface CourseFormProps {
  /** Pré-remplissage en mode édition. Absent en création. */
  initial?: Course;
  /** Appelée à la soumission avec un payload conforme au contrat course.create/update. */
  onSubmit: (input: CourseFormInput) => Promise<void>;
  /** Libellé du bouton de soumission. Default "Enregistrer". */
  submitLabel?: string;
}

/* ─────────────────────────────────────────────────────────────────────── */
/*  Constantes — listes pour les selects                                   */
/* ─────────────────────────────────────────────────────────────────────── */

// Valeurs et libellés écrits une seule fois (packages/contracts/src/shared), assemblés en options.
const AUDIENCES = optionsOf(AUDIENCE_VALUES, AUDIENCE_LABELS);
const DAYS = optionsOf(DAY_VALUES, DAY_LABELS);

/** Les valeurs de départ : celles du cours en édition, sinon des valeurs par défaut. */
function defaultValuesFor(initial?: Course): CourseFormValues {
  return {
    disciplineId: initial?.disciplineId ?? 0,
    audience: initial?.audience ?? "ADULTS",
    day: initial?.day ?? "MONDAY",
    beginTime: initial?.beginTime ?? 1800,
    endTime: initial?.endTime ?? 1930,
    instructorId: initial?.instructorId ?? null,
    requisitesText: textFromLines(initial?.requisites ?? []),
    // Un contenu invalide ou ancien en base devient un contenu vide plutôt que de casser le formulaire.
    content: initial ? parsePageContentV1(initial.content) : emptyPageContentV1(),
  };
}

/** Les valeurs du formulaire deviennent l'entrée du serveur : les prérequis passent du texte au tableau. */
function toCourseInput({ requisitesText, ...rest }: CourseFormValues): CourseFormInput {
  return { ...rest, requisites: linesFromText(requisitesText) };
}

/* ─────────────────────────────────────────────────────────────────────── */
/*  Composant                                                              */
/* ─────────────────────────────────────────────────────────────────────── */

/**
 * Formulaire d'un cours : React Hook Form + mutation tRPC.
 *
 * - **Les valeurs** sont tenues par React Hook Form (`useForm`), pas par un `useState` par champ.
 * - **Les règles** viennent du schéma partagé `courseFormSchema` (packages/contracts) : les mêmes
 *   que le serveur applique à l'entrée de `course.create`. `zodResolver` les branche sur le
 *   formulaire ; chaque erreur s'affiche sous son champ (`FormMessage`).
 * - **Les champs** sont presque tous des composants maison contrôlés (`value` + `onChange`) :
 *   `FormField` (un `Controller` de React Hook Form) fait le lien.
 * - **L'envoi** passe par la page, qui appelle la mutation tRPC (`onSubmit`). Pas de server
 *   action ici : le contenu du constructeur de pages est un objet, qu'un `FormData` ne sait pas
 *   transporter.
 * - Pas de balise `<form>` : le constructeur de pages contient ses propres boutons, qu'un
 *   `<form>` englobant transformerait en boutons d'envoi. Le bouton appelle directement
 *   `form.handleSubmit(...)`.
 */
export function CourseForm({
  initial,
  onSubmit,
  submitLabel = "Enregistrer",
}: CourseFormProps) {
  // Hors du React Compiler : ce composant lit `form.formState` (erreurs, envoi en cours), un objet
  // espion que le compilateur ne sait pas suivre ; mémorisé, le rendu ne suivrait plus les erreurs.
  "use no memo";
  const form = useForm({
    resolver: zodResolver(courseFormSchema),
    defaultValues: defaultValuesFor(initial),
    // Erreurs au premier envoi, puis corrigées à la frappe.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const { errors, isSubmitting } = form.formState;

  // N'est appelée que si le schéma est respecté. Une erreur du serveur (doublon, droits…)
  // est rangée dans `errors.root.server` et affichée sous le formulaire.
  const submitValid = async (values: CourseFormValues) => {
    try {
      await onSubmit(toCourseInput(values));
    } catch (err) {
      form.setError("root.server", {
        message: err instanceof Error ? err.message : String(err),
      });
    }
  };

  return (
    <Form {...form}>
      <div className="flex flex-col gap-6">
        {/* ── Métier ───────────────────────────────────────────────────── */}
        <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2 lg:grid-cols-3" data-tour="courses.form.slot">
          <legend className="px-2 text-sm font-medium">Métier</legend>

          <FormField
            control={form.control}
            name="disciplineId"
            render={({ field }) => (
              <FormItem className="gap-1">
                <FormLabel>Discipline</FormLabel>
                <FormControl>
                  <DisciplineSelect value={field.value} onChange={field.onChange} />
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
                <FormLabel>Public</FormLabel>
                <FormControl>
                  <select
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
                </FormControl>
                <FormMessage />
              </FormItem>
            )}
          />

          <FormField
            control={form.control}
            name="day"
            render={({ field }) => (
              <FormItem className="gap-1">
                <FormLabel>Jour</FormLabel>
                <FormControl>
                  <select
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
                </FormControl>
                <FormMessage />
              </FormItem>
            )}
          />

          <FormField
            control={form.control}
            name="beginTime"
            render={({ field }) => (
              <FormItem className="gap-1">
                <FormLabel>Début</FormLabel>
                <FormControl>
                  <TimeInput value={field.value} onChange={field.onChange} />
                </FormControl>
                <FormMessage />
              </FormItem>
            )}
          />

          <FormField
            control={form.control}
            name="endTime"
            render={({ field }) => (
              <FormItem className="gap-1">
                <FormLabel>Fin</FormLabel>
                <FormControl>
                  <TimeInput value={field.value} onChange={field.onChange} />
                </FormControl>
                <FormMessage />
              </FormItem>
            )}
          />

          <FormField
            control={form.control}
            name="instructorId"
            render={({ field }) => (
              <FormItem className="gap-1">
                <FormLabel>Instructeur</FormLabel>
                <FormControl>
                  <InstructorSelect
                    value={field.value ?? null}
                    onChange={field.onChange}
                    emptyLabel="— Celui de la discipline —"
                  />
                </FormControl>
                <FormMessage />
              </FormItem>
            )}
          />

          <FormField
            control={form.control}
            name="requisitesText"
            render={({ field }) => (
              <FormItem className="col-span-full gap-1">
                <FormLabel>Prérequis (un par ligne)</FormLabel>
                <FormControl>
                  <textarea
                    rows={3}
                    {...field}
                    className="rounded border border-input bg-background px-2 py-1 font-mono text-xs"
                  />
                </FormControl>
                <FormMessage />
              </FormItem>
            )}
          />
        </fieldset>

        {/* ── Contenu (PageBuilder) ────────────────────────────────────── */}
        <fieldset className="rounded-lg border border-border p-4" data-tour="courses.form.content">
          <legend className="px-2 text-sm font-medium">Contenu de la page</legend>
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

        {/* ── Action ────────────────────────────────────────────────────── */}
        {errors.root?.server && (
          <pre className="whitespace-pre-wrap rounded-md border border-destructive/40 bg-destructive/5 p-3 text-sm text-destructive">
            {errors.root.server.message}
          </pre>
        )}

        <div className="flex justify-end" data-tour="courses.form.submit">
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
