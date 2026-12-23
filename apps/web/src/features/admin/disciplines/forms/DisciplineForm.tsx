"use client";

import { Controller, FormProvider, useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";
import type { Discipline } from "@prisma/client";

import {
  DISCIPLINE_TYPE_VALUES,
  type DisciplineTypeValue,
} from "@akfc/contracts/shared/disciplineType.ts";
import { DISCIPLINE_TYPE_LABELS, optionsOf } from "#lib/format/index.ts";

import { PageBuilder } from "#features/page-builder/index.ts";
import { finderStorageAdapter } from "#features/finder-adapters/storage/finderStorage.adapter.ts";
import { APP_ROOT } from "@akfc/config/app.ts";
import { SummaryFormFields, useSummaryLimitCheck } from "#features/admin/common/SummaryFormFields.tsx";
import { useAutoSlug } from "#features/admin/common/hooks/useAutoSlug.ts";
import { FormRow } from "#components/ui/FormRow.tsx";

import { CategorySelect } from "#features/admin/common/components/CategorySelect.tsx";
import { OriginSelect } from "#features/admin/common/components/OriginSelect.tsx";
import { FamilySelect } from "#features/admin/common/components/FamilySelect.tsx";
import { InstructorSelect } from "#features/admin/common/components/InstructorSelect.tsx";

import {
  emptyPageContentV1,
  parsePageContentV1,
  type PageContentV1,
} from "@akfc/contracts/page/index.ts";
import {
  disciplineFormSchema,
  type DisciplineInput,
  type DisciplineFormValues,
} from "@akfc/contracts/disciplines/discipline.schema.ts";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Reprise de l'ancien format de la présentation synthétique              */
/* ─────────────────────────────────────────────────────────────────────── */

/**
 * Défait une présentation rédigée AVANT la refonte, sans rien écrire en base.
 *
 * L'ancien format rangeait texte et image dans un même bloc (« média-texte »
 * ou « texte enrobant une image »), désormais hors palette. Sans cette
 * reprise, ouvrir une fiche existante afficherait un builder vide et ferait
 * perdre le texte au premier enregistrement.
 *
 * Le texte de chaque bloc devient un bloc texte ordinaire ; la première image
 * de BIBLIOTHÈQUE rencontrée alimente le champ image.
 *
 * Les images d'avatar sont ignorées à dessein : un avatar n'est pas un
 * `MediaAsset` et n'a pas d'identifiant que ce champ puisse porter. Mieux
 * vaut un champ visiblement vide qu'une référence silencieusement fausse.
 */
function splitLegacySummary(raw: unknown): {
  text: PageContentV1;
  mediaId: string | null;
} {
  const parsed = parsePageContentV1(raw);

  const carrier = parsed.blocks.find(
    (block) =>
      (block.type === "media-text" || block.type === "float-text") &&
      block.media?.kind === "library",
  );
  const mediaId =
    carrier &&
    (carrier.type === "media-text" || carrier.type === "float-text") &&
    carrier.media?.kind === "library"
      ? carrier.media.mediaId
      : null;

  const blocks: PageContentV1["blocks"] = parsed.blocks.flatMap((block) => {
    if (block.type === "tiptap") return [block];
    if (block.type === "media-text" || block.type === "float-text") {
      return [{ id: block.id, type: "tiptap" as const, content: block.content ?? {} }];
    }
    // Galeries, audios, documents : sans place dans une carte, et sans texte
    // à préserver. On les laisse tomber plutôt que de les rendre inéditables.
    return [];
  });

  return { text: { version: 1, blocks }, mediaId };
}

/* ─────────────────────────────────────────────────────────────────────── */
/*  Types                                                                  */
/* ─────────────────────────────────────────────────────────────────────── */

export interface DisciplineFormProps {
  /** Pré-remplissage en mode édition. Absent en création. */
  initial?: Discipline;
  /**
   * Fournie par la page : reçoit l'entrée du serveur (`DisciplineInput`) et appelle la mutation
   * tRPC, `create` en création, `update` en édition. Le formulaire ne sait pas lequel des deux.
   */
  onSubmit: (input: DisciplineInput) => Promise<void>;
}

/* ─────────────────────────────────────────────────────────────────────── */
/*  Constantes & helpers                                                   */
/* ─────────────────────────────────────────────────────────────────────── */

const DISCIPLINE_TYPES = optionsOf(DISCIPLINE_TYPE_VALUES, DISCIPLINE_TYPE_LABELS);

/** Les valeurs de départ : celles de la discipline en édition, sinon un brouillon vide. */
function defaultValuesFor(initial?: Discipline): DisciplineFormValues {
  // Reprise de l'ancien format : ouvrir une fiche n'écrit rien.
  const legacy = splitLegacySummary(initial?.summary);
  return {
    name: initial?.name ?? "",
    slug: initial?.slug ?? "",
    type: initial?.type ?? "MARTIAL_ART",
    // 0 = « rien de sélectionné » : le schéma le refuse avec son message.
    categoryId: initial?.categoryId ?? 0,
    // "" = aucun instructeur choisi : le schéma le refuse avec son message.
    instructorId: initial?.instructorId ?? "",
    familyId: initial?.familyId ?? null,
    originId: initial?.originId ?? null,
    school: initial?.school ?? "",
    classification: initial?.classification ?? "",
    // Un contenu invalide ou ancien en base devient un contenu vide plutôt que de casser le formulaire.
    description: initial ? parsePageContentV1(initial.description) : emptyPageContentV1(),
    summary: initial ? legacy.text : emptyPageContentV1(),
    summaryMediaId: initial ? (initial.summaryMediaId ?? legacy.mediaId) : null,
  };
}

/**
 * Les valeurs du formulaire deviennent l'entrée du serveur : un texte vide devient `null`, et la
 * date de publication est décidée par le bouton (`publish`) : « Publier » pose une date (ou garde
 * celle qui existait), « Enregistrer en brouillon » la retire.
 *
 * Le trajet des valeurs :
 *   le magasin de React Hook Form (avant validation)
 *     → validation par `disciplineFormSchema` → `DisciplineFormValues` (reçu par `submitValid`)
 *     → `toDisciplineInput` → `DisciplineInput` (envoyé au serveur par `onSubmit`)
 */
function toDisciplineInput(
  { school, classification, ...rest }: DisciplineFormValues,
  publish: boolean,
  currentPublicationDate: Date | null,
): DisciplineInput {
  return {
    ...rest,
    school: school === "" ? null : school,
    classification: classification === "" ? null : classification,
    publicationDate: publish ? (currentPublicationDate ?? new Date()) : null,
  };
}

const inputClass = "rounded border border-input bg-background px-2 py-1 text-sm";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Composant                                                              */
/* ─────────────────────────────────────────────────────────────────────── */

/**
 * Formulaire d'une discipline (`Discipline`) : React Hook Form + mutation tRPC, sur le modèle du
 * formulaire des cours.
 *
 *   1. **Identité** — nom, slug, type, catégorie, instructeur principal
 *   2. **Origine et classification** — origine culturelle, famille, école, classification
 *   3. **Description** — constructeur de pages
 *   4. **Présentation synthétique** — la carte de l'accueil (`SummaryFormFields`)
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React : taper ne relance pas de rendu. Le composant ne refait son rendu que pour ce à quoi il
 *   est abonné : `errors` et `isSubmitting` (lus dans `formState`).
 * - **Les règles** viennent du schéma partagé `disciplineFormSchema` (packages/contracts) : les
 *   mêmes que le serveur applique à l'entrée de `discipline.create`. `zodResolver` les branche sur
 *   le formulaire ; chaque erreur s'affiche sous son champ (`FormRow`).
 * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
 *   aide, son erreur et ses attributs d'accessibilité). Chaque champ étale `a11y` sur son élément de
 *   saisie. La description, un groupe de blocs, est branchée par un `Controller` seul ; la
 *   présentation synthétique, bloc partagé, retrouve le formulaire par `FormProvider`.
 * - **L'envoi** passe par la page, qui appelle la mutation tRPC (`onSubmit`). Pas de server
 *   action ici : les contenus des constructeurs de pages sont des objets, qu'un `FormData` ne sait
 *   pas transporter.
 * - **Un vrai `<form>`.** Il s'envoie par un bouton `type="submit"` ou par la touche Entrée dans un
 *   champ, et les lecteurs d'écran le reconnaissent comme formulaire. Les autres boutons déclarent
 *   `type="button"` : ils ne l'envoient pas (règle ESLint `react/button-has-type`). `noValidate` :
 *   la validation est celle du schéma, affichée sous chaque champ ; le navigateur n'y ajoute pas ses
 *   propres bulles.
 * - **Deux boutons d'envoi, un formulaire** : « Enregistrer en brouillon » et « Publier » sont tous
 *   deux `type="submit"`. Le navigateur dit lequel a servi (`submitter`) ; « Publier » porte
 *   `value="publish"`. La validation est la même ; seule la décision sur la date de publication
 *   change. Entrée dans un champ envoie par le premier bouton d'envoi, le brouillon : sans risque de
 *   publier par mégarde.
 *
 * Le slug suit le nom tant que l'administrateur n'y a pas touché (`useAutoSlug`). La catégorie ne
 * se modifie plus après la création : en édition, elle est affichée, pas proposée.
 */
export function DisciplineForm({
  initial,
  onSubmit,
}: DisciplineFormProps) {
  // Hors du React Compiler. Ce composant lit `form.formState` (erreurs, envoi en cours), un objet
  // espion : React Hook Form le modifie en place, et le lire y abonne le composant. Le compilateur
  // suppose l'inverse (un changement crée un nouvel objet, une lecture ne fait rien) : mémorisé, le
  // rendu resservirait d'anciennes valeurs. Les abonnements, eux, continuent de fonctionner.
  "use no memo";

  // React Hook Form : valeurs, erreurs, envoi en cours, validation par le schéma partagé.
  // Ses types sont déduits du résolveur : les valeurs avant validation (le magasin, `field.value`)
  // et après validation (`DisciplineFormValues`, reçu par `submitValid`).
  const form = useForm({
    resolver: zodResolver(disciplineFormSchema),
    defaultValues: defaultValuesFor(initial),
    // Erreurs au premier envoi, puis corrigées à la frappe.
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  // Lire ces deux propriétés y abonne le composant : parmi tout `formState`, seuls leurs changements
  // relancent son rendu.
  const { errors, isSubmitting } = form.formState;
  const autoSlug = useAutoSlug(form, "name", "slug", !!initial);
  const summaryTooLong = useSummaryLimitCheck("la description ci-dessus");
  const isEditMode = !!initial;

  // N'est appelée que si le schéma est respecté ; `publish` vient du bouton. Une erreur du serveur
  // (slug déjà pris, droits…) est rangée dans `errors.root.server` et affichée sous le formulaire.
  const submitValid = async (values: DisciplineFormValues, publish: boolean): Promise<void> => {
    // La limite du résumé est un réglage du site, lu au chargement : pas une règle du schéma.
    const tooLong = summaryTooLong(values.summary as PageContentV1);
    if (tooLong) {
      form.setError("summary", { message: tooLong });
      return;
    }
    try {
      await onSubmit(toDisciplineInput(values, publish, initial?.publicationDate ?? null));
    } catch (err) {
      form.setError("root.server", {
        message: err instanceof Error ? err.message : String(err),
      });
    }
  };

  // Le bouton qui a envoyé le formulaire décide de la publication.
  const submit = form.handleSubmit((values, event) => {
    const submitter = (event?.nativeEvent as SubmitEvent | undefined)?.submitter;
    return submitValid(values, submitter instanceof HTMLButtonElement && submitter.value === "publish");
  });

  return (
    // `FormProvider` : pour la présentation synthétique seule, qui y retrouve le formulaire.
    <FormProvider {...form}>
      <form onSubmit={submit} noValidate className="flex flex-col gap-6">
        {/* ── Identité ─────────────────────────────────────────────────── */}
        <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="disciplines.form.identity">
          <legend className="px-2 text-sm font-medium">Identité</legend>

          <FormRow
            control={form.control}
            name="name"
            label="Nom *"
            renderField={(field, a11y) => (
              <input
                {...a11y}
                type="text"
                {...field}
                onChange={(e) => {
                  field.onChange(e);
                  autoSlug.onSourceChange(e.target.value);
                }}
                placeholder="Karaté Shotokan"
                className={inputClass}
              />
            )}
          />

          <FormRow
            control={form.control}
            name="slug"
            label="Slug *"
            labelAction={
              <button
                type="button"
                onClick={autoSlug.regenerate}
                className="text-xs font-normal text-muted-foreground underline hover:text-foreground"
              >
                régénérer depuis le nom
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
                placeholder="karate-shotokan"
                className={`${inputClass} font-mono text-xs`}
              />
            )}
          />

          <FormRow
            control={form.control}
            name="type"
            label="Type *"
            renderField={(field, a11y) => (
              <select
                {...a11y}
                value={field.value}
                onChange={(e) => field.onChange(e.target.value as DisciplineTypeValue)}
                onBlur={field.onBlur}
                className={inputClass}
              >
                {DISCIPLINE_TYPES.map((t) => (
                  <option key={t.value} value={t.value}>
                    {t.label}
                  </option>
                ))}
              </select>
            )}
          />

          <FormRow
            control={form.control}
            name="categoryId"
            label="Catégorie *"
            description={isEditMode ? "Elle ne se modifie plus après la création." : undefined}
            renderField={(field, a11y) =>
              isEditMode ? (
                <input
                  {...a11y}
                  type="text"
                  value={`Catégorie #${field.value}`}
                  disabled
                  className="cursor-not-allowed rounded border border-input bg-muted px-2 py-1 text-sm text-muted-foreground"
                />
              ) : (
                <CategorySelect {...a11y} value={field.value} onChange={field.onChange} />
              )
            }
          />

          <FormRow
            control={form.control}
            name="instructorId"
            label="Instructeur principal *"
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

        {/* ── Origine et classification ───────────────────────────────── */}
        <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="disciplines.form.origin">
          <legend className="px-2 text-sm font-medium">Origine et classification</legend>

          <FormRow
            control={form.control}
            name="originId"
            label="Origine culturelle"
            renderField={(field, a11y) => (
              <OriginSelect {...a11y} value={field.value} onChange={field.onChange} />
            )}
          />

          <FormRow
            control={form.control}
            name="familyId"
            label="Famille"
            renderField={(field, a11y) => (
              <FamilySelect {...a11y} value={field.value} onChange={field.onChange} />
            )}
          />

          <FormRow
            control={form.control}
            name="school"
            label="École"
            renderField={(field, a11y) => (
              <input {...a11y} type="text" {...field} placeholder="Shōtōkan, Aikikai…" className={inputClass} />
            )}
          />

          <FormRow
            control={form.control}
            name="classification"
            label="Classification"
            renderField={(field, a11y) => (
              <input
                {...a11y}
                type="text"
                {...field}
                placeholder="Sport olympique, art martial traditionnel…"
                className={inputClass}
              />
            )}
          />
        </fieldset>

        {/* ── Description (PageBuilder) ───────────────────────────────── */}
        <fieldset className="rounded-lg border border-border p-4" data-tour="disciplines.form.description">
          <legend className="px-2 text-sm font-medium">Description (PageBuilder)</legend>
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

        {/* ── Présentation synthétique (builder restreint) ─────────────── */}
        <div data-tour="disciplines.form.summary">
          <SummaryFormFields
            legend="Présentation synthétique (page d'accueil)"
            help={
              <>
                Une image et quelques lignes, affichées en carte sur la page
                d&apos;accueil avec un lien vers la page complète ci-dessus. Dans la
                carte, l&apos;image se place au-dessus du texte. Laissez vide pour
                que cette discipline ne figure pas sur l&apos;accueil.
              </>
            }
          />
        </div>

        {/* ── Action ──────────────────────────────────────────────────── */}
        {errors.root?.server && (
          <pre className="whitespace-pre-wrap rounded-md border border-destructive/40 bg-destructive/5 p-3 text-sm text-destructive">
            {errors.root.server.message}
          </pre>
        )}

        <div className="flex justify-end gap-2" data-tour="disciplines.form.submit">
          <button
            type="submit"
            disabled={isSubmitting}
            className="rounded-md bg-secondary px-4 py-2 text-sm font-medium text-foreground transition-colors hover:bg-secondary/80 disabled:opacity-50"
          >
            {isSubmitting ? "Enregistrement…" : "Enregistrer en brouillon"}
          </button>
          <button
            type="submit"
            value="publish"
            disabled={isSubmitting}
            className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50"
          >
            {isSubmitting ? "Enregistrement…" : "Publier"}
          </button>
        </div>
      </form>
    </FormProvider>
  );
}
