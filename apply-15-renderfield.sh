#!/usr/bin/env bash
# apply-15-renderfield.sh
# FormRow : la prop `render` devient `renderField`. Ce n'est pas la même fonction que le `render`
# du Controller (deux arguments, field et a11y, et seulement le champ) : elle ne porte plus son nom.
#   - FormRow.tsx : prop, commentaires, appel ;
#   - CourseForm.tsx : les 7 usages ;
#   - doc « Choisir son modèle » : pourquoi un autre nom.
#
# Prérequis : apply-14 appliqué. Tient compte des commentaires ajoutés à la main dans FormRow.tsx.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q 'renderField' apps/web/src/components/ui/FormRow.tsx; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'react/button-has-type' apps/web/eslint.config.mjs || { echo "✖ lance d'abord apply-14-vraies-balises-form.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx b/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
index 8b62163..4fdca86 100644
--- a/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
+++ b/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
@@ -257,7 +257,7 @@ Le router du serveur importe `courseInputSchema` au lieu d'écrire le sien : la
 
 `submitValid` n'est appelée que si le schéma est respecté. Une erreur venue du serveur (un créneau en double, un droit manquant) est rangée dans `errors.root.server` par `setError`, et affichée sous le formulaire ; les erreurs du schéma, elles, s'affichent sous leur champ.
 
-**Les champs maison.** Presque tous les champs sont des composants contrôlés du projet (`DisciplineSelect`, `TimeInput`, `InstructorSelect`, le constructeur de pages) : ils reçoivent `value` et `onChange`, ils n'exposent pas d'élément HTML que React Hook Form pourrait lire seul. `FormRow`, un composant du projet, fait le lien. C'est un `Controller` de React Hook Form : il leur passe la valeur et la fonction qui la change. Il ajoute ce que chaque champ demandait d'écrire à la main : le libellé relié au champ par un `id`, le message d'erreur, et les attributs `aria-invalid` et `aria-describedby` que le lecteur d'écran annonce. Il remet ces attributs au champ dans un second argument, `a11y`, à étaler sur son élément de saisie.
+**Les champs maison.** Presque tous les champs sont des composants contrôlés du projet (`DisciplineSelect`, `TimeInput`, `InstructorSelect`, le constructeur de pages) : ils reçoivent `value` et `onChange`, ils n'exposent pas d'élément HTML que React Hook Form pourrait lire seul. `FormRow`, un composant du projet, fait le lien. C'est un `Controller` de React Hook Form : il leur passe la valeur et la fonction qui la change. Il ajoute ce que chaque champ demandait d'écrire à la main : le libellé relié au champ par un `id`, le message d'erreur, et les attributs `aria-invalid` et `aria-describedby` que le lecteur d'écran annonce. Le champ lui-même se dessine dans `renderField`, qui reçoit `field` (la valeur et la fonction qui la change) et, en second argument, `a11y` : ces attributs, à étaler sur l'élément de saisie. Le nom n'est pas `render`, comme pour un `Controller`, parce que la fonction n'est pas la même : celle du `Controller` reçoit un objet `{ field, fieldState, formState }` et dessine tout ; `renderField` ne dessine que le champ, le reste (libellé, aide, erreur) revient à `FormRow`.
 
 <CodeExample
   language="tsx"
diff --git a/apps/web/src/components/ui/FormRow.tsx b/apps/web/src/components/ui/FormRow.tsx
index 21975d8..c3a10c2 100644
--- a/apps/web/src/components/ui/FormRow.tsx
+++ b/apps/web/src/components/ui/FormRow.tsx
@@ -20,7 +20,7 @@ import { Label } from "#components/ui/Label.tsx";
  * d'erreur. Tout passe par des props visibles : pas de contexte caché.
  *
  *   <FormRow control={form.control} name="beginTime" label="Début"
- *     render={(field, a11y) => <TimeInput {...a11y} value={field.value} onChange={field.onChange} />} />
+ *     renderField={(field, a11y) => <TimeInput {...a11y} value={field.value} onChange={field.onChange} />} />
  *
  * Aucun générique n'est écrit à l'usage : TypeScript les déduit de `control` et de `name`.
  */
@@ -47,8 +47,10 @@ export interface A11yProps {
  * - `TTransformedValues` : le type des valeurs après le schéma (Zod peut les transformer), lu lui
  *   aussi sur `control`. Le `=` donne une valeur par défaut : sans transformation, c'est le même type.
  *
- * On reprend toutes les props d'un `Controller` (`control`, `name`…) sauf `render`, remplacé par le
- * nôtre, qui reçoit en plus les attributs d'accessibilité.
+ * On reprend toutes les props d'un `Controller` (`control`, `name`…) sauf son `render`, que
+ * `FormRow` fournit lui-même. À sa place, `renderField` : une autre fonction, d'une autre forme
+ * (deux arguments, `field` et `a11y`, et non un objet `{ field, fieldState, formState }`), d'où
+ * un autre nom.
  */
 export type FormRowProps<
   TFieldValues extends FieldValues,
@@ -62,10 +64,11 @@ export type FormRowProps<
   /** Classes de la ligne (par exemple `col-span-full`). */
   className?: string;
   /**
-   * Dessine le champ. `field` porte `value` (du type du champ `TName`), `onChange`, `onBlur`, `name`
-   * et `ref` ; `a11y` porte l'id et les attributs d'accessibilité.
+   * Dessine le champ seul (le libellé, l'aide et l'erreur sont dessinés par `FormRow`). `field` porte
+   * `value` (du type du champ `TName`), `onChange`, `onBlur`, `name` et `ref` ; `a11y` porte l'id et
+   * les attributs d'accessibilité.
    */
-  render: (
+  renderField: (
     field: ControllerRenderProps<TFieldValues, TName>, // `value` est du type exact de ce champ
     a11y: A11yProps // à étaler sur l'élément de saisie
   ) => ReactElement;
@@ -79,7 +82,7 @@ export function FormRow<
   label,
   description,
   className,
-  render,
+  renderField,
   ...controllerProps
 }: FormRowProps<TFieldValues, TName, TTransformedValues>): ReactElement {
   // Un id unique et stable par ligne : le même côté serveur et côté navigateur.
@@ -92,7 +95,8 @@ export function FormRow<
       {...controllerProps} // `control`, `name`…
 
       /**
-       * Dessine le champ.
+       * Le render du Controller : il dessine la ligne entière (libellé, champ, aide, erreur) et
+       * appelle `renderField` pour le champ lui-même.
        * `field` porte `value`, `onChange`, `onBlur`, `name` et `ref` ; `fieldState` porte
        * `invalid` et `error` (le message d'erreur).
        * On calcule les attributs d'accessibilité à partir de l'id, de la présence d'une aide et de
@@ -116,7 +120,7 @@ export function FormRow<
             >
               {label}
             </Label>
-            {render(field, { id, "aria-invalid": fieldState.invalid, "aria-describedby": describedBy })}
+            {renderField(field, { id, "aria-invalid": fieldState.invalid, "aria-describedby": describedBy })}
             {description && (
               <p id={descriptionId} className="text-sm text-muted-foreground">
                 {description}
diff --git a/apps/web/src/features/admin/courses/forms/CourseForm.tsx b/apps/web/src/features/admin/courses/forms/CourseForm.tsx
index 77c5e4f..7652616 100644
--- a/apps/web/src/features/admin/courses/forms/CourseForm.tsx
+++ b/apps/web/src/features/admin/courses/forms/CourseForm.tsx
@@ -140,7 +140,7 @@ export function CourseForm({
           control={form.control}
           name="disciplineId"
           label="Discipline"
-          render={(field, a11y) => (
+          renderField={(field, a11y) => (
             <DisciplineSelect {...a11y} value={field.value} onChange={field.onChange} />
           )}
         />
@@ -149,7 +149,7 @@ export function CourseForm({
           control={form.control}
           name="audience"
           label="Public"
-          render={(field, a11y) => (
+          renderField={(field, a11y) => (
             <select
               {...a11y}
               value={field.value}
@@ -170,7 +170,7 @@ export function CourseForm({
           control={form.control}
           name="day"
           label="Jour"
-          render={(field, a11y) => (
+          renderField={(field, a11y) => (
             <select
               {...a11y}
               value={field.value}
@@ -191,7 +191,7 @@ export function CourseForm({
           control={form.control}
           name="beginTime"
           label="Début"
-          render={(field, a11y) => (
+          renderField={(field, a11y) => (
             <TimeInput {...a11y} value={field.value} onChange={field.onChange} />
           )}
         />
@@ -201,7 +201,7 @@ export function CourseForm({
           name="durationMinutes"
           label="Durée"
           description={endHint}
-          render={(field, a11y) => (
+          renderField={(field, a11y) => (
             <DurationInput {...a11y} value={field.value} onChange={field.onChange} />
           )}
         />
@@ -210,7 +210,7 @@ export function CourseForm({
           control={form.control}
           name="instructorId"
           label="Instructeur"
-          render={(field, a11y) => (
+          renderField={(field, a11y) => (
             <InstructorSelect
               {...a11y}
               value={field.value ?? null}
@@ -225,7 +225,7 @@ export function CourseForm({
           name="requisitesText"
           label="Prérequis (un par ligne)"
           className="col-span-full"
-          render={(field, a11y) => (
+          renderField={(field, a11y) => (
             <textarea
               {...a11y}
               rows={3}
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-15.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-15.err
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
FormRow : render devient renderField

Ce n'est pas la même fonction que le render du Controller (deux arguments, field et a11y,
et seulement le champ) : elle ne porte plus son nom. CourseForm et la doc suivent.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"