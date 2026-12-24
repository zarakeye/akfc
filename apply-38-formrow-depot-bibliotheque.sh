#!/usr/bin/env bash
# apply-38-formrow-depot-bibliotheque.sh
# DragNDropForm (dépôt dans la bibliothèque) sur le modèle commun des champs. Pas de server
# action ici : l'envoi part du navigateur vers le bucket puis passe par tRPC, et cela ne change pas.
#   - Discipline, Stage, Évènement, Nom du dossier : un FormRow chacun ; les libellés, jusqu'ici
#     non reliés à leur champ, le nomment enfin ; erreurs reliées ; « Chargement… » et « Aucun
#     stage… » passent en description du champ ;
#   - type de destination et disciplines présentées : <fieldset> + <legend> ;
#   - watch → useWatch : fin du eslint-disable ; plus de lecture de formState : plus de
#     "use no memo" ;
#   - JSDoc : un paragraphe « Le formulaire ».
#
# Prérequis : apply-37 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q 'FormRow' apps/web/src/features/admin/library/forms/DragNDropForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'FormRow' apps/web/src/features/image-consent/OnlineConsentForm.tsx || { echo "✖ lance d'abord apply-37-formulaires-consentement.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/admin/library/forms/DragNDropForm.tsx b/apps/web/src/features/admin/library/forms/DragNDropForm.tsx
index 0f4447b..817a5fe 100644
--- a/apps/web/src/features/admin/library/forms/DragNDropForm.tsx
+++ b/apps/web/src/features/admin/library/forms/DragNDropForm.tsx
@@ -2,11 +2,12 @@
 
 import { JSX, useState, useRef, useEffect } from 'react';
 import { useDropzone, type Accept } from 'react-dropzone';
-import { useForm, Controller } from 'react-hook-form';
+import { useForm, useWatch } from 'react-hook-form';
 import { zodResolver } from '@hookform/resolvers/zod';
 import { z } from 'zod';
 
 import { trpc } from '#core/trpc/trpcClient.ts';
+import { FormRow } from '#components/ui/FormRow.tsx';
 import { useSessionStore } from '#lib/stores/useSessionStore.ts';
 import { useFinderStore } from '#features/finder-core/state/useFinderStore.ts';
 import { HEIC_ACCEPT, countHeic, heicFailureMessage, heicProgressMessage, toBrowserImages } from '#features/media/heic/browserImages.ts';
@@ -30,6 +31,16 @@ import { uploadToR2 } from '#features/media/uploadToR2.ts';
  * destination. Si c'est le cas, l'utilisateur choisit (dialogue) : Annuler
  * (ces fichiers sont ignorés) ou Remplacer. Jamais d'écrasement silencieux ; le contenu remplacé
  * est gardé dans les versions du fichier.
+ *
+ * ─── Le formulaire ────────────────────────────────────────────────────────
+ *
+ * Pas de server action ici : les fichiers partent du navigateur vers le
+ * bucket, puis sont enregistrés par des mutations tRPC. React Hook Form garde
+ * la destination et la valide (`formSchema`) ; `handleSubmit` lance l'envoi.
+ * Les champs suivent le modèle commun : un `FormRow` par champ à libellé
+ * (son erreur reliée), un `<fieldset>` et sa `<legend>` pour un groupe de
+ * choix. Le composant s'abonne au type de destination par `useWatch` et ne
+ * lit pas `formState` : le React Compiler peut le mémoriser.
  */
 
 /* -------------------------------------------------------------------------- */
@@ -218,9 +229,6 @@ function iconForMime(mime: string): string {
 /* -------------------------------------------------------------------------- */
 
 export default function DragNDropForm(): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus erreurs et état d'envoi.
-  "use no memo";
   const user = useSessionStore((s) => s.session?.user);
 
   const reloadFolderContent = useFinderStore((s) => s.reloadFolderContent);
@@ -231,11 +239,8 @@ export default function DragNDropForm(): JSX.Element {
   // -------------------------------
   const {
     control,
-    register,
     handleSubmit,
-    watch,
     setValue,
-    formState: { errors },
   } = useForm<FormValues>({
     resolver: zodResolver(formSchema),
     mode: 'onTouched',
@@ -244,8 +249,7 @@ export default function DragNDropForm(): JSX.Element {
     } as Partial<FormValues> as FormValues,
   });
 
-  // eslint-disable-next-line react-hooks/incompatible-library
-  const destinationKind = watch('destinationKind');
+  const destinationKind = useWatch({ control, name: 'destinationKind' });
 
 
   // -------------------------------
@@ -702,10 +706,9 @@ export default function DragNDropForm(): JSX.Element {
     <form onSubmit={handleSubmit(onSubmit)} className="space-y-4 w-80">
       <input ref={fileInputRef} type="file" multiple hidden />
 
-      {/* Destination : discipline, « Général » ou évènement */}
-      {/* Niveau 1 : type de destination */}
-      {/* Niveau 1 : type de destination */}
-      <div className="flex flex-wrap gap-4">
+      {/* Niveau 1 : le type de destination, un groupe de choix nommé par sa légende. */}
+      <fieldset className="flex flex-wrap gap-4">
+        <legend className="sr-only">Destination des fichiers</legend>
         {([
           ['existing-discipline', 'Vers une discipline'],
           ['seminar', 'Vers un stage'],
@@ -715,23 +718,27 @@ export default function DragNDropForm(): JSX.Element {
           <label key={kind} className="flex items-center gap-2">
             <input
               type="radio"
+              name="destinationKind"
               checked={destinationKind === kind}
               onChange={() => setValue('destinationKind', kind)}
             />
             {label}
           </label>
         ))}
-      </div>
+      </fieldset>
 
       {/* Niveau 2 : discipline existante */}
       {destinationKind === 'existing-discipline' && (
-        <div>
-          <label className="block font-semibold mb-1">Discipline</label>
-          <Controller
-            name="disciplineId"
-            control={control}
-            render={({ field }) => (
+        <FormRow
+          control={control}
+          name="disciplineId"
+          label="Discipline"
+          description={disciplinesQuery.isLoading ? 'Chargement…' : undefined}
+          renderField={(field, a11y) => (
               <select
+                {...a11y}
+                ref={field.ref}
+                name={field.name}
                 value={field.value ?? ''}
                 onChange={(e) => {
                   const id =
@@ -753,33 +760,32 @@ export default function DragNDropForm(): JSX.Element {
                   </option>
                 ))}
               </select>
-            )}
-          />
-          {disciplinesQuery.isLoading && (
-            <p className="text-sm text-muted-foreground mt-1">Chargement…</p>
-          )}
-          {'disciplineId' in errors && errors.disciplineId && (
-            <p className="text-sm text-destructive mt-1">
-              {errors.disciplineId.message}
-            </p>
           )}
-        </div>
+        />
       )}
 
       {/* Niveau 2 : stage existant */}
       {destinationKind === 'seminar' && (
-        <div>
-          <label className="block font-semibold mb-1">Stage</label>
-          {stagesQuery.isLoading ? (
-            <p className="text-sm text-muted-foreground">Chargement…</p>
-          ) : stagesForUpload.length === 0 ? (
-            <p className="text-sm text-muted-foreground">
-              Aucun stage. Les stages sont créés par les admins.
-            </p>
-          ) : (
+        <FormRow
+          control={control}
+          name="seminarId"
+          label="Stage"
+          description={
+            stagesQuery.isLoading
+              ? 'Chargement…'
+              : stagesForUpload.length === 0
+                ? 'Aucun stage. Les stages sont créés par les admins.'
+                : undefined
+          }
+          renderField={(field, a11y) => (
             <select
-              {...register('seminarId', { valueAsNumber: true })}
-              defaultValue=""
+              {...a11y}
+              ref={field.ref}
+              name={field.name}
+              value={field.value ?? ''}
+              onChange={(e) => field.onChange(e.target.value === '' ? undefined : Number(e.target.value))}
+              onBlur={field.onBlur}
+              disabled={stagesForUpload.length === 0}
               className="border rounded p-2 w-full"
             >
               <option value="" disabled>
@@ -792,27 +798,32 @@ export default function DragNDropForm(): JSX.Element {
               ))}
             </select>
           )}
-          {'seminarId' in errors && errors.seminarId && (
-            <p className="text-sm text-destructive mt-1">{errors.seminarId.message}</p>
-          )}
-        </div>
+        />
       )}
 
       {/* Niveau 2 : évènement + disciplines d'enrichissement (admin) */}
       {destinationKind === 'event' && (
         <div className="flex flex-col gap-3">
-          <div>
-            <label className="block font-semibold mb-1">Évènement</label>
-            {eventsQuery.isLoading ? (
-              <p className="text-sm text-muted-foreground">Chargement…</p>
-            ) : eventsForUpload.length === 0 ? (
-              <p className="text-sm text-muted-foreground">
-                Aucun évènement. Les évènements sont créés par les admins.
-              </p>
-            ) : (
+          <FormRow
+            control={control}
+            name="eventId"
+            label="Évènement"
+            description={
+              eventsQuery.isLoading
+                ? 'Chargement…'
+                : eventsForUpload.length === 0
+                  ? 'Aucun évènement. Les évènements sont créés par les admins.'
+                  : undefined
+            }
+            renderField={(field, a11y) => (
               <select
-                {...register('eventId', { valueAsNumber: true })}
-                defaultValue=""
+                {...a11y}
+                ref={field.ref}
+                name={field.name}
+                value={field.value ?? ''}
+                onChange={(e) => field.onChange(e.target.value === '' ? undefined : Number(e.target.value))}
+                onBlur={field.onBlur}
+                disabled={eventsForUpload.length === 0}
                 className="border rounded p-2 w-full"
               >
                 <option value="" disabled>
@@ -825,16 +836,12 @@ export default function DragNDropForm(): JSX.Element {
                 ))}
               </select>
             )}
-            {'eventId' in errors && errors.eventId && (
-              <p className="text-sm text-destructive mt-1">
-                {errors.eventId.message}
-              </p>
-            )}
-          </div>
-          <div>
-            <label className="block font-semibold mb-1">
+          />
+          {/* Un groupe de cases, nommé par sa légende ; gardé hors de React Hook Form. */}
+          <fieldset>
+            <legend className="block font-semibold mb-1">
               Disciplines présentées (optionnel)
-            </label>
+            </legend>
             {allDisciplines.length === 0 ? (
               <p className="text-sm text-muted-foreground">Chargement…</p>
             ) : (
@@ -855,29 +862,35 @@ export default function DragNDropForm(): JSX.Element {
               Elles décrivent l&apos;ÉVÈNEMENT (pas chaque fichier) et
               s&apos;ajoutent aux disciplines déjà enregistrées sur lui.
             </p>
-          </div>
+          </fieldset>
         </div>
       )}
 
       {/* Niveau 2 : Dépôt commun (fallback) */}
       {destinationKind === 'common_repository' && (
         <div>
-          <label className="block font-semibold mb-1">Nom du dossier de dépôt</label>
-          <input
-            type="text"
-            list="akfc-common-repository-folders"
-            {...register('containerName')}
-            className="border rounded p-2 w-full"
-            placeholder="Nom du dossier de dépôt"
+          <FormRow
+            control={control}
+            name="containerName"
+            label="Nom du dossier de dépôt"
+            description="Choisis un dossier existant, tape un nouveau nom, ou laisse vide."
+            renderField={(field, a11y) => (
+              <input
+                {...a11y}
+                {...field}
+                value={field.value ?? ''}
+                type="text"
+                list="akfc-common-repository-folders"
+                className="border rounded p-2 w-full"
+                placeholder="Nom du dossier de dépôt"
+              />
+            )}
           />
           <datalist id="akfc-common-repository-folders">
             {containerFolders.map((folder) => (
               <option key={folder} value={folder} />
             ))}
           </datalist>
-          <p className="text-xs text-muted-foreground mt-1">
-            Choisis un dossier existant, tape un nouveau nom, ou laisse vide.
-          </p>
         </div>
       )}
 
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-38.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-38.err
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
DragNDropForm sur FormRow (envoi tRPC inchangé)

- Champs à libellé en FormRow (libellés reliés, erreurs reliées), groupes en fieldset.
- useWatch au lieu de watch : plus de eslint-disable ni de "use no memo".

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"