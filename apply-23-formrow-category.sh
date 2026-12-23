#!/usr/bin/env bash
# apply-23-formrow-category.sh
# Formulaire d'une catégorie (CategoryForm, modèle hybride) sur FormRow ; la server action reste.
#   - lignes par FormRow ; chaque élément de saisie garde le name que FormData transporte ;
#     catégorie verrouillée affichée dans un champ désactivé relié au libellé, valeur par l'input caché ;
#   - plus d'interface FormValues écrite à la main : le type vient du schéma (enteredFieldsSchema,
#     le schéma sauf l'id, par .omit) ; schéma et doc : .pick devient .omit ;
#   - <form noValidate>, JSDoc sur le plan commun ; doc React Hook Form : extrait recalé.
#
# Prérequis : apply-22 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if ! grep -q 'Form.tsx' apps/web/src/features/admin/categories/forms/CategoryForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'Le seul contexte : la présentation synthétique' apps/web/content/docs/dev/formulaires/un-formulaire-riche-piece-par-piece.mdx || { echo "✖ lance d'abord apply-22-doc-formulaires-riches.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/content/docs/dev/formulaires/le-modele-hybride-face-au-reel.mdx b/apps/web/content/docs/dev/formulaires/le-modele-hybride-face-au-reel.mdx
index 9727b3e..2e73859 100644
--- a/apps/web/content/docs/dev/formulaires/le-modele-hybride-face-au-reel.mdx
+++ b/apps/web/content/docs/dev/formulaires/le-modele-hybride-face-au-reel.mdx
@@ -92,7 +92,7 @@ Le contrat a une deuxième moitié : le **schéma**, qui dit non plus la forme d
 
 Il est utilisé deux fois, de deux façons différentes :
 
-- côté client, par le résolveur de React Hook Form, mais en partie seulement : `.pick({ key: true, type: true })` ne garde que les deux champs saisis, car `id` vient d’un champ caché que l’utilisateur ne saisit pas ;
+- côté client, par le résolveur de React Hook Form, mais en partie seulement : `.omit({ id: true })` ne garde que les deux champs saisis, car `id` vient d’un champ caché que l’utilisateur ne saisit pas ;
 - côté serveur, par l’action, en entier, `id` compris.
 
 Les messages d’erreur sont écrits dans le schéma, en français, pour l’utilisateur final : ce sont eux qui s’affichent sous les champs, qu’ils viennent du navigateur ou du serveur.
diff --git a/apps/web/content/docs/dev/formulaires/react-hook-form.mdx b/apps/web/content/docs/dev/formulaires/react-hook-form.mdx
index 4709986..db5e58b 100644
--- a/apps/web/content/docs/dev/formulaires/react-hook-form.mdx
+++ b/apps/web/content/docs/dev/formulaires/react-hook-form.mdx
@@ -90,8 +90,8 @@ Le panneau de contrôle du club s'appuie sur React Hook Form dans la plupart de
   filepath="apps/web/src/features/admin/categories/forms/CategoryForm.tsx"
   filename="CategoryForm.tsx"
   snippetStart="// Resolver client : on ne valide QUE `key` et `type`"
-  snippetLines="9"
-  snippetHighlight="3,7,8"
+  snippetLines="11"
+  snippetHighlight="5,9,10"
   snippetTitle="Le formulaire d’une catégorie : React Hook Form et un schéma Zod"
   fullFileTitle="Voir le fichier complet"
 />
@@ -99,7 +99,7 @@ Le panneau de contrôle du club s'appuie sur React Hook Form dans la plupart de
 Trois réglages, trois décisions :
 
 - `resolver: zodResolver(...)` branche un **schéma Zod** sur React Hook Form. Les règles ne sont plus écrites champ par champ (`register("email", { required: "Email requis" })`), mais dans un schéma, une seule fois ;
-- ce schéma, `saveCategoryFormSchema`, n'est pas défini dans le composant : il est importé de `packages/contracts`, le paquet que partagent le navigateur et le serveur. Nous y reviendrons au chapitre <Chapitre vers="dev/formulaires/le-modele-hybride-face-au-reel" /> ;
+- ce schéma, `saveCategoryFormSchema`, n'est pas défini dans le composant : il est importé de `packages/contracts`, le paquet que partagent le navigateur et le serveur, et le composant n'en retient que les champs saisis (`enteredFieldsSchema`). Nous y reviendrons au chapitre <Chapitre vers="dev/formulaires/le-modele-hybride-face-au-reel" /> ;
 - `mode: "onSubmit"` et `reValidateMode: "onChange"` : les erreurs apparaissent au premier envoi, puis s'effacent au fil de la frappe, dès que la saisie est corrigée. React Hook Form sait qu'un envoi a eu lieu parce que c'est lui qui l'a conduit, par son `handleSubmit` : nous le verrons avec `useActionState`.
 
 Ce dernier réglage a une histoire. Le formulaire vérifiait d'abord un champ quand l'utilisateur le quittait (`mode: "onBlur"`) : l'erreur semblait arriver au bon moment, sans clignoter pendant la saisie. Jusqu'à ce qu'un test le prenne en défaut, sur le formulaire du nouveau mot de passe. Corriger un champ signalé, puis cliquer aussitôt sur le bouton d'envoi : le clic fait d'abord quitter le champ, le message disparaît, le bouton remonte sous le pointeur… et le clic tombe à côté. Rien ne part. Selon la hauteur du message et la place du bouton, le clic tombe parfois encore dessus, parfois non : c'est le pire des défauts, celui qu'on ne reproduit pas à chaque fois. Tous les formulaires du projet ont donc changé de réglage. Le confort d'un réglage se juge aussi à l'usage réel, souris en main.
diff --git a/apps/web/src/features/admin/categories/forms/CategoryForm.tsx b/apps/web/src/features/admin/categories/forms/CategoryForm.tsx
index 049aed8..8aafd32 100644
--- a/apps/web/src/features/admin/categories/forms/CategoryForm.tsx
+++ b/apps/web/src/features/admin/categories/forms/CategoryForm.tsx
@@ -3,6 +3,7 @@
 import { useForm } from "react-hook-form";
 import { JSX, startTransition, useActionState, useEffect } from "react";
 import { zodResolver } from "@hookform/resolvers/zod";
+import type { z } from "zod";
 import type { Category } from "@prisma/client";
 
 import { saveCategoryFormSchema } from "@akfc/contracts/forms/saveCategoryForm.schema.ts";
@@ -11,43 +12,49 @@ import {
   saveCategoryFormAction,
   type SaveCategoryFormState,
 } from "#features/admin/categories/actions/saveCategoryForm.action.ts";
-import {
-  Form,
-  FormControl,
-  FormField,
-  FormItem,
-  FormLabel,
-  FormMessage,
-} from "#components/ui/Form.tsx";
+import { FormRow } from "#components/ui/FormRow.tsx";
 import { Input } from "#components/ui/Input.tsx";
 import { Button } from "#components/ui/Button.tsx";
 import { trpc } from "#core/trpc/trpcClient.ts";
 import { SuccessRedirect } from "#features/admin/common/components/SuccessRedirect.tsx";
 
-interface FormValues {
-  key: CategoryKey;
-  type: string;
-}
+/** Les champs saisis, seuls validés dans le navigateur : tout le schéma, sauf l'`id` de l'input caché. */
+const enteredFieldsSchema = saveCategoryFormSchema.omit({ id: true });
 
 /**
- * Formulaire de catégorie — création ET édition via `initial?`, sur le pattern
- * hybride (RHF + `useActionState` + server action `saveCategoryFormAction`).
+ * Formulaire d'une catégorie, en création et en édition (`initial`) : le modèle hybride, React Hook
+ * Form + `useActionState` + la server action `saveCategoryFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
+ *   champ. Il n'a donc pas besoin de `"use no memo"`.
+ * - **Les règles** viennent du schéma partagé `saveCategoryFormSchema` (packages/contracts).
+ *   Dans le navigateur, on ne valide que les champs saisis (`key`, `type`) ; la server action
+ *   valide le schéma complet, `id` compris.
+ * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
+ *   erreur et ses attributs d'accessibilité). Chaque élément de saisie porte le `name` du champ :
+ *   c'est lui que `FormData` transporte jusqu'à la server action.
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
+ *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
+ *   (`startTransition`). La réponse de l'action (`state`) dit le succès ou l'erreur du serveur.
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
+ *   validation est celle du schéma, affichée sous chaque champ ; le navigateur n'y ajoute pas ses
+ *   propres bulles.
  *
- * La distinction create/edit ne tient qu'à `initial` :
- *   - défauts du `useForm` ;
- *   - input caché `id` rendu seulement en édition (→ l'action bascule dessus) ;
- *   - libellés.
- * L'action renvoyant toujours `categoryId`, le `SuccessRedirect` est identique
- * dans les deux cas.
+ * La distinction création / édition ne tient qu'à `initial` : les valeurs de départ, l'input caché
+ * `id` (présent seulement en édition : l'action bascule alors sur la mise à jour) et les libellés.
+ * L'action renvoyant toujours `categoryId`, le `SuccessRedirect` est le même dans les deux cas.
  *
- * La catégorie se choisit dans la liste fixe (`course`, `seminar`, `event`), parmi celles
- * qui n'existent pas encore ; une fois choisie, elle ne change plus (affichée, et renvoyée
- * par un input caché). Le libellé, lui, reste modifiable.
+ * La catégorie se choisit dans la liste fixe (`course`, `seminar`, `event`), parmi celles qui
+ * n'existent pas encore ; une fois choisie, elle ne change plus (affichée, et renvoyée par un
+ * input caché). Le libellé, lui, reste modifiable.
  */
 export function CategoryForm({ initial }: { initial?: Category }): JSX.Element {
   // Resolver client : on ne valide QUE `key` et `type` (l'`id` vient de l'input caché).
-  const form = useForm<FormValues>({
-    resolver: zodResolver(saveCategoryFormSchema.pick({ key: true, type: true })),
+  // Le type est écrit : sans lui, TypeScript le déduirait des valeurs de départ, où `key` peut
+  // manquer (création), au lieu du schéma.
+  const form = useForm<z.input<typeof enteredFieldsSchema>>({
+    resolver: zodResolver(enteredFieldsSchema),
     defaultValues: { key: initial?.key ?? undefined, type: initial?.type ?? "" },
     // Erreurs au premier envoi, puis corrigées à la frappe ; pas en quittant le champ (onBlur) :
     // le message disparaîtrait au moment du clic, le bouton bougerait et le clic tomberait à côté.
@@ -83,98 +90,95 @@ export function CategoryForm({ initial }: { initial?: Category }): JSX.Element {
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
-        {/* Présent uniquement en édition → fait basculer l'action sur update. */}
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
-          name="key"
-          render={({ field }) => (
-            <FormItem data-tour="categories.form.key">
-              <FormLabel>Catégorie</FormLabel>
-              {keyLocked ? (
-                <>
-                  <p className="text-sm">{CATEGORY_KEY_LABELS[field.value]}</p>
-                  <input type="hidden" name="key" value={field.value} />
-                </>
-              ) : (
-                <FormControl>
-                  <select
-                    name={field.name}
-                    value={field.value ?? ""}
-                    onBlur={field.onBlur}
-                    onChange={(e) => {
-                      const key = e.target.value as CategoryKey;
-                      field.onChange(key);
-                      // Libellé vide : on propose celui de la liste.
-                      if (!form.getValues("type").trim()) {
-                        form.setValue("type", CATEGORY_KEY_LABELS[key], { shouldValidate: true });
-                      }
-                    }}
-                    className="w-full rounded border border-input bg-background px-2 py-1.5 text-sm"
-                  >
-                    <option value="" disabled>
-                      — Choisir —
-                    </option>
-                    {freeKeys.map((k) => (
-                      <option key={k} value={k}>
-                        {CATEGORY_KEY_LABELS[k]}
-                      </option>
-                    ))}
-                  </select>
-                </FormControl>
-              )}
-              <div className="h-6">
-                <FormMessage />
-              </div>
-            </FormItem>
-          )}
-        />
+      <FormRow
+        control={form.control}
+        name="key"
+        label="Catégorie"
+        description={keyLocked ? "Elle ne change plus une fois choisie." : undefined}
+        renderField={(field, a11y) =>
+          keyLocked ? (
+            <>
+              {/* Affichée sans nom de champ ; la valeur part par l'input caché. */}
+              <input
+                {...a11y}
+                type="text"
+                value={CATEGORY_KEY_LABELS[field.value]}
+                disabled
+                data-tour="categories.form.key"
+                className="w-full cursor-not-allowed rounded border border-input bg-muted px-2 py-1.5 text-sm text-muted-foreground"
+              />
+              <input type="hidden" name={field.name} value={field.value} />
+            </>
+          ) : (
+            <select
+              {...a11y}
+              name={field.name}
+              value={field.value ?? ""}
+              onBlur={field.onBlur}
+              onChange={(e) => {
+                const key = e.target.value as CategoryKey;
+                field.onChange(key);
+                // Libellé vide : on propose celui de la liste.
+                if (!form.getValues("type").trim()) {
+                  form.setValue("type", CATEGORY_KEY_LABELS[key], { shouldValidate: true });
+                }
+              }}
+              data-tour="categories.form.key"
+              className="w-full rounded border border-input bg-background px-2 py-1.5 text-sm"
+            >
+              <option value="" disabled>
+                — Choisir —
+              </option>
+              {freeKeys.map((k) => (
+                <option key={k} value={k}>
+                  {CATEGORY_KEY_LABELS[k]}
+                </option>
+              ))}
+            </select>
+          )
+        }
+      />
 
-        <FormField
-          control={form.control}
-          name="type"
-          render={({ field }) => (
-            <FormItem data-tour="categories.form.type">
-              <FormLabel>Libellé</FormLabel>
-              <FormControl>
-                <Input
-                  {...field}
-                  id="type"
-                  type="text"
-                  placeholder="Le nom affiché sur le site"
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
+        name="type"
+        label="Libellé"
+        renderField={(field, a11y) => (
+          <Input
+            {...a11y}
+            {...field}
+            type="text"
+            placeholder="Le nom affiché sur le site"
+            data-tour="categories.form.type"
+          />
+        )}
+      />
 
-        {state.error && <p className="text-destructive">{state.error}</p>}
+      {state.error && <p className="text-destructive">{state.error}</p>}
 
-        <div className="flex justify-end" data-tour="categories.form.submit">
-          <Button type="submit" disabled={isPending}>
-            {isPending
-              ? "Enregistrement…"
-              : initial
-                ? "Mettre à jour"
-                : "Créer"}
-          </Button>
-        </div>
-      </form>
-    </Form>
+      <div className="flex justify-end" data-tour="categories.form.submit">
+        <Button type="submit" disabled={isPending}>
+          {isPending
+            ? "Enregistrement…"
+            : initial
+              ? "Mettre à jour"
+              : "Créer"}
+        </Button>
+      </div>
+    </form>
   );
-}
\ No newline at end of file
+}
diff --git a/packages/contracts/src/forms/saveCategoryForm.schema.ts b/packages/contracts/src/forms/saveCategoryForm.schema.ts
index 883ec06..58e2dc0 100644
--- a/packages/contracts/src/forms/saveCategoryForm.schema.ts
+++ b/packages/contracts/src/forms/saveCategoryForm.schema.ts
@@ -7,7 +7,7 @@ import { CATEGORY_KEYS } from "#categories/categoryKey.ts";
  *   - `id` PRÉSENT → édition
  *
  * `id` est `z.coerce.number()` car il provient d'un input caché (string dans
- * le FormData) et il est EXCLU du resolver client via `.pick({ key: true, type: true })`.
+ * le FormData) et il est EXCLU du resolver client via `.omit({ id: true })`.
  * Les champs saisis (`key`, `type`) sont les seuls validés côté client ; l'action valide
  * le schéma complet.
  *
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-23.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-23.err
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
CategoryForm sur FormRow (modèle hybride conservé)

- Lignes par FormRow, champs nommés pour FormData ; type du formulaire tiré du schéma.
- noValidate ; JSDoc sur le plan commun ; extrait de la doc recalé.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"