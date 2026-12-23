#!/usr/bin/env bash
# apply-27-formrow-update-gallery.sh
# Édition d'une galerie (UpdateGalleryForm, modèle hybride) sur FormRow ; la server action reste.
#   - lignes et facettes par FormRow, champs nommés pour FormData ; visibilité en <fieldset>
#     (Controller) ; slug par useAutoSlug ; ordre d'affichage par field.onChange ;
#   - type tiré du schéma (.omit de l'id, au lieu d'un .pick de dix champs et d'une interface
#     recopiée) ; "use client" et <form noValidate> ; JSDoc sur le plan commun ;
#   - correctif : l'erreur du serveur ne s'affichait que si le formulaire était invalide
#     (`state.error && !form.formState.isValid`), donc jamais après un envoi valide ; elle
#     s'affiche maintenant comme partout. Plus de lecture de formState : plus de "use no memo".
#
# Prérequis : apply-26 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if ! grep -q 'Form.tsx' apps/web/src/features/admin/galleries/forms/UpdateGalleryForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
! grep -q 'Form.tsx' apps/web/src/features/admin/galleries/forms/CreateGalleryForm.tsx || { echo "✖ lance d'abord apply-26-formrow-create-gallery.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/admin/galleries/forms/UpdateGalleryForm.tsx b/apps/web/src/features/admin/galleries/forms/UpdateGalleryForm.tsx
index e01cef3..d7d7ad2 100644
--- a/apps/web/src/features/admin/galleries/forms/UpdateGalleryForm.tsx
+++ b/apps/web/src/features/admin/galleries/forms/UpdateGalleryForm.tsx
@@ -1,25 +1,22 @@
-import { useForm, useWatch } from "react-hook-form";
+"use client";
+
+import { useForm, useWatch, Controller } from "react-hook-form";
 import { useRouter } from "next/navigation";
-import { JSX, startTransition, useActionState, useState, useEffect, useRef } from "react";
+import { JSX, startTransition, useActionState, useEffect, useRef } from "react";
+import { zodResolver } from "@hookform/resolvers/zod";
+import type { z } from "zod";
+import type { Gallery } from "@prisma/client";
+
 import {
   updateGalleryFormAction,
   type UpdateGalleryFormState,
 } from "#features/admin/galleries/actions/updateGalleryForm.action.ts";
+import { updateGalleryFormSchema } from "@akfc/contracts/forms/updateGalleryForm.schema.ts";
+import { FormRow } from "#components/ui/FormRow.tsx";
 import { Button } from "#components/ui/Button.tsx";
 import { Input } from "#components/ui/Input.tsx";
-import { zodResolver } from "@hookform/resolvers/zod";
-import { updateGalleryFormSchema } from "@akfc/contracts/forms/updateGalleryForm.schema.ts";
-import { slugify } from "@akfc/contracts/slug/slugify.ts";
-import {
-  Form,
-  FormControl,
-  FormField,
-  FormItem,
-  FormLabel,
-  FormMessage,
-} from "#components/ui/Form.tsx";
-import type { Gallery } from "@prisma/client";
 import { trpc } from "#core/trpc/trpcClient.ts";
+import { useAutoSlug } from "#features/admin/common/hooks/useAutoSlug.ts";
 import { VisibilityChoice } from "#features/admin/galleries/components/VisibilityChoice.tsx";
 
 /** Date → valeur input type="date" (YYYY-MM-DD, locale). "" si null. */
@@ -30,53 +27,47 @@ function toDateInputValue(d: Date | null): string {
   return `${dt.getFullYear()}-${pad(dt.getMonth() + 1)}-${pad(dt.getDate())}`;
 }
 
-interface FormValues {
-  title: string;
-  slug: string;
-  visibility: "PUBLIC" | "MEMBERS";
-  sortOrder: number;
-  /** "YYYY-MM-DD" ou "" — converti en Date|null par l'action. */
-  date: string;
-  // Facettes cumulables — "" = aucune, sinon l'id en string (DOM).
-  disciplineId: string;
-  categoryId: string;
-  seminarId: string;
-  eventId: string;
-  originId: string;
-}
-
-type FacetName =
-  "disciplineId" | "categoryId" | "seminarId" | "eventId" | "originId";
+/** Les champs saisis, seuls validés dans le navigateur : tout le schéma, sauf l'`id` de l'input caché. */
+const enteredFieldsSchema = updateGalleryFormSchema.omit({ id: true });
 
+/** Les facettes, cumulables : `""` = aucune, sinon l'id en texte (valeur du `<select>`). */
+type FacetName = "disciplineId" | "categoryId" | "seminarId" | "eventId" | "originId";
 
 interface UpdateGalleryFormProps {
   gallery: Gallery;
 }
 
 /**
- * Édition des métadonnées d'une galerie. Pré-rempli depuis `gallery`,
- * `id` transmis via input caché.
+ * Édition des métadonnées d'une galerie, pré-remplie depuis `gallery` : le modèle hybride, React
+ * Hook Form + `useActionState` + la server action `updateGalleryFormAction`. Les images se gèrent
+ * à part, sur la fiche de la galerie.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
+ *   champ. Il n'a donc pas besoin de `"use no memo"`. Il s'abonne par `useWatch` à la catégorie et
+ *   aux facettes Stage et Évènement, qui décident des facettes affichées.
+ * - **Les règles** viennent du schéma partagé `updateGalleryFormSchema` (packages/contracts). Dans
+ *   le navigateur, on valide tous les champs saisis ; la server action valide le schéma complet,
+ *   `id` compris.
+ * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
+ *   erreur et ses attributs d'accessibilité). Chaque élément de saisie porte le `name` du champ :
+ *   c'est lui que `FormData` transporte jusqu'à la server action. La visibilité, deux boutons radio,
+ *   est un groupe nommé par sa légende, branché par un `Controller` seul.
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
+ *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
+ *   (`startTransition`). La réponse de l'action (`state`) dit le succès ou l'erreur du serveur.
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. Les autres boutons
+ *   déclarent `type="button"`. `noValidate` : la validation est celle du schéma, affichée sous
+ *   chaque champ ; le navigateur n'y ajoute pas ses propres bulles.
+ *
+ * Le slug est indépendant d'emblée (édition) ; « régénérer » le recalcule depuis le titre et le
+ * refait suivre (`useAutoSlug`).
  */
 export function UpdateGalleryForm({ gallery }: UpdateGalleryFormProps): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus erreurs et état d'envoi.
-  "use no memo";
   const router = useRouter();
-  const form = useForm<FormValues>({
-    resolver: zodResolver(
-      updateGalleryFormSchema.pick({
-        title: true,
-        slug: true,
-        visibility: true,
-        sortOrder: true,
-        date: true,
-        disciplineId: true,
-        categoryId: true,
-        seminarId: true,
-        eventId: true,
-        originId: true,
-      }),
-    ),
+  // Resolver client : on ne valide que les champs saisis (l'`id` vient de l'input caché).
+  const form = useForm<z.input<typeof enteredFieldsSchema>>({
+    resolver: zodResolver(enteredFieldsSchema),
     defaultValues: {
       title: gallery.title,
       slug: gallery.slug,
@@ -95,8 +86,7 @@ export function UpdateGalleryForm({ gallery }: UpdateGalleryFormProps): JSX.Elem
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-
-  const [slugTouched, setSlugTouched] = useState(true);
+  const autoSlug = useAutoSlug(form, "title", "slug", true);
 
   const [state, formAction, isPending] = useActionState<
     UpdateGalleryFormState,
@@ -173,193 +163,133 @@ export function UpdateGalleryForm({ gallery }: UpdateGalleryFormProps): JSX.Elem
     options: T[] | undefined,
     display: (o: T) => string,
   ) => (
-    <FormField
+    <FormRow
       control={form.control}
       name={name}
-      render={({ field }) => (
-        <FormItem>
-          <FormLabel>{label}</FormLabel>
-          <FormControl>
-            <select
-              {...field}
-              id={name}
-              className="w-full rounded border border-input bg-background px-2 py-1"
-            >
-              <option value="">— Aucun(e) —</option>
-              {(options ?? []).map((o) => (
-                <option key={o.id} value={o.id}>
-                  {display(o)}
-                </option>
-              ))}
-            </select>
-          </FormControl>
-          <div className="h-10">
-            <FormMessage />
-          </div>
-        </FormItem>
+      label={label}
+      renderField={(field, a11y) => (
+        <select
+          {...a11y}
+          {...field}
+          className="w-full rounded border border-input bg-background px-2 py-1"
+        >
+          <option value="">— Aucun(e) —</option>
+          {(options ?? []).map((o) => (
+            <option key={o.id} value={o.id}>
+              {display(o)}
+            </option>
+          ))}
+        </select>
       )}
     />
   );
 
   return (
-    <Form {...form}>
-      <form
-        action={formAction}
-        onSubmit={(e) => {
-          // Lu tout de suite, tant que l'évènement est disponible.
-          const formData = new FormData(e.currentTarget);
-          // handleSubmit arrête l'envoi natif, valide, et ne relance l'action que si tout est valide.
-          void form.handleSubmit(() => startTransition(() => formAction(formData)))(e);
-        }}
-        className="space-y-4 w-80"
-      >
-        <input type="hidden" name="id" value={gallery.id} />
+    <form
+      action={formAction}
+      onSubmit={(e) => {
+        // Lu tout de suite, tant que l'évènement est disponible.
+        const formData = new FormData(e.currentTarget);
+        // handleSubmit arrête l'envoi natif, valide, et ne relance l'action que si tout est valide.
+        void form.handleSubmit(() => startTransition(() => formAction(formData)))(e);
+      }}
+      noValidate
+      className="space-y-4 w-80"
+    >
+      <input type="hidden" name="id" value={gallery.id} />
 
-        <FormField
-          control={form.control}
-          name="title"
-          render={({ field }) => (
-            <FormItem>
-              <FormLabel>Titre</FormLabel>
-              <FormControl>
-                <Input
-                  {...field}
-                  id="title"
-                  type="text"
-                  onChange={(e) => {
-                    field.onChange(e);
-                    if (!slugTouched) {
-                      form.setValue("slug", slugify(e.target.value), {
-                        shouldValidate: true,
-                      });
-                    }
-                  }}
-                />
-              </FormControl>
-              <div className="h-10">
-                <FormMessage />
-              </div>
-            </FormItem>
-          )}
-        />
+      <FormRow
+        control={form.control}
+        name="title"
+        label="Titre"
+        renderField={(field, a11y) => (
+          <Input
+            {...a11y}
+            {...field}
+            type="text"
+            onChange={(e) => {
+              field.onChange(e);
+              autoSlug.onSourceChange(e.target.value);
+            }}
+          />
+        )}
+      />
 
-        <FormField
-          control={form.control}
-          name="slug"
-          render={({ field }) => (
-            <FormItem>
-              <FormLabel className="flex items-center justify-between">
-                Slug
-                <button
-                  type="button"
-                  className="text-xs font-normal underline"
-                  onClick={() => {
-                    form.setValue("slug", slugify(form.getValues("title")), {
-                      shouldValidate: true,
-                    });
-                    setSlugTouched(false);
-                  }}
-                >
-                  régénérer
-                </button>
-              </FormLabel>
-              <FormControl>
-                <Input
-                  {...field}
-                  id="slug"
-                  type="text"
-                  className="font-mono text-xs"
-                  onChange={(e) => {
-                    field.onChange(e);
-                    setSlugTouched(true);
-                  }}
-                />
-              </FormControl>
-              <div className="h-10">
-                <FormMessage />
-              </div>
-            </FormItem>
-          )}
-        />
+      <FormRow
+        control={form.control}
+        name="slug"
+        label="Slug"
+        labelAction={
+          <button type="button" className="text-xs font-normal underline" onClick={autoSlug.regenerate}>
+            régénérer
+          </button>
+        }
+        renderField={(field, a11y) => (
+          <Input
+            {...a11y}
+            {...field}
+            type="text"
+            className="font-mono text-xs"
+            onChange={(e) => {
+              field.onChange(e);
+              autoSlug.onTargetChange();
+            }}
+          />
+        )}
+      />
 
-        <FormField
-          control={form.control}
-          name="visibility"
-          render={({ field }) => (
-            <FormItem>
-              <FormLabel>Visibilité</FormLabel>
-              <FormControl>
-                <VisibilityChoice name={field.name} value={field.value} onChange={field.onChange} onBlur={field.onBlur} />
-              </FormControl>
-              <div className="h-10">
-                <FormMessage />
-              </div>
-            </FormItem>
-          )}
-        />
+      {/* Deux boutons radio : un groupe, nommé par sa légende, branché par un `Controller` seul. */}
+      <Controller
+        control={form.control}
+        name="visibility"
+        render={({ field }) => (
+          <fieldset className="grid gap-1">
+            <legend className="mb-1 text-sm font-medium">Visibilité</legend>
+            <VisibilityChoice name={field.name} value={field.value} onChange={field.onChange} onBlur={field.onBlur} />
+          </fieldset>
+        )}
+      />
 
-        <FormField
-          control={form.control}
-          name="sortOrder"
-          render={({ field }) => (
-            <FormItem>
-              <FormLabel>Ordre d&apos;affichage</FormLabel>
-              <FormControl>
-                <Input
-                  {...field}
-                  {...form.register("sortOrder", { valueAsNumber: true })}
-                  id="sortOrder"
-                  type="number"
-                  min={0}
-                />
-              </FormControl>
-              <div className="h-10">
-                <FormMessage />
-              </div>
-            </FormItem>
-          )}
-        />
+      <FormRow
+        control={form.control}
+        name="sortOrder"
+        label="Ordre d'affichage"
+        renderField={(field, a11y) => (
+          <Input
+            {...a11y}
+            {...field}
+            type="number"
+            min={0}
+            // Le champ donne un texte ; le schéma attend un nombre.
+            onChange={(e) => field.onChange(e.target.valueAsNumber)}
+          />
+        )}
+      />
 
-        <FormField
-          control={form.control}
-          name="date"
-          render={({ field }) => (
-            <FormItem>
-              <FormLabel>Date de la galerie</FormLabel>
-              <FormControl>
-                <Input {...field} id="date" type="date" />
-              </FormControl>
-              <div className="h-10">
-                <FormMessage />
-              </div>
-            </FormItem>
-          )}
-        />
+      <FormRow
+        control={form.control}
+        name="date"
+        label="Date de la galerie"
+        renderField={(field, a11y) => <Input {...a11y} {...field} type="date" />}
+      />
 
-        {/* Facettes cumulables — "" = aucune ; l'action convertit en null. */}
-        {facetField("disciplineId", "Discipline", disciplines, (d) => d.name)}
-        {facetField("categoryId", "Catégorie", categories, (c) => c.type)}
-        {showStage && facetField("seminarId", "Stage", stages, (s) => s.label)}
-        {showEvent &&
-          facetField("eventId", "Évènement", events, (e) => e.label)}
-        {facetField("originId", "Origine", origins, (o) => o.name)}
+      {/* Facettes cumulables — "" = aucune ; l'action convertit en null. */}
+      {facetField("disciplineId", "Discipline", disciplines, (d) => d.name)}
+      {facetField("categoryId", "Catégorie", categories, (c) => c.type)}
+      {showStage && facetField("seminarId", "Stage", stages, (s) => s.label)}
+      {showEvent && facetField("eventId", "Évènement", events, (e) => e.label)}
+      {facetField("originId", "Origine", origins, (o) => o.name)}
 
-        {state.error && !form.formState.isValid && (
-          <p className="text-destructive">{state.error}</p>
-        )}
+      {state.error && <p className="text-destructive">{state.error}</p>}
 
-        <div className="flex gap-3.5 justify-end">
-          <Button
-            type="button"
-            onClick={() => router.push(`/dashboard/galleries/${gallery.id}`)}
-          >
-            Annuler
-          </Button>
-          <Button type="submit" disabled={isPending}>
-            {isPending ? "Mise à jour..." : "Mettre à jour"}
-          </Button>
-        </div>
-      </form>
-    </Form>
+      <div className="flex gap-3.5 justify-end">
+        <Button type="button" onClick={() => router.push(`/dashboard/galleries/${gallery.id}`)}>
+          Annuler
+        </Button>
+        <Button type="submit" disabled={isPending}>
+          {isPending ? "Mise à jour..." : "Mettre à jour"}
+        </Button>
+      </div>
+    </form>
   );
 }
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-27.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-27.err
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
UpdateGalleryForm sur FormRow (modèle hybride conservé)

- Lignes et facettes par FormRow ; visibilité en fieldset ; slug par useAutoSlug ; type tiré du
  schéma ; noValidate ; JSDoc sur le plan commun.
- Correctif : l'erreur du serveur s'affiche aussi après un envoi valide.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"