#!/usr/bin/env bash
# apply-33-formrow-tickets.sh
# Réponse et transfert d'une demande (ReplyTicketForm, TransferTicketForm ; modèle hybride) sur
# FormRow ; les server actions restent.
#   - réponse : une ligne FormRow (libellé « Répondre », aide, erreur, data-tour sur la ligne :
#     la visite guidée retrouve le champ dedans) ;
#   - transfert : deux lignes côte à côte avec labelSrOnly, comme la connexion ; leurs
#     aria-label deviennent de vrais libellés, et chaque erreur se range sous son champ ;
#   - l'id de la demande part dans un champ caché simple (plus de register) ; plus de lecture de
#     formState : plus de "use no memo" ;
#   - types : ReplyTicketInput et TransferTicketInput, écrits une fois dans packages/contracts
#     (les types locaux recopiés disparaissent) ; JSDoc sur le plan commun.
#
# Prérequis : apply-32 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q 'FormRow' apps/web/src/features/tickets/reply/ReplyTicketForm.tsx; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'FormRow' apps/web/src/features/contact/ContactForm.tsx || { echo "✖ lance d'abord apply-32-formrow-contact.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/src/features/tickets/reply/ReplyTicketForm.tsx b/apps/web/src/features/tickets/reply/ReplyTicketForm.tsx
index 15b1adc..d744de5 100644
--- a/apps/web/src/features/tickets/reply/ReplyTicketForm.tsx
+++ b/apps/web/src/features/tickets/reply/ReplyTicketForm.tsx
@@ -5,19 +5,33 @@ import { useForm } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 
 import { trpc } from "#core/trpc/trpcClient.ts";
-import { replyTicketSchema } from "@akfc/contracts/tickets/ticket.schema.ts";
+import { replyTicketSchema, type ReplyTicketInput } from "@akfc/contracts/tickets/ticket.schema.ts";
+import { FormRow } from "#components/ui/FormRow.tsx";
 import { replyTicketFormAction } from "#features/tickets/reply/replyTicketForm.action.ts";
 import {
   initialReplyTicketFormState,
   type ReplyTicketFormState,
 } from "#features/tickets/reply/replyTicketForm.types.ts";
 
-type ReplyValues = { id: string; body: string };
-
 /**
- * Réponse au demandeur (page d'une demande), sur le modèle hybride : React Hook Form et le
- * schéma partagé dans le navigateur, server action replyTicketFormAction pour l'envoi. Le texte
- * commence par une formule d'appel ; laissée seule, elle ne fait pas une réponse.
+ * Réponse au demandeur (page d'une demande) : le modèle hybride, React Hook Form +
+ * `useActionState` + la server action `replyTicketFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant ne lit pas `formState` : la ligne (`FormRow`) s'abonne elle-même à son
+ *   champ, et une erreur renvoyée par le serveur y est rangée par `setError`. Il n'a donc pas
+ *   besoin de `"use no memo"`.
+ * - **Les règles** viennent du schéma partagé `replyTicketSchema` (packages/contracts), plus une
+ *   règle propre à ce formulaire : le texte commence par une formule d'appel, et laissée seule,
+ *   elle ne fait pas une réponse. Le type des valeurs est l'entrée de la réponse (`ReplyTicketInput`).
+ * - **Le champ** passe par `FormRow` (libellé relié, aide, erreur, attributs d'accessibilité) ; il
+ *   porte le `name` que `FormData` transporte jusqu'à la server action, avec l'`id` de la demande,
+ *   dans un champ caché.
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
+ *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
+ *   (`startTransition`). Après un envoi réussi, le texte repart de la formule d'appel.
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"`. `noValidate` : la validation est
+ *   celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
  */
 export function ReplyTicketForm({
   ticketId,
@@ -30,9 +44,6 @@ export function ReplyTicketForm({
   replyTo: string;
   onDone: () => Promise<void>;
 }): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus les erreurs.
-  "use no memo";
   const greeting = requesterName ? `Bonjour ${requesterName},\n\n` : "Bonjour,\n\n";
   const mailIntake = trpc.ticket.access.useQuery().data?.mailIntake === true;
 
@@ -46,14 +57,14 @@ export function ReplyTicketForm({
     path: ["body"],
     message: "Écrivez votre réponse.",
   });
-  const form = useForm<ReplyValues>({
+  const form = useForm<ReplyTicketInput>({
     resolver: zodResolver(schema),
     defaultValues: { id: ticketId, body: greeting },
     // Erreurs au premier envoi, puis corrigées à la frappe (voir le chapitre sur React Hook Form).
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-  const { register, reset, setError, formState } = form;
+  const { reset, setError } = form;
 
   useEffect(() => {
     if (state.status === "success") {
@@ -88,23 +99,26 @@ export function ReplyTicketForm({
       className="mb-6 rounded-lg border border-border p-4"
       data-tour="tickets.reply"
     >
-      <input type="hidden" {...register("id")} />
-      <label className="mb-2 block text-sm font-medium" htmlFor="ticket-reply">
-        Répondre
-      </label>
-      <textarea
-        id="ticket-reply"
+      {/* L'id de la demande : dans les valeurs pour la validation, dans ce champ caché pour l'envoi. */}
+      <input type="hidden" name="id" value={ticketId} />
+      <FormRow
+        control={form.control}
+        name="body"
         data-tour="tickets.reply.body"
-        className="min-h-44 w-full resize-y rounded-md border border-border bg-background p-3 text-sm focus:outline-none focus:ring-2 focus:ring-ring"
-        {...register("body")}
+        label="Répondre"
+        description={`Envoyé par e-mail depuis l'adresse du site, signé de votre nom. ${
+          mailIntake
+            ? "S'il répond à cet e-mail, sa réponse s'ajoutera ici."
+            : `S'il répond, sa réponse arrivera à ${replyTo}.`
+        }`}
+        renderField={(field, a11y) => (
+          <textarea
+            {...a11y}
+            {...field}
+            className="min-h-44 w-full resize-y rounded-md border border-border bg-background p-3 text-sm focus:outline-none focus:ring-2 focus:ring-ring"
+          />
+        )}
       />
-      <p className="mt-1 text-xs text-muted-foreground">
-        Envoyé par e-mail depuis l&apos;adresse du site, signé de votre nom.{" "}
-        {mailIntake
-          ? "S'il répond à cet e-mail, sa réponse s'ajoutera ici."
-          : `S'il répond, sa réponse arrivera à ${replyTo}.`}
-      </p>
-      {formState.errors.body && <p className="mt-2 text-sm text-destructive">{formState.errors.body.message}</p>}
       {errMsg && <p className="mt-2 text-sm text-destructive">{errMsg}</p>}
       {notice && <p className="mt-2 text-sm text-success">{notice}</p>}
       <button
diff --git a/apps/web/src/features/tickets/transfer/TransferTicketForm.tsx b/apps/web/src/features/tickets/transfer/TransferTicketForm.tsx
index b2232dc..5f9b78d 100644
--- a/apps/web/src/features/tickets/transfer/TransferTicketForm.tsx
+++ b/apps/web/src/features/tickets/transfer/TransferTicketForm.tsx
@@ -5,7 +5,8 @@ import { useForm } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 
 import { trpc } from "#core/trpc/trpcClient.ts";
-import { transferTicketSchema } from "@akfc/contracts/tickets/ticket.schema.ts";
+import { transferTicketSchema, type TransferTicketInput } from "@akfc/contracts/tickets/ticket.schema.ts";
+import { FormRow } from "#components/ui/FormRow.tsx";
 import { transferTicketFormAction } from "#features/tickets/transfer/transferTicketForm.action.ts";
 import {
   initialTransferTicketFormState,
@@ -13,7 +14,6 @@ import {
   type TransferTicketFormState,
 } from "#features/tickets/transfer/transferTicketForm.types.ts";
 
-type TransferValues = { id: string; toUserId: string; note: string };
 
 /** Le bouton « Transférer… », qui ouvre le formulaire ; refermé, le formulaire repart de zéro. */
 export function TransferTicketButton({ ticketId, onDone }: { ticketId: string; onDone: () => Promise<void> }): JSX.Element {
@@ -38,9 +38,26 @@ export function TransferTicketButton({ ticketId, onDone }: { ticketId: string; o
 }
 
 /**
- * Passer le relais (page d'une demande), sur le modèle hybride : React Hook Form et le schéma
- * partagé dans le navigateur, server action transferTicketFormAction pour l'enregistrement.
- * La personne choisie doit traiter la catégorie, et une note est obligatoire.
+ * Passer le relais (page d'une demande) : le modèle hybride, React Hook Form + `useActionState` +
+ * la server action `transferTicketFormAction`.
+ *
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
+ *   champ, et les erreurs de champ renvoyées par le serveur y sont rangées par `setError`. Il n'a
+ *   donc pas besoin de `"use no memo"`.
+ * - **Les règles** viennent du schéma partagé `transferTicketSchema` (packages/contracts) : la
+ *   personne choisie doit traiter la catégorie (vérifié par le serveur), et une note est
+ *   obligatoire. Le type des valeurs est l'entrée du transfert (`TransferTicketInput`).
+ * - **Les champs** passent par `FormRow`, avec un libellé lu par les lecteurs d'écran mais masqué à
+ *   l'écran (`labelSrOnly`) : les deux champs tiennent côte à côte, et chacun garde son nom
+ *   accessible et son erreur, affichée dessous et reliée à lui. Chaque élément de saisie porte le
+ *   `name` que `FormData` transporte jusqu'à la server action, avec l'`id` de la demande, caché.
+ * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
+ *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
+ *   (`startTransition`).
+ * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. « Annuler » déclare
+ *   `type="button"`. `noValidate` : la validation est celle du schéma ; le navigateur n'y ajoute
+ *   pas ses propres bulles.
  */
 function TransferTicketForm({
   ticketId,
@@ -51,9 +68,6 @@ function TransferTicketForm({
   onCancel: () => void;
   onDone: () => Promise<void>;
 }): JSX.Element {
-  // Hors du React Compiler : react-hook-form signale ses changements par un proxy (`formState`)
-  // que le compilateur ne voit pas ; mémorisé, le rendu ne suivrait plus les erreurs.
-  "use no memo";
   const handlers = trpc.ticket.handlers.useQuery({ id: ticketId });
 
   const [state, formAction, isPending] = useActionState<TransferTicketFormState, FormData>(
@@ -61,14 +75,14 @@ function TransferTicketForm({
     initialTransferTicketFormState,
   );
 
-  const form = useForm<TransferValues>({
+  const form = useForm<TransferTicketInput>({
     resolver: zodResolver(transferTicketSchema),
     defaultValues: { id: ticketId, toUserId: "", note: "" },
     // Erreurs au premier envoi, puis corrigées à la frappe (voir le chapitre sur React Hook Form).
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
-  const { register, setError, formState } = form;
+  const { setError } = form;
 
   useEffect(() => {
     if (state.status === "success") {
@@ -95,32 +109,48 @@ function TransferTicketForm({
       noValidate
       className="w-full rounded-md border border-border p-3"
     >
-      <input type="hidden" {...register("id")} />
+      {/* L'id de la demande : dans les valeurs pour la validation, dans ce champ caché pour l'envoi. */}
+      <input type="hidden" name="id" value={ticketId} />
       <p className="mb-2 text-sm font-medium">Passer le relais</p>
-      <div className="flex flex-col gap-2 sm:flex-row">
-        <select
-          aria-label="Personne qui reprend la demande"
-          className="rounded-md border border-border bg-background px-2 py-1.5 text-sm"
-          {...register("toUserId")}
-        >
-          <option value="">Choisir une personne…</option>
-          {(handlers.data ?? [])
-            .filter((h) => !h.isSelf)
-            .map((h) => (
-              <option key={h.id} value={h.id}>
-                {h.name}
-              </option>
-            ))}
-        </select>
-        <input
-          aria-label="Note pour la personne"
-          placeholder="Note pour la personne (obligatoire)"
-          className="min-w-0 flex-1 rounded-md border border-border bg-background px-2 py-1.5 text-sm"
-          {...register("note")}
+      <div className="flex flex-col gap-2 sm:flex-row sm:items-start">
+        <FormRow
+          control={form.control}
+          name="toUserId"
+          label="Personne qui reprend la demande"
+          labelSrOnly
+          renderField={(field, a11y) => (
+            <select
+              {...a11y}
+              {...field}
+              className="rounded-md border border-border bg-background px-2 py-1.5 text-sm"
+            >
+              <option value="">Choisir une personne…</option>
+              {(handlers.data ?? [])
+                .filter((h) => !h.isSelf)
+                .map((h) => (
+                  <option key={h.id} value={h.id}>
+                    {h.name}
+                  </option>
+                ))}
+            </select>
+          )}
+        />
+        <FormRow
+          control={form.control}
+          name="note"
+          label="Note pour la personne"
+          labelSrOnly
+          className="min-w-0 flex-1"
+          renderField={(field, a11y) => (
+            <input
+              {...a11y}
+              {...field}
+              placeholder="Note pour la personne (obligatoire)"
+              className="min-w-0 rounded-md border border-border bg-background px-2 py-1.5 text-sm"
+            />
+          )}
         />
       </div>
-      {formState.errors.toUserId && <p className="mt-1 text-sm text-destructive">{formState.errors.toUserId.message}</p>}
-      {formState.errors.note && <p className="mt-1 text-sm text-destructive">{formState.errors.note.message}</p>}
       <p className="mt-1 text-xs text-muted-foreground">Le délai de réponse promis au demandeur ne change pas.</p>
       {errMsg && <p className="mt-1 text-sm text-destructive">{errMsg}</p>}
       <div className="mt-2 flex gap-2">
diff --git a/packages/contracts/src/tickets/ticket.schema.ts b/packages/contracts/src/tickets/ticket.schema.ts
index 051566a..34c6467 100644
--- a/packages/contracts/src/tickets/ticket.schema.ts
+++ b/packages/contracts/src/tickets/ticket.schema.ts
@@ -49,6 +49,8 @@ export const replyTicketSchema = z.object({
     .max(TICKET_BODY_MAX, `La réponse ne doit pas dépasser ${TICKET_BODY_MAX} caractères.`),
 });
 
+export type ReplyTicketInput = z.infer<typeof replyTicketSchema>;
+
 /** Passage de relais, avec une note (procédure ticket.transfer, server action du transfert). */
 export const transferTicketSchema = z.object({
   id: z.string().min(1),
@@ -59,3 +61,5 @@ export const transferTicketSchema = z.object({
     .min(1, "La note est obligatoire.")
     .max(TICKET_NOTE_MAX, `La note ne doit pas dépasser ${TICKET_NOTE_MAX} caractères.`),
 });
+
+export type TransferTicketInput = z.infer<typeof transferTicketSchema>;
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-33.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-33.err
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
Formulaires des demandes sur FormRow (modèle hybride conservé)

- Réponse : une ligne FormRow ; transfert : deux lignes labelSrOnly.
- Plus de "use no memo" ; types ReplyTicketInput / TransferTicketInput (contracts) ;
  JSDoc sur le plan commun.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"