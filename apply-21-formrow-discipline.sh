#!/usr/bin/env bash
# apply-21-formrow-discipline.sh
# Formulaire d'une discipline (DisciplineForm) sur FormRow : les cinq formulaires riches suivent
# désormais le même modèle que celui des cours.
#   - lignes par FormRow (slug avec labelAction ; catégorie non modifiable en édition dite par
#     l'aide de la ligne) ; description par un Controller ; présentation synthétique par le
#     FormProvider de React Hook Form ;
#   - CategorySelect et FamilySelect acceptent les attributs a11y ; FamilySelect charge ses
#     familles par trpc…useQuery, comme les autres sélecteurs ;
#   - JSDoc alignées (DisciplineForm, discipline.schema.ts).
#
# Prérequis : apply-20 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if ! grep -q 'Form.tsx' apps/web/src/features/admin/disciplines/forms/DisciplineForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
! grep -q 'Form.tsx' apps/web/src/features/admin/seminars/forms/SeminarForm.tsx || { echo "✖ lance d'abord apply-20-formrow-seminar.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/admin/common/components/CategorySelect.tsx b/apps/web/src/features/admin/common/components/CategorySelect.tsx
index 1183e15..fff62a9 100644
--- a/apps/web/src/features/admin/common/components/CategorySelect.tsx
+++ b/apps/web/src/features/admin/common/components/CategorySelect.tsx
@@ -1,12 +1,17 @@
 "use client";
 
 import { trpc } from "#core/trpc/trpcClient.ts";
+import type { A11yProps } from "#components/ui/FormRow.tsx";
 
 /* ─────────────────────────────────────────────────────────────────────── */
 /*  Props                                                                  */
 /* ─────────────────────────────────────────────────────────────────────── */
 
-export interface CategorySelectProps {
+/**
+ * `id`, `aria-invalid`, `aria-describedby` : posés sur le `<select>`, pour qu'un libellé le désigne
+ * et qu'un lecteur d'écran annonce son erreur. `FormRow` les fournit (`a11y`).
+ */
+export interface CategorySelectProps extends Partial<A11yProps> {
   /**
    * ID de la catégorie sélectionnée. `0` = placeholder (rien de choisi).
    * Convention alignée sur `DisciplineSelect`.
@@ -14,8 +19,6 @@ export interface CategorySelectProps {
   value: number;
   /** Notifié au changement avec le nouvel ID. */
   onChange: (value: number) => void;
-  /** Optionnel : ID du select pour `<label htmlFor>`. */
-  id?: string;
   /** Optionnel : classes Tailwind supplémentaires. */
   className?: string;
 }
@@ -34,21 +37,21 @@ export interface CategorySelectProps {
  * doit valider que la valeur finale est différente de 0 avant de
  * soumettre (cf. DisciplineForm).
  *
- * Réutilisable dans tout form qui doit sélectionner une catégorie.
- * Vit sous `features/admin/common/components/` parce que pas
- * spécifique à une entité métier.
+ * Réutilisable dans tout formulaire qui doit sélectionner une catégorie.
+ * Vit sous `features/admin/common/components/` parce qu'il n'est
+ * spécifique à aucune entité métier.
  */
 export function CategorySelect({
   value,
   onChange,
-  id,
   className,
+  ...aria
 }: CategorySelectProps) {
   const { data: categories, isLoading } = trpc.category.getAll.useQuery();
 
   return (
     <select
-      id={id}
+      {...aria}
       value={String(value)}
       onChange={(e) => onChange(Number(e.target.value))}
       className={
diff --git a/apps/web/src/features/admin/common/components/FamilySelect.tsx b/apps/web/src/features/admin/common/components/FamilySelect.tsx
index f48ea0c..5fc72e2 100644
--- a/apps/web/src/features/admin/common/components/FamilySelect.tsx
+++ b/apps/web/src/features/admin/common/components/FamilySelect.tsx
@@ -1,14 +1,17 @@
 "use client";
 
-import { useEffect, useState } from "react";
-import { trpcClient } from "#core/trpc/trpcClient.ts";
-import type { DisciplineFamily } from "@prisma/client";
+import { trpc } from "#core/trpc/trpcClient.ts";
+import type { A11yProps } from "#components/ui/FormRow.tsx";
 
 /* ─────────────────────────────────────────────────────────────────────── */
 /*  Types                                                                  */
 /* ─────────────────────────────────────────────────────────────────────── */
 
-export interface FamilySelectProps {
+/**
+ * `id`, `aria-invalid`, `aria-describedby` : posés sur le `<select>`, pour qu'un libellé le désigne
+ * et qu'un lecteur d'écran annonce son erreur. `FormRow` les fournit (`a11y`).
+ */
+export interface FamilySelectProps extends Partial<A11yProps> {
   /** Famille sélectionnée (`null` = aucune). */
   value: number | null;
   /** Appelée au changement. `null` quand l'admin choisit « Aucune ». */
@@ -20,37 +23,19 @@ export interface FamilySelectProps {
 /* ─────────────────────────────────────────────────────────────────────── */
 
 /**
- * Sélecteur de `DisciplineFamily`. Charge la liste via
- * `disciplineFamily.getAll` au montage et la rend dans un `<select>`.
+ * Sélecteur de `DisciplineFamily`, branché sur `disciplineFamily.getAll`, comme les autres
+ * sélecteurs de `features/admin/common/components/` (`OriginSelect`, `CategorySelect`…).
  *
  * La famille est **optionnelle** sur une discipline, d'où l'option
  * « Aucune » (value `0` côté DOM, mappée vers `null`). Calqué sur le
  * contrat de `OriginSelect` : `value: number | null` / `onChange`.
  */
-export function FamilySelect({ value, onChange }: FamilySelectProps) {
-  const [families, setFamilies] = useState<DisciplineFamily[]>([]);
-  const [isLoading, setIsLoading] = useState<boolean>(true);
-
-  useEffect(() => {
-    let cancelled = false;
-    trpcClient.disciplineFamily.getAll
-      .query()
-      .then((data) => {
-        if (!cancelled) {
-          setFamilies(data);
-          setIsLoading(false);
-        }
-      })
-      .catch(() => {
-        if (!cancelled) setIsLoading(false);
-      });
-    return () => {
-      cancelled = true;
-    };
-  }, []);
+export function FamilySelect({ value, onChange, ...aria }: FamilySelectProps) {
+  const { data: families, isLoading } = trpc.disciplineFamily.getAll.useQuery();
 
   return (
     <select
+      {...aria}
       value={value ?? 0}
       onChange={(e) => {
         const next = Number(e.target.value);
@@ -60,11 +45,11 @@ export function FamilySelect({ value, onChange }: FamilySelectProps) {
       className="rounded border border-input bg-background px-2 py-1 disabled:opacity-50"
     >
       <option value={0}>{isLoading ? "Chargement…" : "Aucune"}</option>
-      {families.map((family) => (
+      {families?.map((family) => (
         <option key={family.id} value={family.id}>
           {family.name}
         </option>
       ))}
     </select>
   );
-}
\ No newline at end of file
+}
diff --git a/apps/web/src/features/admin/disciplines/forms/DisciplineForm.tsx b/apps/web/src/features/admin/disciplines/forms/DisciplineForm.tsx
index 7066d53..f310d91 100644
--- a/apps/web/src/features/admin/disciplines/forms/DisciplineForm.tsx
+++ b/apps/web/src/features/admin/disciplines/forms/DisciplineForm.tsx
@@ -1,6 +1,6 @@
 "use client";
 
-import { useForm } from "react-hook-form";
+import { Controller, FormProvider, useForm } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 import type { Discipline } from "@prisma/client";
 
@@ -15,14 +15,7 @@ import { finderStorageAdapter } from "#features/finder-adapters/storage/finderSt
 import { APP_ROOT } from "@akfc/config/app.ts";
 import { SummaryFormFields, useSummaryLimitCheck } from "#features/admin/common/SummaryFormFields.tsx";
 import { useAutoSlug } from "#features/admin/common/hooks/useAutoSlug.ts";
-import {
-  Form,
-  FormControl,
-  FormField,
-  FormItem,
-  FormLabel,
-  FormMessage,
-} from "#components/ui/Form.tsx";
+import { FormRow } from "#components/ui/FormRow.tsx";
 
 import { CategorySelect } from "#features/admin/common/components/CategorySelect.tsx";
 import { OriginSelect } from "#features/admin/common/components/OriginSelect.tsx";
@@ -97,7 +90,10 @@ function splitLegacySummary(raw: unknown): {
 export interface DisciplineFormProps {
   /** Pré-remplissage en mode édition. Absent en création. */
   initial?: Discipline;
-  /** Appelée à la soumission. */
+  /**
+   * Fournie par la page : reçoit l'entrée du serveur (`DisciplineInput`) et appelle la mutation
+   * tRPC, `create` en création, `update` en édition. Le formulaire ne sait pas lequel des deux.
+   */
   onSubmit: (input: DisciplineInput) => Promise<void>;
 }
 
@@ -134,6 +130,11 @@ function defaultValuesFor(initial?: Discipline): DisciplineFormValues {
  * Les valeurs du formulaire deviennent l'entrée du serveur : un texte vide devient `null`, et la
  * date de publication est décidée par le bouton (`publish`) : « Publier » pose une date (ou garde
  * celle qui existait), « Enregistrer en brouillon » la retire.
+ *
+ * Le trajet des valeurs :
+ *   le magasin de React Hook Form (avant validation)
+ *     → validation par `disciplineFormSchema` → `DisciplineFormValues` (reçu par `submitValid`)
+ *     → `toDisciplineInput` → `DisciplineInput` (envoyé au serveur par `onSubmit`)
  */
 function toDisciplineInput(
   { school, classification, ...rest }: DisciplineFormValues,
@@ -155,31 +156,54 @@ const inputClass = "rounded border border-input bg-background px-2 py-1 text-sm"
 /* ─────────────────────────────────────────────────────────────────────── */
 
 /**
- * Formulaire d'une `Discipline` : React Hook Form + mutation tRPC, sur le modèle du formulaire des
- * cours.
+ * Formulaire d'une discipline (`Discipline`) : React Hook Form + mutation tRPC, sur le modèle du
+ * formulaire des cours.
  *
  *   1. **Identité** — nom, slug, type, catégorie, instructeur principal
  *   2. **Origine et classification** — origine culturelle, famille, école, classification
  *   3. **Description** — constructeur de pages
  *   4. **Présentation synthétique** — la carte de l'accueil (`SummaryFormFields`)
  *
- * Les règles viennent du schéma partagé `disciplineFormSchema`, les mêmes que le serveur applique.
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React : taper ne relance pas de rendu. Le composant ne refait son rendu que pour ce à quoi il
+ *   est abonné : `errors` et `isSubmitting` (lus dans `formState`).
+ * - **Les règles** viennent du schéma partagé `disciplineFormSchema` (packages/contracts) : les
+ *   mêmes que le serveur applique à l'entrée de `discipline.create`. `zodResolver` les branche sur
+ *   le formulaire ; chaque erreur s'affiche sous son champ (`FormRow`).
+ * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
+ *   aide, son erreur et ses attributs d'accessibilité). Chaque champ étale `a11y` sur son élément de
+ *   saisie. La description, un groupe de blocs, est branchée par un `Controller` seul ; la
+ *   présentation synthétique, bloc partagé, retrouve le formulaire par `FormProvider`.
+ * - **L'envoi** passe par la page, qui appelle la mutation tRPC (`onSubmit`). Pas de server
+ *   action ici : les contenus des constructeurs de pages sont des objets, qu'un `FormData` ne sait
+ *   pas transporter.
+ * - **Un vrai `<form>`.** Il s'envoie par un bouton `type="submit"` ou par la touche Entrée dans un
+ *   champ, et les lecteurs d'écran le reconnaissent comme formulaire. Les autres boutons déclarent
+ *   `type="button"` : ils ne l'envoient pas (règle ESLint `react/button-has-type`). `noValidate` :
+ *   la validation est celle du schéma, affichée sous chaque champ ; le navigateur n'y ajoute pas ses
+ *   propres bulles.
+ * - **Deux boutons d'envoi, un formulaire** : « Enregistrer en brouillon » et « Publier » sont tous
+ *   deux `type="submit"`. Le navigateur dit lequel a servi (`submitter`) ; « Publier » porte
+ *   `value="publish"`. La validation est la même ; seule la décision sur la date de publication
+ *   change. Entrée dans un champ envoie par le premier bouton d'envoi, le brouillon : sans risque de
+ *   publier par mégarde.
+ *
  * Le slug suit le nom tant que l'administrateur n'y a pas touché (`useAutoSlug`). La catégorie ne
  * se modifie plus après la création : en édition, elle est affichée, pas proposée.
- *
- * **Deux boutons d'envoi, un formulaire** : « Enregistrer en brouillon » et « Publier » sont tous
- * deux `type="submit"`. Le navigateur dit lequel a servi (`submitter`) ; « Publier » porte
- * `value="publish"`. La validation est la même ; seule la décision sur la date de publication
- * change. Entrée dans un champ envoie par le premier bouton d'envoi, le brouillon : sans risque de
- * publier par mégarde.
  */
 export function DisciplineForm({
   initial,
   onSubmit,
 }: DisciplineFormProps) {
-  // Hors du React Compiler : ce composant lit `form.formState` (erreurs, envoi en cours), un objet
-  // espion que le compilateur ne sait pas suivre ; mémorisé, le rendu ne suivrait plus les erreurs.
+  // Hors du React Compiler. Ce composant lit `form.formState` (erreurs, envoi en cours), un objet
+  // espion : React Hook Form le modifie en place, et le lire y abonne le composant. Le compilateur
+  // suppose l'inverse (un changement crée un nouvel objet, une lecture ne fait rien) : mémorisé, le
+  // rendu resservirait d'anciennes valeurs. Les abonnements, eux, continuent de fonctionner.
   "use no memo";
+
+  // React Hook Form : valeurs, erreurs, envoi en cours, validation par le schéma partagé.
+  // Ses types sont déduits du résolveur : les valeurs avant validation (le magasin, `field.value`)
+  // et après validation (`DisciplineFormValues`, reçu par `submitValid`).
   const form = useForm({
     resolver: zodResolver(disciplineFormSchema),
     defaultValues: defaultValuesFor(initial),
@@ -187,13 +211,16 @@ export function DisciplineForm({
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
+  // Lire ces deux propriétés y abonne le composant : parmi tout `formState`, seuls leurs changements
+  // relancent son rendu.
   const { errors, isSubmitting } = form.formState;
   const autoSlug = useAutoSlug(form, "name", "slug", !!initial);
   const summaryTooLong = useSummaryLimitCheck("la description ci-dessus");
   const isEditMode = !!initial;
 
-  // N'est appelée que si le schéma est respecté ; `publish` vient du bouton.
-  const submitValid = async (values: DisciplineFormValues, publish: boolean) => {
+  // N'est appelée que si le schéma est respecté ; `publish` vient du bouton. Une erreur du serveur
+  // (slug déjà pris, droits…) est rangée dans `errors.root.server` et affichée sous le formulaire.
+  const submitValid = async (values: DisciplineFormValues, publish: boolean): Promise<void> => {
     // La limite du résumé est un réglage du site, lu au chargement : pas une règle du schéma.
     const tooLong = summaryTooLong(values.summary as PageContentV1);
     if (tooLong) {
@@ -203,7 +230,6 @@ export function DisciplineForm({
     try {
       await onSubmit(toDisciplineInput(values, publish, initial?.publicationDate ?? null));
     } catch (err) {
-      // Une erreur du serveur (slug déjà pris, droits…) s'affiche sous le formulaire.
       form.setError("root.server", {
         message: err instanceof Error ? err.message : String(err),
       });
@@ -217,219 +243,174 @@ export function DisciplineForm({
   });
 
   return (
-    <Form {...form}>
+    // `FormProvider` : pour la présentation synthétique seule, qui y retrouve le formulaire.
+    <FormProvider {...form}>
       <form onSubmit={submit} noValidate className="flex flex-col gap-6">
         {/* ── Identité ─────────────────────────────────────────────────── */}
         <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="disciplines.form.identity">
           <legend className="px-2 text-sm font-medium">Identité</legend>
 
-          <FormField
+          <FormRow
             control={form.control}
             name="name"
-            render={({ field }) => (
-              <FormItem className="gap-1">
-                <FormLabel>Nom *</FormLabel>
-                <FormControl>
-                  <input
-                    type="text"
-                    {...field}
-                    onChange={(e) => {
-                      field.onChange(e);
-                      autoSlug.onSourceChange(e.target.value);
-                    }}
-                    placeholder="Karaté Shotokan"
-                    className={inputClass}
-                  />
-                </FormControl>
-                <FormMessage />
-              </FormItem>
+            label="Nom *"
+            renderField={(field, a11y) => (
+              <input
+                {...a11y}
+                type="text"
+                {...field}
+                onChange={(e) => {
+                  field.onChange(e);
+                  autoSlug.onSourceChange(e.target.value);
+                }}
+                placeholder="Karaté Shotokan"
+                className={inputClass}
+              />
             )}
           />
 
-          <FormField
+          <FormRow
             control={form.control}
             name="slug"
-            render={({ field }) => (
-              <FormItem className="gap-1">
-                <div className="flex items-center justify-between">
-                  <FormLabel>Slug *</FormLabel>
-                  <button
-                    type="button"
-                    onClick={autoSlug.regenerate}
-                    className="text-xs font-normal text-muted-foreground underline hover:text-foreground"
-                  >
-                    régénérer depuis le nom
-                  </button>
-                </div>
-                <FormControl>
-                  <input
-                    type="text"
-                    {...field}
-                    onChange={(e) => {
-                      field.onChange(e);
-                      autoSlug.onTargetChange();
-                    }}
-                    placeholder="karate-shotokan"
-                    className={`${inputClass} font-mono text-xs`}
-                  />
-                </FormControl>
-                <FormMessage />
-              </FormItem>
+            label="Slug *"
+            labelAction={
+              <button
+                type="button"
+                onClick={autoSlug.regenerate}
+                className="text-xs font-normal text-muted-foreground underline hover:text-foreground"
+              >
+                régénérer depuis le nom
+              </button>
+            }
+            renderField={(field, a11y) => (
+              <input
+                {...a11y}
+                type="text"
+                {...field}
+                onChange={(e) => {
+                  field.onChange(e);
+                  autoSlug.onTargetChange();
+                }}
+                placeholder="karate-shotokan"
+                className={`${inputClass} font-mono text-xs`}
+              />
             )}
           />
 
-          <FormField
+          <FormRow
             control={form.control}
             name="type"
-            render={({ field }) => (
-              <FormItem className="gap-1">
-                <FormLabel>Type *</FormLabel>
-                <FormControl>
-                  <select
-                    value={field.value}
-                    onChange={(e) => field.onChange(e.target.value as DisciplineTypeValue)}
-                    onBlur={field.onBlur}
-                    className={inputClass}
-                  >
-                    {DISCIPLINE_TYPES.map((t) => (
-                      <option key={t.value} value={t.value}>
-                        {t.label}
-                      </option>
-                    ))}
-                  </select>
-                </FormControl>
-                <FormMessage />
-              </FormItem>
+            label="Type *"
+            renderField={(field, a11y) => (
+              <select
+                {...a11y}
+                value={field.value}
+                onChange={(e) => field.onChange(e.target.value as DisciplineTypeValue)}
+                onBlur={field.onBlur}
+                className={inputClass}
+              >
+                {DISCIPLINE_TYPES.map((t) => (
+                  <option key={t.value} value={t.value}>
+                    {t.label}
+                  </option>
+                ))}
+              </select>
             )}
           />
 
-          <FormField
+          <FormRow
             control={form.control}
             name="categoryId"
-            render={({ field }) => (
-              <FormItem className="gap-1">
-                <FormLabel>
-                  Catégorie *
-                  {isEditMode && (
-                    <span className="ml-2 text-xs font-normal text-muted-foreground">
-                      (non modifiable)
-                    </span>
-                  )}
-                </FormLabel>
-                <FormControl>
-                  {isEditMode ? (
-                    <input
-                      type="text"
-                      value={`Catégorie #${field.value}`}
-                      disabled
-                      className="cursor-not-allowed rounded border border-input bg-muted px-2 py-1 text-sm text-muted-foreground"
-                    />
-                  ) : (
-                    <CategorySelect value={field.value} onChange={field.onChange} />
-                  )}
-                </FormControl>
-                <FormMessage />
-              </FormItem>
-            )}
+            label="Catégorie *"
+            description={isEditMode ? "Elle ne se modifie plus après la création." : undefined}
+            renderField={(field, a11y) =>
+              isEditMode ? (
+                <input
+                  {...a11y}
+                  type="text"
+                  value={`Catégorie #${field.value}`}
+                  disabled
+                  className="cursor-not-allowed rounded border border-input bg-muted px-2 py-1 text-sm text-muted-foreground"
+                />
+              ) : (
+                <CategorySelect {...a11y} value={field.value} onChange={field.onChange} />
+              )
+            }
           />
 
-          <FormField
+          <FormRow
             control={form.control}
             name="instructorId"
-            render={({ field }) => (
-              <FormItem className="gap-1">
-                <FormLabel>Instructeur principal *</FormLabel>
-                <FormControl>
-                  {/* Le sélecteur parle en `null` (personne), le formulaire en `""`. */}
-                  <InstructorSelect
-                    value={field.value || null}
-                    onChange={(v) => field.onChange(v ?? "")}
-                  />
-                </FormControl>
-                <FormMessage />
-              </FormItem>
+            label="Instructeur principal *"
+            renderField={(field, a11y) => (
+              // Le sélecteur parle en `null` (personne), le formulaire en `""`.
+              <InstructorSelect
+                {...a11y}
+                value={field.value || null}
+                onChange={(v) => field.onChange(v ?? "")}
+              />
             )}
           />
         </fieldset>
 
         {/* ── Origine et classification ───────────────────────────────── */}
         <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="disciplines.form.origin">
-          <legend className="px-2 text-sm font-medium">
-            Origine et classification
-          </legend>
+          <legend className="px-2 text-sm font-medium">Origine et classification</legend>
 
-          <FormField
+          <FormRow
             control={form.control}
             name="originId"
-            render={({ field }) => (
-              <FormItem className="gap-1">
-                <FormLabel>Origine culturelle</FormLabel>
-                <FormControl>
-                  <OriginSelect value={field.value} onChange={field.onChange} />
-                </FormControl>
-              </FormItem>
+            label="Origine culturelle"
+            renderField={(field, a11y) => (
+              <OriginSelect {...a11y} value={field.value} onChange={field.onChange} />
             )}
           />
 
-          <FormField
+          <FormRow
             control={form.control}
             name="familyId"
-            render={({ field }) => (
-              <FormItem className="gap-1">
-                <FormLabel>Famille</FormLabel>
-                <FormControl>
-                  <FamilySelect value={field.value} onChange={field.onChange} />
-                </FormControl>
-              </FormItem>
+            label="Famille"
+            renderField={(field, a11y) => (
+              <FamilySelect {...a11y} value={field.value} onChange={field.onChange} />
             )}
           />
 
-          <FormField
+          <FormRow
             control={form.control}
             name="school"
-            render={({ field }) => (
-              <FormItem className="gap-1">
-                <FormLabel>École</FormLabel>
-                <FormControl>
-                  <input type="text" {...field} placeholder="Shōtōkan, Aikikai…" className={inputClass} />
-                </FormControl>
-                <FormMessage />
-              </FormItem>
+            label="École"
+            renderField={(field, a11y) => (
+              <input {...a11y} type="text" {...field} placeholder="Shōtōkan, Aikikai…" className={inputClass} />
             )}
           />
 
-          <FormField
+          <FormRow
             control={form.control}
             name="classification"
-            render={({ field }) => (
-              <FormItem className="gap-1">
-                <FormLabel>Classification</FormLabel>
-                <FormControl>
-                  <input
-                    type="text"
-                    {...field}
-                    placeholder="Sport olympique, art martial traditionnel…"
-                    className={inputClass}
-                  />
-                </FormControl>
-                <FormMessage />
-              </FormItem>
+            label="Classification"
+            renderField={(field, a11y) => (
+              <input
+                {...a11y}
+                type="text"
+                {...field}
+                placeholder="Sport olympique, art martial traditionnel…"
+                className={inputClass}
+              />
             )}
           />
         </fieldset>
 
         {/* ── Description (PageBuilder) ───────────────────────────────── */}
         <fieldset className="rounded-lg border border-border p-4" data-tour="disciplines.form.description">
-          <legend className="px-2 text-sm font-medium">
-            Description (PageBuilder)
-          </legend>
-          <FormField
+          <legend className="px-2 text-sm font-medium">Description (PageBuilder)</legend>
+          <Controller
             control={form.control}
             name="description"
             render={({ field }) => (
               <PageBuilder
-                // Le schéma décrit le contenu « en entrée » (des champs à valeur par défaut encore
-                // facultatifs) ; ici la valeur vient toujours du constructeur, donc complète.
+                // `field.value` est typé avant validation : des champs à valeur par défaut (le
+                // `layout` d'une galerie) y sont encore facultatifs. Ici, la valeur vient toujours
+                // du constructeur, donc complète.
                 value={field.value as PageContentV1}
                 onChange={field.onChange}
                 adapter={finderStorageAdapter}
@@ -437,6 +418,7 @@ export function DisciplineForm({
               />
             )}
           />
+          {/* Les erreurs d'un contenu portent sur un bloc précis, pas sur le champ entier. */}
           {errors.description && (
             <p className="mt-2 text-sm text-destructive">La description contient un bloc invalide.</p>
           )}
@@ -482,6 +464,6 @@ export function DisciplineForm({
           </button>
         </div>
       </form>
-    </Form>
+    </FormProvider>
   );
 }
diff --git a/packages/contracts/src/disciplines/discipline.schema.ts b/packages/contracts/src/disciplines/discipline.schema.ts
index 28d07c2..558daa4 100644
--- a/packages/contracts/src/disciplines/discipline.schema.ts
+++ b/packages/contracts/src/disciplines/discipline.schema.ts
@@ -57,7 +57,11 @@ export const disciplineInputSchema = z.object({
 
 export type DisciplineInput = z.infer<typeof disciplineInputSchema>;
 
-/** Valeurs du formulaire : les mêmes champs, l'école et la classification en texte. */
+/**
+ * Valeurs du formulaire après validation, celles que reçoit `submitValid` : les mêmes champs,
+ * l'école et la classification en texte. `toDisciplineInput` les traduit ensuite en
+ * `DisciplineInput`, avec la décision de publication.
+ */
 export const disciplineFormSchema = z.object({
   ...disciplineFields,
   school: optionalTextSchema,
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-21.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-21.err
  exit 1
fi

restore() {
  git apply -R "$PATCH" || true
  echo "↩ modifications du script retirées (le reste de ton travail est intact)"
}

git apply "$PATCH"
echo "✔ $(git apply --numstat "$PATCH" | wc -l | tr -d ' ') fichiers modifiés"

if [ -n "${AKFC_APPLY_ONLY:-}" ]; then echo "AKFC_APPLY_ONLY : pas de vérification ni de commit"; exit 0; fi

trap 'restore' ERR
pnpm check
trap - ERR

git add -A
git commit -q -F - <<'MSG'
DisciplineForm sur FormRow

- Lignes par FormRow ; description par un Controller ; présentation synthétique par le
  FormProvider de React Hook Form.
- CategorySelect, FamilySelect : attributs a11y ; FamilySelect par useQuery.
- JSDoc alignées sur CourseForm.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"