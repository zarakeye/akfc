#!/usr/bin/env bash
# apply-25-formrow-origin.sh
# Formulaire d'une origine culturelle (OriginForm, modèle hybride) sur FormRow ; la server action
# reste.
#   - lignes par FormRow (slug avec labelAction), champs nommés pour FormData ;
#   - le slug suit le nom par useAutoSlug ; l'ordre d'affichage passe par field.onChange ;
#   - type du formulaire tiré du schéma (.omit de l'id, au lieu d'un .pick qui listait tout le reste
#     et d'une interface FormValues recopiée) ; <form noValidate> ; JSDoc sur le plan commun.
#
# Prérequis : apply-24 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if ! grep -q 'Form.tsx' apps/web/src/features/admin/origins/forms/OriginForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
! grep -q 'Form.tsx' apps/web/src/features/admin/discipline-families/forms/FamilyForm.tsx || { echo "✖ lance d'abord apply-24-formrow-family.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/admin/origins/forms/OriginForm.tsx b/apps/web/src/features/admin/origins/forms/OriginForm.tsx
index 2660526..0d18cdc 100644
--- a/apps/web/src/features/admin/origins/forms/OriginForm.tsx
+++ b/apps/web/src/features/admin/origins/forms/OriginForm.tsx
@@ -1,8 +1,9 @@
 "use client";
 
 import { useForm } from "react-hook-form";
-import { JSX, startTransition, useActionState, useEffect, useState } from "react";
+import { JSX, startTransition, useActionState, useEffect } from "react";
 import { zodResolver } from "@hookform/resolvers/zod";
+import type { z } from "zod";
 import type { Origin } from "@prisma/client";
 
 import { saveOriginFormSchema } from "@akfc/contracts/forms/saveOriginForm.schema.ts";
@@ -10,48 +11,46 @@ import {
   saveOriginFormAction,
   type SaveOriginFormState,
 } from "#features/admin/origins/actions/saveOriginForm.action.ts";
-import { slugify } from "@akfc/contracts/slug/slugify.ts";
-import {
-  Form,
-  FormControl,
-  FormField,
-  FormItem,
-  FormLabel,
-  FormMessage,
-} from "#components/ui/Form.tsx";
+import { useAutoSlug } from "#features/admin/common/hooks/useAutoSlug.ts";
+import { FormRow } from "#components/ui/FormRow.tsx";
 import { Input } from "#components/ui/Input.tsx";
 import { Button } from "#components/ui/Button.tsx";
 import { trpc } from "#core/trpc/trpcClient.ts";
 import { SuccessRedirect } from "#features/admin/common/components/SuccessRedirect.tsx";
 
-interface FormValues {
-  name: string;
-  slug: string;
-  description: string;
-  country: string;
-  region: string;
-  flag: string;
-  historicalPeriod: string;
-  sortOrder: number;
-}
-
-/** Form origine culturelle — create+edit via `initial?`, pattern hybride. */
+/** Les champs saisis, seuls validés dans le navigateur : tout le schéma, sauf l'`id` de l'input caché. */
+const enteredFieldsSchema = saveOriginFormSchema.omit({ id: true });
+
+/**
+ * Formulaire d'une origine culturelle, en création et en édition (`initial`) : le modèle hybride,
+ * React Hook Form + `useActionState` + la server action `saveOriginFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
+ *   champ. Il n'a donc pas besoin de `"use no memo"`.
+ * - **Les règles** viennent du schéma partagé `saveOriginFormSchema` (packages/contracts). Dans le
+ *   navigateur, on valide tous les champs saisis ; la server action valide le schéma complet, `id`
+ *   compris.
+ * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
+ *   erreur et ses attributs d'accessibilité). Chaque élément de saisie porte le `name` du champ :
+ *   c'est lui que `FormData` transporte jusqu'à la server action.
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
+ *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
+ *   (`startTransition`). La réponse de l'action (`state`) dit le succès ou l'erreur du serveur.
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. Le bouton
+ *   « régénérer » déclare `type="button"`. `noValidate` : la validation est celle du schéma,
+ *   affichée sous chaque champ ; le navigateur n'y ajoute pas ses propres bulles.
+ *
+ * Le slug suit le nom tant que l'administrateur n'y a pas touché (`useAutoSlug`). Les champs
+ * facultatifs, `null` en base, sont des textes vides dans le formulaire ; l'action reconvertit
+ * `""` en `null`. L'input caché `id`, présent seulement en édition, fait basculer l'action sur la
+ * mise à jour.
+ */
 export function OriginForm({ initial }: { initial?: Origin }): JSX.Element {
-  const form = useForm<FormValues>({
-    resolver: zodResolver(
-      saveOriginFormSchema.pick({
-        name: true,
-        slug: true,
-        description: true,
-        country: true,
-        region: true,
-        flag: true,
-        historicalPeriod: true,
-        sortOrder: true,
-      }),
-    ),
-    // Les champs nullables deviennent "" pour l'input contrôlé ; l'action
-    // reconvertit "" → null.
+  // Resolver client : on ne valide que les champs saisis (l'`id` vient de l'input caché).
+  const form = useForm<z.input<typeof enteredFieldsSchema>>({
+    resolver: zodResolver(enteredFieldsSchema),
+    // Les champs nullables deviennent "" pour l'input contrôlé ; l'action reconvertit "" → null.
     defaultValues: {
       name: initial?.name ?? "",
       slug: initial?.slug ?? "",
@@ -67,8 +66,7 @@ export function OriginForm({ initial }: { initial?: Origin }): JSX.Element {
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-
-  const [slugTouched, setSlugTouched] = useState(Boolean(initial));
+  const autoSlug = useAutoSlug(form, "name", "slug", !!initial);
 
   const utils = trpc.useUtils();
   const [state, formAction, isPending] = useActionState<
@@ -93,204 +91,129 @@ export function OriginForm({ initial }: { initial?: Origin }): JSX.Element {
   }
 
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
-        className="max-w-xl space-y-4"
-      >
-        {initial && <input type="hidden" name="id" value={initial.id} />}
+    <form
+      action={formAction}
+      onSubmit={(e) => {
+        // Lu tout de suite, tant que l'évènement est disponible.
+        const formData = new FormData(e.currentTarget);
+        // handleSubmit arrête l'envoi natif, valide, et ne relance l'action que si tout est valide.
+        void form.handleSubmit(() => startTransition(() => formAction(formData)))(e);
+      }}
+      noValidate
+      className="max-w-xl space-y-4"
+    >
+      {/* Présent uniquement en édition → fait basculer l'action sur update. */}
+      {initial && <input type="hidden" name="id" value={initial.id} />}
+
+      <FormRow
+        control={form.control}
+        name="name"
+        label="Nom"
+        renderField={(field, a11y) => (
+          <Input
+            {...a11y}
+            {...field}
+            type="text"
+            placeholder="Japon, Okinawa, Chine…"
+            onChange={(e) => {
+              field.onChange(e);
+              autoSlug.onSourceChange(e.target.value);
+            }}
+            data-tour="origins.form.name"
+          />
+        )}
+      />
+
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
+
+      <FormRow
+        control={form.control}
+        name="description"
+        label="Description (optionnel)"
+        renderField={(field, a11y) => (
+          <textarea
+            {...a11y}
+            {...field}
+            rows={3}
+            className="w-full rounded border border-input bg-background px-2 py-1"
+          />
+        )}
+      />
 
-        <FormField
+      <div className="grid grid-cols-1 gap-4 sm:grid-cols-2" data-tour="origins.form.metadata">
+        <FormRow
           control={form.control}
-          name="name"
-          render={({ field }) => (
-            <FormItem data-tour="origins.form.name">
-              <FormLabel>Nom</FormLabel>
-              <FormControl>
-                <Input
-                  {...field}
-                  id="name"
-                  type="text"
-                  placeholder="Japon, Okinawa, Chine…"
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
-              <div className="h-6">
-                <FormMessage />
-              </div>
-            </FormItem>
-          )}
+          name="country"
+          label="Pays (optionnel)"
+          renderField={(field, a11y) => <Input {...a11y} {...field} type="text" />}
         />
 
-        <FormField
+        <FormRow
           control={form.control}
-          name="slug"
-          render={({ field }) => (
-            <FormItem>
-              <FormLabel className="flex items-center justify-between">
-                Slug
-                <button
-                  type="button"
-                  className="text-xs font-normal underline"
-                  onClick={() => {
-                    form.setValue("slug", slugify(form.getValues("name")), {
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
-              <div className="h-6">
-                <FormMessage />
-              </div>
-            </FormItem>
-          )}
+          name="region"
+          label="Région (optionnel)"
+          renderField={(field, a11y) => <Input {...a11y} {...field} type="text" />}
         />
 
-        <FormField
+        <FormRow
           control={form.control}
-          name="description"
-          render={({ field }) => (
-            <FormItem>
-              <FormLabel>Description (optionnel)</FormLabel>
-              <FormControl>
-                <textarea
-                  {...field}
-                  id="description"
-                  rows={3}
-                  className="w-full rounded border border-input bg-background px-2 py-1"
-                />
-              </FormControl>
-              <div className="h-6">
-                <FormMessage />
-              </div>
-            </FormItem>
-          )}
+          name="flag"
+          label="Drapeau (optionnel)"
+          renderField={(field, a11y) => <Input {...a11y} {...field} type="text" placeholder="🇯🇵" />}
         />
 
-        <div className="grid grid-cols-1 gap-4 sm:grid-cols-2" data-tour="origins.form.metadata">
-          <FormField
-            control={form.control}
-            name="country"
-            render={({ field }) => (
-              <FormItem>
-                <FormLabel>Pays (optionnel)</FormLabel>
-                <FormControl>
-                  <Input {...field} id="country" type="text" />
-                </FormControl>
-                <div className="h-6">
-                  <FormMessage />
-                </div>
-              </FormItem>
-            )}
-          />
-
-          <FormField
-            control={form.control}
-            name="region"
-            render={({ field }) => (
-              <FormItem>
-                <FormLabel>Région (optionnel)</FormLabel>
-                <FormControl>
-                  <Input {...field} id="region" type="text" />
-                </FormControl>
-                <div className="h-6">
-                  <FormMessage />
-                </div>
-              </FormItem>
-            )}
-          />
-
-          <FormField
-            control={form.control}
-            name="flag"
-            render={({ field }) => (
-              <FormItem>
-                <FormLabel>Drapeau (optionnel)</FormLabel>
-                <FormControl>
-                  <Input {...field} id="flag" type="text" placeholder="🇯🇵" />
-                </FormControl>
-                <div className="h-6">
-                  <FormMessage />
-                </div>
-              </FormItem>
-            )}
-          />
-
-          <FormField
-            control={form.control}
-            name="historicalPeriod"
-            render={({ field }) => (
-              <FormItem>
-                <FormLabel>Période historique (optionnel)</FormLabel>
-                <FormControl>
-                  <Input {...field} id="historicalPeriod" type="text" />
-                </FormControl>
-                <div className="h-6">
-                  <FormMessage />
-                </div>
-              </FormItem>
-            )}
-          />
-        </div>
-
-        <FormField
+        <FormRow
           control={form.control}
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
-              <div className="h-6">
-                <FormMessage />
-              </div>
-            </FormItem>
-          )}
+          name="historicalPeriod"
+          label="Période historique (optionnel)"
+          renderField={(field, a11y) => <Input {...a11y} {...field} type="text" />}
         />
+      </div>
+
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
 
-        {state.error && <p className="text-destructive">{state.error}</p>}
+      {state.error && <p className="text-destructive">{state.error}</p>}
 
-        <div className="flex justify-end" data-tour="origins.form.submit">
-          <Button type="submit" disabled={isPending}>
-            {isPending ? "Enregistrement…" : initial ? "Mettre à jour" : "Créer"}
-          </Button>
-        </div>
-      </form>
-    </Form>
+      <div className="flex justify-end" data-tour="origins.form.submit">
+        <Button type="submit" disabled={isPending}>
+          {isPending ? "Enregistrement…" : initial ? "Mettre à jour" : "Créer"}
+        </Button>
+      </div>
+    </form>
   );
-}
\ No newline at end of file
+}
diff --git a/packages/contracts/src/forms/saveOriginForm.schema.ts b/packages/contracts/src/forms/saveOriginForm.schema.ts
index 68b5a2c..cfe46b6 100644
--- a/packages/contracts/src/forms/saveOriginForm.schema.ts
+++ b/packages/contracts/src/forms/saveOriginForm.schema.ts
@@ -11,7 +11,7 @@ import { slugSchema } from "#slug/slug.schema.ts";
  * La conversion `""` → `null` (pour la DB) se fait dans l'action, pas ici.
  *
  * `id` reste `z.coerce.number()` (vient du FormData) et est exclu du resolver
- * client via `.pick(...)`, donc son `.coerce` ne perturbe pas le typage du form.
+ * client via `.omit({ id: true })`, donc son `.coerce` ne perturbe pas le typage du form.
  */
 export const saveOriginFormSchema = z.object({
   id: z.coerce.number().int().positive().optional(),
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-25.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-25.err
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
OriginForm sur FormRow (modèle hybride conservé)

- Lignes par FormRow ; slug par useAutoSlug ; type tiré du schéma (.omit de l'id).
- noValidate ; JSDoc sur le plan commun.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"