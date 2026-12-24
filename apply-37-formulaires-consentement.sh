#!/usr/bin/env bash
# apply-37-formulaires-consentement.sh
# Les trois formulaires du droit à l'image (modèle hybride) mis en cohérence ; les server actions
# restent.
#   - OnlineConsentForm (majeur) : le mot de passe passe par FormRow, avec PasswordInput (bouton
#     œil, comme partout) ; plus de lecture de formState : plus de "use no memo", ni dans le
#     formulaire des souhaits du mineur ;
#   - GuardianConsentPage, BirthDateGuardianPage (le parent) : pas de champ à libellé au-dessus
#     (choix, date et case sont des groupes ou des composants pilotés) ; la case « représentant
#     légal » passe par un Controller, son erreur reliée par aria-describedby ; le jeton part dans un
#     champ caché simple (plus de register) ; "use no memo" reste (formState), avec le commentaire
#     commun ; les alias de type locaux (GuardianValues, BirthDateValues) disparaissent ;
#   - JSDoc sur le plan commun.
#
# Prérequis : apply-36 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q 'FormRow' apps/web/src/features/image-consent/OnlineConsentForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'FormRow' apps/web/src/features/admin/users/forms/update-me/UpdateMeForm.tsx || { echo "✖ lance d'abord apply-36-formrow-profil.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/image-consent/BirthDateGuardianPage.tsx b/apps/web/src/features/image-consent/BirthDateGuardianPage.tsx
index e46c23a..5446d57 100644
--- a/apps/web/src/features/image-consent/BirthDateGuardianPage.tsx
+++ b/apps/web/src/features/image-consent/BirthDateGuardianPage.tsx
@@ -1,7 +1,7 @@
 "use client";
 
-import { startTransition, useActionState, useEffect, type JSX } from "react";
-import { useForm, useWatch } from "react-hook-form";
+import { startTransition, useActionState, useEffect, useId, type JSX } from "react";
+import { Controller, useForm, useWatch } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 import type { z } from "zod";
 import type { inferRouterOutputs } from "@trpc/server";
@@ -50,11 +50,25 @@ export function BirthDateGuardianPage({ token }: { token: string }): JSX.Element
 
 type RequestData = inferRouterOutputs<AppRouter>["imageConsent"]["birthDateRequest"];
 
-type BirthDateValues = z.input<typeof confirmBirthDateSchema>;
-
+/**
+ * La date de naissance renseignée ou vérifiée par le parent : le modèle hybride, React Hook Form +
+ * `useActionState` + la server action `confirmBirthDateFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form dans son magasin. Le composant s'abonne par
+ *   `useWatch` à la date, qu'il affiche ; il lit `formState` (les erreurs de la date, `isSubmitted`
+ *   pour revalider après un clic) : d'où `"use no memo"`.
+ * - **Les règles** : le schéma partagé `confirmBirthDateSchema`, plus deux règles vérifiées ici pour
+ *   prévenir le parent avant l'envoi (`clientSchema`) ; le service les refait et fait foi.
+ * - **Les champs** : la date, un composant piloté par `setValue` ; une case à cocher branchée par un
+ *   `Controller`, son erreur reliée. Le jeton du lien part dans un champ caché.
+ * - **L'envoi** : FormData lu tout de suite, `handleSubmit`, puis `startTransition`. **Un vrai
+ *   `<form>`**, `noValidate`.
+ */
 function BirthDateForm({ token, data: r }: { token: string; data: RequestData }): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus les erreurs.
+  // Hors du React Compiler. Ce composant lit `form.formState` (les erreurs, l'envoi déjà fait), un
+  // objet espion : React Hook Form le modifie en place, et le lire y abonne le composant. Le
+  // compilateur suppose l'inverse (un changement crée un nouvel objet, une lecture ne fait rien) :
+  // mémorisé, le rendu resservirait d'anciennes valeurs. Les abonnements, eux, continuent.
   "use no memo";
   const [state, formAction, isPending] = useActionState<ConfirmBirthDateFormState, FormData>(
     confirmBirthDateFormAction,
@@ -71,14 +85,15 @@ function BirthDateForm({ token, data: r }: { token: string; data: RequestData })
       ctx.addIssue({ code: "custom", path: ["confirmAdult"], message: ADULT_BIRTH_DATE_UNCONFIRMED });
     }
   });
-  const form = useForm<BirthDateValues, unknown, z.output<typeof clientSchema>>({
+  const legalErrorId = useId();
+  const form = useForm<z.input<typeof clientSchema>, unknown, z.output<typeof clientSchema>>({
     resolver: zodResolver(clientSchema),
     defaultValues: { token, birthDate: r.birthDate ?? "", confirmAdult: false, isLegalRepresentative: false },
     // Erreurs au premier envoi, puis corrigées à la saisie (voir le chapitre sur React Hook Form).
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-  const { register, setValue, setError, control, formState } = form;
+  const { setValue, setError, control, formState } = form;
   const [birthDateValue, confirmAdult] = useWatch({ control, name: ["birthDate", "confirmAdult"] });
   const birthDate = String(birthDateValue ?? "");
   const clearing = birthDate === "" && r.birthDate !== null;
@@ -130,7 +145,7 @@ function BirthDateForm({ token, data: r }: { token: string; data: RequestData })
       noValidate
       className="mt-6 space-y-5"
     >
-      <input type="hidden" {...register("token")} />
+      <input type="hidden" name="token" value={token} />
       <p>
         Bonjour {r.guardianName}. {r.memberName} vous demande de{" "}
         {r.birthDate ? "vérifier sa date de naissance enregistrée par le club" : "renseigner sa date de naissance"}. Elle
@@ -161,15 +176,37 @@ function BirthDateForm({ token, data: r }: { token: string; data: RequestData })
         </p>
       )}
 
-      <div>
-        <label className="flex items-start gap-2">
-          <input type="checkbox" className="mt-1" {...register("isLegalRepresentative")} />
-          <span>
-            Je suis {r.guardianName}, représentant légal ({r.guardianRelation}) de {r.memberName}.
-          </span>
-        </label>
-        {errors.isLegalRepresentative && <p className="mt-1 text-destructive">{errors.isLegalRepresentative.message}</p>}
-      </div>
+      {/* Une case dont le libellé la suit : le <label> qui l'entoure la nomme, par un `Controller`
+          seul. Cochée, elle envoie "on" sous son nom ; son erreur lui est reliée. */}
+      <Controller
+        control={control}
+        name="isLegalRepresentative"
+        render={({ field, fieldState }) => (
+          <div>
+            <label className="flex items-start gap-2">
+              <input
+                type="checkbox"
+                className="mt-1"
+                name={field.name}
+                ref={field.ref}
+                checked={field.value ?? false}
+                onChange={(e) => field.onChange(e.target.checked)}
+                onBlur={field.onBlur}
+                aria-invalid={fieldState.invalid}
+                aria-describedby={fieldState.error ? legalErrorId : undefined}
+              />
+              <span>
+                Je suis {r.guardianName}, représentant légal ({r.guardianRelation}) de {r.memberName}.
+              </span>
+            </label>
+            {fieldState.error && (
+              <p id={legalErrorId} className="mt-1 text-destructive">
+                {fieldState.error.message}
+              </p>
+            )}
+          </div>
+        )}
+      />
 
       {errMsg && <p className="text-destructive">{errMsg}</p>}
       <button
diff --git a/apps/web/src/features/image-consent/GuardianConsentPage.tsx b/apps/web/src/features/image-consent/GuardianConsentPage.tsx
index c43c129..c56659e 100644
--- a/apps/web/src/features/image-consent/GuardianConsentPage.tsx
+++ b/apps/web/src/features/image-consent/GuardianConsentPage.tsx
@@ -1,7 +1,7 @@
 "use client";
 
-import { startTransition, useActionState, useEffect, useState, type JSX } from "react";
-import { useForm, useWatch } from "react-hook-form";
+import { startTransition, useActionState, useEffect, useId, useState, type JSX } from "react";
+import { Controller, useForm, useWatch } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 import type { z } from "zod";
 import type { inferRouterOutputs } from "@trpc/server";
@@ -63,18 +63,34 @@ const clientSchema = confirmGuardianSchema.superRefine((v, ctx) => {
     ctx.addIssue({ code: "custom", path: ["confirmAdult"], message: ADULT_BIRTH_DATE_UNCONFIRMED });
   }
 });
-type GuardianValues = z.input<typeof clientSchema>;
-
+/**
+ * La validation du parent : le modèle hybride, React Hook Form + `useActionState` + la server
+ * action `confirmGuardianFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form dans son magasin. Le composant s'abonne par
+ *   `useWatch` aux choix et à la date, qu'il affiche ; il lit `formState` (les erreurs de la date,
+ *   `isSubmitted` pour revalider après un clic) : d'où `"use no memo"`.
+ * - **Les règles** : le schéma partagé `confirmGuardianSchema`, plus la règle de la date de majeur
+ *   (`clientSchema`) ; la server action revalide, le service fait foi.
+ * - **Les champs** sont des groupes ou des composants pilotés par `setValue` (les choix, la date),
+ *   et une case à cocher branchée par un `Controller`, son erreur reliée. Le jeton du lien part
+ *   dans un champ caché.
+ * - **L'envoi** : FormData lu tout de suite, `handleSubmit`, puis `startTransition`. **Un vrai
+ *   `<form>`**, `noValidate`.
+ */
 function GuardianForm({ token, data: r }: { token: string; data: RequestData }): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus les erreurs.
+  // Hors du React Compiler. Ce composant lit `form.formState` (les erreurs, l'envoi déjà fait), un
+  // objet espion : React Hook Form le modifie en place, et le lire y abonne le composant. Le
+  // compilateur suppose l'inverse (un changement crée un nouvel objet, une lecture ne fait rien) :
+  // mémorisé, le rendu resservirait d'anciennes valeurs. Les abonnements, eux, continuent.
   "use no memo";
   const [textOpen, setTextOpen] = useState(false);
   const [state, formAction, isPending] = useActionState<ConfirmGuardianFormState, FormData>(
     confirmGuardianFormAction,
     initialConfirmGuardianFormState,
   );
-  const form = useForm<GuardianValues, unknown, z.output<typeof clientSchema>>({
+  const legalErrorId = useId();
+  const form = useForm<z.input<typeof clientSchema>, unknown, z.output<typeof clientSchema>>({
     resolver: zodResolver(clientSchema),
     defaultValues: {
       token,
@@ -88,7 +104,7 @@ function GuardianForm({ token, data: r }: { token: string; data: RequestData }):
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-  const { register, setValue, setError, control, formState } = form;
+  const { setValue, setError, control, formState } = form;
   // Les choix et la date sont tenus par des champs pilotés ; leurs valeurs suivent l'état du formulaire.
   const [usages, keep, birthDate, confirmAdult] = useWatch({
     control,
@@ -163,7 +179,7 @@ function GuardianForm({ token, data: r }: { token: string; data: RequestData }):
       noValidate
       className="mt-6 space-y-5"
     >
-      <input type="hidden" {...register("token")} />
+      <input type="hidden" name="token" value={token} />
       <p>
         Bonjour {r.guardianName}. {r.memberName} a indiqué ses souhaits pour l&apos;usage de son image par le club. Comme son
         représentant légal ({r.guardianRelation}), c&apos;est vous qui décidez : ses choix sont pré-cochés, vous pouvez les
@@ -199,16 +215,38 @@ function GuardianForm({ token, data: r }: { token: string; data: RequestData }):
         {errors.confirmAdult && <p className="mt-1 text-destructive">{errors.confirmAdult.message}</p>}
       </div>
 
-      <div>
-        <label className="flex items-start gap-2" data-tour="guardian.legal">
-          <input type="checkbox" className="mt-1" {...register("isLegalRepresentative")} />
-          <span>
-            Je suis {r.guardianName}, représentant légal ({r.guardianRelation}) de {r.memberName}, et je donne cette
-            autorisation pour lui.
-          </span>
-        </label>
-        {errors.isLegalRepresentative && <p className="mt-1 text-destructive">{errors.isLegalRepresentative.message}</p>}
-      </div>
+      {/* Une case dont le libellé la suit : le <label> qui l'entoure la nomme, par un `Controller`
+          seul. Cochée, elle envoie "on" sous son nom ; son erreur lui est reliée. */}
+      <Controller
+        control={control}
+        name="isLegalRepresentative"
+        render={({ field, fieldState }) => (
+          <div>
+            <label className="flex items-start gap-2" data-tour="guardian.legal">
+              <input
+                type="checkbox"
+                className="mt-1"
+                name={field.name}
+                ref={field.ref}
+                checked={field.value ?? false}
+                onChange={(e) => field.onChange(e.target.checked)}
+                onBlur={field.onBlur}
+                aria-invalid={fieldState.invalid}
+                aria-describedby={fieldState.error ? legalErrorId : undefined}
+              />
+              <span>
+                Je suis {r.guardianName}, représentant légal ({r.guardianRelation}) de {r.memberName}, et je donne cette
+                autorisation pour lui.
+              </span>
+            </label>
+            {fieldState.error && (
+              <p id={legalErrorId} className="mt-1 text-destructive">
+                {fieldState.error.message}
+              </p>
+            )}
+          </div>
+        )}
+      />
 
       {errMsg && <p className="text-destructive">{errMsg}</p>}
       <button
diff --git a/apps/web/src/features/image-consent/OnlineConsentForm.tsx b/apps/web/src/features/image-consent/OnlineConsentForm.tsx
index e6e5e5d..8baf58f 100644
--- a/apps/web/src/features/image-consent/OnlineConsentForm.tsx
+++ b/apps/web/src/features/image-consent/OnlineConsentForm.tsx
@@ -9,6 +9,8 @@ import type { AppRouter } from "@akfc/backend/modules/index.ts";
 import { PenLine, Send } from "lucide-react";
 
 import { trpc } from "#core/trpc/trpcClient.ts";
+import { FormRow } from "#components/ui/FormRow.tsx";
+import { PasswordInput } from "#features/auth/PasswordInput.tsx";
 import type { ImageUsageValue } from "@akfc/contracts/legal/imageConsent.ts";
 import { BlankConsentFormPreview } from "#features/image-consent/BlankConsentFormCard.tsx";
 import { ConsentChoicesFields } from "#features/image-consent/ConsentChoicesFields.tsx";
@@ -33,7 +35,8 @@ import {
  *   (page /autorisation-parent/…). La page dit ce qui manque au club, et où en est la demande.
  * - Majorité non renseignée : le club doit d'abord la renseigner.
  * Tout se fait en ligne : une fois le majeur ou le parent ayant validé, le récapitulatif PDF des
- * autorisations et refus rejoint les formulaires du membre. *
+ * autorisations et refus rejoint les formulaires du membre.
+ *
  * Les deux formulaires (majeur, mineur) suivent le modèle hybride : React Hook Form et le schéma
  * partagé dans le navigateur, une server action pour l'enregistrement.
  */
@@ -219,7 +222,22 @@ function submitWith(
   };
 }
 
-/** Majeur : ses choix, signés de son mot de passe (server action confirmMineFormAction). */
+/**
+ * Majeur : ses choix, signés de son mot de passe. Le modèle hybride, React Hook Form +
+ * `useActionState` + la server action `confirmMineFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form dans son magasin. Le composant s'abonne par
+ *   `useWatch` aux choix, qu'il affiche ; il ne lit pas `formState` : la ligne du mot de passe
+ *   (`FormRow`) s'abonne elle-même à son champ, et une erreur du serveur y est rangée par
+ *   `setError`. Il n'a donc pas besoin de `"use no memo"`.
+ * - **Les règles** viennent du schéma partagé `confirmMineSchema` (packages/contracts), que la
+ *   server action revalide.
+ * - **Les champs** : le mot de passe passe par `FormRow` (libellé relié, erreur, attributs
+ *   d'accessibilité), avec un `PasswordInput` ; les choix sont un groupe (`ConsentChoicesFields`),
+ *   piloté par `setValue`, dont les valeurs partent sous leur `name`.
+ * - **L'envoi** : `submitWith`, la séquence commune (FormData lu tout de suite, `handleSubmit`,
+ *   puis `startTransition`). **Un vrai `<form>`**, `noValidate`.
+ */
 function AdultConsentForm({
   latest,
   onText,
@@ -231,9 +249,6 @@ function AdultConsentForm({
   onCancel: () => void;
   onDone: () => Promise<void>;
 }): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus les erreurs.
-  "use no memo";
   const [state, formAction, isPending] = useActionState<ConfirmMineFormState, FormData>(
     confirmMineFormAction,
     initialConfirmMineFormState,
@@ -244,7 +259,7 @@ function AdultConsentForm({
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-  const { register, setValue, setError, control, formState } = form;
+  const { setValue, setError, control } = form;
   const [usages, keep] = useWatch({ control, name: ["usages", "keepAfterLeave"] });
 
   useEffect(() => {
@@ -278,17 +293,21 @@ function AdultConsentForm({
         />
       </div>
 
-      <label className="flex max-w-xs flex-col gap-1">
-        <span className="font-medium">Votre mot de passe, pour signer</span>
-        <input
-          type="password"
-          autoComplete="current-password"
-          data-tour="consent.password"
-          className="rounded border border-border px-2 py-1.5"
-          {...register("password")}
-        />
-        {formState.errors.password && <span className="text-destructive">{formState.errors.password.message}</span>}
-      </label>
+      <FormRow
+        control={control}
+        name="password"
+        data-tour="consent.password"
+        label="Votre mot de passe, pour signer"
+        className="max-w-xs"
+        renderField={(field, a11y) => (
+          <PasswordInput
+            {...a11y}
+            {...field}
+            autoComplete="current-password"
+            className="border-border px-2 py-1.5 pr-10"
+          />
+        )}
+      />
 
       {errMsg && <p className="text-destructive">{errMsg}</p>}
       <div className="flex flex-wrap gap-3">
@@ -308,7 +327,14 @@ function AdultConsentForm({
   );
 }
 
-/** Mineur : ses souhaits, envoyés à son parent (server action requestGuardianFormAction). */
+/**
+ * Mineur : ses souhaits, envoyés à son parent. Le modèle hybride, React Hook Form +
+ * `useActionState` + la server action `requestGuardianFormAction`.
+ *
+ * Les choix sont un groupe (`ConsentChoicesFields`) piloté par `setValue` ; le composant s'y abonne
+ * par `useWatch` et ne lit pas `formState` : pas de `"use no memo"`. Les règles viennent du schéma
+ * partagé `requestGuardianSchema` ; l'envoi suit la séquence commune (`submitWith`).
+ */
 function MinorWishesForm({
   start,
   onText,
@@ -320,9 +346,6 @@ function MinorWishesForm({
   onCancel: () => void;
   onDone: () => Promise<void>;
 }): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus les erreurs.
-  "use no memo";
   const [state, formAction, isPending] = useActionState<RequestGuardianFormState, FormData>(
     requestGuardianFormAction,
     initialRequestGuardianFormState,
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-37.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-37.err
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
Formulaires du droit à l'image en cohérence (modèle hybride conservé)

- Majeur : mot de passe par FormRow + PasswordInput ; plus de "use no memo" (majeur, mineur).
- Parent : case par Controller (erreur reliée), jeton en champ caché, alias de type retirés.
- JSDoc sur le plan commun.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"