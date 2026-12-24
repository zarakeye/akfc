#!/usr/bin/env bash
# apply-32-formrow-contact.sh
# Formulaire « Écrire au club » (ContactForm, modèle hybride) sur FormRow ; la server action reste.
#   - objet et message par FormRow (data-tour sur la ligne) ; le destinataire (boutons radio)
#     en <fieldset> nommé par sa légende, son erreur reliée par aria-describedby, par un Controller ;
#     le piège à robots par un Controller ;
#   - plus de lecture de formState : plus de "use no memo" ;
#   - type des valeurs : SubmitTicketInput, l'entrée de la demande (SubmitTicketFormValues, qui la
#     recopiait, disparaît) ; JSDoc sur le plan commun, posée sur le composant.
#
# Prérequis : apply-31 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q 'FormRow' apps/web/src/features/contact/ContactForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'FormRow' apps/web/src/features/admin/groups/forms/GroupForm.tsx || { echo "✖ lance d'abord apply-31-formrow-group.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/contact/ContactForm.tsx b/apps/web/src/features/contact/ContactForm.tsx
index d3d5a55..75179ae 100644
--- a/apps/web/src/features/contact/ContactForm.tsx
+++ b/apps/web/src/features/contact/ContactForm.tsx
@@ -1,7 +1,7 @@
 "use client";
 
-import { type JSX, startTransition, useActionState, useEffect, useState } from "react";
-import { useForm } from "react-hook-form";
+import { type JSX, startTransition, useActionState, useEffect, useId, useState } from "react";
+import { Controller, useForm } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 
 import { trpc } from "#core/trpc/trpcClient.ts";
@@ -10,33 +10,48 @@ import {
   submitTicketSchema,
   TICKET_BODY_MAX,
   TICKET_SUBJECT_MAX,
+  type SubmitTicketInput,
 } from "@akfc/contracts/tickets/ticket.schema.ts";
+import { FormRow } from "#components/ui/FormRow.tsx";
 import { submitTicketFormAction } from "#features/contact/submitTicketForm.action.ts";
 import {
   initialSubmitTicketFormState,
+  type SubmitTicketField,
   type SubmitTicketFormState,
-  type SubmitTicketFormValues,
 } from "#features/contact/submitTicketForm.types.ts";
 
-/**
- * Formulaire « Écrire au club », sur le modèle hybride :
- *   - React Hook Form et le schéma partagé (submitTicketSchema) signalent les champs manquants ;
- *   - useActionState relie le formulaire à la server action et suit l'envoi ;
- *   - la server action revalide et appelle le service, qui crée la demande (vérité).
- * RÉSERVÉ AUX MEMBRES CONNECTÉS (le serveur refuse les visiteurs ; le public écrit à l'adresse du
- * club) : on écrit sous l'identité du compte, nom et adresse sont affichés, pas saisis.
- * Le champ « website » est un piège à robots, invisible pour les humains.
- */
-
 function frenchDate(d: Date): string {
   return new Intl.DateTimeFormat("fr-FR", { weekday: "long", day: "numeric", month: "long" }).format(d);
 }
 
+/**
+ * Formulaire « Écrire au club » : le modèle hybride, React Hook Form + `useActionState` + la server
+ * action `submitTicketFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
+ *   champ, et les erreurs de champ renvoyées par le serveur y sont rangées par `setError`. Il n'a
+ *   donc pas besoin de `"use no memo"`.
+ * - **Les règles** viennent du schéma partagé `submitTicketSchema` (packages/contracts), que la
+ *   server action revalide avant d'appeler le service, qui crée la demande. Le type des valeurs est
+ *   l'entrée de la demande (`SubmitTicketInput`).
+ * - **Les champs** passent par `FormRow` (libellé relié, erreur, attributs d'accessibilité) ; le
+ *   choix du destinataire, des boutons radio, est un groupe nommé par sa légende, branché par un
+ *   `Controller` seul. Chaque élément de saisie porte le `name` que `FormData` transporte jusqu'à
+ *   la server action.
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
+ *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
+ *   (`startTransition`). Après un envoi réussi, le formulaire repart vide.
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. `noValidate` : la
+ *   validation est celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
+ *
+ * RÉSERVÉ AUX MEMBRES CONNECTÉS (le serveur refuse les visiteurs ; le public écrit à l'adresse du
+ * club) : on écrit sous l'identité du compte, nom et adresse sont affichés, pas saisis. Le champ
+ * « website » est un piège à robots, invisible pour les humains.
+ */
 export function ContactForm(): JSX.Element | null {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus les erreurs.
-  "use no memo";
   const user = useSessionStore((s) => s.session?.user ?? null);
+  const categoryErrorId = useId();
   // Lire les destinataires reste une lecture tRPC : seule l'écriture passe par le formulaire.
   const { data: categories } = trpc.ticket.categories.useQuery();
 
@@ -47,7 +62,7 @@ export function ContactForm(): JSX.Element | null {
   // « Écrire un autre message » range l'état de réussite sans le perdre : le suivant le remplacera.
   const [dismissed, setDismissed] = useState<SubmitTicketFormState | null>(null);
 
-  const form = useForm<SubmitTicketFormValues>({
+  const form = useForm<SubmitTicketInput>({
     resolver: zodResolver(submitTicketSchema),
     defaultValues: { categoryKey: "", subject: "", body: "", website: "" },
     // Erreurs au premier envoi, puis corrigées à la frappe ; pas en quittant le champ (onBlur) :
@@ -55,7 +70,7 @@ export function ContactForm(): JSX.Element | null {
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-  const { register, setError, setValue, reset, formState } = form;
+  const { setError, setValue, reset } = form;
 
   // Une seule catégorie : pas de choix à proposer, elle est choisie d'office.
   const onlyKey = categories?.length === 1 ? categories[0].key : null;
@@ -67,7 +82,7 @@ export function ContactForm(): JSX.Element | null {
   useEffect(() => {
     if (state.status !== "error" || !state.fieldErrors) return;
     for (const [field, message] of Object.entries(state.fieldErrors)) {
-      if (message) setError(field as keyof SubmitTicketFormValues, { type: "server", message });
+      if (message) setError(field as SubmitTicketField, { type: "server", message });
     }
   }, [state, setError]);
 
@@ -105,9 +120,8 @@ export function ContactForm(): JSX.Element | null {
 
   if (!user) return null;
 
-  const field = "w-full rounded-md border border-border bg-background px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-ring";
+  const fieldClass = "w-full rounded-md border border-border bg-background px-3 py-2 text-sm focus:outline-none focus:ring-2 focus:ring-ring";
   const userName = [user.firstName, user.lastName].filter(Boolean).join(" ").trim();
-  const errors = formState.errors;
   const otherError = state.status === "error" && !state.fieldErrors ? state.error : null;
 
   return (
@@ -131,38 +145,77 @@ export function ContactForm(): JSX.Element | null {
 
       {onlyKey && <input type="hidden" name="categoryKey" value={onlyKey} />}
       {categories && categories.length > 1 && (
-        <fieldset className="flex flex-col gap-2 text-sm" data-tour="contact.form.category">
-          <legend className="mb-1">Votre message concerne <span className="text-destructive">*</span></legend>
-          <div className="flex flex-wrap gap-x-6 gap-y-2">
-            {categories.map((c) => (
-              <label key={c.key} className="inline-flex items-center gap-2">
-                <input type="radio" value={c.key} className="accent-brand" {...register("categoryKey")} />
-                {c.label}
-              </label>
-            ))}
-          </div>
-          {errors.categoryKey && <span className="text-sm text-destructive">{errors.categoryKey.message}</span>}
-        </fieldset>
+        // Des boutons radio : un groupe, nommé par sa légende, branché par un `Controller` seul.
+        <Controller
+          control={form.control}
+          name="categoryKey"
+          render={({ field, fieldState }) => (
+            <fieldset
+              className="flex flex-col gap-2 text-sm"
+              data-tour="contact.form.category"
+              aria-describedby={fieldState.error ? categoryErrorId : undefined}
+            >
+              <legend className="mb-1">Votre message concerne <span className="text-destructive">*</span></legend>
+              <div className="flex flex-wrap gap-x-6 gap-y-2">
+                {categories.map((c) => (
+                  <label key={c.key} className="inline-flex items-center gap-2">
+                    <input
+                      type="radio"
+                      name={field.name}
+                      value={c.key}
+                      checked={field.value === c.key}
+                      onChange={() => field.onChange(c.key)}
+                      onBlur={field.onBlur}
+                      className="accent-brand"
+                    />
+                    {c.label}
+                  </label>
+                ))}
+              </div>
+              {fieldState.error && (
+                <span id={categoryErrorId} className="text-sm text-destructive">
+                  {fieldState.error.message}
+                </span>
+              )}
+            </fieldset>
+          )}
+        />
       )}
 
-      <label className="flex flex-col gap-1 text-sm" data-tour="contact.form.subject">
-        <span>Objet <span className="text-destructive">*</span></span>
-        <input className={field} maxLength={TICKET_SUBJECT_MAX} {...register("subject")} />
-        {errors.subject && <span className="text-sm text-destructive">{errors.subject.message}</span>}
-      </label>
-
-      <label className="flex flex-col gap-1 text-sm" data-tour="contact.form.body">
-        <span>Message <span className="text-destructive">*</span></span>
-        <textarea className={`${field} min-h-40 resize-y`} maxLength={TICKET_BODY_MAX} {...register("body")} />
-        {errors.body && <span className="text-sm text-destructive">{errors.body.message}</span>}
-      </label>
+      <FormRow
+        control={form.control}
+        name="subject"
+        data-tour="contact.form.subject"
+        label="Objet *"
+        className="text-sm"
+        renderField={(field, a11y) => (
+          <input {...a11y} {...field} className={fieldClass} maxLength={TICKET_SUBJECT_MAX} />
+        )}
+      />
+
+      <FormRow
+        control={form.control}
+        name="body"
+        data-tour="contact.form.body"
+        label="Message *"
+        className="text-sm"
+        renderField={(field, a11y) => (
+          <textarea {...a11y} {...field} className={`${fieldClass} min-h-40 resize-y`} maxLength={TICKET_BODY_MAX} />
+        )}
+      />
 
       {/* Piège à robots : hors écran, ignoré des lecteurs d'écran et du clavier. */}
       <div aria-hidden="true" className="absolute -left-[10000px] h-px w-px overflow-hidden">
-        <label>
-          Site web
-          <input tabIndex={-1} autoComplete="off" {...register("website")} />
-        </label>
+        <Controller
+          control={form.control}
+          name="website"
+          render={({ field }) => (
+            <label>
+              Site web
+              <input {...field} value={field.value ?? ""} tabIndex={-1} autoComplete="off" />
+            </label>
+          )}
+        />
       </div>
 
       {otherError && (
diff --git a/apps/web/src/features/contact/submitTicketForm.types.ts b/apps/web/src/features/contact/submitTicketForm.types.ts
index fc4bd6a..5f825fd 100644
--- a/apps/web/src/features/contact/submitTicketForm.types.ts
+++ b/apps/web/src/features/contact/submitTicketForm.types.ts
@@ -6,13 +6,6 @@ export type SubmitTicketSent = { ref: string | null; dueAt: Date | null; acknowl
 
 export type SubmitTicketFormState = FormActionState<SubmitTicketSent, SubmitTicketField>;
 
-export type SubmitTicketFormValues = {
-  categoryKey: string;
-  subject: string;
-  body: string;
-  website?: string;
-};
-
 /**
  * État initial du formulaire. Défini ICI (fichier de types, sans "use server") et NON dans
  * l'action : un module "use server" ne peut exporter que des fonctions async.
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-32.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-32.err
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
ContactForm sur FormRow (modèle hybride conservé)

- Objet et message par FormRow ; destinataire en fieldset (Controller) ; piège à robots par
  un Controller ; plus de "use no memo" ; type SubmitTicketInput ; JSDoc sur le plan commun.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"