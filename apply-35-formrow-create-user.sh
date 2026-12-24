#!/usr/bin/env bash
# apply-35-formrow-create-user.sh
# Création d'un compte (CreateUserForm, modèle hybride) : l'adresse sur FormRow ; la server action
# reste.
#   - l'adresse passe par FormRow (data-tour sur la ligne : le test la retrouve dedans) ;
#   - le statut, les groupes, les cours et la majorité restent des groupes nommés par leur
#     légende, pilotés par setValue : la JSDoc le dit, et pourquoi le résolveur est écrit à la main ;
#   - le composant lit toujours formState (l'erreur « Majorité », isSubmitted) : "use no memo"
#     reste, avec le commentaire commun ; JSDoc sur le plan commun.
#
# Prérequis : apply-34 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q 'FormRow' apps/web/src/features/admin/users/forms/create-user/CreateUserForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'FormRow' apps/web/src/features/admin/breaking-news/forms/BreakingNewsForm.tsx || { echo "✖ lance d'abord apply-34-formrow-breaking-news.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/admin/users/forms/create-user/CreateUserForm.tsx b/apps/web/src/features/admin/users/forms/create-user/CreateUserForm.tsx
index b1416ff..4bbfd8e 100644
--- a/apps/web/src/features/admin/users/forms/create-user/CreateUserForm.tsx
+++ b/apps/web/src/features/admin/users/forms/create-user/CreateUserForm.tsx
@@ -4,6 +4,7 @@ import { JSX, startTransition, useActionState, useEffect, useState } from "react
 import { useForm, useWatch, type FieldErrors, type Resolver } from "react-hook-form";
 
 import { trpc } from "#core/trpc/trpcClient.ts";
+import { FormRow } from "#components/ui/FormRow.tsx";
 import { CreationLegalFields } from "#features/admin/users/legal/CreationLegalFields.tsx";
 import { CoursesPicker, courseLabel } from "#features/admin/users/courses/CoursesPicker.tsx";
 import { TaughtCoursesPicker } from "#features/admin/users/courses/TaughtCoursesPicker.tsx";
@@ -12,6 +13,7 @@ import { createUserFormAction } from "#features/admin/users/forms/create-user/cr
 import {
   EMAIL_REQUIRED_MESSAGE,
   initialCreateUserFormState,
+  type CreateUserField,
   type CreateUserFormState,
   type CreateUserFormValues,
 } from "#features/admin/users/forms/create-user/createUserForm.types.ts";
@@ -47,18 +49,38 @@ const resolver: Resolver<CreateUserFormValues, ResolverContext> = async (values,
 };
 
 /**
- * Création d'un compte, sur le modèle hybride (React Hook Form + useActionState + server action
- * createUserFormAction). Son STATUT d'abord : Administrateur, Instructeur, Bureau (les groupes
- * système, qui le rendent majeur d'office) ou, aucun coché, simple membre. Puis ses autres groupes,
- * ses cours, et pour un simple membre sa majorité. Le mot de passe est généré côté serveur et envoyé
- * par e-mail : l'administrateur ne le saisit jamais.
+ * Création d'un compte : le modèle hybride, React Hook Form + `useActionState` + la server action
+ * `createUserFormAction`.
  *
- * Les cases et les listes de cours sont pilotées par l'état du formulaire ; chaque valeur part
- * dans le FormData sous un `name` (cases cochées, champs cachés pour les cours).
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant s'abonne par `useWatch` aux groupes, aux cours et à la majorité, qui
+ *   décident de ce qu'il affiche ; il lit aussi `formState` (l'erreur du bloc « Majorité », et
+ *   `isSubmitted` pour revalider après un clic) : d'où `"use no memo"`.
+ * - **Les règles** : un résolveur écrit à la main, parce que la majorité dépend du statut coché
+ *   (le contexte `adultGroupIds`). Il applique deux règles partagées : l'adresse (`emailSchema`,
+ *   celle de la connexion) et la majorité (`creationLegalErrorFor`, que la server action applique
+ *   aussi). Faute d'un schéma qui décrirait le formulaire, son type (`CreateUserFormValues`) est
+ *   écrit dans le fichier des types.
+ * - **Les champs** : l'adresse passe par `FormRow` (libellé relié, erreur, attributs
+ *   d'accessibilité). Le statut, les groupes, les cours et la majorité sont des groupes de cases ou
+ *   de listes, nommés par la légende de leur `<fieldset>` et pilotés par `setValue` ; chaque valeur
+ *   part dans le `FormData` sous un `name` (cases cochées, champs cachés pour les cours).
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
+ *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
+ *   (`startTransition`). Réussite → la fiche du compte créé.
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
+ *   validation est celle du résolveur ; le navigateur n'y ajoute pas ses propres bulles.
+ *
+ * Le STATUT d'abord : Administrateur, Instructeur, Bureau (les groupes système, qui rendent majeur
+ * d'office) ou, aucun coché, simple membre. Puis les autres groupes, les cours, et pour un simple
+ * membre sa majorité. Le mot de passe est généré côté serveur et envoyé par e-mail :
+ * l'administrateur ne le saisit jamais.
  */
 export function CreateUserForm(): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus les erreurs.
+  // Hors du React Compiler. Ce composant lit `form.formState` (une erreur, l'envoi déjà fait), un
+  // objet espion : React Hook Form le modifie en place, et le lire y abonne le composant. Le
+  // compilateur suppose l'inverse (un changement crée un nouvel objet, une lecture ne fait rien) :
+  // mémorisé, le rendu resservirait d'anciennes valeurs. Les abonnements, eux, continuent.
   "use no memo";
   const utils = trpc.useUtils();
   const { data: groups } = trpc.memberGroup.list.useQuery();
@@ -78,7 +100,7 @@ export function CreateUserForm(): JSX.Element {
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-  const { register, setValue, setError, control, formState } = form;
+  const { setValue, setError, control, formState } = form;
 
   const [groupIds, courseIds, taughtCourseIds, legal] = useWatch({
     control,
@@ -105,7 +127,7 @@ export function CreateUserForm(): JSX.Element {
     }
     if (state.status !== "error" || !state.fieldErrors) return;
     for (const [field, message] of Object.entries(state.fieldErrors)) {
-      if (message) setError(field as "email" | "legal", { type: "server", message });
+      if (message) setError(field as CreateUserField, { type: "server", message });
     }
   }, [state, utils, setError]);
 
@@ -127,11 +149,16 @@ export function CreateUserForm(): JSX.Element {
       noValidate
       className="flex max-w-md flex-col gap-4"
     >
-      <label className="flex flex-col gap-1 text-sm" data-tour="users.form.email">
-        <span className="font-medium">Email</span>
-        <input type="email" className="rounded border border-input bg-background px-2 py-1" {...register("email")} />
-        {formState.errors.email && <span className="text-sm text-destructive">{formState.errors.email.message}</span>}
-      </label>
+      <FormRow
+        control={control}
+        name="email"
+        data-tour="users.form.email"
+        label="Email"
+        className="text-sm"
+        renderField={(field, a11y) => (
+          <input {...a11y} {...field} type="email" className="rounded border border-input bg-background px-2 py-1" />
+        )}
+      />
 
       <fieldset className="flex flex-col gap-1 text-sm" data-tour="users.form.groups">
         <legend className="mb-1 font-medium">Statut</legend>
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-35.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-35.err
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
CreateUserForm : l'adresse sur FormRow (modèle hybride conservé)

- Adresse par FormRow ; groupes et majorité inchangés, documentés ; JSDoc sur le plan commun.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"