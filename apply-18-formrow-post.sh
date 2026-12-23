#!/usr/bin/env bash
# apply-18-formrow-post.sh
# Formulaire d'une actualité (PostForm) sur FormRow, comme celui des cours.
#   - les lignes passent par FormRow (libellé relié, aide, erreur, attributs a11y) ; le contenu
#     par un Controller seul ; la couche Form.tsx de shadcn n'est plus utilisée ici ;
#   - JSDoc alignée sur CourseForm (valeurs, règles, champs, envoi, vrai <form>, "use no memo",
#     trajet des valeurs) ; post.schema.ts : PostFormValues décrit comme après validation.
#
# Prérequis : apply-17 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if ! grep -q 'Form.tsx' apps/web/src/features/admin/posts/forms/PostForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
[ -f apps/web/content/docs/dev/formulaires/un-formulaire-riche-piece-par-piece.mdx ] || { echo "✖ lance d'abord apply-17-doc-formulaire-riche.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/admin/posts/forms/PostForm.tsx b/apps/web/src/features/admin/posts/forms/PostForm.tsx
index 9e04997..3c8675c 100644
--- a/apps/web/src/features/admin/posts/forms/PostForm.tsx
+++ b/apps/web/src/features/admin/posts/forms/PostForm.tsx
@@ -1,20 +1,13 @@
 "use client";
 
-import { useForm } from "react-hook-form";
+import { Controller, useForm } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 import type { Post } from "@prisma/client";
 
 import { PageBuilder } from "#features/page-builder/index.ts";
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
 import { fromDatetimeLocalValue, toDatetimeLocalValue } from "#lib/time/datetimeLocal.ts";
 
 import {
@@ -35,9 +28,12 @@ import {
 export interface PostFormProps {
   /** Pré-remplissage en mode édition. Absent en création. */
   initial?: Post;
-  /** Appelée à la soumission. */
+  /**
+   * Fournie par la page : reçoit l'entrée du serveur (`PostInput`) et appelle la mutation tRPC,
+   * `create` en création, `update` en édition. Le formulaire ne sait pas lequel des deux.
+   */
   onSubmit: (input: PostInput) => Promise<void>;
-  /** Libellé du bouton de soumission. Default "Enregistrer". */
+  /** Libellé du bouton d'envoi. Par défaut : « Enregistrer ». */
   submitLabel?: string;
 }
 
@@ -51,7 +47,14 @@ function defaultValuesFor(initial?: Post): PostFormValues {
   };
 }
 
-/** Les valeurs du formulaire deviennent l'entrée du serveur : le texte du champ date devient une date. */
+/**
+ * Les valeurs du formulaire deviennent l'entrée du serveur : le texte du champ date devient une date.
+ *
+ * Le trajet des valeurs :
+ *   le magasin de React Hook Form (avant validation)
+ *     → validation par `postFormSchema` → `PostFormValues` (reçu par `submitValid`)
+ *     → `toPostInput` → `PostInput` (envoyé au serveur par `onSubmit`)
+ */
 function toPostInput({ publicationDateValue, ...rest }: PostFormValues): PostInput {
   return { ...rest, publicationDate: fromDatetimeLocalValue(publicationDateValue) };
 }
@@ -67,21 +70,38 @@ function toPostInput({ publicationDateValue, ...rest }: PostFormValues): PostInp
  *   1. **Titre et publication** — titre + date de publication (vide = brouillon, future = programmée)
  *   2. **Contenu** — un constructeur de pages
  *
- * Les règles viennent du schéma partagé `postFormSchema` (packages/contracts), le même que le
- * serveur applique. L'auteur n'apparaît pas : le serveur le fixe à l'utilisateur courant.
- *
- * Un vrai `<form>`, envoyé par son bouton `type="submit"` ou par Entrée ; les boutons du
- * constructeur de pages déclarent `type="button"` et ne l'envoient pas. `noValidate` : la
- * validation est celle du schéma, affichée sous chaque champ.
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React : taper ne relance pas de rendu. Le composant ne refait son rendu que pour ce à quoi il
+ *   est abonné : `errors` et `isSubmitting` (lus dans `formState`).
+ * - **Les règles** viennent du schéma partagé `postFormSchema` (packages/contracts) : les mêmes
+ *   que le serveur applique à l'entrée de `post.create`. `zodResolver` les branche sur le
+ *   formulaire ; chaque erreur s'affiche sous son champ (`FormRow`).
+ * - **Les champs** passent par `FormRow` (un `Controller` de React Hook Form, avec son libellé, son
+ *   aide, son erreur et ses attributs d'accessibilité). Chaque champ étale `a11y` sur son élément de
+ *   saisie. Le contenu, un groupe de blocs, est branché par un `Controller` seul.
+ * - **L'envoi** passe par la page, qui appelle la mutation tRPC (`onSubmit`). Pas de server
+ *   action ici : le contenu du constructeur de pages est un objet, qu'un `FormData` ne sait pas
+ *   transporter. L'auteur n'apparaît pas : le serveur le fixe à l'utilisateur courant.
+ * - **Un vrai `<form>`.** Il s'envoie par son bouton `type="submit"` ou par la touche Entrée dans un
+ *   champ, et les lecteurs d'écran le reconnaissent comme formulaire. Les boutons du constructeur de
+ *   pages déclarent `type="button"` : ils ne l'envoient pas (règle ESLint `react/button-has-type`).
+ *   `noValidate` : la validation est celle du schéma, affichée sous chaque champ ; le navigateur
+ *   n'y ajoute pas ses propres bulles.
  */
 export function PostForm({
   initial,
   onSubmit,
   submitLabel = "Enregistrer",
 }: PostFormProps) {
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
+  // et après validation (`PostFormValues`, reçu par `submitValid`).
   const form = useForm({
     resolver: zodResolver(postFormSchema),
     defaultValues: defaultValuesFor(initial),
@@ -89,11 +109,13 @@ export function PostForm({
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
+  // Lire ces deux propriétés y abonne le composant : parmi tout `formState`, seuls leurs changements
+  // relancent son rendu.
   const { errors, isSubmitting } = form.formState;
 
-  // N'est appelée que si le schéma est respecté. Une erreur du serveur est rangée dans
-  // `errors.root.server` et affichée sous le formulaire.
-  const submitValid = async (values: PostFormValues) => {
+  // N'est appelée que si le schéma est respecté. Une erreur du serveur (droits, réseau…)
+  // est rangée dans `errors.root.server` et affichée sous le formulaire.
+  const submitValid = async (values: PostFormValues): Promise<void> => {
     try {
       await onSubmit(toPostInput(values));
     } catch (err) {
@@ -104,103 +126,88 @@ export function PostForm({
   };
 
   return (
-    <Form {...form}>
-      <form onSubmit={form.handleSubmit(submitValid)} noValidate className="flex flex-col gap-6">
-        {/* ── Titre et publication ────────────────────────────────────── */}
-        <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4">
-          <legend className="px-2 text-sm font-medium">
-            Titre et publication
-          </legend>
-
-          <FormField
-            control={form.control}
-            name="title"
-            render={({ field }) => (
-              <FormItem className="gap-1">
-                <FormLabel>Titre *</FormLabel>
-                <FormControl>
-                  <input
-                    type="text"
-                    {...field}
-                    data-tour="posts.form.title"
-                    placeholder="Reprise des cours, Résultats de la compétition…"
-                    className="rounded border border-input bg-background px-2 py-1 text-sm"
-                  />
-                </FormControl>
-                <FormMessage />
-              </FormItem>
-            )}
-          />
-
-          <FormField
-            control={form.control}
-            name="publicationDateValue"
-            render={({ field }) => (
-              <FormItem className="gap-1" data-tour="posts.form.publicationDate">
-                <FormLabel>Date de publication</FormLabel>
-                <FormControl>
-                  <input
-                    type="datetime-local"
-                    {...field}
-                    className="rounded border border-input bg-background px-2 py-1 text-sm"
-                  />
-                </FormControl>
-                <span className="text-xs text-muted-foreground">
-                  Laisser vide = brouillon (non visible publiquement). Une date
-                  future programme la publication.
-                </span>
-                <FormMessage />
-              </FormItem>
-            )}
-          />
-        </fieldset>
-
-        {/* ── Contenu (PageBuilder) ───────────────────────────────────── */}
-        <fieldset className="rounded-lg border border-border p-4" data-tour="posts.form.content">
-          <legend className="px-2 text-sm font-medium">
-            Contenu (PageBuilder)
-          </legend>
-          <p className="mb-3 text-xs text-muted-foreground">
-            Le corps de l&apos;article : texte, images, documents. Format riche.
-          </p>
-          <FormField
-            control={form.control}
-            name="content"
-            render={({ field }) => (
-              <PageBuilder
-                // Le schéma décrit le contenu « en entrée » (des champs à valeur par défaut encore
-                // facultatifs) ; ici la valeur vient toujours du constructeur, donc complète.
-                value={field.value as PageContentV1}
-                onChange={field.onChange}
-                adapter={finderStorageAdapter}
-                appRoot={APP_ROOT}
-              />
-            )}
-          />
-          {/* Les erreurs du contenu portent sur un bloc précis (content.blocks.2…), pas sur le champ entier. */}
-          {errors.content && (
-            <p className="mt-2 text-sm text-destructive">Le contenu de la page contient un bloc invalide.</p>
+    <form onSubmit={form.handleSubmit(submitValid)} noValidate className="flex flex-col gap-6">
+      {/* ── Titre et publication ─────────────────────────────────────── */}
+      <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4">
+        <legend className="px-2 text-sm font-medium">Titre et publication</legend>
+
+        <FormRow
+          control={form.control}
+          name="title"
+          label="Titre *"
+          renderField={(field, a11y) => (
+            <input
+              {...a11y}
+              type="text"
+              {...field}
+              data-tour="posts.form.title"
+              placeholder="Reprise des cours, Résultats de la compétition…"
+              className="rounded border border-input bg-background px-2 py-1 text-sm"
+            />
           )}
-        </fieldset>
-
-        {/* ── Action ──────────────────────────────────────────────────── */}
-        {errors.root?.server && (
-          <pre className="whitespace-pre-wrap rounded-md border border-destructive/40 bg-destructive/5 p-3 text-sm text-destructive">
-            {errors.root.server.message}
-          </pre>
+        />
+
+        <FormRow
+          control={form.control}
+          name="publicationDateValue"
+          label="Date de publication"
+          description="Laisser vide = brouillon (non visible publiquement). Une date future programme la publication."
+          renderField={(field, a11y) => (
+            <input
+              {...a11y}
+              type="datetime-local"
+              {...field}
+              data-tour="posts.form.publicationDate"
+              className="rounded border border-input bg-background px-2 py-1 text-sm"
+            />
+          )}
+        />
+      </fieldset>
+
+      {/* ── Contenu (PageBuilder) ────────────────────────────────────── */}
+      <fieldset className="rounded-lg border border-border p-4" data-tour="posts.form.content">
+        <legend className="px-2 text-sm font-medium">Contenu (PageBuilder)</legend>
+        <p className="mb-3 text-xs text-muted-foreground">
+          Le corps de l&apos;article : texte, images, documents. Format riche.
+        </p>
+        <Controller
+          control={form.control}
+          name="content"
+          render={({ field }) => (
+            <PageBuilder
+              // `field.value` est typé avant validation : des champs à valeur par défaut (le `layout`
+              // d'une galerie) y sont encore facultatifs. Ici, la valeur vient toujours du
+              // constructeur, donc complète.
+              value={field.value as PageContentV1}
+              onChange={field.onChange}
+              adapter={finderStorageAdapter}
+              appRoot={APP_ROOT}
+            />
+          )}
+        />
+        {/* Les erreurs du contenu portent sur un bloc précis (content.blocks.2…), pas sur le champ entier. */}
+        {errors.content && (
+          <p className="mt-2 text-sm text-destructive">Le contenu de la page contient un bloc invalide.</p>
         )}
-
-        <div className="flex justify-end">
-          <button
-            type="submit"
-            disabled={isSubmitting}
-            data-tour="posts.form.submit"
-            className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50"
-          >
-            {isSubmitting ? "Enregistrement…" : submitLabel}
-          </button>
-        </div>
-      </form>
-    </Form>
+      </fieldset>
+
+      {/* ── Action ────────────────────────────────────────────────────── */}
+      {errors.root?.server && (
+        <pre className="whitespace-pre-wrap rounded-md border border-destructive/40 bg-destructive/5 p-3 text-sm text-destructive">
+          {errors.root.server.message}
+        </pre>
+      )}
+
+      <div className="flex justify-end">
+        <button
+          type="submit"
+          disabled={isSubmitting}
+          data-tour="posts.form.submit"
+          className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50"
+        >
+          {isSubmitting ? "Enregistrement…" : submitLabel}
+        </button>
+      </div>
+    </form>
   );
 }
diff --git a/packages/contracts/src/posts/post.schema.ts b/packages/contracts/src/posts/post.schema.ts
index 2fb9b11..66686d8 100644
--- a/packages/contracts/src/posts/post.schema.ts
+++ b/packages/contracts/src/posts/post.schema.ts
@@ -25,7 +25,10 @@ export const postInputSchema = z.object({
 
 export type PostInput = z.infer<typeof postInputSchema>;
 
-/** Valeurs du formulaire : les mêmes champs, la date comme texte du champ `datetime-local`. */
+/**
+ * Valeurs du formulaire après validation, celles que reçoit `submitValid` : les mêmes champs, la
+ * date comme texte du champ `datetime-local`. `toPostInput` les traduit ensuite en `PostInput`.
+ */
 export const postFormSchema = z.object({
   ...postFields,
   publicationDateValue: z.string(),
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-18.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-18.err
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
PostForm sur FormRow

- Lignes par FormRow, contenu par un Controller ; plus de couche Form.tsx.
- JSDoc alignée sur CourseForm ; PostFormValues décrit comme après validation.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"