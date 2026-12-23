#!/usr/bin/env bash
# apply-20-formrow-seminar.sh
# Formulaire d'un stage (SeminarForm) sur FormRow, comme ceux des cours, actualités et évènements.
#   - lignes par FormRow (le slug avec labelAction) ; co-animateurs, contenus et publication
#     par un Controller seul ; la présentation synthétique par le FormProvider de React Hook Form ;
#   - JSDoc alignées (SeminarForm, seminar.schema.ts).
#
# Prérequis : apply-19 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if ! grep -q 'Form.tsx' apps/web/src/features/admin/seminars/forms/SeminarForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
! grep -q 'Form.tsx' apps/web/src/features/admin/events/forms/EventForm.tsx || { echo "✖ lance d'abord apply-19-formrow-event.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/admin/seminars/forms/SeminarForm.tsx b/apps/web/src/features/admin/seminars/forms/SeminarForm.tsx
index 65e5296..ba4e83a 100644
--- a/apps/web/src/features/admin/seminars/forms/SeminarForm.tsx
+++ b/apps/web/src/features/admin/seminars/forms/SeminarForm.tsx
@@ -1,6 +1,6 @@
 "use client";
 
-import { useForm, useWatch } from "react-hook-form";
+import { Controller, FormProvider, useForm, useWatch } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 import type { Seminar } from "@prisma/client";
 
@@ -14,14 +14,7 @@ import { SummaryFormFields, useSummaryLimitCheck } from "#features/admin/common/
 import { useAutoSlug } from "#features/admin/common/hooks/useAutoSlug.ts";
 import { finderStorageAdapter } from "#features/finder-adapters/storage/finderStorage.adapter.ts";
 import { APP_ROOT } from "@akfc/config/app.ts";
-import {
-  Form,
-  FormControl,
-  FormField,
-  FormItem,
-  FormLabel,
-  FormMessage,
-} from "#components/ui/Form.tsx";
+import { FormRow } from "#components/ui/FormRow.tsx";
 
 import { DisciplineSelect } from "#features/admin/common/components/DisciplineSelect.tsx";
 import { OriginSelect } from "#features/admin/common/components/OriginSelect.tsx";
@@ -46,9 +39,12 @@ import {
 export interface SeminarFormProps {
   /** Pré-remplissage en mode édition. Absent en création. */
   initial?: Seminar & { animators?: { id: string }[] };
-  /** Appelée à la soumission. */
+  /**
+   * Fournie par la page : reçoit l'entrée du serveur (`SeminarInput`) et appelle la mutation tRPC,
+   * `create` en création, `update` en édition. Le formulaire ne sait pas lequel des deux.
+   */
   onSubmit: (input: SeminarInput) => Promise<void>;
-  /** Libellé du bouton de soumission. Default "Enregistrer". */
+  /** Libellé du bouton d'envoi. Par défaut : « Enregistrer ». */
   submitLabel?: string;
 }
 
@@ -83,7 +79,14 @@ function defaultValuesFor(initial?: SeminarFormProps["initial"]): SeminarFormVal
   };
 }
 
-/** Les valeurs du formulaire deviennent l'entrée du serveur : trois champs passent du texte à leur type. */
+/**
+ * Les valeurs du formulaire deviennent l'entrée du serveur : trois champs passent du texte à leur type.
+ *
+ * Le trajet des valeurs :
+ *   le magasin de React Hook Form (avant validation)
+ *     → validation par `seminarFormSchema` → `SeminarFormValues` (reçu par `submitValid`)
+ *     → `toSeminarInput` → `SeminarInput` (envoyé au serveur par `onSubmit`)
+ */
 function toSeminarInput({
   externalDisciplineLabel,
   preRegisteredText,
@@ -114,20 +117,45 @@ const inputClass = "rounded border border-input bg-background px-2 py-1 text-sm"
  *   4. **Description** et **Programme** — deux constructeurs de pages
  *   5. **Présentation synthétique**, **Prérequis** (un par ligne), **Publication**
  *
- * Les règles viennent du schéma partagé `seminarFormSchema`, les mêmes que le serveur applique.
- * Le slug suit le label tant que l'administrateur n'y a pas touché (`useAutoSlug`) ; il alimente
- * `/seminars/[slug]`. Le label est unique par discipline : une collision revient du serveur.
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React : taper ne relance pas de rendu. Le composant ne refait son rendu que pour ce à quoi il
+ *   est abonné : `errors` et `isSubmitting` (lus dans `formState`), l'animateur principal
+ *   (`useWatch`).
+ * - **Les règles** viennent du schéma partagé `seminarFormSchema` (packages/contracts) : les mêmes
+ *   que le serveur applique à l'entrée de `seminar.create`. `zodResolver` les branche sur le
+ *   formulaire ; chaque erreur s'affiche sous son champ (`FormRow`).
+ * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
+ *   aide, son erreur et ses attributs d'accessibilité). Chaque champ étale `a11y` sur son élément de
+ *   saisie. Les groupes (les co-animateurs, les deux contenus, la publication) sont branchés par un
+ *   `Controller` seul ; la présentation synthétique, bloc partagé, retrouve le formulaire par
+ *   `FormProvider`.
+ * - **L'envoi** passe par la page, qui appelle la mutation tRPC (`onSubmit`). Pas de server
+ *   action ici : les contenus des constructeurs de pages sont des objets, qu'un `FormData` ne sait
+ *   pas transporter.
+ * - **Un vrai `<form>`.** Il s'envoie par son bouton `type="submit"` ou par la touche Entrée dans un
+ *   champ, et les lecteurs d'écran le reconnaissent comme formulaire. Les autres boutons déclarent
+ *   `type="button"` : ils ne l'envoient pas (règle ESLint `react/button-has-type`). `noValidate` :
+ *   la validation est celle du schéma, affichée sous chaque champ ; le navigateur n'y ajoute pas ses
+ *   propres bulles.
  *
- * Les séances datées (`SeminarSession`) sont gérées à part, hors de ce formulaire.
+ * Le slug suit le label tant que l'administrateur n'y a pas touché (`useAutoSlug`) ; il alimente
+ * `/seminars/[slug]`. Le label est unique par discipline : une collision revient du serveur. Les
+ * séances datées (`SeminarSession`) sont gérées à part, hors de ce formulaire.
  */
 export function SeminarForm({
   initial,
   onSubmit,
   submitLabel = "Enregistrer",
 }: SeminarFormProps) {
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
+  // et après validation (`SeminarFormValues`, reçu par `submitValid`).
   const form = useForm({
     resolver: zodResolver(seminarFormSchema),
     defaultValues: defaultValuesFor(initial),
@@ -135,14 +163,18 @@ export function SeminarForm({
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
+  // Lire ces deux propriétés y abonne le composant : parmi tout `formState`, seuls leurs changements
+  // relancent son rendu.
   const { errors, isSubmitting } = form.formState;
   const autoSlug = useAutoSlug(form, "label", "slug", !!initial);
   const summaryTooLong = useSummaryLimitCheck("la description et le programme");
-  // Lu en direct : la liste des co-animateurs exclut l'animateur principal choisi.
+  // La liste des co-animateurs exclut l'animateur principal choisi. `useWatch` y abonne le
+  // composant : sans lui, la liste ne suivrait pas le changement d'animateur principal.
   const primaryAnimatorId = useWatch({ control: form.control, name: "primaryAnimatorId" });
 
-  // N'est appelée que si le schéma est respecté.
-  const submitValid = async (values: SeminarFormValues) => {
+  // N'est appelée que si le schéma est respecté. Une erreur du serveur (slug ou label déjà pris,
+  // droits…) est rangée dans `errors.root.server` et affichée sous le formulaire.
+  const submitValid = async (values: SeminarFormValues): Promise<void> => {
     // La limite du résumé est un réglage du site, lu au chargement : pas une règle du schéma.
     const tooLong = summaryTooLong(values.summary as PageContentV1);
     if (tooLong) {
@@ -152,7 +184,6 @@ export function SeminarForm({
     try {
       await onSubmit(toSeminarInput(values));
     } catch (err) {
-      // Une erreur du serveur (slug ou label déjà pris, droits…) s'affiche sous le formulaire.
       form.setError("root.server", {
         message: err instanceof Error ? err.message : String(err),
       });
@@ -160,170 +191,142 @@ export function SeminarForm({
   };
 
   return (
-    <Form {...form}>
+    // `FormProvider` : pour la présentation synthétique seule, qui y retrouve le formulaire.
+    <FormProvider {...form}>
       <form onSubmit={form.handleSubmit(submitValid)} noValidate className="flex flex-col gap-6">
         {/* ── Identité ─────────────────────────────────────────────────── */}
         <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-3" data-tour="seminars.form.identity">
           <legend className="px-2 text-sm font-medium">Identité</legend>
 
-          <FormField
+          <FormRow
             control={form.control}
             name="label"
-            render={({ field }) => (
-              <FormItem className="gap-1 sm:col-span-2">
-                <FormLabel>Label *</FormLabel>
-                <FormControl>
-                  <input
-                    type="text"
-                    {...field}
-                    onChange={(e) => {
-                      field.onChange(e);
-                      autoSlug.onSourceChange(e.target.value);
-                    }}
-                    placeholder="Stage Sensei Tanaka 2026"
-                    className={inputClass}
-                  />
-                </FormControl>
-                <FormMessage />
-              </FormItem>
+            label="Label *"
+            className="sm:col-span-2"
+            renderField={(field, a11y) => (
+              <input
+                {...a11y}
+                type="text"
+                {...field}
+                onChange={(e) => {
+                  field.onChange(e);
+                  autoSlug.onSourceChange(e.target.value);
+                }}
+                placeholder="Stage Sensei Tanaka 2026"
+                className={inputClass}
+              />
             )}
           />
 
-          <FormField
+          <FormRow
             control={form.control}
             name="audience"
-            render={({ field }) => (
-              <FormItem className="gap-1">
-                <FormLabel>Audience *</FormLabel>
-                <FormControl>
-                  <select
-                    value={field.value}
-                    onChange={(e) => field.onChange(e.target.value as AudienceValue)}
-                    onBlur={field.onBlur}
-                    className={inputClass}
-                  >
-                    {AUDIENCES.map((a) => (
-                      <option key={a.value} value={a.value}>
-                        {a.label}
-                      </option>
-                    ))}
-                  </select>
-                </FormControl>
-                <FormMessage />
-              </FormItem>
+            label="Audience *"
+            renderField={(field, a11y) => (
+              <select
+                {...a11y}
+                value={field.value}
+                onChange={(e) => field.onChange(e.target.value as AudienceValue)}
+                onBlur={field.onBlur}
+                className={inputClass}
+              >
+                {AUDIENCES.map((a) => (
+                  <option key={a.value} value={a.value}>
+                    {a.label}
+                  </option>
+                ))}
+              </select>
             )}
           />
 
-          <FormField
+          <FormRow
             control={form.control}
             name="slug"
-            render={({ field }) => (
-              <FormItem className="gap-1 sm:col-span-3">
-                <div className="flex items-center justify-between">
-                  <FormLabel>Slug *</FormLabel>
-                  <button
-                    type="button"
-                    onClick={autoSlug.regenerate}
-                    className="text-xs font-normal text-muted-foreground underline hover:text-foreground"
-                  >
-                    régénérer depuis le label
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
-                    placeholder="stage-sensei-tanaka-2026"
-                    className={`${inputClass} font-mono text-xs`}
-                  />
-                </FormControl>
-                <FormMessage />
-              </FormItem>
+            label="Slug *"
+            className="sm:col-span-3"
+            labelAction={
+              <button
+                type="button"
+                onClick={autoSlug.regenerate}
+                className="text-xs font-normal text-muted-foreground underline hover:text-foreground"
+              >
+                régénérer depuis le label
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
+                placeholder="stage-sensei-tanaka-2026"
+                className={`${inputClass} font-mono text-xs`}
+              />
             )}
           />
 
-          <FormField
+          <FormRow
             control={form.control}
             name="primaryAnimatorId"
-            render={({ field }) => (
-              <FormItem className="gap-1 sm:col-span-3">
-                <FormLabel>Animateur principal *</FormLabel>
-                <FormControl>
-                  {/* Le sélecteur parle en `null` (personne), le formulaire en `""`. */}
-                  <InstructorSelect
-                    value={field.value || null}
-                    onChange={(v) => field.onChange(v ?? "")}
-                  />
-                </FormControl>
-                <FormMessage />
-              </FormItem>
+            label="Animateur principal *"
+            className="sm:col-span-3"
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
 
         {/* ── Rattachement (au moins un des trois) ────────────────────── */}
         <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="seminars.form.attachment">
-          <legend className="px-2 text-sm font-medium">
-            Rattachement (au moins un requis)
-          </legend>
+          <legend className="px-2 text-sm font-medium">Rattachement (au moins un requis)</legend>
 
-          <FormField
+          {/* « Au moins un rattachement » : l'erreur du schéma est rangée sur `disciplineId`, et
+              s'affiche donc sous cette ligne. */}
+          <FormRow
             control={form.control}
             name="disciplineId"
-            render={({ field }) => (
-              <FormItem className="gap-1 sm:col-span-2">
-                <FormLabel>Discipline du club</FormLabel>
-                <FormControl>
-                  {/* Le sélecteur parle en `0` (aucune), le formulaire et le serveur en `null`. */}
-                  <DisciplineSelect
-                    value={field.value ?? 0}
-                    onChange={(v) => field.onChange(v === 0 ? null : v)}
-                  />
-                </FormControl>
-                <span className="text-xs text-muted-foreground">
-                  Laisser sur « Aucune » pour un stage non rattaché à une
-                  discipline du club (intervenant externe, discipline non
-                  enseignée…).
-                </span>
-                {/* « Au moins un rattachement » : l'erreur du schéma est rangée ici. */}
-                <FormMessage />
-              </FormItem>
+            label="Discipline du club"
+            description="Laisser sur « Aucune » pour un stage non rattaché à une discipline du club (intervenant externe, discipline non enseignée…)."
+            className="sm:col-span-2"
+            renderField={(field, a11y) => (
+              // Le sélecteur parle en `0` (aucune), le formulaire et le serveur en `null`.
+              <DisciplineSelect
+                {...a11y}
+                value={field.value ?? 0}
+                onChange={(v) => field.onChange(v === 0 ? null : v)}
+              />
             )}
           />
 
-          <FormField
+          <FormRow
             control={form.control}
             name="externalDisciplineLabel"
-            render={({ field }) => (
-              <FormItem className="gap-1">
-                <FormLabel>Discipline externe (libellé libre)</FormLabel>
-                <FormControl>
-                  <input
-                    type="text"
-                    {...field}
-                    placeholder="Calligraphie chinoise"
-                    className={inputClass}
-                  />
-                </FormControl>
-                <FormMessage />
-              </FormItem>
+            label="Discipline externe (libellé libre)"
+            renderField={(field, a11y) => (
+              <input
+                {...a11y}
+                type="text"
+                {...field}
+                placeholder="Calligraphie chinoise"
+                className={inputClass}
+              />
             )}
           />
 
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
         </fieldset>
@@ -336,7 +339,8 @@ export function SeminarForm({
             stage. L&apos;animateur principal est automatiquement inclus côté
             backend — pas besoin de le cocher ici.
           </p>
-          <FormField
+          {/* Un groupe de cases, nommé par la légende : un `Controller` seul. */}
+          <Controller
             control={form.control}
             name="coAnimatorIds"
             render={({ field }) => (
@@ -354,21 +358,20 @@ export function SeminarForm({
 
         {/* ── Description (PageBuilder) ───────────────────────────────── */}
         <fieldset className="rounded-lg border border-border p-4" data-tour="seminars.form.description">
-          <legend className="px-2 text-sm font-medium">
-            Description (PageBuilder)
-          </legend>
+          <legend className="px-2 text-sm font-medium">Description (PageBuilder)</legend>
           <p className="mb-3 text-xs text-muted-foreground">
             Ce qu&apos;est ce stage : présentation, intervenants, contexte,
             public visé, prérequis. Format riche avec texte, images,
             documents.
           </p>
-          <FormField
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
@@ -376,6 +379,7 @@ export function SeminarForm({
               />
             )}
           />
+          {/* Les erreurs d'un contenu portent sur un bloc précis, pas sur le champ entier. */}
           {errors.description && (
             <p className="mt-2 text-sm text-destructive">La description contient un bloc invalide.</p>
           )}
@@ -383,18 +387,17 @@ export function SeminarForm({
 
         {/* ── Programme (PageBuilder) ─────────────────────────────────── */}
         <fieldset className="rounded-lg border border-border p-4">
-          <legend className="px-2 text-sm font-medium">
-            Programme (PageBuilder)
-          </legend>
+          <legend className="px-2 text-sm font-medium">Programme (PageBuilder)</legend>
           <p className="mb-3 text-xs text-muted-foreground">
             Ce qui s&apos;y passera concrètement : déroulé des sessions,
             techniques abordées, matériel requis, etc.
           </p>
-          <FormField
+          <Controller
             control={form.control}
             name="program"
             render={({ field }) => (
               <PageBuilder
+                // Même raison que pour la description : la valeur vient du constructeur, complète.
                 value={field.value as PageContentV1}
                 onChange={field.onChange}
                 adapter={finderStorageAdapter}
@@ -421,23 +424,19 @@ export function SeminarForm({
         {/* ── Prérequis ───────────────────────────────────────────────── */}
         <fieldset className="rounded-lg border border-border p-4">
           <legend className="px-2 text-sm font-medium">Prérequis</legend>
-          <FormField
+          <FormRow
             control={form.control}
             name="preRegisteredText"
-            render={({ field }) => (
-              <FormItem className="gap-1">
-                <FormLabel className="text-xs font-normal text-muted-foreground">
-                  Un prérequis par ligne. Lignes vides ignorées.
-                </FormLabel>
-                <FormControl>
-                  <textarea
-                    rows={4}
-                    {...field}
-                    placeholder={"Ceinture jaune minimum\nÂge ≥ 14 ans\nKeikogi obligatoire"}
-                    className={`${inputClass} font-mono`}
-                  />
-                </FormControl>
-              </FormItem>
+            label="Un prérequis par ligne"
+            description="Les lignes vides sont ignorées."
+            renderField={(field, a11y) => (
+              <textarea
+                {...a11y}
+                rows={4}
+                {...field}
+                placeholder={"Ceinture jaune minimum\nÂge ≥ 14 ans\nKeikogi obligatoire"}
+                className={`${inputClass} font-mono`}
+              />
             )}
           />
         </fieldset>
@@ -446,7 +445,9 @@ export function SeminarForm({
         <fieldset className="rounded-lg border border-border p-4" data-tour="seminars.form.publication">
           <legend className="px-2 text-sm font-medium">Publication</legend>
 
-          <FormField
+          {/* Deux boutons radio (un état de l'interface, sans nom de champ du formulaire) et la date :
+              un groupe, nommé par la légende, branché par un `Controller` seul. */}
+          <Controller
             control={form.control}
             name="publicationDateValue"
             render={({ field }) => (
@@ -504,6 +505,6 @@ export function SeminarForm({
           </button>
         </div>
       </form>
-    </Form>
+    </FormProvider>
   );
 }
diff --git a/packages/contracts/src/seminars/seminar.schema.ts b/packages/contracts/src/seminars/seminar.schema.ts
index e1774fc..b94cc37 100644
--- a/packages/contracts/src/seminars/seminar.schema.ts
+++ b/packages/contracts/src/seminars/seminar.schema.ts
@@ -108,7 +108,10 @@ export const seminarInputSchema = z
 
 export type SeminarInput = z.infer<typeof seminarInputSchema>;
 
-/** Valeurs du formulaire : les mêmes champs et les mêmes règles, trois champs en texte. */
+/**
+ * Valeurs du formulaire après validation, celles que reçoit `submitValid` : les mêmes champs et les
+ * mêmes règles, trois champs en texte. `toSeminarInput` les traduit ensuite en `SeminarInput`.
+ */
 export const seminarFormSchema = z
   .object({
     ...seminarFields,
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-20.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-20.err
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
SeminarForm sur FormRow

- Lignes par FormRow ; groupes (co-animateurs, contenus, publication) par un Controller ;
  présentation synthétique par le FormProvider de React Hook Form.
- JSDoc alignées sur CourseForm.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"