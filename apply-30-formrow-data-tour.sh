#!/usr/bin/env bash
# apply-30-formrow-data-tour.sh
# Correctif : les cibles des visites guidées reviennent sur la ligne entière.
#   En passant sur FormRow, j'avais déplacé certains data-tour de la ligne vers le champ. Or des
#   tests de bout en bout cherchent le champ DANS la cible (`[data-tour="families.form.name"] input`) :
#   ils ne le trouvaient plus. Et une visite met mieux en valeur libellé + champ que le champ seul.
#   - FormRow : nouvelle prop data-tour, posée sur la ligne entière ;
#   - catégorie, famille, origine, galerie (titre), mot de passe oublié, actualité (titre, date) :
#     data-tour revient sur la ligne ;
#   - doc « Un tutoriel en données » : une phrase sur data-tour et FormRow.
#
# Prérequis : apply-29 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q '"data-tour"?: string' apps/web/src/components/ui/FormRow.tsx; then echo "✔ déjà appliqué"; exit 0; fi
[ -f apps/web/src/features/auth/PasswordInput.tsx ] || { echo "✖ lance d'abord apply-29-formrow-mots-de-passe.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/content/docs/dev/etude-de-cas/un-tutoriel-en-donnees.mdx b/apps/web/content/docs/dev/etude-de-cas/un-tutoriel-en-donnees.mdx
index 0105728..f830509 100644
--- a/apps/web/content/docs/dev/etude-de-cas/un-tutoriel-en-donnees.mdx
+++ b/apps/web/content/docs/dev/etude-de-cas/un-tutoriel-en-donnees.mdx
@@ -92,6 +92,8 @@ Une étape désigne son élément par un **nom**, pas par sa position dans la pa
   fullFileTitle="Voir le fichier complet"
 />
 
+Sur une ligne de formulaire, le nom se donne à `FormRow`, qui le pose sur la ligne entière : la visite met en valeur le libellé et le champ ensemble, et un test retrouve le champ dedans (`[data-tour="posts.form.title"] input`).
+
 Une classe CSS change avec le style, un texte avec la langue ou une reformulation, une position avec la mise en page : un tuto qui s’y accrocherait casserait à chaque retouche. `data-tour` ne sert qu’aux tutos ; il ne change rien à l’affichage, et dit à qui modifie le composant que **quelqu’un dépend de ce nom** <Cf vers="dev/demarrer/facon-de-travailler" />.
 
 Les noms suivent la page et le rôle de l’élément (`posts.list.create`, `posts.form.title`) : on devine, en lisant le tuto, où se trouve chaque cible.
diff --git a/apps/web/src/components/ui/FormRow.tsx b/apps/web/src/components/ui/FormRow.tsx
index 950fd07..4be0789 100644
--- a/apps/web/src/components/ui/FormRow.tsx
+++ b/apps/web/src/components/ui/FormRow.tsx
@@ -74,6 +74,11 @@ export type FormRowProps<
    * accessible et son lien au libellé ; un placeholder ne les remplace pas.
    */
   labelSrOnly?: boolean;
+  /**
+   * La cible d'une visite guidée, posée sur la ligne entière (libellé, champ, aide, erreur) : la
+   * visite la met en valeur, et un test trouve le champ dedans (`[data-tour="…"] input`).
+   */
+  "data-tour"?: string;
   /** Classes de la ligne (par exemple `col-span-full`). */
   className?: string;
   /**
@@ -96,6 +101,7 @@ export function FormRow<
   description,
   labelAction,
   labelSrOnly = false,
+  "data-tour": dataTour,
   className,
   renderField,
   ...controllerProps
@@ -137,7 +143,7 @@ export function FormRow<
         );
 
         return (
-          <div className={cn("grid gap-1", className)}>
+          <div className={cn("grid gap-1", className)} data-tour={dataTour}>
             {labelAction ? (
               <div className="flex items-center justify-between gap-2">
                 {labelElement}
diff --git a/apps/web/src/features/admin/categories/forms/CategoryForm.tsx b/apps/web/src/features/admin/categories/forms/CategoryForm.tsx
index 8aafd32..2ea7ff1 100644
--- a/apps/web/src/features/admin/categories/forms/CategoryForm.tsx
+++ b/apps/web/src/features/admin/categories/forms/CategoryForm.tsx
@@ -107,6 +107,7 @@ export function CategoryForm({ initial }: { initial?: Category }): JSX.Element {
       <FormRow
         control={form.control}
         name="key"
+        data-tour="categories.form.key"
         label="Catégorie"
         description={keyLocked ? "Elle ne change plus une fois choisie." : undefined}
         renderField={(field, a11y) =>
@@ -118,7 +119,6 @@ export function CategoryForm({ initial }: { initial?: Category }): JSX.Element {
                 type="text"
                 value={CATEGORY_KEY_LABELS[field.value]}
                 disabled
-                data-tour="categories.form.key"
                 className="w-full cursor-not-allowed rounded border border-input bg-muted px-2 py-1.5 text-sm text-muted-foreground"
               />
               <input type="hidden" name={field.name} value={field.value} />
@@ -137,7 +137,6 @@ export function CategoryForm({ initial }: { initial?: Category }): JSX.Element {
                   form.setValue("type", CATEGORY_KEY_LABELS[key], { shouldValidate: true });
                 }
               }}
-              data-tour="categories.form.key"
               className="w-full rounded border border-input bg-background px-2 py-1.5 text-sm"
             >
               <option value="" disabled>
@@ -156,6 +155,7 @@ export function CategoryForm({ initial }: { initial?: Category }): JSX.Element {
       <FormRow
         control={form.control}
         name="type"
+        data-tour="categories.form.type"
         label="Libellé"
         renderField={(field, a11y) => (
           <Input
@@ -163,7 +163,6 @@ export function CategoryForm({ initial }: { initial?: Category }): JSX.Element {
             {...field}
             type="text"
             placeholder="Le nom affiché sur le site"
-            data-tour="categories.form.type"
           />
         )}
       />
diff --git a/apps/web/src/features/admin/discipline-families/forms/FamilyForm.tsx b/apps/web/src/features/admin/discipline-families/forms/FamilyForm.tsx
index 38d92a9..e58eea9 100644
--- a/apps/web/src/features/admin/discipline-families/forms/FamilyForm.tsx
+++ b/apps/web/src/features/admin/discipline-families/forms/FamilyForm.tsx
@@ -102,6 +102,7 @@ export function FamilyForm({ initial }: { initial?: DisciplineFamily }): JSX.Ele
       <FormRow
         control={form.control}
         name="name"
+        data-tour="families.form.name"
         label="Nom"
         renderField={(field, a11y) => (
           <Input
@@ -113,7 +114,6 @@ export function FamilyForm({ initial }: { initial?: DisciplineFamily }): JSX.Ele
               field.onChange(e);
               autoSlug.onSourceChange(e.target.value);
             }}
-            data-tour="families.form.name"
           />
         )}
       />
diff --git a/apps/web/src/features/admin/galleries/forms/CreateGalleryForm.tsx b/apps/web/src/features/admin/galleries/forms/CreateGalleryForm.tsx
index 0a26f70..9123be3 100644
--- a/apps/web/src/features/admin/galleries/forms/CreateGalleryForm.tsx
+++ b/apps/web/src/features/admin/galleries/forms/CreateGalleryForm.tsx
@@ -177,6 +177,7 @@ export function CreateGalleryForm(): JSX.Element {
       <FormRow
         control={form.control}
         name="title"
+        data-tour="galleries.form.title"
         label="Titre"
         renderField={(field, a11y) => (
           <Input
@@ -188,7 +189,6 @@ export function CreateGalleryForm(): JSX.Element {
               field.onChange(e);
               autoSlug.onSourceChange(e.target.value);
             }}
-            data-tour="galleries.form.title"
           />
         )}
       />
diff --git a/apps/web/src/features/admin/origins/forms/OriginForm.tsx b/apps/web/src/features/admin/origins/forms/OriginForm.tsx
index 0d18cdc..703b45c 100644
--- a/apps/web/src/features/admin/origins/forms/OriginForm.tsx
+++ b/apps/web/src/features/admin/origins/forms/OriginForm.tsx
@@ -108,6 +108,7 @@ export function OriginForm({ initial }: { initial?: Origin }): JSX.Element {
       <FormRow
         control={form.control}
         name="name"
+        data-tour="origins.form.name"
         label="Nom"
         renderField={(field, a11y) => (
           <Input
@@ -119,7 +120,6 @@ export function OriginForm({ initial }: { initial?: Origin }): JSX.Element {
               field.onChange(e);
               autoSlug.onSourceChange(e.target.value);
             }}
-            data-tour="origins.form.name"
           />
         )}
       />
diff --git a/apps/web/src/features/admin/posts/forms/PostForm.tsx b/apps/web/src/features/admin/posts/forms/PostForm.tsx
index 3c8675c..dc06ba7 100644
--- a/apps/web/src/features/admin/posts/forms/PostForm.tsx
+++ b/apps/web/src/features/admin/posts/forms/PostForm.tsx
@@ -134,13 +134,13 @@ export function PostForm({
         <FormRow
           control={form.control}
           name="title"
+          data-tour="posts.form.title"
           label="Titre *"
           renderField={(field, a11y) => (
             <input
               {...a11y}
               type="text"
               {...field}
-              data-tour="posts.form.title"
               placeholder="Reprise des cours, Résultats de la compétition…"
               className="rounded border border-input bg-background px-2 py-1 text-sm"
             />
@@ -150,6 +150,7 @@ export function PostForm({
         <FormRow
           control={form.control}
           name="publicationDateValue"
+          data-tour="posts.form.publicationDate"
           label="Date de publication"
           description="Laisser vide = brouillon (non visible publiquement). Une date future programme la publication."
           renderField={(field, a11y) => (
@@ -157,7 +158,6 @@ export function PostForm({
               {...a11y}
               type="datetime-local"
               {...field}
-              data-tour="posts.form.publicationDate"
               className="rounded border border-input bg-background px-2 py-1 text-sm"
             />
           )}
diff --git a/apps/web/src/features/auth/forgot-password/ForgotPasswordForm.tsx b/apps/web/src/features/auth/forgot-password/ForgotPasswordForm.tsx
index dc66f9a..5d24257 100644
--- a/apps/web/src/features/auth/forgot-password/ForgotPasswordForm.tsx
+++ b/apps/web/src/features/auth/forgot-password/ForgotPasswordForm.tsx
@@ -76,6 +76,7 @@ export function ForgotPasswordForm(): JSX.Element {
         <FormRow
           control={form.control}
           name="email"
+          data-tour="auth.forgot.email"
           label="Email"
           renderField={(field, a11y) => (
             <input
@@ -83,7 +84,6 @@ export function ForgotPasswordForm(): JSX.Element {
               {...field}
               type="email"
               autoComplete="email"
-              data-tour="auth.forgot.email"
               className="border rounded px-3 py-2"
               placeholder="toi@exemple.com"
             />
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-30.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-30.err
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
FormRow : data-tour sur la ligne entière

Les cibles des visites guidées (et les sélecteurs des tests qui cherchent le champ dedans)
reviennent sur la ligne : catégorie, famille, origine, galerie, mot de passe oublié, actualité.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"