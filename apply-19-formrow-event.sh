#!/usr/bin/env bash
# apply-19-formrow-event.sh
# Formulaire d'un évènement (EventForm) sur FormRow, comme ceux des cours et des actualités.
#   - lignes par FormRow ; les disciplines à cocher deviennent un <fieldset> nommé par sa légende,
#     branché par un Controller ; le contenu par un Controller ; la présentation synthétique garde
#     son contexte, par le FormProvider de React Hook Form ;
#   - FormRow : nouvelle prop labelAction (le bouton « régénérer » du slug, hors du <label>) ;
#   - OriginSelect accepte les attributs a11y, comme InstructorSelect ;
#   - JSDoc alignées (EventForm, SummaryFormFields, event.schema.ts).
#
# Prérequis : apply-18 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if ! grep -q 'Form.tsx' apps/web/src/features/admin/events/forms/EventForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
! grep -q 'Form.tsx' apps/web/src/features/admin/posts/forms/PostForm.tsx || { echo "✖ lance d'abord apply-18-formrow-post.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/components/ui/FormRow.tsx b/apps/web/src/components/ui/FormRow.tsx
index 0fc45f2..5762b8c 100644
--- a/apps/web/src/components/ui/FormRow.tsx
+++ b/apps/web/src/components/ui/FormRow.tsx
@@ -1,6 +1,6 @@
 "use client";
 
-import { useId, type ReactElement } from "react";
+import { useId, type ReactElement, type ReactNode } from "react";
 import {
   Controller,
   type ControllerProps,
@@ -63,6 +63,11 @@ export type FormRowProps<
   label: string;
   /** Une aide facultative, affichée sous le champ et reliée à lui par `aria-describedby`. */
   description?: string;
+  /**
+   * Une action facultative, à droite du libellé (un bouton « régénérer »…). Elle reste hors du
+   * `<label>` : un bouton dans un libellé serait annoncé avec lui et capterait ses clics.
+   */
+  labelAction?: ReactNode;
   /** Classes de la ligne (par exemple `col-span-full`). */
   className?: string;
   /**
@@ -83,6 +88,7 @@ export function FormRow<
 >({
   label,
   description,
+  labelAction,
   className,
   renderField,
   ...controllerProps
@@ -115,13 +121,16 @@ export function FormRow<
 
         return (
           <div className={cn("grid gap-1", className)}>
-            <Label
-              htmlFor={id}
-              data-error={fieldState.invalid}
-              className="data-[error=true]:text-destructive"
-            >
-              {label}
-            </Label>
+            <div className="flex items-center justify-between gap-2">
+              <Label
+                htmlFor={id}
+                data-error={fieldState.invalid}
+                className="data-[error=true]:text-destructive"
+              >
+                {label}
+              </Label>
+              {labelAction}
+            </div>
             {renderField(field, { id, "aria-invalid": fieldState.invalid, "aria-describedby": describedBy })}
             {description && (
               <p id={descriptionId} className="text-sm text-muted-foreground">
diff --git a/apps/web/src/features/admin/common/SummaryFormFields.tsx b/apps/web/src/features/admin/common/SummaryFormFields.tsx
index 9028ce1..a40ccc2 100644
--- a/apps/web/src/features/admin/common/SummaryFormFields.tsx
+++ b/apps/web/src/features/admin/common/SummaryFormFields.tsx
@@ -15,11 +15,14 @@ type SummaryValues = { summary: PageContentV1; summaryMediaId: string | null };
  * `setValue`, et l'erreur de longueur s'affiche dessous.
  *
  * Le formulaire qui l'utilise doit avoir deux champs, `summary` et `summaryMediaId`, et être
- * enveloppé dans `<Form {...form}>` : ce composant y retrouve le formulaire (`useFormContext`).
- * Écrit une fois pour l'événement, le stage et la discipline.
+ * enveloppé dans le `<FormProvider {...form}>` de React Hook Form : ce composant y retrouve le
+ * formulaire (`useFormContext`). C'est le seul contexte des formulaires du projet : un bloc
+ * partagé par trois formulaires (l'évènement, le stage, la discipline), qui lit et écrit deux
+ * champs, plutôt qu'une ligne. Les lignes, elles, passent leurs props (`FormRow`).
  */
 export function SummaryFormFields({ legend, help }: { legend: string; help: ReactNode }) {
-  // Hors du React Compiler : lit `formState` (l'erreur du résumé).
+  // Hors du React Compiler : lit `formState` (l'erreur du résumé), un objet espion modifié en
+  // place dont la lecture abonne le composant ; mémorisé, le rendu resservirait d'anciennes valeurs.
   "use no memo";
   const form = useFormContext<SummaryValues>();
   const summary = useWatch({ control: form.control, name: "summary" });
diff --git a/apps/web/src/features/admin/common/components/OriginSelect.tsx b/apps/web/src/features/admin/common/components/OriginSelect.tsx
index 13467d6..36e9536 100644
--- a/apps/web/src/features/admin/common/components/OriginSelect.tsx
+++ b/apps/web/src/features/admin/common/components/OriginSelect.tsx
@@ -1,12 +1,17 @@
 "use client";
 
 import { trpc } from "#core/trpc/trpcClient.ts";
+import type { A11yProps } from "#components/ui/FormRow.tsx";
 
 /* ─────────────────────────────────────────────────────────────────────── */
 /*  Props                                                                  */
 /* ─────────────────────────────────────────────────────────────────────── */
 
-export interface OriginSelectProps {
+/**
+ * `id`, `aria-invalid`, `aria-describedby` : posés sur le `<select>`, pour qu'un libellé le désigne
+ * et qu'un lecteur d'écran annonce son erreur. `FormRow` les fournit (`a11y`).
+ */
+export interface OriginSelectProps extends Partial<A11yProps> {
   /**
    * ID de l'origine sélectionnée. `null` = « Aucune » sélectionnée.
    * Sémantique métier : `null` est une valeur valide pour une discipline
@@ -16,8 +21,6 @@ export interface OriginSelectProps {
   value: number | null;
   /** Notifié au changement avec le nouvel ID ou `null`. */
   onChange: (value: number | null) => void;
-  /** Optionnel : ID du select pour `<label htmlFor>`. */
-  id?: string;
   /** Optionnel : classes Tailwind supplémentaires. */
   className?: string;
   /** Optionnel : label pour l'option « Aucune ». Default "— Aucune —". */
@@ -37,23 +40,23 @@ export interface OriginSelectProps {
  * `Discipline.originId`, `Stage.originId`, `Event.originId` sont tous
  * nullables.
  *
- * Réutilisable dans les forms admin Discipline, Stage et Event qui
- * arriveront dans les prochaines livraisons. Vit dans
- * `features/admin/common/components/` parce qu'il n'est spécifique à
- * aucune entité métier — comme `DisciplineSelect` et `InstructorSelect`.
+ * Utilisé par les formulaires des disciplines, des stages et des
+ * évènements. Vit dans `features/admin/common/components/` parce qu'il
+ * n'est spécifique à aucune entité métier, comme `DisciplineSelect` et
+ * `InstructorSelect`.
  */
 export function OriginSelect({
   value,
   onChange,
-  id,
   className,
   emptyLabel = "— Aucune —",
+  ...aria
 }: OriginSelectProps) {
   const { data: origins, isLoading } = trpc.origin.getAll.useQuery();
 
   return (
     <select
-      id={id}
+      {...aria}
       value={value === null ? "" : String(value)}
       onChange={(e) =>
         onChange(e.target.value === "" ? null : Number(e.target.value))
diff --git a/apps/web/src/features/admin/events/forms/EventForm.tsx b/apps/web/src/features/admin/events/forms/EventForm.tsx
index 52dcaeb..ea7ee15 100644
--- a/apps/web/src/features/admin/events/forms/EventForm.tsx
+++ b/apps/web/src/features/admin/events/forms/EventForm.tsx
@@ -1,7 +1,7 @@
 "use client";
 
-import { useState, type FormEvent } from "react";
-import { useForm } from "react-hook-form";
+import { useId, useState, type FormEvent } from "react";
+import { Controller, FormProvider, useForm } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 import type { Event } from "@prisma/client";
 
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
 
 import { trpc } from "#core/trpc/trpcClient.ts";
 import { OriginSelect } from "#features/admin/common/components/OriginSelect.tsx";
@@ -50,9 +43,12 @@ export interface EventFormProps {
   initial?: Event & {
     disciplineLinks?: { disciplineId: number }[];
   };
-  /** Appelée à la soumission. */
+  /**
+   * Fournie par la page : reçoit l'entrée du serveur (`EventInput`) et appelle la mutation tRPC,
+   * `create` en création, `update` en édition. Le formulaire ne sait pas lequel des deux.
+   */
   onSubmit: (input: EventInput) => Promise<void>;
-  /** Libellé du bouton de soumission. Default "Enregistrer". */
+  /** Libellé du bouton d'envoi. Par défaut : « Enregistrer ». */
   submitLabel?: string;
 }
 
@@ -82,7 +78,14 @@ function defaultValuesFor(initial?: EventFormProps["initial"]): EventFormValues
   };
 }
 
-/** Les valeurs du formulaire deviennent l'entrée du serveur : le texte du champ date devient une date. */
+/**
+ * Les valeurs du formulaire deviennent l'entrée du serveur : le texte du champ date devient une date.
+ *
+ * Le trajet des valeurs :
+ *   le magasin de React Hook Form (avant validation)
+ *     → validation par `eventFormSchema` → `EventFormValues` (reçu par `submitValid`)
+ *     → `toEventInput` → `EventInput` (envoyé au serveur par `onSubmit`)
+ */
 function toEventInput({ publicationDateValue, ...rest }: EventFormValues): EventInput {
   return { ...rest, publicationDate: fromDatetimeLocalValue(publicationDateValue) };
 }
@@ -94,7 +97,8 @@ const inputClass = "rounded border border-input bg-background px-2 py-1 text-sm"
 /* ─────────────────────────────────────────────────────────────────────── */
 
 /**
- * Formulaire d'un `Event` : React Hook Form + mutation tRPC, sur le modèle du formulaire des cours.
+ * Formulaire d'un évènement (`Event`) : React Hook Form + mutation tRPC, sur le modèle du
+ * formulaire des cours.
  *
  *   1. **Identité et publication** — label, slug, public, organisateur, date de publication
  *      (vide = brouillon, future = programmée)
@@ -102,19 +106,43 @@ const inputClass = "rounded border border-input bg-background px-2 py-1 text-sm"
  *      origine) : la règle `hasAttachment` du schéma partagé, la même que le serveur
  *   3. **Contenu** — un constructeur de pages, et la présentation synthétique de l'agenda
  *
- * Le slug suit le label tant que l'administrateur n'y a pas touché (`useAutoSlug`), puis devient
- * indépendant : stable au renommage. Il alimente `/evenements/[slug]`.
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React : taper ne relance pas de rendu. Le composant ne refait son rendu que pour ce à quoi il
+ *   est abonné : `errors` et `isSubmitting` (lus dans `formState`).
+ * - **Les règles** viennent du schéma partagé `eventFormSchema` (packages/contracts) : les mêmes
+ *   que le serveur applique à l'entrée de `event.create`. `zodResolver` les branche sur le
+ *   formulaire ; chaque erreur s'affiche sous son champ (`FormRow`).
+ * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
+ *   aide, son erreur et ses attributs d'accessibilité). Chaque champ étale `a11y` sur son élément de
+ *   saisie. Les groupes (les disciplines à cocher, le contenu) sont branchés par un `Controller`
+ *   seul ; la présentation synthétique, bloc partagé, retrouve le formulaire par `FormProvider`.
+ * - **L'envoi** passe par la page, qui appelle la mutation tRPC (`onSubmit`). Pas de server
+ *   action ici : le contenu du constructeur de pages est un objet, qu'un `FormData` ne sait pas
+ *   transporter.
+ * - **Un vrai `<form>`.** Il s'envoie par son bouton `type="submit"` ou par la touche Entrée dans un
+ *   champ, et les lecteurs d'écran le reconnaissent comme formulaire. Les autres boutons déclarent
+ *   `type="button"` : ils ne l'envoient pas (règle ESLint `react/button-has-type`). `noValidate` :
+ *   la validation est celle du schéma, affichée sous chaque champ ; le navigateur n'y ajoute pas ses
+ *   propres bulles.
  *
- * Organisateur : `InstructorSelect`, qui ne liste que les instructeurs.
+ * Le slug suit le label tant que l'administrateur n'y a pas touché (`useAutoSlug`), puis devient
+ * indépendant : stable au renommage. Il alimente `/evenements/[slug]`. L'organisateur se choisit
+ * parmi les instructeurs (`InstructorSelect`).
  */
 export function EventForm({
   initial,
   onSubmit,
   submitLabel = "Enregistrer",
 }: EventFormProps) {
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
+  // et après validation (`EventFormValues`, reçu par `submitValid`).
   const form = useForm({
     resolver: zodResolver(eventFormSchema),
     defaultValues: defaultValuesFor(initial),
@@ -122,9 +150,12 @@ export function EventForm({
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
+  // Lire ces deux propriétés y abonne le composant : parmi tout `formState`, seuls leurs changements
+  // relancent son rendu.
   const { errors, isSubmitting } = form.formState;
   const autoSlug = useAutoSlug(form, "label", "slug", !!initial);
 
+  const disciplinesHelpId = useId();
   const disciplinesQuery = trpc.discipline.getAll.useQuery();
   const allDisciplines = disciplinesQuery.data ?? [];
 
@@ -144,8 +175,9 @@ export function EventForm({
 
   const summaryTooLong = useSummaryLimitCheck("le contenu complet");
 
-  // N'est appelée que si le schéma est respecté.
-  const submitValid = async (values: EventFormValues) => {
+  // N'est appelée que si le schéma est respecté. Une erreur du serveur (slug déjà pris, droits…)
+  // est rangée dans `errors.root.server` et affichée sous le formulaire.
+  const submitValid = async (values: EventFormValues): Promise<void> => {
     // La limite du résumé est un réglage du site, lu au chargement : pas une règle du schéma.
     const tooLong = summaryTooLong(values.summary as PageContentV1);
     if (tooLong) {
@@ -155,7 +187,6 @@ export function EventForm({
     try {
       await onSubmit(toEventInput(values));
     } catch (err) {
-      // Une erreur du serveur (slug déjà pris, droits…) s'affiche sous le formulaire.
       form.setError("root.server", {
         message: err instanceof Error ? err.message : String(err),
       });
@@ -170,149 +201,125 @@ export function EventForm({
   };
 
   return (
-    <Form {...form}>
+    // `FormProvider` : pour la présentation synthétique seule, qui y retrouve le formulaire.
+    <FormProvider {...form}>
       <form onSubmit={submit} noValidate className="flex flex-col gap-6">
         {/* ── Identité et publication ─────────────────────────────────── */}
         <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="events.form.identity">
-          <legend className="px-2 text-sm font-medium">
-            Identité et publication
-          </legend>
+          <legend className="px-2 text-sm font-medium">Identité et publication</legend>
 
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
-                    placeholder="Repas de fin d'année, Conférence sur le zen…"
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
+                placeholder="Repas de fin d'année, Conférence sur le zen…"
+                className={inputClass}
+              />
             )}
           />
 
-          <FormField
+          <FormRow
             control={form.control}
             name="slug"
-            render={({ field }) => (
-              <FormItem className="gap-1 sm:col-span-2">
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
-                    placeholder="repas-de-fin-d-annee"
-                    className={`${inputClass} font-mono text-xs`}
-                  />
-                </FormControl>
-                <FormMessage />
-              </FormItem>
+            label="Slug *"
+            className="sm:col-span-2"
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
+                placeholder="repas-de-fin-d-annee"
+                className={`${inputClass} font-mono text-xs`}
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
             name="organizerId"
-            render={({ field }) => (
-              <FormItem className="gap-1">
-                <FormLabel>Organisateur *</FormLabel>
-                <FormControl>
-                  {/* Le sélecteur parle en `null` (personne), le formulaire en `""`. */}
-                  <InstructorSelect
-                    value={field.value || null}
-                    onChange={(v) => field.onChange(v ?? "")}
-                  />
-                </FormControl>
-                <FormMessage />
-              </FormItem>
+            label="Organisateur *"
+            renderField={(field, a11y) => (
+              // Le sélecteur parle en `null` (personne), le formulaire en `""`.
+              <InstructorSelect
+                {...a11y}
+                value={field.value || null}
+                onChange={(v) => field.onChange(v ?? "")}
+              />
             )}
           />
 
-          <FormField
+          <FormRow
             control={form.control}
             name="publicationDateValue"
-            render={({ field }) => (
-              <FormItem className="gap-1 sm:col-span-2">
-                <FormLabel>Date de publication</FormLabel>
-                <FormControl>
-                  <input type="datetime-local" {...field} className={inputClass} />
-                </FormControl>
-                <span className="text-xs text-muted-foreground">
-                  Laisser vide = brouillon (non visible publiquement). Une date
-                  future programme la publication.
-                </span>
-                <FormMessage />
-              </FormItem>
+            label="Date de publication"
+            description="Laisser vide = brouillon (non visible publiquement). Une date future programme la publication."
+            className="sm:col-span-2"
+            renderField={(field, a11y) => (
+              <input {...a11y} type="datetime-local" {...field} className={inputClass} />
             )}
           />
         </fieldset>
 
         {/* ── Rattachement (au moins un des trois) ────────────────────── */}
         <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="events.form.attachment">
-          <legend className="px-2 text-sm font-medium">
-            Rattachement (au moins un requis)
-          </legend>
+          <legend className="px-2 text-sm font-medium">Rattachement (au moins un requis)</legend>
 
-          <FormField
+          {/* Un groupe de cases, pas un champ unique : un `<fieldset>` nommé par sa légende, branché
+              par un `Controller` seul. */}
+          <Controller
             control={form.control}
             name="disciplineIds"
             render={({ field }) => (
-              <div className="flex flex-col gap-1 text-sm sm:col-span-2">
-                <span className="font-medium">Disciplines du club</span>
+              <fieldset className="flex flex-col gap-1 text-sm sm:col-span-2" aria-describedby={disciplinesHelpId}>
+                <legend className="font-medium">Disciplines du club</legend>
                 {disciplinesQuery.isLoading ? (
                   <span className="text-xs text-muted-foreground">Chargement…</span>
                 ) : allDisciplines.length === 0 ? (
-                  <span className="text-xs text-muted-foreground">
-                    Aucune discipline enregistrée.
-                  </span>
+                  <span className="text-xs text-muted-foreground">Aucune discipline enregistrée.</span>
                 ) : (
                   <div className="grid max-h-48 grid-cols-1 gap-1 overflow-y-auto rounded border border-input p-2 sm:grid-cols-2">
                     {allDisciplines.map((d) => (
@@ -333,24 +340,27 @@ export function EventForm({
                     ))}
                   </div>
                 )}
-                <span className="text-xs text-muted-foreground">
-                  Coche 0, une ou plusieurs disciplines — un événement peut en
-                  présenter plusieurs (forum des associations, démonstration).
-                </span>
-              </div>
+                <p id={disciplinesHelpId} className="text-xs text-muted-foreground">
+                  Coche 0, une ou plusieurs disciplines — un événement peut en présenter plusieurs
+                  (forum des associations, démonstration).
+                </p>
+              </fieldset>
             )}
           />
 
-          <FormField
+          {/* La valeur est la liste ; le champ de saisie, un état de l'interface (`labelDraft`),
+              reçoit le libellé de la ligne et ses attributs d'accessibilité. */}
+          <FormRow
             control={form.control}
             name="externalDisciplineLabels"
-            render={({ field }) => (
-              <div className="flex flex-col gap-1 text-sm sm:col-span-2">
-                <span className="font-medium">
-                  Disciplines externes (libellés libres)
-                </span>
+            label="Disciplines externes (libellés libres)"
+            description="Pour les domaines que le club n’enseigne pas."
+            className="sm:col-span-2"
+            renderField={(field, a11y) => (
+              <div className="flex flex-col gap-1">
                 <div className="flex gap-2">
                   <input
+                    {...a11y}
                     type="text"
                     value={labelDraft}
                     onChange={(e) => setLabelDraft(e.target.value)}
@@ -375,10 +385,7 @@ export function EventForm({
                 {field.value.length > 0 && (
                   <ul className="mt-1 flex flex-wrap gap-1">
                     {field.value.map((lbl) => (
-                      <li
-                        key={lbl}
-                        className="flex items-center gap-1 rounded bg-muted px-2 py-0.5 text-xs"
-                      >
+                      <li key={lbl} className="flex items-center gap-1 rounded bg-muted px-2 py-0.5 text-xs">
                         <span>{lbl}</span>
                         <button
                           type="button"
@@ -392,23 +399,16 @@ export function EventForm({
                     ))}
                   </ul>
                 )}
-                <span className="text-xs text-muted-foreground">
-                  Pour les domaines que le club n’enseigne pas.
-                </span>
               </div>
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
 
@@ -420,20 +420,19 @@ export function EventForm({
 
         {/* ── Contenu (PageBuilder) ───────────────────────────────────── */}
         <fieldset className="rounded-lg border border-border p-4" data-tour="events.form.content">
-          <legend className="px-2 text-sm font-medium">
-            Contenu (PageBuilder)
-          </legend>
+          <legend className="px-2 text-sm font-medium">Contenu (PageBuilder)</legend>
           <p className="mb-3 text-xs text-muted-foreground">
             Présentation de l&apos;événement : de quoi il s&apos;agit, quand, où,
             comment participer. Format riche avec texte, images, documents.
           </p>
-          <FormField
+          <Controller
             control={form.control}
             name="content"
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
@@ -475,6 +474,6 @@ export function EventForm({
           </button>
         </div>
       </form>
-    </Form>
+    </FormProvider>
   );
 }
diff --git a/packages/contracts/src/events/event.schema.ts b/packages/contracts/src/events/event.schema.ts
index c56a9c2..b3145bb 100644
--- a/packages/contracts/src/events/event.schema.ts
+++ b/packages/contracts/src/events/event.schema.ts
@@ -72,7 +72,10 @@ export const eventInputSchema = z
 
 export type EventInput = z.infer<typeof eventInputSchema>;
 
-/** Valeurs du formulaire : les mêmes champs, la date comme texte du champ `datetime-local`. */
+/**
+ * Valeurs du formulaire après validation, celles que reçoit `submitValid` : les mêmes champs, la
+ * date comme texte du champ `datetime-local`. `toEventInput` les traduit ensuite en `EventInput`.
+ */
 export const eventFormSchema = z
   .object({
     ...eventFields,
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-19.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-19.err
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
EventForm sur FormRow

- Lignes par FormRow ; disciplines à cocher en fieldset (Controller) ; contenu par un
  Controller ; présentation synthétique par le FormProvider de React Hook Form.
- FormRow : prop labelAction. OriginSelect : attributs a11y.
- JSDoc alignées sur CourseForm.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"