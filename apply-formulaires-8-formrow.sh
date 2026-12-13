#!/usr/bin/env bash
# apply-formulaires-8-formrow.sh
# FormRow : un composant de ligne de formulaire sans contexte (Controller + libellé + erreur + a11y),
# CourseForm passé dessus, et les composants maison qui transmettent enfin aria-invalid / aria-describedby.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

ROW=apps/web/src/components/ui/FormRow.tsx
CF=apps/web/src/features/admin/courses/forms/CourseForm.tsx
CF_ATTENDU=dedf3fcc9ef5d67319d2eea9726471aa8364938137fcc02112cb3065105d2152

if [ -f "$ROW" ]; then echo "✔ déjà appliqué (FormRow.tsx existe)"; exit 0; fi
if [ -z "${AKFC_APPLY_ONLY:-}" ] && [ -n "$(git status --porcelain)" ]; then
  echo "✖ des modifications non commitées sont présentes : commite ou mets-les de côté d'abord"; exit 1
fi

restore() { git checkout -- . 2>/dev/null || true; rm -f "$ROW"; echo "↩ fichiers restaurés"; }
trap 'restore' ERR

# CourseForm est réécrit en entier : on vérifie d'abord qu'il est exactement celui qui a servi de base.
python3 - "$CF" "$CF_ATTENDU" <<'PY'
import hashlib, sys
h = hashlib.sha256(open(sys.argv[1], "rb").read()).hexdigest()
assert h == sys.argv[2], "CourseForm.tsx a changé depuis la préparation du script : rien n'est modifié"
PY

cat > "$ROW" <<'__FORMROW__'
"use client";

import { useId, type ReactElement } from "react";
import {
  Controller,
  type ControllerProps,
  type ControllerRenderProps,
  type FieldPath,
  type FieldValues,
} from "react-hook-form";

import { cn } from "#lib/utils/utils.ts";
import { Label } from "#components/ui/Label.tsx";

/**
 * Une ligne de formulaire : un libellé, un champ, une aide facultative et l'erreur du champ.
 *
 * C'est un `Controller` de React Hook Form, plus ce que chaque champ demandait d'écrire à la main :
 * l'`id` partagé par le libellé et le champ, `aria-invalid`, `aria-describedby`, le message
 * d'erreur. Tout passe par des props visibles : pas de contexte caché.
 *
 *   <FormRow control={form.control} name="beginTime" label="Début"
 *     render={(field, a11y) => <TimeInput {...a11y} value={field.value} onChange={field.onChange} />} />
 *
 * Aucun générique n'est écrit à l'usage : TypeScript les déduit de `control` et de `name`.
 */

/**
 * Les attributs d'accessibilité calculés par `FormRow`, à étaler (`{...a11y}`) sur le champ.
 * Un composant maison doit les accepter et les poser sur son élément de saisie.
 */
export interface A11yProps {
  /** L'id que le libellé désigne par `htmlFor`. */
  id: string;
  /** Vrai quand la valeur est refusée : le lecteur d'écran l'annonce. */
  "aria-invalid": boolean;
  /** Les ids de l'aide et du message d'erreur, lus par le lecteur d'écran sur le champ. */
  "aria-describedby"?: string;
}

/**
 * Les props de `FormRow`.
 *
 * - `TFieldValues` : le type des valeurs du formulaire (ici `CourseFormValues`), lu sur `control`.
 * - `TName` : le nom exact du champ, l'un des noms de `FieldPath<TFieldValues>` ; TypeScript refuse
 *   un nom qui n'existe pas. Le retenir permet de donner à `field.value` le type de CE champ.
 * - `TTransformedValues` : le type des valeurs après le schéma (Zod peut les transformer), lu lui
 *   aussi sur `control`. Le `=` donne une valeur par défaut : sans transformation, c'est le même type.
 *
 * On reprend toutes les props d'un `Controller` (`control`, `name`…) sauf `render`, remplacé par le
 * nôtre, qui reçoit en plus les attributs d'accessibilité.
 */
export type FormRowProps<
  TFieldValues extends FieldValues,
  TName extends FieldPath<TFieldValues>,
  TTransformedValues = TFieldValues,
> = Omit<ControllerProps<TFieldValues, TName, TTransformedValues>, "render"> & {
  /** Le texte du libellé. Un simple texte : il n'entre dans aucun calcul de type. */
  label: string;
  /** Une aide facultative, affichée sous le champ et reliée à lui par `aria-describedby`. */
  description?: string;
  /** Classes de la ligne (par exemple `col-span-full`). */
  className?: string;
  /**
   * Dessine le champ. `field` porte `value` (du type du champ `TName`), `onChange`, `onBlur`, `name`
   * et `ref` ; `a11y` porte l'id et les attributs d'accessibilité.
   */
  render: (field: ControllerRenderProps<TFieldValues, TName>, a11y: A11yProps) => ReactElement;
};

export function FormRow<
  TFieldValues extends FieldValues,
  TName extends FieldPath<TFieldValues>,
  TTransformedValues = TFieldValues,
>({
  label,
  description,
  className,
  render,
  ...controllerProps
}: FormRowProps<TFieldValues, TName, TTransformedValues>) {
  // Un id unique et stable par ligne : le même côté serveur et côté navigateur.
  const id = useId();
  const descriptionId = `${id}-description`;
  const errorId = `${id}-error`;

  return (
    <Controller
      {...controllerProps}
      render={({ field, fieldState }) => {
        const message = fieldState.error?.message;
        // On ne désigne que ce qui est affiché : un id sans élément ne servirait à rien.
        const describedBy =
          [description ? descriptionId : null, message ? errorId : null].filter(Boolean).join(" ") ||
          undefined;

        return (
          <div className={cn("grid gap-1", className)}>
            <Label
              htmlFor={id}
              data-error={fieldState.invalid}
              className="data-[error=true]:text-destructive"
            >
              {label}
            </Label>
            {render(field, { id, "aria-invalid": fieldState.invalid, "aria-describedby": describedBy })}
            {description && (
              <p id={descriptionId} className="text-sm text-muted-foreground">
                {description}
              </p>
            )}
            {message && (
              <p id={errorId} className="text-sm text-destructive">
                {message}
              </p>
            )}
          </div>
        );
      }}
    />
  );
}
__FORMROW__

cat > "$CF" <<'__COURSEFORM__'
"use client";

import { Controller, useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import type { Course } from "@prisma/client";

import { PageBuilder } from "#features/page-builder/index.ts";
import { finderStorageAdapter } from "#features/finder-adapters/storage/finderStorage.adapter.ts";
import { APP_ROOT } from "@akfc/config/app.ts";

import { DisciplineSelect } from "#features/admin/common/components/DisciplineSelect.tsx";
import { InstructorSelect } from "#features/admin/common/components/InstructorSelect.tsx";
import { TimeInput } from "#features/admin/common/components/TimeInput.tsx";
import { FormRow } from "#components/ui/FormRow.tsx";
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
 *   formulaire ; chaque erreur s'affiche sous son champ (`FormRow`).
 * - **Les champs** sont presque tous des composants maison contrôlés (`value` + `onChange`) :
 *   `FormRow` (un `Controller` de React Hook Form, avec son libellé, son erreur et ses attributs
 *   d'accessibilité) fait le lien. Chaque champ étale `a11y` sur son élément de saisie.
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
    <div className="flex flex-col gap-6">
      {/* ── Métier ───────────────────────────────────────────────────── */}
      <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2 lg:grid-cols-3" data-tour="courses.form.slot">
        <legend className="px-2 text-sm font-medium">Métier</legend>

        <FormRow
          control={form.control}
          name="disciplineId"
          label="Discipline"
          render={(field, a11y) => (
            <DisciplineSelect {...a11y} value={field.value} onChange={field.onChange} />
          )}
        />

        <FormRow
          control={form.control}
          name="audience"
          label="Public"
          render={(field, a11y) => (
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
          render={(field, a11y) => (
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
          render={(field, a11y) => (
            <TimeInput {...a11y} value={field.value} onChange={field.onChange} />
          )}
        />

        <FormRow
          control={form.control}
          name="endTime"
          label="Fin"
          render={(field, a11y) => (
            <TimeInput {...a11y} value={field.value} onChange={field.onChange} />
          )}
        />

        <FormRow
          control={form.control}
          name="instructorId"
          label="Instructeur"
          render={(field, a11y) => (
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
          render={(field, a11y) => (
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
  );
}
__COURSEFORM__

python3 - <<'PY'
from pathlib import Path

def edit(path, pairs):
    p = Path(path); s = p.read_text()
    for a, b in pairs:
        n = s.count(a)
        assert n == 1, f"{path} : ancre trouvée {n} fois : {a[:70]!r}"
        s = s.replace(a, b)
    p.write_text(s)

IMPORT = 'import type { A11yProps } from "#components/ui/FormRow.tsx";\n'
C = "apps/web/src/features/admin/common/components/"

edit(C + "TimeInput.tsx", [
    ('// "use client";\n', '// "use client";\n\n' + IMPORT),
    ("export interface TimeInputProps {", "export interface TimeInputProps extends Partial<A11yProps> {"),
    ("export function TimeInput({ value, onChange, id }: TimeInputProps) {",
     "export function TimeInput({ value, onChange, id, ...aria }: TimeInputProps) {"),
    ('        aria-label="Heures"\n', '        aria-label="Heures"\n        {...aria}\n'),
    ('        aria-label="Minutes"\n', '        aria-label="Minutes"\n        {...aria}\n'),
])

edit(C + "DisciplineSelect.tsx", [
    ('import { trpc } from "#core/trpc/trpcClient.ts";\n', 'import { trpc } from "#core/trpc/trpcClient.ts";\n' + IMPORT),
    ("export interface DisciplineSelectProps {", "export interface DisciplineSelectProps extends Partial<A11yProps> {"),
    ("  className,\n}: DisciplineSelectProps) {", "  className,\n  ...aria\n}: DisciplineSelectProps) {"),
    ("      id={id}\n      value={String(value)}", "      id={id}\n      {...aria}\n      value={String(value)}"),
])

edit(C + "InstructorSelect.tsx", [
    ('import { trpc } from "#core/trpc/trpcClient.ts";\n', 'import { trpc } from "#core/trpc/trpcClient.ts";\n' + IMPORT),
    ("export interface InstructorSelectProps {", "export interface InstructorSelectProps extends Partial<A11yProps> {"),
    ('  emptyLabel = "— Choisir —",\n}: InstructorSelectProps) {', '  emptyLabel = "— Choisir —",\n  ...aria\n}: InstructorSelectProps) {'),
    ('      id={id}\n      value={value ?? ""}', '      id={id}\n      {...aria}\n      value={value ?? ""}'),
])

D = "apps/web/content/docs/dev/"
edit(D + "domaine/les-conventions.mdx", [
    ('snippetStart="export function TimeInput({ value, onChange, id }: TimeInputProps) {"',
     'snippetStart="export function TimeInput({ value, onChange, id, ...aria }: TimeInputProps) {"'),
])

edit(D + "formulaires/choisir-son-modele.mdx", [
    ("`FormField` (le `Controller` de React Hook Form, habillé par les composants de formulaire du projet) fait le lien : il leur passe la valeur et la fonction qui la change.",
     "`FormRow`, un composant du projet, fait le lien. C'est un `Controller` de React Hook Form : il leur passe la valeur et la fonction qui la change. Il ajoute ce que chaque champ demandait d'écrire à la main : le libellé relié au champ par un `id`, le message d'erreur, et les attributs `aria-invalid` et `aria-describedby` que le lecteur d'écran annonce. Il remet ces attributs au champ dans un second argument, `a11y`, à étaler sur son élément de saisie."),
    ("""  snippetStart='            name="beginTime"'
  snippetEnd="          />\"""", """  snippetStart='          name="beginTime"'
  snippetEnd="        />\""""),
    ('snippetTitle="Un composant maison branché par FormField"', 'snippetTitle="Un composant maison branché par FormRow"'),
    ("`field.value` a le type de ce champ précis (un nombre au format HHMM pour une heure).",
     "`field.value` a le type de ce champ précis (un nombre au format HHMM pour une heure). TypeScript déduit ces types de `control` et de `name` : aucun générique n'est écrit à l'usage. Les composants de saisie du projet (`TimeInput`, `DisciplineSelect`, `InstructorSelect`) acceptent les attributs de `a11y` et les posent sur leur élément."),
])
print("✔ éditions appliquées")
PY

trap - ERR
if [ -n "${AKFC_APPLY_ONLY:-}" ]; then echo "AKFC_APPLY_ONLY : pas de vérification ni de commit"; exit 0; fi

trap 'restore' ERR
pnpm prisma generate >/dev/null
pnpm check
trap - ERR

git add -A
git commit -q -F - <<'MSG'
Formulaires : FormRow, une ligne de formulaire sans contexte

- FormRow (components/ui) : Controller de React Hook Form + libellé + aide + erreur, et les
  attributs d'accessibilité (id, aria-invalid, aria-describedby) remis au champ par un argument
  a11y. Mêmes génériques que FormField, aucun contexte.
- CourseForm passe sur FormRow ; le contenu (PageBuilder) garde un simple Controller.
- TimeInput, DisciplineSelect, InstructorSelect acceptent et posent aria-invalid et
  aria-describedby.
- Doc : chapitre « Choisir son modèle » et conventions mis à jour.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "✔ commit : $(git log --oneline -1)"