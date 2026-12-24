#!/usr/bin/env bash
# apply-34-formrow-breaking-news.sh
# Formulaire d'un flash info (BreakingNewsForm, modèle hybride) sur FormRow ; la server action reste.
#   - cinq lignes FormRow (data-tour sur la ligne), aides reliées aux champs ;
#   - le schéma accepte toute entrée pour le lien et les dates (vide → null) : le champ reçoit
#     String(field.value ?? ""), du texte, sans conversion forcée de type ;
#   - plus de lecture de formState : plus de "use no memo" ; JSDoc sur le plan commun.
#
# Prérequis : apply-33 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q 'FormRow' apps/web/src/features/admin/breaking-news/forms/BreakingNewsForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'FormRow' apps/web/src/features/tickets/reply/ReplyTicketForm.tsx || { echo "✖ lance d'abord apply-33-formrow-tickets.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/admin/breaking-news/forms/BreakingNewsForm.tsx b/apps/web/src/features/admin/breaking-news/forms/BreakingNewsForm.tsx
index 8b0f8f6..acefc01 100644
--- a/apps/web/src/features/admin/breaking-news/forms/BreakingNewsForm.tsx
+++ b/apps/web/src/features/admin/breaking-news/forms/BreakingNewsForm.tsx
@@ -19,12 +19,7 @@ import {
   type SaveBreakingNewsFormState,
 } from "#features/admin/breaking-news/actions/saveBreakingNewsForm.types.ts";
 import { toDatetimeLocalValue } from "#lib/time/datetimeLocal.ts";
-
-/**
- * Formulaire de flash info (création + édition via `initial?`), sur le modèle hybride :
- * React Hook Form et le schéma partagé dans le navigateur, server action
- * saveBreakingNewsFormAction pour l'enregistrement. Réussite → retour à la liste.
- */
+import { FormRow } from "#components/ui/FormRow.tsx";
 
 /** Valeur `datetime-local` → date ISO, lue à l'heure du navigateur. "" si vide. */
 function toIso(value: FormDataEntryValue | null): string {
@@ -32,8 +27,30 @@ function toIso(value: FormDataEntryValue | null): string {
   return text === "" ? "" : new Date(text).toISOString();
 }
 
-const field = "rounded border border-input bg-background px-2 py-1";
+const fieldClass = "rounded border border-input bg-background px-2 py-1";
 
+/**
+ * Formulaire d'un flash info, en création et en édition (`initial`) : le modèle hybride, React Hook
+ * Form + `useActionState` + la server action `saveBreakingNewsFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
+ *   champ, et les erreurs de champ renvoyées par le serveur y sont rangées par `setError`. Il n'a
+ *   donc pas besoin de `"use no memo"`.
+ * - **Les règles** viennent du schéma partagé `saveBreakingNewsSchema` (packages/contracts), que
+ *   la server action applique aussi. Avant validation, les dates sont du texte (`datetime-local`) ;
+ *   après, des dates (`SaveBreakingNewsInput`) : les deux types sont écrits sur `useForm`.
+ * - **Les champs** passent par `FormRow` (libellé relié, aide, erreur, attributs d'accessibilité) ;
+ *   chaque élément de saisie porte le `name` que `FormData` transporte jusqu'à la server action.
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible et convertit les
+ *   dates en ISO, à l'heure de l'administrateur ; `handleSubmit` arrête l'envoi natif et valide,
+ *   puis l'action n'est relancée que si tout est valide (`startTransition`). Réussite → retour à la
+ *   liste.
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
+ *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
+ *
+ * L'input caché `id`, présent seulement en édition, fait basculer l'action sur la mise à jour.
+ */
 export function BreakingNewsForm({
   initial,
   submitLabel = "Enregistrer",
@@ -41,9 +58,6 @@ export function BreakingNewsForm({
   initial?: BreakingNews;
   submitLabel?: string;
 }): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus les erreurs.
-  "use no memo";
   const router = useRouter();
   const utils = trpc.useUtils();
 
@@ -66,8 +80,7 @@ export function BreakingNewsForm({
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-  const { register, setError, formState } = form;
-  const errors = formState.errors;
+  const { setError } = form;
 
   useEffect(() => {
     if (state.status === "success") {
@@ -105,61 +118,82 @@ export function BreakingNewsForm({
       {/* Présent uniquement en édition → l'action met à jour au lieu de créer. */}
       {initial && <input type="hidden" name="id" value={initial.id} />}
 
-      <label className="flex flex-col gap-1 text-sm" data-tour="breaking-news.form.title">
-        <span className="font-medium">Titre</span>
-        <input
-          type="text"
-          placeholder="Fermeture exceptionnelle, Résultats du vote…"
-          className={field}
-          {...register("title")}
-        />
-        {errors.title && <span className="text-sm text-destructive">{errors.title.message}</span>}
-      </label>
-
-      <label className="flex flex-col gap-1 text-sm" data-tour="breaking-news.form.body">
-        <span className="font-medium">Corps</span>
-        <textarea
-          rows={4}
-          placeholder="Texte court du flash info (600 caractères max)."
-          className={field}
-          {...register("body")}
-        />
-        {errors.body && <span className="text-sm text-destructive">{errors.body.message}</span>}
-      </label>
-
-      <label className="flex flex-col gap-1 text-sm">
-        <span className="font-medium">Lien (optionnel)</span>
-        <input
-          type="text"
-          placeholder="/#post-12 (interne) ou https://… (externe)"
-          className={field}
-          {...register("href")}
-        />
-        <span className="text-xs text-muted-foreground">
-          CTA de la fiche dans la sidebar — vers un post du mur, une page du
-          site ou un lien externe.
-        </span>
-        {errors.href && <span className="text-sm text-destructive">{errors.href.message}</span>}
-      </label>
-
-      <label className="flex flex-col gap-1 text-sm" data-tour="breaking-news.form.publicationDate">
-        <span className="font-medium">Date de publication</span>
-        <input type="datetime-local" className={field} {...register("publicationDate")} />
-        <span className="text-xs text-muted-foreground">
-          Laisser vide = brouillon (non visible publiquement). Une date future
-          programme la publication.
-        </span>
-      </label>
-
-      <label className="flex flex-col gap-1 text-sm" data-tour="breaking-news.form.expiresAt">
-        <span className="font-medium">Date d&apos;expiration</span>
-        <input type="datetime-local" className={field} {...register("expiresAt")} />
-        <span className="text-xs text-muted-foreground">
-          Passée cette date, le flash info disparaît du ruban et de la
-          sidebar. Laisser vide = sans expiration.
-        </span>
-        {errors.expiresAt && <span className="text-sm text-destructive">{errors.expiresAt.message}</span>}
-      </label>
+      <FormRow
+        control={form.control}
+        name="title"
+        data-tour="breaking-news.form.title"
+        label="Titre"
+        className="text-sm"
+        renderField={(field, a11y) => (
+          <input
+            {...a11y}
+            {...field}
+            type="text"
+            placeholder="Fermeture exceptionnelle, Résultats du vote…"
+            className={fieldClass}
+          />
+        )}
+      />
+
+      <FormRow
+        control={form.control}
+        name="body"
+        data-tour="breaking-news.form.body"
+        label="Corps"
+        className="text-sm"
+        renderField={(field, a11y) => (
+          <textarea
+            {...a11y}
+            {...field}
+            rows={4}
+            placeholder="Texte court du flash info (600 caractères max)."
+            className={fieldClass}
+          />
+        )}
+      />
+
+      <FormRow
+        control={form.control}
+        name="href"
+        label="Lien (optionnel)"
+        description="CTA de la fiche dans la sidebar — vers un post du mur, une page du site ou un lien externe."
+        className="text-sm"
+        renderField={(field, a11y) => (
+          <input
+            {...a11y}
+            {...field}
+            // Le schéma prend n'importe quelle entrée (vide → null) ; le champ, lui, tient du texte.
+            value={String(field.value ?? "")}
+            type="text"
+            placeholder="/#post-12 (interne) ou https://… (externe)"
+            className={fieldClass}
+          />
+        )}
+      />
+
+      <FormRow
+        control={form.control}
+        name="publicationDate"
+        data-tour="breaking-news.form.publicationDate"
+        label="Date de publication"
+        description="Laisser vide = brouillon (non visible publiquement). Une date future programme la publication."
+        className="text-sm"
+        renderField={(field, a11y) => (
+          <input {...a11y} {...field} value={String(field.value ?? "")} type="datetime-local" className={fieldClass} />
+        )}
+      />
+
+      <FormRow
+        control={form.control}
+        name="expiresAt"
+        data-tour="breaking-news.form.expiresAt"
+        label="Date d'expiration"
+        description="Passée cette date, le flash info disparaît du ruban et de la sidebar. Laisser vide = sans expiration."
+        className="text-sm"
+        renderField={(field, a11y) => (
+          <input {...a11y} {...field} value={String(field.value ?? "")} type="datetime-local" className={fieldClass} />
+        )}
+      />
 
       {errMsg && <p className="text-sm text-destructive">{errMsg}</p>}
 
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-34.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-34.err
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
BreakingNewsForm sur FormRow (modèle hybride conservé)

- Cinq lignes FormRow ; plus de "use no memo" ; JSDoc sur le plan commun.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"