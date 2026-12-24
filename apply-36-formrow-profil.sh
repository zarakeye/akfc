#!/usr/bin/env bash
# apply-36-formrow-profil.sh
# « Mon profil » (UpdateMeForm) aligné sur le modèle hybride complet ; la server action reste.
#   Ce formulaire n'avait pas de validation dans le navigateur (pas de résolveur : seul le serveur
#   validait), ni de noValidate, ni la séquence onSubmit → handleSubmit → startTransition.
#   - résolveur Zod sur le schéma partagé updateMeFormSchema, onSubmit / handleSubmit /
#     startTransition, <form noValidate>, comme tous les formulaires hybrides ;
#   - six lignes FormRow (data-tour du téléphone sur la ligne) ;
#   - le bouton suit l'envoi par isPending (useActionState) : useFormStatus ne voit pas un envoi
#     relancé par startTransition ; SubmitButton disparaît ;
#   - schéma : nettoyé (commentaires), nom et prénom passés par trim comme dans l'action, type
#     exporté sous son vrai nom (UpdateMeFormValues, au lieu d'un « FormValues » générique) ; le type
#     recopié dans updateMeForm.types.ts disparaît, UpdateMeField en est déduit ;
#   - "use no memo" reste (isDirty), avec le commentaire commun ; JSDoc sur le plan commun ;
#   - doc « Le modèle hybride face au réel » : visites du code recalées, le bouton expliqué.
#
# Prérequis : apply-35 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q 'FormRow' apps/web/src/features/admin/users/forms/update-me/UpdateMeForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'FormRow' apps/web/src/features/admin/users/forms/create-user/CreateUserForm.tsx || { echo "✖ lance d'abord apply-35-formrow-create-user.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/content/docs/dev/formulaires/le-modele-hybride-face-au-reel.mdx b/apps/web/content/docs/dev/formulaires/le-modele-hybride-face-au-reel.mdx
index 4119721..a4f0a21 100644
--- a/apps/web/content/docs/dev/formulaires/le-modele-hybride-face-au-reel.mdx
+++ b/apps/web/content/docs/dev/formulaires/le-modele-hybride-face-au-reel.mdx
@@ -67,9 +67,9 @@ S’ils ne parlent pas la même langue, les erreurs deviennent difficiles à ran
   language="ts"
   filepath="apps/web/src/features/admin/users/forms/update-me/updateMeForm.types.ts"
   filename="updateMeForm.types.ts"
-  snippetRange="1-24"
+  snippetRange="1-16"
   title="Le contrat du formulaire « Mon profil »"
-  stepsJson='[{"title": "Un fichier qui n’appartient à personne", "body": "Ni au client, ni au serveur : il fixe la langue commune que toutes les couches doivent parler.", "scope": "1-24"}, {"title": "Les champs du formulaire", "body": "UpdateMeField nomme les clés qu’une erreur peut viser : c’est la surface officielle du formulaire.", "scope": "1-24", "focus": "3-4"}, {"title": "L’état que renvoie le serveur", "body": "UpdateMeFormState applique le contrat commun à tous les formulaires du projet (FormActionState) : idle, success ou error, avec des erreurs rangées par champ.", "scope": "1-24", "focus": "6"}, {"title": "Les valeurs que manipule le client", "body": "UpdateMeFormValues décrit ce que React Hook Form tient en main : des chaînes éditables, pas encore validées.", "scope": "1-24", "focus": "8-15"}, {"title": "L’état de départ, ici et pas dans l’action", "body": "Un module \"use server\" n’exporte que des fonctions async : l’état initial vit donc dans ce fichier de types.", "scope": "1-24", "focus": "17-24"}]'
+  stepsJson='[{"title": "Un fichier qui n’appartient à personne", "body": "Ni au client, ni au serveur : il fixe la langue commune que toutes les couches doivent parler.", "scope": "1-16"}, {"title": "Les valeurs, tirées du schéma", "body": "UpdateMeFormValues vient de packages/contracts, déduit du schéma partagé : le type des valeurs ne peut pas diverger de la règle qui les valide.", "scope": "1-16", "focus": "2"}, {"title": "Les champs du formulaire", "body": "UpdateMeField nomme les clés qu’une erreur peut viser, déduites des valeurs : c’est la surface officielle du formulaire.", "scope": "1-16", "focus": "4-5"}, {"title": "L’état que renvoie le serveur", "body": "UpdateMeFormState applique le contrat commun à tous les formulaires du projet (FormActionState) : idle, success ou error, avec des erreurs rangées par champ.", "scope": "1-16", "focus": "7"}, {"title": "L’état de départ, ici et pas dans l’action", "body": "Un module \"use server\" n’exporte que des fonctions async : l’état initial vit donc dans ce fichier de types.", "scope": "1-16", "focus": "9-16"}]'
 />
 
 Ce fichier ne fait pas « que du typage ».
@@ -182,10 +182,10 @@ Le formulaire « Mon profil » montre ce rééquilibrage :
   snippetStart="export default function UpdateMeForm(): JSX.Element {"
   snippetEnd="(fin du bloc)"
   title="Le composant client orchestre, sans redevenir un backend miniature"
-  stepsJson='[{"title": "Ce bloc appartient au client", "body": "Ce code s’exécute dans le navigateur. Il orchestre l’interface, mais ne contient plus la logique métier.", "scope": "1-265"}, {"title": "Le branchement de la server action", "body": "useActionState relie le composant à updateMeFormAction : le formulaire n’a plus d’URL à connaître.", "scope": "1-265", "focus": "15-18"}, {"title": "React Hook Form tient les champs", "body": "useForm garde les valeurs et les erreurs locales, et sait si quelque chose a changé (isDirty).", "scope": "1-265", "focus": "20-39"}, {"title": "Hydrater le formulaire depuis le serveur", "body": "reset(...) remplit les champs avec le profil enregistré : le point de départ vient du serveur, pas d’un état inventé par le client.", "scope": "1-265", "focus": "41-57"}, {"title": "Réinjecter les erreurs du serveur", "body": "Les fieldErrors renvoyées par l’action rejoignent React Hook Form par setError : sous les champs, comme les siennes.", "scope": "1-265", "focus": "59-82"}, {"title": "Se resynchroniser après un succès", "body": "Le composant relit le profil et la session, puis repart d’où l’on venait : l’interface ne garde pas une vérité périmée.", "scope": "1-265", "focus": "84-96"}, {"title": "Afficher le cycle de l’action", "body": "Le message d’erreur ou de succès vient de l’état renvoyé par le serveur.", "scope": "1-265", "focus": "141-151"}, {"title": "Le form appelle formAction", "body": "Le navigateur soumet le formulaire ; React appelle la server action.", "scope": "1-265", "focus": "153"}]'
+  stepsJson='[{"title": "Ce bloc appartient au client", "body": "Ce code s’exécute dans le navigateur. Il orchestre l’interface, mais ne contient plus la logique métier.", "scope": "1-245"}, {"title": "Le branchement de la server action", "body": "useActionState relie le composant à updateMeFormAction : le formulaire n’a plus d’URL à connaître, et isPending dit si l’envoi est en cours.", "scope": "1-245", "focus": "16-19"}, {"title": "React Hook Form tient les champs", "body": "useForm garde les valeurs ; son résolveur applique le schéma partagé avant l’envoi ; isDirty dit si quelque chose a changé.", "scope": "1-245", "focus": "21-42"}, {"title": "Hydrater le formulaire depuis le serveur", "body": "reset(...) remplit les champs avec le profil enregistré : le point de départ vient du serveur, pas d’un état inventé par le client.", "scope": "1-245", "focus": "44-60"}, {"title": "Réinjecter les erreurs du serveur", "body": "Les fieldErrors renvoyées par l’action rejoignent React Hook Form par setError : sous les champs, comme les siennes.", "scope": "1-245", "focus": "62-76"}, {"title": "Se resynchroniser après un succès", "body": "Le composant relit le profil et la session, puis repart d’où l’on venait : l’interface ne garde pas une vérité périmée.", "scope": "1-245", "focus": "78-90"}, {"title": "Afficher le cycle de l’action", "body": "Le message d’erreur ou de succès vient de l’état renvoyé par le serveur.", "scope": "1-245", "focus": "133-143"}, {"title": "Le form valide, puis appelle formAction", "body": "handleSubmit arrête l’envoi natif et valide ; formAction, la server action, n’est relancée que si les valeurs respectent le schéma.", "scope": "1-245", "focus": "145-155"}, {"title": "Une ligne par champ", "body": "Chaque champ passe par FormRow : libellé relié, erreur sous le champ, attributs d’accessibilité. Chaque élément de saisie porte le name que FormData transporte.", "scope": "1-245", "focus": "157-212"}]'
 />
 
-Le bouton « Enregistrer », lui, est un petit composant à part, `SubmitButton`, au-dessus du formulaire : `useFormStatus` lui dit si l’envoi est en cours, sans que le formulaire ait à le lui transmettre.
+Le bouton « Enregistrer » suit l’envoi par `isPending`, la troisième valeur de `useActionState`. `useFormStatus` ne conviendrait pas ici : il suit l’envoi natif du `<form>`, alors que l’action est relancée par `startTransition`, après la validation.
 
 Cette lecture montre que le client n’est pas « allégé » au point de devenir vide.
 
diff --git a/apps/web/src/features/admin/users/forms/update-me/UpdateMeForm.tsx b/apps/web/src/features/admin/users/forms/update-me/UpdateMeForm.tsx
index 0a12d53..0bf479f 100644
--- a/apps/web/src/features/admin/users/forms/update-me/UpdateMeForm.tsx
+++ b/apps/web/src/features/admin/users/forms/update-me/UpdateMeForm.tsx
@@ -1,14 +1,18 @@
 "use client";
 
-import { JSX, useEffect, useMemo } from "react";
-import { useActionState } from "react";
+import { JSX, startTransition, useActionState, useEffect } from "react";
 import { useForm } from "react-hook-form";
-import { useFormStatus } from "react-dom";
+import { zodResolver } from "@hookform/resolvers/zod";
 import { useRouter, useSearchParams } from "next/navigation";
 import Link from "next/link";
 import { ArrowLeft } from "lucide-react";
 
 import { trpc } from "#core/trpc/trpcClient.ts";
+import { FormRow } from "#components/ui/FormRow.tsx";
+import {
+  updateMeFormSchema,
+  type UpdateMeFormValues,
+} from "@akfc/contracts/forms/updateMeForm.schema.ts";
 import { useSessionStore } from "#lib/stores/useSessionStore.ts";
 import { AvatarUploader } from "#features/avatar/AvatarUploader.tsx";
 import { BlankConsentFormCard } from "#features/image-consent/BlankConsentFormCard.tsx";
@@ -16,24 +20,11 @@ import { AskGuardianBirthDate } from "#features/image-consent/AskGuardianBirthDa
 import { updateMeFormAction } from "./updateMeForm.action";
 import {
   initialUpdateMeFormState,
+  type UpdateMeField,
   type UpdateMeFormState,
-  type UpdateMeFormValues,
 } from "./updateMeForm.types";
 
-function SubmitButton(props: { disabled?: boolean }): JSX.Element {
-  const { pending } = useFormStatus();
-
-  return (
-    <button
-      type="submit"
-      // Couleurs du thème : en mode sombre, un bouton noir disparaissait sur le fond de la page.
-      className="rounded bg-primary px-4 py-2 font-medium text-primary-foreground hover:bg-primary/90 disabled:opacity-50"
-      disabled={pending || props.disabled}
-    >
-      {pending ? "Enregistrement..." : "Enregistrer"}
-    </button>
-  );
-}
+const fieldClass = "border rounded px-3 py-2";
 
 /** Destination de retour selon le contexte d'appel (?from=). */
 function resolveBackHref(from: string | null): { href: string; label: string } {
@@ -43,10 +34,31 @@ function resolveBackHref(from: string | null): { href: string; label: string } {
   return { href: "/profil", label: "Retour au profil" };
 }
 
+/**
+ * « Mon profil » du membre connecté : le modèle hybride, React Hook Form + `useActionState` + la
+ * server action `updateMeFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React, puis remplies avec le profil chargé (`reset`). Le composant lit `formState` (`isDirty` :
+ *   le bouton ne s'active qu'après une modification) : d'où `"use no memo"`.
+ * - **Les règles** viennent du schéma partagé `updateMeFormSchema` (packages/contracts), que la
+ *   server action applique aussi ; le type des valeurs en est tiré (`UpdateMeFormValues`).
+ * - **Les champs** passent par `FormRow` (libellé relié, aide, erreur, attributs d'accessibilité) ;
+ *   chaque élément de saisie porte le `name` que `FormData` transporte jusqu'à la server action.
+ *   L'avatar a son propre flux (`AvatarUploader`), hors de l'envoi.
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
+ *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
+ *   (`startTransition`). Réussite → la session est relue, puis retour à la page d'origine.
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
+ *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
+ *
+ * La date de naissance vérifiée par un instructeur, ou celle d'un mineur, n'est pas modifiable ici.
+ */
 export default function UpdateMeForm(): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas. Mémorisé, le rendu ne se relançait pas à la frappe : isDirty
-  // restait faux et le bouton « Enregistrer » ne s'activait jamais.
+  // Hors du React Compiler. Ce composant lit `form.formState` (`isDirty`), un objet espion : React
+  // Hook Form le modifie en place, et le lire y abonne le composant. Le compilateur suppose
+  // l'inverse (un changement crée un nouvel objet, une lecture ne fait rien) : mémorisé, le rendu
+  // ne se relançait pas à la frappe, `isDirty` restait faux et le bouton ne s'activait jamais.
   "use no memo";
   const router = useRouter();
   const searchParams = useSearchParams();
@@ -57,18 +69,13 @@ export default function UpdateMeForm(): JSX.Element {
   const birthDateLock = trpc.imageConsent.onlineState.useQuery().data?.birthDateLock ?? null;
   const birthDateLocked = birthDateLock !== null;
 
-  const [state, formAction] = useActionState<UpdateMeFormState, FormData>(
+  const [state, formAction, isPending] = useActionState<UpdateMeFormState, FormData>(
     updateMeFormAction,
     initialUpdateMeFormState,
   );
 
-  const {
-    register,
-    reset,
-    setError,
-    clearErrors,
-    formState: { errors, isDirty },
-  } = useForm<UpdateMeFormValues>({
+  const form = useForm<UpdateMeFormValues>({
+    resolver: zodResolver(updateMeFormSchema),
     defaultValues: {
       firstName: "",
       lastName: "",
@@ -82,6 +89,13 @@ export default function UpdateMeForm(): JSX.Element {
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
+  // `isDirty` : lire cette propriété y abonne le composant.
+  const {
+    reset,
+    setError,
+    clearErrors,
+    formState: { isDirty },
+  } = form;
 
   useEffect(() => {
     if (!profileQuery.data) return;
@@ -111,19 +125,10 @@ export default function UpdateMeForm(): JSX.Element {
     if (!state.fieldErrors) return;
 
     clearErrors();
-
-    const fe = state.fieldErrors;
-
-    if (fe.firstName)
-      setError("firstName", { type: "server", message: fe.firstName });
-    if (fe.lastName)
-      setError("lastName", { type: "server", message: fe.lastName });
-    if (fe.pseudo) setError("pseudo", { type: "server", message: fe.pseudo });
-    if (fe.aboutMe)
-      setError("aboutMe", { type: "server", message: fe.aboutMe });
-    if (fe.phone) setError("phone", { type: "server", message: fe.phone });
-    if (fe.birthDate)
-      setError("birthDate", { type: "server", message: fe.birthDate });
+    // Les erreurs de champ renvoyées par le serveur se rangent sous les champs, comme les locales.
+    for (const [field, message] of Object.entries(state.fieldErrors)) {
+      if (message) setError(field as UpdateMeField, { type: "server", message });
+    }
   }, [state, setError, clearErrors]);
 
   useEffect(() => {
@@ -144,9 +149,7 @@ export default function UpdateMeForm(): JSX.Element {
   const loadError = profileQuery.error;
   const isFirstLogin = useSessionStore((s) => s.session?.user?.isFirstLogin ?? false);
 
-  const canSubmit = useMemo(() => {
-    return !loading && !loadError && isDirty;
-  }, [loading, loadError, isDirty]);
+  const canSubmit = !loading && !loadError && isDirty;
 
   return (
     <section className="space-y-4">
@@ -195,93 +198,74 @@ export default function UpdateMeForm(): JSX.Element {
         </div>
       )}
 
-      <form action={formAction} className="max-w-xl space-y-4">
+      <form
+        action={formAction}
+        onSubmit={(e) => {
+          // Lu tout de suite, tant que l'évènement est disponible.
+          const formData = new FormData(e.currentTarget);
+          // handleSubmit arrête l'envoi natif, valide, et ne relance l'action que si tout est valide.
+          void form.handleSubmit(() => startTransition(() => formAction(formData)))(e);
+        }}
+        noValidate
+        className="max-w-xl space-y-4"
+      >
         <div className="grid gap-2">
-          <label className="grid gap-1">
-            <span className="text-sm">Prénom</span>
-            <input
-              className="border rounded px-3 py-2"
-              {...register("firstName")}
-            />
-            {errors.firstName?.message && (
-              <span className="text-xs text-destructive">
-                {errors.firstName.message}
-              </span>
+          <FormRow
+            control={form.control}
+            name="firstName"
+            label="Prénom"
+            renderField={(field, a11y) => <input {...a11y} {...field} className={fieldClass} />}
+          />
+
+          <FormRow
+            control={form.control}
+            name="lastName"
+            label="Nom"
+            renderField={(field, a11y) => <input {...a11y} {...field} className={fieldClass} />}
+          />
+
+          <FormRow
+            control={form.control}
+            name="pseudo"
+            label="Pseudo"
+            renderField={(field, a11y) => <input {...a11y} {...field} className={fieldClass} />}
+          />
+
+          <FormRow
+            control={form.control}
+            name="phone"
+            data-tour="profil.form.phone"
+            label="Téléphone"
+            renderField={(field, a11y) => <input {...a11y} {...field} className={fieldClass} />}
+          />
+
+          <FormRow
+            control={form.control}
+            name="birthDate"
+            label="Date de naissance"
+            description={
+              birthDateLock === "CLUB"
+                ? "Renseignée par le club : pour la corriger, adressez-vous à un instructeur."
+                : undefined
+            }
+            renderField={(field, a11y) => (
+              <input
+                {...a11y}
+                {...field}
+                type="date"
+                disabled={birthDateLocked}
+                className={`${fieldClass} disabled:bg-muted disabled:text-muted-foreground`}
+              />
             )}
-          </label>
-
-          <label className="grid gap-1">
-            <span className="text-sm">Nom</span>
-            <input
-              className="border rounded px-3 py-2"
-              {...register("lastName")}
-            />
-            {errors.lastName?.message && (
-              <span className="text-xs text-destructive">
-                {errors.lastName.message}
-              </span>
-            )}
-          </label>
-
-          <label className="grid gap-1">
-            <span className="text-sm">Pseudo</span>
-            <input
-              className="border rounded px-3 py-2"
-              {...register("pseudo")}
-            />
-            {errors.pseudo?.message && (
-              <span className="text-xs text-destructive">
-                {errors.pseudo.message}
-              </span>
-            )}
-          </label>
-
-          <label className="grid gap-1" data-tour="profil.form.phone">
-            <span className="text-sm">Téléphone</span>
-            <input
-              className="border rounded px-3 py-2"
-              {...register("phone")}
-            />
-            {errors.phone?.message && (
-              <span className="text-xs text-destructive">
-                {errors.phone.message}
-              </span>
-            )}
-          </label>
-
-          <label className="grid gap-1">
-            <span className="text-sm">Date de naissance</span>
-            <input
-              type="date"
-              className="border rounded px-3 py-2 disabled:bg-muted disabled:text-muted-foreground"
-              disabled={birthDateLocked}
-              {...register("birthDate")}
-            />
-            {birthDateLock === "CLUB" && (
-              <span className="text-xs text-muted-foreground">
-                Renseignée par le club : pour la corriger, adressez-vous à un instructeur.
-              </span>
-            )}
-            {errors.birthDate?.message && (
-              <span className="text-xs text-destructive">
-                {errors.birthDate.message}
-              </span>
-            )}
-          </label>
+          />
           {birthDateLock === "GUARDIAN" && <AskGuardianBirthDate hasDate={Boolean(profileQuery.data?.birthDate)} />}
 
-          <label className="grid gap-1">
-            <span className="text-sm">À propos</span>
-            <textarea
-              className="min-h-24 border rounded px-3 py-2"
-              {...register("aboutMe")}
-            />
-            {errors.aboutMe?.message && (
-              <span className="text-xs text-destructive">
-                {errors.aboutMe.message}
-              </span>
-            )}
-          </label>
+          <FormRow
+            control={form.control}
+            name="aboutMe"
+            label="À propos"
+            renderField={(field, a11y) => <textarea {...a11y} {...field} className={`min-h-24 ${fieldClass}`} />}
+          />
 
           <div className="grid gap-2" data-tour="profil.form.avatar">
             <span className="text-sm">Photo de profil</span>
@@ -294,7 +278,14 @@ export default function UpdateMeForm(): JSX.Element {
         {/* Le bouton juste sous les champs : placé après la carte du formulaire de droit à l'image,
             il passait inaperçu. */}
         <div className="flex items-center gap-3" data-tour="profil.form.submit">
-          <SubmitButton disabled={!canSubmit} />
+          <button
+            type="submit"
+            // Couleurs du thème : en mode sombre, un bouton noir disparaissait sur le fond de la page.
+            className="rounded bg-primary px-4 py-2 font-medium text-primary-foreground hover:bg-primary/90 disabled:opacity-50"
+            disabled={isPending || !canSubmit}
+          >
+            {isPending ? "Enregistrement..." : "Enregistrer"}
+          </button>
           {!isDirty && (
             <span className="text-xs text-muted-foreground">
               Modifiez un champ pour pouvoir enregistrer.
diff --git a/apps/web/src/features/admin/users/forms/update-me/updateMeForm.types.ts b/apps/web/src/features/admin/users/forms/update-me/updateMeForm.types.ts
index ded10a6..8eedfa6 100644
--- a/apps/web/src/features/admin/users/forms/update-me/updateMeForm.types.ts
+++ b/apps/web/src/features/admin/users/forms/update-me/updateMeForm.types.ts
@@ -1,19 +1,11 @@
 import type { FormActionState } from "@akfc/contracts/forms/form-action.types.ts";
+import type { UpdateMeFormValues } from "@akfc/contracts/forms/updateMeForm.schema.ts";
 
-export type UpdateMeField =
-  "firstName" | "lastName" | "pseudo" | "aboutMe" | "phone" | "birthDate";
+/** Les champs du formulaire, ceux où une erreur peut se ranger. */
+export type UpdateMeField = keyof UpdateMeFormValues;
 
 export type UpdateMeFormState = FormActionState<undefined, UpdateMeField>;
 
-export type UpdateMeFormValues = {
-  firstName: string;
-  lastName: string;
-  pseudo?: string;
-  aboutMe?: string;
-  phone?: string;
-  birthDate?: string;
-};
-
 /**
  * État initial du formulaire. Défini ICI (fichier de types, sans
  * "use server") et NON dans l'action : un module "use server" ne peut
diff --git a/packages/contracts/src/forms/updateMeForm.schema.ts b/packages/contracts/src/forms/updateMeForm.schema.ts
index 057abbe..9a2a694 100644
--- a/packages/contracts/src/forms/updateMeForm.schema.ts
+++ b/packages/contracts/src/forms/updateMeForm.schema.ts
@@ -1,37 +1,29 @@
 import { z } from "zod";
 
-// 🧩 1. Schéma de validation Zod
+/**
+ * Le profil du membre connecté (« Mon profil ») : SOURCE UNIQUE de la règle, importée par la
+ * server action `updateMeFormAction` et par le formulaire lui-même.
+ *
+ * L'avatar n'en fait pas partie : il suit un flux autonome (AvatarUploader → avatar.register →
+ * User.avatar), indépendant de l'envoi du formulaire. User.avatar stocke une clé de stockage, pas
+ * une URL.
+ */
 export const updateMeFormSchema = z.object({
-  firstName: z
-    .string()
-    .min(1, "Le prénom doit avoir au moins 1 caractère"),
-  
-  lastName: z
-    .string()
-    .min(2, "Le nom de famille doit avoir au moins 2 caractères"),
-  // email: z.string().refine((value) => {
-  //   // Regular expression to validate email format
-  //   return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(value);
-  // }, 'Veuillez fournir une adresse e-mail valide'),
-  
-  pseudo: z
-    .string()
-    .min(2)
-    .optional()
-    .or(z.literal('')),
+  firstName: z.string().trim().min(1, "Le prénom doit avoir au moins 1 caractère"),
 
-  aboutMe: z
-    .string()
-    .max(1000)
-    .optional()
-    .or(z.literal('')),
+  lastName: z.string().trim().min(2, "Le nom de famille doit avoir au moins 2 caractères"),
+
+  pseudo: z.string().min(2).optional().or(z.literal("")),
+
+  aboutMe: z.string().max(1000).optional().or(z.literal("")),
 
   phone: z
     .string()
     .optional()
     .refine((val) => {
       if (!val) return true;
-      const cleaned = val.replace(/\D/g, ""); // supprime espaces, tirets, etc.
+      // Espaces, tirets, points : seuls les chiffres comptent.
+      const cleaned = val.replace(/\D/g, "");
       return /^0[1-9]\d{8}$/.test(cleaned);
     }, "Le numéro de téléphone doit être valide (ex: 0XXXXXXXXX)"),
 
@@ -42,12 +34,7 @@ export const updateMeFormSchema = z.object({
       if (!val) return true;
       return !Number.isNaN(Date.parse(val));
     }, "Date de naissance invalide"),
-
-  // NB : l'avatar n'est PLUS géré par ce formulaire. Il suit un flux
-  // AUTONOME (AvatarUploader → avatar.register → User.avatar), indépendant
-  // du submit. Le retirer d'ici évite une double écriture et la validation
-  // "URL invalide" (User.avatar stocke une clé de stockage, pas une URL).
 });
 
-// 🧩 2. Type de données Zod
-export type FormValues = z.infer<typeof updateMeFormSchema>;
+/** Les valeurs du formulaire du profil. */
+export type UpdateMeFormValues = z.infer<typeof updateMeFormSchema>;
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-36.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-36.err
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
UpdateMeForm aligné sur le modèle hybride complet

- Résolveur Zod, handleSubmit + startTransition, noValidate, lignes FormRow ; bouton sur
  isPending.
- Schéma nettoyé, type UpdateMeFormValues exporté ; JSDoc ; doc recalée.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"