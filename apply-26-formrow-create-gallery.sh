#!/usr/bin/env bash
# apply-26-formrow-create-gallery.sh
# Création d'une galerie (CreateGalleryForm, modèle hybride) sur FormRow ; la server action reste.
#   - lignes et facettes par FormRow, champs nommés pour FormData ; la visibilité (deux boutons
#     radio) devient un <fieldset> nommé par sa légende, branché par un Controller ;
#   - slug par useAutoSlug ; ordre d'affichage par field.onChange ; type tiré du schéma (plus
#     d'interface FormValues recopiée) ; "use client" et <form noValidate> ; JSDoc sur le plan commun ;
#   - VisibilityChoice : plus de role="radiogroup" doublé d'un aria-label, la légende le nomme ;
#   - e2e/categories.spec.ts : les facettes se trouvent par leur libellé (getByLabel), plus par
#     un id. À vérifier en lançant ce test, je ne peux pas l'exécuter de mon côté.
#
# Prérequis : apply-25 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if ! grep -q 'Form.tsx' apps/web/src/features/admin/galleries/forms/CreateGalleryForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
! grep -q 'Form.tsx' apps/web/src/features/admin/origins/forms/OriginForm.tsx || { echo "✖ lance d'abord apply-25-formrow-origin.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/admin/galleries/components/VisibilityChoice.tsx b/apps/web/src/features/admin/galleries/components/VisibilityChoice.tsx
index 11cc531..9cc4eb1 100644
--- a/apps/web/src/features/admin/galleries/components/VisibilityChoice.tsx
+++ b/apps/web/src/features/admin/galleries/components/VisibilityChoice.tsx
@@ -23,6 +23,9 @@ export type GalleryVisibility = VisibilityValue;
  * options restent visibles, avec ce qu'elles veulent dire, et un clic suffit pour passer de
  * l'une à l'autre (ce que fait la visite guidée de la démo, pour voir le tableau du droit à
  * l'image changer de couleur). Le champ envoyé par le formulaire garde son nom : `visibility`.
+ *
+ * Le groupe est nommé par la légende du `<fieldset>` qui l'entoure, dans le formulaire : les
+ * boutons radio de même `name` forment déjà un groupe pour le navigateur et le lecteur d'écran.
  */
 export function VisibilityChoice({
   name,
@@ -36,7 +39,7 @@ export function VisibilityChoice({
   onBlur?: () => void;
 }): JSX.Element {
   return (
-    <div role="radiogroup" aria-label="Visibilité" className="flex gap-2">
+    <div className="flex gap-2">
       {OPTIONS.map((o) => (
         <label
           key={o.value}
diff --git a/apps/web/src/features/admin/galleries/forms/CreateGalleryForm.tsx b/apps/web/src/features/admin/galleries/forms/CreateGalleryForm.tsx
index c3d0fc0..0a26f70 100644
--- a/apps/web/src/features/admin/galleries/forms/CreateGalleryForm.tsx
+++ b/apps/web/src/features/admin/galleries/forms/CreateGalleryForm.tsx
@@ -1,57 +1,57 @@
-import { useForm, useWatch } from "react-hook-form";
+"use client";
+
+import { useForm, useWatch, Controller } from "react-hook-form";
 import { JSX, startTransition, useActionState, useEffect, useState } from "react";
+import { useRouter } from "next/navigation";
+import { zodResolver } from "@hookform/resolvers/zod";
+import type { z } from "zod";
+
 import {
   createGalleryFormAction,
   type CreateGalleryFormState,
 } from "#features/admin/galleries/actions/createGalleryForm.action.ts";
+import { createGalleryFormSchema } from "@akfc/contracts/forms/createGalleryForm.schema.ts";
+import { galleryDestinations } from "@akfc/contracts/legal/mediaPeople.ts";
+import { FormRow } from "#components/ui/FormRow.tsx";
 import { Button } from "#components/ui/Button.tsx";
 import { Input } from "#components/ui/Input.tsx";
-import { zodResolver } from "@hookform/resolvers/zod";
-import { createGalleryFormSchema } from "@akfc/contracts/forms/createGalleryForm.schema.ts";
-import { slugify } from "@akfc/contracts/slug/slugify.ts";
-import {
-  Form,
-  FormControl,
-  FormField,
-  FormItem,
-  FormLabel,
-  FormMessage,
-} from "#components/ui/Form.tsx";
-import { useRouter } from "next/navigation";
 import { trpc } from "#core/trpc/trpcClient.ts";
+import { useAutoSlug } from "#features/admin/common/hooks/useAutoSlug.ts";
 import { MediaItemsEditor } from "#features/admin/galleries/components/MediaItemsEditor.tsx";
 import { VisibilityChoice } from "#features/admin/galleries/components/VisibilityChoice.tsx";
-import { galleryDestinations } from "@akfc/contracts/legal/mediaPeople.ts";
 import { SuccessRedirect } from "#features/admin/common/components/SuccessRedirect.tsx";
 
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
-
+/** Les facettes, cumulables : `""` = aucune, sinon l'id en texte (valeur du `<select>`). */
+type FacetName = "disciplineId" | "categoryId" | "seminarId" | "eventId" | "originId";
 
 /**
- * Création d'une galerie en une étape : métadonnées + images.
- * Le slug se génère depuis le titre tant que l'admin n'y a pas touché. Les
- * images choisies (état local) partent dans l'input caché `items` ; la server
- * action crée la galerie et ses items en une transaction.
+ * Création d'une galerie en une étape, métadonnées et images : le modèle hybride, React Hook Form
+ * + `useActionState` + la server action `createGalleryFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
+ *   champ. Il n'a donc pas besoin de `"use no memo"`. Il s'abonne par `useWatch` à la catégorie
+ *   (qui décide des facettes affichées), à la visibilité et au slug (que le tableau des images
+ *   confronte au droit à l'image).
+ * - **Les règles** viennent du schéma partagé `createGalleryFormSchema` (packages/contracts), que
+ *   la server action applique aussi. Les images choisies, un état local (`mediaIds`), partent dans
+ *   l'input caché `items`, que l'action valide à part.
+ * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
+ *   erreur et ses attributs d'accessibilité). Chaque élément de saisie porte le `name` du champ :
+ *   c'est lui que `FormData` transporte jusqu'à la server action. La visibilité, deux boutons radio,
+ *   est un groupe nommé par sa légende, branché par un `Controller` seul.
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
+ *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
+ *   (`startTransition`). L'action crée la galerie et ses images en une transaction.
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. Les autres boutons
+ *   déclarent `type="button"`. `noValidate` : la validation est celle du schéma, affichée sous
+ *   chaque champ ; le navigateur n'y ajoute pas ses propres bulles.
+ *
+ * Le slug suit le titre tant que l'administrateur n'y a pas touché (`useAutoSlug`).
  */
 export function CreateGalleryForm(): JSX.Element {
   const router = useRouter();
-  const form = useForm<FormValues>({
+  const form = useForm<z.input<typeof createGalleryFormSchema>>({
     resolver: zodResolver(createGalleryFormSchema),
     defaultValues: {
       title: "",
@@ -70,8 +70,8 @@ export function CreateGalleryForm(): JSX.Element {
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
+  const autoSlug = useAutoSlug(form, "title", "slug", false);
 
-  const [slugTouched, setSlugTouched] = useState(false);
   const [mediaIds, setMediaIds] = useState<string[]>([]);
 
   const utils = trpc.useUtils();
@@ -141,204 +141,147 @@ export function CreateGalleryForm(): JSX.Element {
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
-        className="space-y-4 w-full max-w-2xl"
-      >
-        <FormField
-          control={form.control}
-          name="title"
-          render={({ field }) => (
-            <FormItem data-tour="galleries.form.title">
-              <FormLabel>Titre</FormLabel>
-              <FormControl>
-                <Input
-                  {...field}
-                  id="title"
-                  type="text"
-                  placeholder="Carousel d'accueil…"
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
+    <form
+      action={formAction}
+      onSubmit={(e) => {
+        // Lu tout de suite, tant que l'évènement est disponible.
+        const formData = new FormData(e.currentTarget);
+        // handleSubmit arrête l'envoi natif, valide, et ne relance l'action que si tout est valide.
+        void form.handleSubmit(() => startTransition(() => formAction(formData)))(e);
+      }}
+      noValidate
+      className="space-y-4 w-full max-w-2xl"
+    >
+      <FormRow
+        control={form.control}
+        name="title"
+        label="Titre"
+        renderField={(field, a11y) => (
+          <Input
+            {...a11y}
+            {...field}
+            type="text"
+            placeholder="Carousel d'accueil…"
+            onChange={(e) => {
+              field.onChange(e);
+              autoSlug.onSourceChange(e.target.value);
+            }}
+            data-tour="galleries.form.title"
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
-            <FormItem data-tour="galleries.form.visibility">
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
+          <fieldset className="grid gap-1" data-tour="galleries.form.visibility">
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
 
-        {/* Facettes cumulables — "" = aucune ; l'action convertit en null.
-            Stage et Évènement ne s'affichent que si la catégorie choisie le
-            justifie (clé `seminar` ou `event`). */}
-        <div className="space-y-4" data-tour="galleries.form.facets">
-          {facetField("disciplineId", "Discipline", disciplines, (d) => d.name)}
-          {facetField("categoryId", "Catégorie", categories, (c) => c.type)}
-          {showStage && facetField("seminarId", "Stage", stages, (s) => s.label)}
-          {showEvent &&
-            facetField("eventId", "Évènement", events, (e) => e.label)}
-          {facetField("originId", "Origine", origins, (o) => o.name)}
-        </div>
+      {/* Facettes cumulables — "" = aucune ; l'action convertit en null.
+          Stage et Évènement ne s'affichent que si la catégorie choisie le
+          justifie (clé `seminar` ou `event`). */}
+      <div className="space-y-4" data-tour="galleries.form.facets">
+        {facetField("disciplineId", "Discipline", disciplines, (d) => d.name)}
+        {facetField("categoryId", "Catégorie", categories, (c) => c.type)}
+        {showStage && facetField("seminarId", "Stage", stages, (s) => s.label)}
+        {showEvent && facetField("eventId", "Évènement", events, (e) => e.label)}
+        {facetField("originId", "Origine", origins, (o) => o.name)}
+      </div>
 
-        {/* Images — état local envoyé via l'input caché `items` */}
-        <div data-tour="galleries.form.images">
-          <input type="hidden" name="items" value={JSON.stringify(mediaIds)} />
-          <MediaItemsEditor
-            value={mediaIds}
-            onChange={setMediaIds}
-            destinations={galleryDestinations({ slug: slug ?? "", visibility: visibility ?? "PUBLIC" })}
-          />
-        </div>
+      {/* Images — état local envoyé via l'input caché `items` */}
+      <div data-tour="galleries.form.images">
+        <input type="hidden" name="items" value={JSON.stringify(mediaIds)} />
+        <MediaItemsEditor
+          value={mediaIds}
+          onChange={setMediaIds}
+          destinations={galleryDestinations({ slug: slug ?? "", visibility: visibility ?? "PUBLIC" })}
+        />
+      </div>
 
-        {state.error && <p className="text-destructive">{state.error}</p>}
+      {state.error && <p className="text-destructive">{state.error}</p>}
 
-        <div className="flex gap-3.5 justify-end" data-tour="galleries.form.submit">
-          <Button
-            type="button"
-            onClick={() => router.push("/dashboard/galleries")}
-          >
-            Annuler
-          </Button>
-          <Button type="submit" disabled={isPending} data-tour="galleries.form.create">
-            {isPending ? "Création..." : "Créer"}
-          </Button>
-        </div>
-      </form>
-    </Form>
+      <div className="flex gap-3.5 justify-end" data-tour="galleries.form.submit">
+        <Button type="button" onClick={() => router.push("/dashboard/galleries")}>
+          Annuler
+        </Button>
+        <Button type="submit" disabled={isPending} data-tour="galleries.form.create">
+          {isPending ? "Création..." : "Créer"}
+        </Button>
+      </div>
+    </form>
   );
 }
diff --git a/e2e/categories.spec.ts b/e2e/categories.spec.ts
index 7f8996e..e12a34a 100644
--- a/e2e/categories.spec.ts
+++ b/e2e/categories.spec.ts
@@ -15,12 +15,13 @@ test.beforeEach(async ({ page }) => {
 test("une galerie de la catégorie des stages propose de choisir le stage, quel que soit son libellé", async ({ page }) => {
   await page.goto("/dashboard/galleries/create");
   const facets = page.locator('[data-tour="galleries.form.facets"]');
-  const category = facets.locator("select#categoryId");
-  await expect(facets.locator("select#seminarId")).toHaveCount(0);
+  const category = facets.getByLabel("Catégorie", { exact: true });
+  const seminar = facets.getByLabel("Stage", { exact: true });
+  await expect(seminar).toHaveCount(0);
   await category.selectOption({ label: "Stages d'été" });
-  await expect(facets.locator("select#seminarId")).toBeVisible();
+  await expect(seminar).toBeVisible();
   await category.selectOption({ label: "Cours" });
-  await expect(facets.locator("select#seminarId")).toHaveCount(0);
+  await expect(seminar).toHaveCount(0);
 });
 
 test("la liste des catégories nomme celle qui manque, et sa clé, pas seulement son libellé", async ({ page }) => {
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-26.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-26.err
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
CreateGalleryForm sur FormRow (modèle hybride conservé)

- Lignes et facettes par FormRow ; visibilité en fieldset (Controller) ; slug par useAutoSlug ;
  type tiré du schéma ; noValidate ; JSDoc sur le plan commun.
- VisibilityChoice nommé par la légende ; test des facettes par getByLabel.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"