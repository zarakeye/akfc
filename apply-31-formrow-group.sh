#!/usr/bin/env bash
# apply-31-formrow-group.sh
# Création d'un groupe (GroupForm, modèle hybride) sur FormRow ; la server action reste.
#   - nom et groupe parent par FormRow (data-tour sur la ligne) ; la case « collaboratif », dont le
#     libellé suit la case, par un Controller seul ;
#   - plus de lecture de formState : plus de "use no memo" ;
#   - type tiré du schéma du formulaire (formValuesSchema) ; CreateGroupFormValues, qui le
#     recopiait, disparaît ; JSDoc sur le plan commun.
#
# Prérequis : apply-30 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q 'FormRow' apps/web/src/features/admin/groups/forms/GroupForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
grep -q '"data-tour"?: string' apps/web/src/components/ui/FormRow.tsx || { echo "✖ lance d'abord apply-30-formrow-data-tour.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/admin/groups/actions/createGroupForm.types.ts b/apps/web/src/features/admin/groups/actions/createGroupForm.types.ts
index d5824b2..544d11b 100644
--- a/apps/web/src/features/admin/groups/actions/createGroupForm.types.ts
+++ b/apps/web/src/features/admin/groups/actions/createGroupForm.types.ts
@@ -5,12 +5,6 @@ export type CreateGroupField = "name" | "parentGroupId";
 /** En cas de succès, l'identifiant du groupe créé. */
 export type CreateGroupFormState = FormActionState<{ id: string }, CreateGroupField>;
 
-export type CreateGroupFormValues = {
-  name: string;
-  parentGroupId: string;
-  isCollaborative: boolean;
-};
-
 /**
  * État initial du formulaire. Défini ICI (fichier de types, sans "use server") et NON dans
  * l'action : un module "use server" ne peut exporter que des fonctions async.
diff --git a/apps/web/src/features/admin/groups/forms/GroupForm.tsx b/apps/web/src/features/admin/groups/forms/GroupForm.tsx
index 917ba89..6fd0995 100644
--- a/apps/web/src/features/admin/groups/forms/GroupForm.tsx
+++ b/apps/web/src/features/admin/groups/forms/GroupForm.tsx
@@ -2,10 +2,11 @@
 
 import { JSX, startTransition, useActionState, useEffect } from "react";
 import { useRouter } from "next/navigation";
-import { useForm } from "react-hook-form";
+import { Controller, useForm } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 import { z } from "zod";
 
+import { FormRow } from "#components/ui/FormRow.tsx";
 import { Input } from "#components/ui/Input.tsx";
 import { Button } from "#components/ui/Button.tsx";
 import { trpc } from "#core/trpc/trpcClient.ts";
@@ -13,28 +14,40 @@ import { createGroupSchema } from "@akfc/contracts/groups/createGroup.schema.ts"
 import { createGroupFormAction } from "#features/admin/groups/actions/createGroupForm.action.ts";
 import {
   initialCreateGroupFormState,
+  type CreateGroupField,
   type CreateGroupFormState,
-  type CreateGroupFormValues,
 } from "#features/admin/groups/actions/createGroupForm.types.ts";
 
 /**
  * Le schéma partagé donne la règle du nom ; le parent (une liste) et la case à cocher n'ont pas de
  * saisie à vérifier : leurs valeurs, telles que le formulaire les tient, sont décrites ici.
  */
-const clientSchema = createGroupSchema
+const formValuesSchema = createGroupSchema
   .pick({ name: true })
   .extend({ parentGroupId: z.string(), isCollaborative: z.boolean() });
 
 /**
- * Création d'un groupe : nom + SELECT du groupe parent + case « collaboratif », sur le modèle
- * hybride (React Hook Form + useActionState + server action createGroupFormAction).
- * Sans parent choisi, le service rattache au groupe « Administrateurs »
- * (Administrateurs = ancêtre de tout groupe). Réussite → retour à la liste des groupes.
+ * Création d'un groupe (nom, groupe parent, case « collaboratif ») : le modèle hybride, React Hook
+ * Form + `useActionState` + la server action `createGroupFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
+ *   champ, et les erreurs de champ renvoyées par le serveur y sont rangées par `setError`. Il n'a
+ *   donc pas besoin de `"use no memo"`.
+ * - **Les règles** : celle du nom vient du schéma partagé `createGroupSchema` (packages/contracts),
+ *   que la server action applique aussi ; le type des valeurs est tiré de `formValuesSchema`.
+ * - **Les champs** passent par `FormRow` (libellé relié, aide, erreur, attributs d'accessibilité) ;
+ *   la case à cocher, dont le libellé suit la case, par un `Controller` seul. Chaque élément de
+ *   saisie porte le `name` que `FormData` transporte jusqu'à la server action.
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
+ *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
+ *   (`startTransition`). Réussite → retour à la liste des groupes.
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
+ *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
+ *
+ * Sans parent choisi, le service rattache au groupe « Administrateurs » (l'ancêtre de tout groupe).
  */
 export function GroupForm(): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus les erreurs.
-  "use no memo";
   const router = useRouter();
   const utils = trpc.useUtils();
   const groupsQuery = trpc.memberGroup.list.useQuery();
@@ -45,14 +58,14 @@ export function GroupForm(): JSX.Element {
     initialCreateGroupFormState,
   );
 
-  const form = useForm<CreateGroupFormValues>({
-    resolver: zodResolver(clientSchema),
+  const form = useForm<z.input<typeof formValuesSchema>>({
+    resolver: zodResolver(formValuesSchema),
     defaultValues: { name: "", parentGroupId: "", isCollaborative: false },
     // Erreurs au premier envoi, puis corrigées à la frappe (voir le chapitre sur React Hook Form).
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-  const { register, setError, formState } = form;
+  const { setError } = form;
 
   useEffect(() => {
     if (state.status === "success") {
@@ -63,7 +76,7 @@ export function GroupForm(): JSX.Element {
     // Les erreurs de champ renvoyées par le serveur se rangent sous les champs, comme les locales.
     if (state.status !== "error" || !state.fieldErrors) return;
     for (const [field, message] of Object.entries(state.fieldErrors)) {
-      if (message) setError(field as keyof CreateGroupFormValues, { type: "server", message });
+      if (message) setError(field as CreateGroupField, { type: "server", message });
     }
   }, [state, utils, router, setError]);
 
@@ -81,41 +94,57 @@ export function GroupForm(): JSX.Element {
       noValidate
       className="max-w-xl space-y-4"
     >
-      <div className="space-y-1" data-tour="groups.form.name">
-        <label htmlFor="name" className="text-sm font-medium">
-          Nom
-        </label>
-        <Input id="name" type="text" placeholder="Bureau, Compétition…" {...register("name")} />
-        {formState.errors.name && (
-          <p className="text-sm text-destructive">{formState.errors.name.message}</p>
+      <FormRow
+        control={form.control}
+        name="name"
+        data-tour="groups.form.name"
+        label="Nom"
+        renderField={(field, a11y) => (
+          <Input {...a11y} {...field} type="text" placeholder="Bureau, Compétition…" />
         )}
-      </div>
+      />
 
-      <div className="space-y-1" data-tour="groups.form.parent">
-        <label htmlFor="parent" className="text-sm font-medium">
-          Groupe parent
-        </label>
-        <select
-          id="parent"
-          className="w-full rounded-md border border-border px-3 py-2 text-sm"
-          {...register("parentGroupId")}
-        >
-          <option value="">Administrateurs (par défaut)</option>
-          {groups.map((g) => (
-            <option key={g.id} value={g.id}>
-              {g.name}
-            </option>
-          ))}
-        </select>
-        <p className="text-xs text-muted-foreground">
-          Sans choix, le groupe est rattaché à « Administrateurs ».
-        </p>
-      </div>
+      <FormRow
+        control={form.control}
+        name="parentGroupId"
+        data-tour="groups.form.parent"
+        label="Groupe parent"
+        description="Sans choix, le groupe est rattaché à « Administrateurs »."
+        renderField={(field, a11y) => (
+          <select
+            {...a11y}
+            {...field}
+            className="w-full rounded-md border border-border px-3 py-2 text-sm"
+          >
+            <option value="">Administrateurs (par défaut)</option>
+            {groups.map((g) => (
+              <option key={g.id} value={g.id}>
+                {g.name}
+              </option>
+            ))}
+          </select>
+        )}
+      />
 
-      <label className="flex items-center gap-2 text-sm text-muted-foreground" data-tour="groups.form.collaborative">
-        <input type="checkbox" {...register("isCollaborative")} />
-        Espace collaboratif (dossier dédié + droits éditeur/lecteur)
-      </label>
+      {/* Une case dont le libellé la suit : le <label> qui l'entoure la nomme, par un `Controller`
+          seul. Cochée, elle envoie "on" sous son nom, comme toute case à cocher. */}
+      <Controller
+        control={form.control}
+        name="isCollaborative"
+        render={({ field }) => (
+          <label className="flex items-center gap-2 text-sm text-muted-foreground" data-tour="groups.form.collaborative">
+            <input
+              type="checkbox"
+              name={field.name}
+              ref={field.ref}
+              checked={field.value}
+              onChange={(e) => field.onChange(e.target.checked)}
+              onBlur={field.onBlur}
+            />
+            Espace collaboratif (dossier dédié + droits éditeur/lecteur)
+          </label>
+        )}
+      />
 
       {errMsg && <p className="text-destructive">{errMsg}</p>}
 
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-31.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-31.err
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
GroupForm sur FormRow (modèle hybride conservé)

- Nom et parent par FormRow ; case « collaboratif » par un Controller.
- Plus de "use no memo" ; type tiré du schéma ; JSDoc sur le plan commun.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"