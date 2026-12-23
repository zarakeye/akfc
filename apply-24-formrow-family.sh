#!/usr/bin/env bash
# apply-24-formrow-family.sh
# Formulaire d'une famille de disciplines (FamilyForm, modèle hybride) sur FormRow ; la server
# action reste.
#   - lignes par FormRow (slug avec labelAction), champs nommés pour FormData ;
#   - le slug suit le nom par useAutoSlug, comme dans les formulaires riches (plus de logique
#     recopiée) ; l'ordre d'affichage passe par field.onChange (plus de register mêlé au Controller) ;
#   - type du formulaire tiré du schéma (.omit de l'id) ; <form noValidate> ; JSDoc sur le plan commun.
#
# Prérequis : apply-23 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if ! grep -q 'Form.tsx' apps/web/src/features/admin/discipline-families/forms/FamilyForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
! grep -q 'Form.tsx' apps/web/src/features/admin/categories/forms/CategoryForm.tsx || { echo "✖ lance d'abord apply-23-formrow-category.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/admin/discipline-families/forms/FamilyForm.tsx b/apps/web/src/features/admin/discipline-families/forms/FamilyForm.tsx
index a74cd3b..38d92a9 100644
--- a/apps/web/src/features/admin/discipline-families/forms/FamilyForm.tsx
+++ b/apps/web/src/features/admin/discipline-families/forms/FamilyForm.tsx
@@ -1,8 +1,9 @@
 "use client";
 
 import { useForm } from "react-hook-form";
-import { JSX, startTransition, useActionState, useEffect, useState } from "react";
+import { JSX, startTransition, useActionState, useEffect } from "react";
 import { zodResolver } from "@hookform/resolvers/zod";
+import type { z } from "zod";
 import type { DisciplineFamily } from "@prisma/client";
 
 import { saveFamilyFormSchema } from "@akfc/contracts/forms/saveFamilyForm.schema.ts";
@@ -10,32 +11,44 @@ import {
   saveFamilyFormAction,
   type SaveFamilyFormState,
 } from "#features/admin/discipline-families/actions/saveFamilyForm.action.ts";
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
-  sortOrder: number;
-}
+/** Les champs saisis, seuls validés dans le navigateur : tout le schéma, sauf l'`id` de l'input caché. */
+const enteredFieldsSchema = saveFamilyFormSchema.omit({ id: true });
 
-/** Form famille de disciplines — create+edit via `initial?`, pattern hybride. */
+/**
+ * Formulaire d'une famille de disciplines, en création et en édition (`initial`) : le modèle
+ * hybride, React Hook Form + `useActionState` + la server action `saveFamilyFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
+ *   champ. Il n'a donc pas besoin de `"use no memo"`.
+ * - **Les règles** viennent du schéma partagé `saveFamilyFormSchema` (packages/contracts). Dans le
+ *   navigateur, on ne valide que les champs saisis (`name`, `slug`, `sortOrder`) ; la server action
+ *   valide le schéma complet, `id` compris.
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
+ * Le slug suit le nom tant que l'administrateur n'y a pas touché (`useAutoSlug`), comme dans les
+ * formulaires des disciplines, des stages et des évènements. L'input caché `id`, présent seulement
+ * en édition, fait basculer l'action sur la mise à jour.
+ */
 export function FamilyForm({ initial }: { initial?: DisciplineFamily }): JSX.Element {
-  const form = useForm<FormValues>({
-    resolver: zodResolver(
-      saveFamilyFormSchema.pick({ name: true, slug: true, sortOrder: true }),
-    ),
+  // Resolver client : on ne valide que les champs saisis (l'`id` vient de l'input caché).
+  const form = useForm<z.input<typeof enteredFieldsSchema>>({
+    resolver: zodResolver(enteredFieldsSchema),
     defaultValues: {
       name: initial?.name ?? "",
       slug: initial?.slug ?? "",
@@ -46,9 +59,7 @@ export function FamilyForm({ initial }: { initial?: DisciplineFamily }): JSX.Ele
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-
-  // Le slug se génère depuis le nom tant que l'admin n'y a pas touché.
-  const [slugTouched, setSlugTouched] = useState(Boolean(initial));
+  const autoSlug = useAutoSlug(form, "name", "slug", !!initial);
 
   const utils = trpc.useUtils();
   const [state, formAction, isPending] = useActionState<
@@ -74,117 +85,86 @@ export function FamilyForm({ initial }: { initial?: DisciplineFamily }): JSX.Ele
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
-        className="max-w-md space-y-4"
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
+      className="max-w-md space-y-4"
+    >
+      {/* Présent uniquement en édition → fait basculer l'action sur update. */}
+      {initial && <input type="hidden" name="id" value={initial.id} />}
 
-        <FormField
-          control={form.control}
-          name="name"
-          render={({ field }) => (
-            <FormItem data-tour="families.form.name">
-              <FormLabel>Nom</FormLabel>
-              <FormControl>
-                <Input
-                  {...field}
-                  id="name"
-                  type="text"
-                  placeholder="Kung-fu, Karaté, Kali…"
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
-        />
+      <FormRow
+        control={form.control}
+        name="name"
+        label="Nom"
+        renderField={(field, a11y) => (
+          <Input
+            {...a11y}
+            {...field}
+            type="text"
+            placeholder="Kung-fu, Karaté, Kali…"
+            onChange={(e) => {
+              field.onChange(e);
+              autoSlug.onSourceChange(e.target.value);
+            }}
+            data-tour="families.form.name"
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
-          name="sortOrder"
-          render={({ field }) => (
-            <FormItem data-tour="families.form.sortOrder">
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
+            data-tour="families.form.sortOrder"
+          />
+        )}
+      />
 
-        {state.error && <p className="text-destructive">{state.error}</p>}
+      {state.error && <p className="text-destructive">{state.error}</p>}
 
-        <div className="flex justify-end" data-tour="families.form.submit">
-          <Button type="submit" disabled={isPending}>
-            {isPending ? "Enregistrement…" : initial ? "Mettre à jour" : "Créer"}
-          </Button>
-        </div>
-      </form>
-    </Form>
+      <div className="flex justify-end" data-tour="families.form.submit">
+        <Button type="submit" disabled={isPending}>
+          {isPending ? "Enregistrement…" : initial ? "Mettre à jour" : "Créer"}
+        </Button>
+      </div>
+    </form>
   );
-}
\ No newline at end of file
+}
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-24.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-24.err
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
FamilyForm sur FormRow (modèle hybride conservé)

- Lignes par FormRow ; slug par useAutoSlug ; type tiré du schéma.
- noValidate ; JSDoc sur le plan commun.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"