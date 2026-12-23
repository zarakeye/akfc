#!/usr/bin/env bash
# apply-28-formrow-login.sh
# Connexion de l'en-tête (LoginForm, modèle hybride) sur FormRow ; la server action reste.
#   - FormRow : nouvelle prop labelSrOnly, un libellé lu par les lecteurs d'écran mais masqué à
#     l'écran ; la ligne sans labelAction n'ajoute plus de <div> autour du libellé ;
#   - LoginForm : chaque champ a désormais un libellé (masqué) relié et son erreur sous lui,
#     reliée par aria-describedby ; l'en-tête reste compact ; le message commun ne garde que les
#     erreurs qui ne visent aucun champ ; plus de lecture de formState, donc plus de "use no memo" ;
#   - type des valeurs : LoginInput, l'entrée de la procédure (LoginFormValues, qui la recopiait,
#     disparaît ; LoginField = keyof LoginInput) ; doc : extrait recalé ; JSDoc sur le plan commun.
#
# Prérequis : apply-27 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q 'labelSrOnly' apps/web/src/features/auth/login/LoginForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
! grep -q 'Form.tsx' apps/web/src/features/admin/galleries/forms/UpdateGalleryForm.tsx || { echo "✖ lance d'abord apply-27-formrow-update-gallery.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/content/docs/dev/formulaires/le-modele-hybride-face-au-reel.mdx b/apps/web/content/docs/dev/formulaires/le-modele-hybride-face-au-reel.mdx
index 2e73859..4119721 100644
--- a/apps/web/content/docs/dev/formulaires/le-modele-hybride-face-au-reel.mdx
+++ b/apps/web/content/docs/dev/formulaires/le-modele-hybride-face-au-reel.mdx
@@ -462,7 +462,7 @@ Et le formulaire l’applique aussi, sans rien réécrire, par le résolveur de
   language="tsx"
   filepath="apps/web/src/features/auth/login/LoginForm.tsx"
   filename="LoginForm.tsx"
-  snippetStart="const form = useForm<LoginFormValues>({"
+  snippetStart="const form = useForm<LoginInput>({"
   snippetLines="7"
   snippetHighlight="2"
   snippetTitle="Le formulaire de connexion applique le même schéma"
diff --git a/apps/web/src/components/ui/FormRow.tsx b/apps/web/src/components/ui/FormRow.tsx
index 5762b8c..950fd07 100644
--- a/apps/web/src/components/ui/FormRow.tsx
+++ b/apps/web/src/components/ui/FormRow.tsx
@@ -68,6 +68,12 @@ export type FormRowProps<
    * `<label>` : un bouton dans un libellé serait annoncé avec lui et capterait ses clics.
    */
   labelAction?: ReactNode;
+  /**
+   * Libellé lu par les lecteurs d'écran mais masqué à l'écran (`sr-only`), pour un champ que sa
+   * mise en page explique déjà (la connexion compacte de l'en-tête). Le champ garde son nom
+   * accessible et son lien au libellé ; un placeholder ne les remplace pas.
+   */
+  labelSrOnly?: boolean;
   /** Classes de la ligne (par exemple `col-span-full`). */
   className?: string;
   /**
@@ -89,6 +95,7 @@ export function FormRow<
   label,
   description,
   labelAction,
+  labelSrOnly = false,
   className,
   renderField,
   ...controllerProps
@@ -119,18 +126,26 @@ export function FormRow<
           [description ? descriptionId : null, message ? errorId : null].filter(Boolean).join(" ") ||
           undefined;
 
+        const labelElement = (
+          <Label
+            htmlFor={id}
+            data-error={fieldState.invalid}
+            className={cn("data-[error=true]:text-destructive", labelSrOnly && "sr-only")}
+          >
+            {label}
+          </Label>
+        );
+
         return (
           <div className={cn("grid gap-1", className)}>
-            <div className="flex items-center justify-between gap-2">
-              <Label
-                htmlFor={id}
-                data-error={fieldState.invalid}
-                className="data-[error=true]:text-destructive"
-              >
-                {label}
-              </Label>
-              {labelAction}
-            </div>
+            {labelAction ? (
+              <div className="flex items-center justify-between gap-2">
+                {labelElement}
+                {labelAction}
+              </div>
+            ) : (
+              labelElement
+            )}
             {renderField(field, { id, "aria-invalid": fieldState.invalid, "aria-describedby": describedBy })}
             {description && (
               <p id={descriptionId} className="text-sm text-muted-foreground">
diff --git a/apps/web/src/features/auth/login/LoginForm.tsx b/apps/web/src/features/auth/login/LoginForm.tsx
index 15c851d..606f5d9 100644
--- a/apps/web/src/features/auth/login/LoginForm.tsx
+++ b/apps/web/src/features/auth/login/LoginForm.tsx
@@ -9,13 +9,13 @@ import { zodResolver } from "@hookform/resolvers/zod";
 
 import { trpcClient } from "#core/trpc/trpcClient.ts";
 import { useSessionStore } from "#lib/stores/useSessionStore.ts";
-import { loginSchema } from "@akfc/contracts/auth/auth.schema.ts";
+import { loginSchema, type LoginInput } from "@akfc/contracts/auth/auth.schema.ts";
+import { FormRow } from "#components/ui/FormRow.tsx";
 import { loginFormAction } from "#features/auth/login/loginForm.action.ts";
 import {
   initialLoginFormState,
   type LoginField,
   type LoginFormState,
-  type LoginFormValues,
 } from "#features/auth/login/loginForm.types.ts";
 import {
   forgetEmail,
@@ -25,23 +25,34 @@ import {
 } from "#features/auth/login/rememberedEmail.ts";
 
 /**
- * Connexion (en-tête du site), sur le modèle hybride :
- *   - React Hook Form et le schéma partagé avec la procédure auth.login préviennent les erreurs,
- *     avec les mêmes messages que le serveur ;
- *   - useActionState relie le formulaire à la server action loginFormAction, qui pose le cookie ;
- *   - une fois connecté, le formulaire relit la session (getSession) et la range dans le store ;
- *   - « Se souvenir de mon adresse » garde l'adresse dans le navigateur (rememberedEmail.ts) et la
- *     propose à la visite suivante ; décocher la case l'oublie aussitôt.
- */
-/**
+ * Connexion (en-tête du site) : le modèle hybride, React Hook Form + `useActionState` + la server
+ * action `loginFormAction`, qui pose le cookie.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
+ *   champ, et les erreurs de champ renvoyées par le serveur y sont rangées par `setError`. Il n'a
+ *   donc pas besoin de `"use no memo"`.
+ * - **Les règles** viennent du schéma partagé avec la procédure `auth.login` (`loginSchema`) : les
+ *   mêmes messages que le serveur. Le type des valeurs est l'entrée de la procédure (`LoginInput`).
+ * - **Les champs** passent par `FormRow`, avec un libellé lu par les lecteurs d'écran mais masqué
+ *   à l'écran (`labelSrOnly`) : l'en-tête reste compact, et chaque champ garde son nom accessible
+ *   et son erreur, affichée dessous et reliée à lui. Chaque élément de saisie porte le `name` du
+ *   champ, que `FormData` transporte jusqu'à la server action.
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
+ *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
+ *   (`startTransition`). Une fois connecté, le formulaire relit la session (`getSession`) et la
+ *   range dans le store.
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
+ *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
+ *
+ * « Se souvenir de mon adresse » garde l'adresse dans le navigateur (`rememberedEmail.ts`) et la
+ * propose à la visite suivante ; décocher la case l'oublie aussitôt.
+ *
  * `compact` : dans la barre de l'en-tête (≥ xl), à côté du menu. Les champs, à leur largeur
  * naturelle, ne laissaient pas assez de place au menu entre 1280 et 1536 px : ses rubriques se
  * chevauchaient. Plus étroits jusqu'à 2xl.
  */
 export default function LoginForm({ compact = false }: { compact?: boolean } = {}): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus les erreurs.
-  "use no memo";
   const [showPassword, setShowPassword] = useState(false);
   const [sessionError, setSessionError] = useState<string | null>(null);
   // L'adresse retenue lors d'une connexion précédente. Le serveur n'a pas accès au navigateur : il
@@ -58,14 +69,14 @@ export default function LoginForm({ compact = false }: { compact?: boolean } = {
     initialLoginFormState,
   );
 
-  const form = useForm<LoginFormValues>({
+  const form = useForm<LoginInput>({
     resolver: zodResolver(loginSchema),
     defaultValues: { email: "", password: "" },
     // Erreurs au premier envoi, puis corrigées à la frappe (voir le chapitre sur React Hook Form).
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-  const { register, setError, formState } = form;
+  const { setError } = form;
 
   useEffect(() => {
     if (state.status === "success") {
@@ -101,12 +112,9 @@ export default function LoginForm({ compact = false }: { compact?: boolean } = {
     else forgetEmail();
   }, [state.status, remember, form]);
 
-  // Une seule ligne de message, sous les deux champs côte à côte : la première erreur.
-  const message =
-    formState.errors.email?.message ??
-    formState.errors.password?.message ??
-    (state.status === "error" && !state.fieldErrors ? state.error : null) ??
-    sessionError;
+  // Les erreurs de champ s'affichent sous leur champ (`FormRow`) ; reste celle qui ne vise aucun
+  // champ : une panne du serveur, ou la session introuvable après la connexion.
+  const message = (state.status === "error" && !state.fieldErrors ? state.error : null) ?? sessionError;
 
   return (
     <form
@@ -120,38 +128,54 @@ export default function LoginForm({ compact = false }: { compact?: boolean } = {
       noValidate
       className="flex flex-col gap-4"
     >
-      <div className="flex gap-2">
-        <input
-          type="email"
-          data-tour="auth.login.email"
-          placeholder="Adresse e-mail"
-          autoComplete="email"
-          aria-invalid={!!formState.errors.email}
-          className={`border rounded bg-card px-2 py-1 ${compact ? "w-40 2xl:w-auto" : ""}`}
-          {...register("email")}
+      <div className="flex items-start gap-2">
+        <FormRow
+          control={form.control}
+          name="email"
+          label="Adresse e-mail"
+          labelSrOnly
+          renderField={(field, a11y) => (
+            <input
+              {...a11y}
+              {...field}
+              type="email"
+              data-tour="auth.login.email"
+              placeholder="Adresse e-mail"
+              autoComplete="email"
+              className={`border rounded bg-card px-2 py-1 ${compact ? "w-40 2xl:w-auto" : ""}`}
+            />
+          )}
         />
 
-        <div className="relative">
-          <input
-            type={showPassword ? "text" : "password"}
-            data-tour="auth.login.password"
-            placeholder="Mot de passe"
-            autoComplete="current-password"
-            aria-invalid={!!formState.errors.password}
-            className={`border rounded bg-card px-2 py-1 pr-9 ${compact ? "w-40 2xl:w-auto" : ""}`}
-            {...register("password")}
-          />
-          <button
-            type="button"
-            tabIndex={-1}
-            onClick={() => setShowPassword((v) => !v)}
-            aria-label={showPassword ? "Masquer le mot de passe" : "Afficher le mot de passe"}
-            aria-pressed={showPassword}
-            className="absolute inset-y-0 right-0 flex items-center px-2 text-muted-foreground transition-colors hover:text-foreground"
-          >
-            {showPassword ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
-          </button>
-        </div>
+        <FormRow
+          control={form.control}
+          name="password"
+          label="Mot de passe"
+          labelSrOnly
+          renderField={(field, a11y) => (
+            <div className="relative">
+              <input
+                {...a11y}
+                {...field}
+                type={showPassword ? "text" : "password"}
+                data-tour="auth.login.password"
+                placeholder="Mot de passe"
+                autoComplete="current-password"
+                className={`border rounded bg-card px-2 py-1 pr-9 ${compact ? "w-40 2xl:w-auto" : ""}`}
+              />
+              <button
+                type="button"
+                tabIndex={-1}
+                onClick={() => setShowPassword((v) => !v)}
+                aria-label={showPassword ? "Masquer le mot de passe" : "Afficher le mot de passe"}
+                aria-pressed={showPassword}
+                className="absolute inset-y-0 right-0 flex items-center px-2 text-muted-foreground transition-colors hover:text-foreground"
+              >
+                {showPassword ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
+              </button>
+            </div>
+          )}
+        />
       </div>
 
       <label className="flex items-center gap-2 text-sm text-muted-foreground" data-tour="auth.login.remember">
diff --git a/apps/web/src/features/auth/login/loginForm.types.ts b/apps/web/src/features/auth/login/loginForm.types.ts
index 88d15e7..066e7c5 100644
--- a/apps/web/src/features/auth/login/loginForm.types.ts
+++ b/apps/web/src/features/auth/login/loginForm.types.ts
@@ -1,11 +1,11 @@
 import type { FormActionState } from "@akfc/contracts/forms/form-action.types.ts";
+import type { LoginInput } from "@akfc/contracts/auth/auth.schema.ts";
 
-export type LoginField = "email" | "password";
+/** Les champs du formulaire : ceux de l'entrée de la connexion, sans transformation. */
+export type LoginField = keyof LoginInput;
 
 export type LoginFormState = FormActionState<undefined, LoginField>;
 
-export type LoginFormValues = { email: string; password: string };
-
 /**
  * État initial du formulaire. Défini ICI (fichier de types, sans "use server") et NON dans
  * l'action : un module "use server" ne peut exporter que des fonctions async.
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-28.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-28.err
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
LoginForm sur FormRow (modèle hybride conservé)

- FormRow : labelSrOnly (libellé pour lecteur d'écran).
- Connexion : libellés reliés, erreurs sous chaque champ, type LoginInput, plus de
  "use no memo" ; JSDoc sur le plan commun ; extrait de la doc recalé.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"