#!/usr/bin/env bash
# apply-29-formrow-mots-de-passe.sh
# Les trois formulaires de mot de passe (oublié, réinitialisation, changement ; modèle hybride) sur
# FormRow ; les server actions restent.
#   - PasswordField (libellé + champ + erreur) devient PasswordInput : le champ seul, avec son
#     bouton œil ; le libellé, l'aide et l'erreur sont ceux de FormRow. La connexion l'utilise
#     aussi, au lieu de sa propre copie du champ et du bouton œil ;
#   - plus de lecture de formState : plus de "use no memo" dans ces formulaires ;
#   - types tirés des schémas, écrits une fois dans packages/contracts (RequestPasswordResetInput,
#     ResetPasswordFormValues, ChangePasswordFormValues) ; les types recopiés à la main
#     disparaissent ; les champs (…Field) en sont déduits ; JSDoc sur le plan commun.
#
# Prérequis : apply-28 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if [ -f apps/web/src/features/auth/PasswordInput.tsx ]; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'labelSrOnly' apps/web/src/features/auth/login/LoginForm.tsx || { echo "✖ lance d'abord apply-28-formrow-login.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/auth/PasswordField.tsx b/apps/web/src/features/auth/PasswordField.tsx
deleted file mode 100644
index 6874a16..0000000
--- a/apps/web/src/features/auth/PasswordField.tsx
+++ /dev/null
@@ -1,48 +0,0 @@
-"use client";
-
-import {
-  forwardRef,
-  useState,
-  type InputHTMLAttributes,
-} from "react";
-import { Eye, EyeOff } from "lucide-react";
-
-type Props = InputHTMLAttributes<HTMLInputElement> & {
-  label: string;
-  error?: string;
-};
-
-/**
- * Champ mot de passe masqué (type password) avec toggle œil (afficher/masquer).
- * Flexible : accepte react-hook-form (spread de register, ref forwardé) OU un
- * usage contrôlé (value/onChange). Style aligné sur les formulaires du site.
- */
-export const PasswordField = forwardRef<HTMLInputElement, Props>(
-  function PasswordField({ label, error, className, ...inputProps }, ref) {
-    const [show, setShow] = useState(false);
-    return (
-      <label className="grid gap-1">
-        <span className="text-sm">{label}</span>
-        <div className="relative">
-          <input
-            ref={ref}
-            type={show ? "text" : "password"}
-            className={`w-full rounded border px-3 py-2 pr-10 ${className ?? ""}`}
-            {...inputProps}
-          />
-          <button
-            type="button"
-            tabIndex={-1}
-            onClick={() => setShow((s) => !s)}
-            aria-label={show ? "Masquer le mot de passe" : "Afficher le mot de passe"}
-            aria-pressed={show}
-            className="absolute inset-y-0 right-0 flex items-center px-3 text-muted-foreground transition-colors hover:text-foreground"
-          >
-            {show ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
-          </button>
-        </div>
-        {error && <span className="text-xs text-destructive">{error}</span>}
-      </label>
-    );
-  },
-);
diff --git a/apps/web/src/features/auth/PasswordInput.tsx b/apps/web/src/features/auth/PasswordInput.tsx
new file mode 100644
index 0000000..ee12d93
--- /dev/null
+++ b/apps/web/src/features/auth/PasswordInput.tsx
@@ -0,0 +1,40 @@
+"use client";
+
+import { useState, type ComponentProps, type JSX } from "react";
+import { Eye, EyeOff } from "lucide-react";
+
+import { cn } from "#lib/utils/utils.ts";
+
+/**
+ * Un champ de mot de passe, masqué, avec son bouton œil (afficher / masquer).
+ *
+ * Le champ seul : le libellé, l'aide et l'erreur sont ceux de la ligne (`FormRow`). Il reçoit tout
+ * ce qu'un `<input>` accepte (`name`, `value`, `onChange`, `ref`… et les attributs `a11y` de la
+ * ligne), et les pose sur l'élément de saisie. `className` complète ses classes : une classe de
+ * même rôle (une marge intérieure, un fond) remplace la sienne.
+ *
+ * Le bouton œil sort de l'ordre de tabulation (`tabIndex={-1}`) : on passe du champ au suivant
+ * sans s'y arrêter ; il dit son état aux lecteurs d'écran (`aria-pressed`).
+ */
+export function PasswordInput({ className, ...inputProps }: ComponentProps<"input">): JSX.Element {
+  const [show, setShow] = useState(false);
+  return (
+    <div className="relative">
+      <input
+        {...inputProps}
+        type={show ? "text" : "password"}
+        className={cn("w-full rounded border px-3 py-2 pr-10", className)}
+      />
+      <button
+        type="button"
+        tabIndex={-1}
+        onClick={() => setShow((s) => !s)}
+        aria-label={show ? "Masquer le mot de passe" : "Afficher le mot de passe"}
+        aria-pressed={show}
+        className="absolute inset-y-0 right-0 flex items-center px-3 text-muted-foreground transition-colors hover:text-foreground"
+      >
+        {show ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
+      </button>
+    </div>
+  );
+}
diff --git a/apps/web/src/features/auth/change-password/ChangePasswordForm.tsx b/apps/web/src/features/auth/change-password/ChangePasswordForm.tsx
index 5a866b0..2c459cf 100644
--- a/apps/web/src/features/auth/change-password/ChangePasswordForm.tsx
+++ b/apps/web/src/features/auth/change-password/ChangePasswordForm.tsx
@@ -4,26 +4,43 @@ import { startTransition, useActionState, useEffect, type JSX } from "react";
 import { useForm } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 
-import { changePasswordFormSchema } from "@akfc/contracts/auth/auth.schema.ts";
-import { PasswordField } from "#features/auth/PasswordField.tsx";
+import {
+  changePasswordFormSchema,
+  type ChangePasswordFormValues,
+} from "@akfc/contracts/auth/auth.schema.ts";
+import { FormRow } from "#components/ui/FormRow.tsx";
+import { PasswordInput } from "#features/auth/PasswordInput.tsx";
 import { changePasswordFormAction } from "#features/auth/change-password/changePasswordForm.action.ts";
 import {
   initialChangePasswordFormState,
+  type ChangePasswordField,
   type ChangePasswordFormState,
-  type ChangePasswordFormValues,
 } from "#features/auth/change-password/changePasswordForm.types.ts";
 
 /**
- * Changement de mot de passe (membre connecté, page profil), sur le modèle hybride :
- *   - React Hook Form et le schéma partagé (confirmation comprise) préviennent les erreurs ;
- *   - useActionState relie le formulaire à la server action et suit l'envoi ;
- *   - la server action revalide et appelle le service, qui vérifie le mot de passe ACTUEL.
- * Succès → les autres appareils sont déconnectés ; la session en cours est conservée.
+ * Changement de mot de passe (membre connecté, page profil) : le modèle hybride, React Hook Form +
+ * `useActionState` + la server action `changePasswordFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
+ *   champ, et les erreurs de champ renvoyées par le serveur y sont rangées par `setError`. Il n'a
+ *   donc pas besoin de `"use no memo"`.
+ * - **Les règles** viennent du schéma partagé `changePasswordFormSchema` (packages/contracts) :
+ *   l'entrée de la procédure plus la confirmation. La server action le revalide, puis appelle le
+ *   service, qui vérifie le mot de passe ACTUEL.
+ * - **Les champs** passent par `FormRow` (libellé relié, erreur, attributs d'accessibilité) ; le
+ *   champ lui-même est un `PasswordInput`, avec son bouton œil. Chacun porte le `name` que
+ *   `FormData` transporte jusqu'à la server action.
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
+ *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
+ *   (`startTransition`).
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
+ *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
+ *
+ * Succès → les champs se vident, les autres appareils sont déconnectés ; la session en cours est
+ * conservée.
  */
 export default function ChangePasswordForm(): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus les erreurs.
-  "use no memo";
   const [state, formAction, isPending] = useActionState<ChangePasswordFormState, FormData>(
     changePasswordFormAction,
     initialChangePasswordFormState,
@@ -36,7 +53,7 @@ export default function ChangePasswordForm(): JSX.Element {
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-  const { register, reset, setError, formState } = form;
+  const { reset, setError } = form;
 
   // Réussite : les champs se vident. Refus du serveur : chaque erreur se range sous son champ.
   useEffect(() => {
@@ -46,7 +63,7 @@ export default function ChangePasswordForm(): JSX.Element {
     }
     if (state.status !== "error" || !state.fieldErrors) return;
     for (const [field, message] of Object.entries(state.fieldErrors)) {
-      if (message) setError(field as keyof ChangePasswordFormValues, { type: "server", message });
+      if (message) setError(field as ChangePasswordField, { type: "server", message });
     }
   }, [state, reset, setError]);
 
@@ -77,23 +94,29 @@ export default function ChangePasswordForm(): JSX.Element {
       )}
 
       <div className="grid gap-2">
-        <PasswordField
+        <FormRow
+          control={form.control}
+          name="currentPassword"
           label="Mot de passe actuel"
-          autoComplete="current-password"
-          error={formState.errors.currentPassword?.message}
-          {...register("currentPassword")}
+          renderField={(field, a11y) => (
+            <PasswordInput {...a11y} {...field} autoComplete="current-password" />
+          )}
         />
-        <PasswordField
+        <FormRow
+          control={form.control}
+          name="newPassword"
           label="Nouveau mot de passe"
-          autoComplete="new-password"
-          error={formState.errors.newPassword?.message}
-          {...register("newPassword")}
+          renderField={(field, a11y) => (
+            <PasswordInput {...a11y} {...field} autoComplete="new-password" />
+          )}
         />
-        <PasswordField
+        <FormRow
+          control={form.control}
+          name="confirmPassword"
           label="Confirmer le nouveau mot de passe"
-          autoComplete="new-password"
-          error={formState.errors.confirmPassword?.message}
-          {...register("confirmPassword")}
+          renderField={(field, a11y) => (
+            <PasswordInput {...a11y} {...field} autoComplete="new-password" />
+          )}
         />
       </div>
 
diff --git a/apps/web/src/features/auth/change-password/changePasswordForm.types.ts b/apps/web/src/features/auth/change-password/changePasswordForm.types.ts
index ed9b604..cebed03 100644
--- a/apps/web/src/features/auth/change-password/changePasswordForm.types.ts
+++ b/apps/web/src/features/auth/change-password/changePasswordForm.types.ts
@@ -1,15 +1,11 @@
 import type { FormActionState } from "@akfc/contracts/forms/form-action.types.ts";
+import type { ChangePasswordFormValues } from "@akfc/contracts/auth/auth.schema.ts";
 
-export type ChangePasswordField = "currentPassword" | "newPassword" | "confirmPassword";
+/** Les champs du formulaire, ceux où une erreur peut se ranger. */
+export type ChangePasswordField = keyof ChangePasswordFormValues;
 
 export type ChangePasswordFormState = FormActionState<undefined, ChangePasswordField>;
 
-export type ChangePasswordFormValues = {
-  currentPassword: string;
-  newPassword: string;
-  confirmPassword: string;
-};
-
 /**
  * État initial du formulaire. Défini ICI (fichier de types, sans "use server") et NON dans
  * l'action : un module "use server" ne peut exporter que des fonctions async.
diff --git a/apps/web/src/features/auth/forgot-password/ForgotPasswordForm.tsx b/apps/web/src/features/auth/forgot-password/ForgotPasswordForm.tsx
index 0e7bc36..dc66f9a 100644
--- a/apps/web/src/features/auth/forgot-password/ForgotPasswordForm.tsx
+++ b/apps/web/src/features/auth/forgot-password/ForgotPasswordForm.tsx
@@ -4,31 +4,44 @@ import { JSX, startTransition, useActionState, useEffect } from "react";
 import { useForm } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 
-import { requestPasswordResetSchema } from "@akfc/contracts/auth/auth.schema.ts";
+import {
+  requestPasswordResetSchema,
+  type RequestPasswordResetInput,
+} from "@akfc/contracts/auth/auth.schema.ts";
+import { FormRow } from "#components/ui/FormRow.tsx";
 import { requestPasswordResetFormAction } from "#features/auth/forgot-password/requestPasswordResetForm.action.ts";
 import {
   initialRequestPasswordResetFormState,
   type RequestPasswordResetFormState,
-  type RequestPasswordResetFormValues,
 } from "#features/auth/forgot-password/requestPasswordResetForm.types.ts";
 
 /**
- * Formulaire « Mot de passe oublié », sur le modèle hybride :
- *   - React Hook Form et le schéma partagé préviennent l'erreur sous le champ (confort) ;
- *   - useActionState relie le formulaire à la server action et suit l'envoi ;
- *   - la server action revalide avec le même schéma et appelle le service (vérité).
- * Sans JavaScript, le <form> s'envoie quand même à l'action : le serveur valide seul.
+ * Formulaire « Mot de passe oublié » : le modèle hybride, React Hook Form + `useActionState` + la
+ * server action `requestPasswordResetFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant ne lit pas `formState` : la ligne (`FormRow`) s'abonne elle-même à son
+ *   champ, et une erreur de champ renvoyée par le serveur y est rangée par `setError`. Il n'a donc
+ *   pas besoin de `"use no memo"`.
+ * - **Les règles** viennent du schéma partagé `requestPasswordResetSchema` (packages/contracts),
+ *   que la server action revalide avant d'appeler le service, qui fait foi. Le type des valeurs est
+ *   l'entrée de la demande (`RequestPasswordResetInput`).
+ * - **Le champ** passe par `FormRow` (libellé relié, erreur, attributs d'accessibilité) ; il porte
+ *   le `name` que `FormData` transporte jusqu'à la server action.
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
+ *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
+ *   (`startTransition`). Sans JavaScript, le `<form>` s'envoie quand même à l'action : le serveur
+ *   valide seul.
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
+ *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
  */
 export function ForgotPasswordForm(): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus les erreurs.
-  "use no memo";
   const [state, formAction, isPending] = useActionState<RequestPasswordResetFormState, FormData>(
     requestPasswordResetFormAction,
     initialRequestPasswordResetFormState,
   );
 
-  const form = useForm<RequestPasswordResetFormValues>({
+  const form = useForm<RequestPasswordResetInput>({
     resolver: zodResolver(requestPasswordResetSchema),
     defaultValues: { email: "" },
     // Erreurs au premier envoi, puis corrigées à la frappe ; pas en quittant le champ (onBlur) :
@@ -36,7 +49,7 @@ export function ForgotPasswordForm(): JSX.Element {
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-  const { register, setError, formState } = form;
+  const { setError } = form;
 
   // Une erreur de champ renvoyée par le serveur se range sous le champ, comme une erreur locale.
   useEffect(() => {
@@ -45,7 +58,6 @@ export function ForgotPasswordForm(): JSX.Element {
     }
   }, [state, setError]);
 
-  const emailError = formState.errors.email?.message;
   const otherError = state.status === "error" && !state.fieldErrors ? state.error : null;
 
   return (
@@ -61,23 +73,22 @@ export function ForgotPasswordForm(): JSX.Element {
         noValidate
         className="space-y-4"
       >
-        <label className="grid gap-1" data-tour="auth.forgot.email">
-          <span className="text-sm">Email</span>
-          <input
-            type="email"
-            autoComplete="email"
-            className="border rounded px-3 py-2"
-            placeholder="toi@exemple.com"
-            aria-invalid={emailError ? true : undefined}
-            aria-describedby={emailError ? "forgot-email-error" : undefined}
-            {...register("email")}
-          />
-          {emailError && (
-            <span id="forgot-email-error" className="text-sm text-destructive">
-              {emailError}
-            </span>
+        <FormRow
+          control={form.control}
+          name="email"
+          label="Email"
+          renderField={(field, a11y) => (
+            <input
+              {...a11y}
+              {...field}
+              type="email"
+              autoComplete="email"
+              data-tour="auth.forgot.email"
+              className="border rounded px-3 py-2"
+              placeholder="toi@exemple.com"
+            />
           )}
-        </label>
+        />
 
         <button
           type="submit"
diff --git a/apps/web/src/features/auth/forgot-password/requestPasswordResetForm.types.ts b/apps/web/src/features/auth/forgot-password/requestPasswordResetForm.types.ts
index 429d7e9..d20c48f 100644
--- a/apps/web/src/features/auth/forgot-password/requestPasswordResetForm.types.ts
+++ b/apps/web/src/features/auth/forgot-password/requestPasswordResetForm.types.ts
@@ -1,13 +1,11 @@
 import type { FormActionState } from "@akfc/contracts/forms/form-action.types.ts";
+import type { RequestPasswordResetInput } from "@akfc/contracts/auth/auth.schema.ts";
 
-export type RequestPasswordResetField = "email";
+/** Les champs du formulaire : ceux de l'entrée de la demande, sans transformation. */
+export type RequestPasswordResetField = keyof RequestPasswordResetInput;
 
 export type RequestPasswordResetFormState = FormActionState<undefined, RequestPasswordResetField>;
 
-export type RequestPasswordResetFormValues = {
-  email: string;
-};
-
 /**
  * État initial du formulaire. Défini ICI (fichier de types, sans "use server") et NON dans
  * l'action : un module "use server" ne peut exporter que des fonctions async.
diff --git a/apps/web/src/features/auth/login/LoginForm.tsx b/apps/web/src/features/auth/login/LoginForm.tsx
index 606f5d9..ec28217 100644
--- a/apps/web/src/features/auth/login/LoginForm.tsx
+++ b/apps/web/src/features/auth/login/LoginForm.tsx
@@ -3,7 +3,6 @@
 import { JSX, startTransition, useActionState, useEffect, useState, useSyncExternalStore } from "react";
 import { useRouter } from "next/navigation";
 import Link from "next/link";
-import { Eye, EyeOff } from "lucide-react";
 import { useForm } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 
@@ -11,6 +10,7 @@ import { trpcClient } from "#core/trpc/trpcClient.ts";
 import { useSessionStore } from "#lib/stores/useSessionStore.ts";
 import { loginSchema, type LoginInput } from "@akfc/contracts/auth/auth.schema.ts";
 import { FormRow } from "#components/ui/FormRow.tsx";
+import { PasswordInput } from "#features/auth/PasswordInput.tsx";
 import { loginFormAction } from "#features/auth/login/loginForm.action.ts";
 import {
   initialLoginFormState,
@@ -53,7 +53,6 @@ import {
  * chevauchaient. Plus étroits jusqu'à 2xl.
  */
 export default function LoginForm({ compact = false }: { compact?: boolean } = {}): JSX.Element {
-  const [showPassword, setShowPassword] = useState(false);
   const [sessionError, setSessionError] = useState<string | null>(null);
   // L'adresse retenue lors d'une connexion précédente. Le serveur n'a pas accès au navigateur : il
   // rend « rien », et le client relit après l'hydratation (useSyncExternalStore), sans écart entre
@@ -153,27 +152,14 @@ export default function LoginForm({ compact = false }: { compact?: boolean } = {
           label="Mot de passe"
           labelSrOnly
           renderField={(field, a11y) => (
-            <div className="relative">
-              <input
-                {...a11y}
-                {...field}
-                type={showPassword ? "text" : "password"}
-                data-tour="auth.login.password"
-                placeholder="Mot de passe"
-                autoComplete="current-password"
-                className={`border rounded bg-card px-2 py-1 pr-9 ${compact ? "w-40 2xl:w-auto" : ""}`}
-              />
-              <button
-                type="button"
-                tabIndex={-1}
-                onClick={() => setShowPassword((v) => !v)}
-                aria-label={showPassword ? "Masquer le mot de passe" : "Afficher le mot de passe"}
-                aria-pressed={showPassword}
-                className="absolute inset-y-0 right-0 flex items-center px-2 text-muted-foreground transition-colors hover:text-foreground"
-              >
-                {showPassword ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
-              </button>
-            </div>
+            <PasswordInput
+              {...a11y}
+              {...field}
+              data-tour="auth.login.password"
+              placeholder="Mot de passe"
+              autoComplete="current-password"
+              className={`bg-card px-2 py-1 pr-9 ${compact ? "w-40 2xl:w-auto" : ""}`}
+            />
           )}
         />
       </div>
diff --git a/apps/web/src/features/auth/reset-password/ResetPasswordForm.tsx b/apps/web/src/features/auth/reset-password/ResetPasswordForm.tsx
index 70430e7..f5d9f71 100644
--- a/apps/web/src/features/auth/reset-password/ResetPasswordForm.tsx
+++ b/apps/web/src/features/auth/reset-password/ResetPasswordForm.tsx
@@ -5,26 +5,43 @@ import { JSX, startTransition, useActionState, useEffect } from "react";
 import { useForm } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 
-import { PASSWORD_MIN_LENGTH, resetPasswordFormSchema } from "@akfc/contracts/auth/auth.schema.ts";
-import { PasswordField } from "#features/auth/PasswordField.tsx";
+import {
+  PASSWORD_MIN_LENGTH,
+  resetPasswordFormSchema,
+  type ResetPasswordFormValues,
+} from "@akfc/contracts/auth/auth.schema.ts";
+import { FormRow } from "#components/ui/FormRow.tsx";
+import { PasswordInput } from "#features/auth/PasswordInput.tsx";
 import { resetPasswordFormAction } from "#features/auth/reset-password/resetPasswordForm.action.ts";
 import {
   initialResetPasswordFormState,
+  type ResetPasswordField,
   type ResetPasswordFormState,
-  type ResetPasswordFormValues,
 } from "#features/auth/reset-password/resetPasswordForm.types.ts";
 
 /**
- * Formulaire de réinitialisation (ou de premier mot de passe, `isWelcome`), sur le modèle hybride :
- *   - React Hook Form et le schéma partagé préviennent les erreurs sous les champs ;
- *   - useActionState relie le formulaire à la server action et suit l'envoi ;
- *   - la server action revalide avec le même schéma et appelle le service, qui fait foi.
- * Le jeton du lien voyage dans un champ caché. Sans JavaScript, le formulaire s'envoie quand même.
+ * Formulaire de réinitialisation (ou de premier mot de passe, `isWelcome`) : le modèle hybride,
+ * React Hook Form + `useActionState` + la server action `resetPasswordFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
+ *   champ, et les erreurs de champ renvoyées par le serveur y sont rangées par `setError`. Il n'a
+ *   donc pas besoin de `"use no memo"`.
+ * - **Les règles** viennent du schéma partagé `resetPasswordFormSchema` (packages/contracts) :
+ *   l'entrée de la procédure plus la confirmation. La server action le revalide, puis appelle le
+ *   service, qui fait foi.
+ * - **Les champs** passent par `FormRow` (libellé relié, erreur, attributs d'accessibilité) ; le
+ *   champ lui-même est un `PasswordInput`, avec son bouton œil. Chacun porte le `name` que
+ *   `FormData` transporte jusqu'à la server action.
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
+ *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
+ *   (`startTransition`). Sans JavaScript, le formulaire s'envoie quand même.
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
+ *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
+ *
+ * Le jeton du lien voyage dans un champ caché.
  */
 export function ResetPasswordForm({ token, isWelcome }: { token: string; isWelcome: boolean }): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus les erreurs.
-  "use no memo";
   const [state, formAction, isPending] = useActionState<ResetPasswordFormState, FormData>(
     resetPasswordFormAction,
     initialResetPasswordFormState,
@@ -38,13 +55,13 @@ export function ResetPasswordForm({ token, isWelcome }: { token: string; isWelco
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-  const { register, setError, formState } = form;
+  const { setError } = form;
 
   // Les erreurs de champ renvoyées par le serveur se rangent sous les champs, comme les locales.
   useEffect(() => {
     if (state.status !== "error" || !state.fieldErrors) return;
     for (const [field, message] of Object.entries(state.fieldErrors)) {
-      if (message) setError(field as keyof ResetPasswordFormValues, { type: "server", message });
+      if (message) setError(field as ResetPasswordField, { type: "server", message });
     }
   }, [state, setError]);
 
@@ -78,21 +95,28 @@ export function ResetPasswordForm({ token, isWelcome }: { token: string; isWelco
             pour la validation, et dans ce champ caché pour l'envoi. */}
         <input type="hidden" name="token" value={token} />
 
-        <PasswordField
+        <FormRow
+          control={form.control}
+          name="newPassword"
           label="Nouveau mot de passe"
-          autoComplete="new-password"
-          placeholder={`Min. ${PASSWORD_MIN_LENGTH} caractères`}
-          disabled={disabled}
-          error={formState.errors.newPassword?.message}
-          {...register("newPassword")}
+          renderField={(field, a11y) => (
+            <PasswordInput
+              {...a11y}
+              {...field}
+              autoComplete="new-password"
+              placeholder={`Min. ${PASSWORD_MIN_LENGTH} caractères`}
+              disabled={disabled}
+            />
+          )}
         />
 
-        <PasswordField
+        <FormRow
+          control={form.control}
+          name="confirmPassword"
           label="Confirmer"
-          autoComplete="new-password"
-          disabled={disabled}
-          error={formState.errors.confirmPassword?.message}
-          {...register("confirmPassword")}
+          renderField={(field, a11y) => (
+            <PasswordInput {...a11y} {...field} autoComplete="new-password" disabled={disabled} />
+          )}
         />
 
         <button
diff --git a/apps/web/src/features/auth/reset-password/resetPasswordForm.types.ts b/apps/web/src/features/auth/reset-password/resetPasswordForm.types.ts
index b3f7d7f..d9f04bf 100644
--- a/apps/web/src/features/auth/reset-password/resetPasswordForm.types.ts
+++ b/apps/web/src/features/auth/reset-password/resetPasswordForm.types.ts
@@ -1,15 +1,11 @@
 import type { FormActionState } from "@akfc/contracts/forms/form-action.types.ts";
+import type { ResetPasswordFormValues } from "@akfc/contracts/auth/auth.schema.ts";
 
-export type ResetPasswordField = "newPassword" | "confirmPassword";
+/** Les champs saisis, ceux où une erreur peut se ranger : tous, sauf le jeton du lien (caché). */
+export type ResetPasswordField = Exclude<keyof ResetPasswordFormValues, "token">;
 
 export type ResetPasswordFormState = FormActionState<undefined, ResetPasswordField>;
 
-export type ResetPasswordFormValues = {
-  token: string;
-  newPassword: string;
-  confirmPassword: string;
-};
-
 /**
  * État initial du formulaire. Défini ICI (fichier de types, sans "use server") et NON dans
  * l'action : un module "use server" ne peut exporter que des fonctions async.
diff --git a/packages/contracts/src/auth/auth.schema.ts b/packages/contracts/src/auth/auth.schema.ts
index 597c4f6..09216f2 100644
--- a/packages/contracts/src/auth/auth.schema.ts
+++ b/packages/contracts/src/auth/auth.schema.ts
@@ -42,6 +42,8 @@ export type LoginInput = z.infer<typeof loginSchema>;
 /** Demande d'un lien de réinitialisation (« Mot de passe oublié »). */
 export const requestPasswordResetSchema = z.object({ email: emailSchema });
 
+export type RequestPasswordResetInput = z.infer<typeof requestPasswordResetSchema>;
+
 /** Réinitialisation (lien reçu par e-mail après « Mot de passe oublié »). */
 export const resetPasswordSchema = z.object({
   token: z.string().min(10),
@@ -62,6 +64,9 @@ export const resetPasswordFormSchema = resetPasswordSchema
 
 export type ResetPasswordInput = z.infer<typeof resetPasswordSchema>;
 
+/** Les valeurs du formulaire de réinitialisation : l'entrée, plus la confirmation. */
+export type ResetPasswordFormValues = z.infer<typeof resetPasswordFormSchema>;
+
 /**
  * Changement de mot de passe pour un utilisateur CONNECTÉ.
  * `currentPassword` : vérifié côté serveur (doit correspondre au hash actuel).
@@ -86,3 +91,6 @@ export const changePasswordFormSchema = changePasswordSchema
   });
 
 export type ChangePasswordInput = z.infer<typeof changePasswordSchema>;
+
+/** Les valeurs du formulaire de changement : l'entrée, plus la confirmation. */
+export type ChangePasswordFormValues = z.infer<typeof changePasswordFormSchema>;
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-29.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-29.err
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
Formulaires de mot de passe sur FormRow (modèle hybride conservé)

- PasswordField devient PasswordInput (le champ seul, bouton œil) ; la connexion l'utilise.
- Plus de "use no memo" ; types tirés des schémas (contracts) ; JSDoc sur le plan commun.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"