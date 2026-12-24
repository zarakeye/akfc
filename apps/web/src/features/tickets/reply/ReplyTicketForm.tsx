"use client";

import { startTransition, useActionState, useEffect, type JSX } from "react";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";

import { trpc } from "#core/trpc/trpcClient.ts";
import { replyTicketSchema, type ReplyTicketInput } from "@akfc/contracts/tickets/ticket.schema.ts";
import { FormRow } from "#components/ui/FormRow.tsx";
import { replyTicketFormAction } from "#features/tickets/reply/replyTicketForm.action.ts";
import {
  initialReplyTicketFormState,
  type ReplyTicketFormState,
} from "#features/tickets/reply/replyTicketForm.types.ts";

/**
 * Réponse au demandeur (page d'une demande) : le modèle hybride, React Hook Form +
 * `useActionState` + la server action `replyTicketFormAction`.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React. Le composant ne lit pas `formState` : la ligne (`FormRow`) s'abonne elle-même à son
 *   champ, et une erreur renvoyée par le serveur y est rangée par `setError`. Il n'a donc pas
 *   besoin de `"use no memo"`.
 * - **Les règles** viennent du schéma partagé `replyTicketSchema` (packages/contracts), plus une
 *   règle propre à ce formulaire : le texte commence par une formule d'appel, et laissée seule,
 *   elle ne fait pas une réponse. Le type des valeurs est l'entrée de la réponse (`ReplyTicketInput`).
 * - **Le champ** passe par `FormRow` (libellé relié, aide, erreur, attributs d'accessibilité) ; il
 *   porte le `name` que `FormData` transporte jusqu'à la server action, avec l'`id` de la demande,
 *   dans un champ caché.
 * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
 *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
 *   (`startTransition`). Après un envoi réussi, le texte repart de la formule d'appel.
 * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"`. `noValidate` : la validation est
 *   celle du schéma ; le navigateur n'y ajoute pas ses propres bulles.
 */
export function ReplyTicketForm({
  ticketId,
  requesterName,
  replyTo,
  onDone,
}: {
  ticketId: string;
  requesterName: string | null;
  replyTo: string;
  onDone: () => Promise<void>;
}): JSX.Element {
  const greeting = requesterName ? `Bonjour ${requesterName},\n\n` : "Bonjour,\n\n";
  const mailIntake = trpc.ticket.access.useQuery().data?.mailIntake === true;

  const [state, formAction, isPending] = useActionState<ReplyTicketFormState, FormData>(
    replyTicketFormAction,
    initialReplyTicketFormState,
  );

  // Le schéma partagé, plus une règle propre à ce formulaire : la formule d'appel seule est vide.
  const schema = replyTicketSchema.refine((v) => v.body.trim() !== greeting.trim(), {
    path: ["body"],
    message: "Écrivez votre réponse.",
  });
  const form = useForm<ReplyTicketInput>({
    resolver: zodResolver(schema),
    defaultValues: { id: ticketId, body: greeting },
    // Erreurs au premier envoi, puis corrigées à la frappe (voir le chapitre sur React Hook Form).
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const { reset, setError } = form;

  useEffect(() => {
    if (state.status === "success") {
      reset({ id: ticketId, body: greeting });
      void onDone();
      return;
    }
    if (state.status === "error" && state.fieldErrors?.body) {
      setError("body", { type: "server", message: state.fieldErrors.body });
    }
  }, [state, reset, setError, onDone, ticketId, greeting]);

  const errMsg = state.status === "error" && !state.fieldErrors ? state.error : null;
  // Le compte rendu du dernier envoi, effacé dès qu'un nouvel envoi part.
  const notice =
    state.status === "success" && !isPending
      ? state.data?.emailed
        ? "Réponse envoyée."
        : "Réponse enregistrée (aucun e-mail : compte de démonstration ou envoi désactivé)."
      : null;

  return (
    <form
      action={formAction}
      onSubmit={(e) => {
        // Lu tout de suite, tant que l'évènement est disponible.
        const formData = new FormData(e.currentTarget);
        // handleSubmit arrête l'envoi natif, valide, et ne relance l'action que si tout est valide.
        void form.handleSubmit(() => startTransition(() => formAction(formData)))(e);
      }}
      noValidate
      className="mb-6 rounded-lg border border-border p-4"
      data-tour="tickets.reply"
    >
      {/* L'id de la demande : dans les valeurs pour la validation, dans ce champ caché pour l'envoi. */}
      <input type="hidden" name="id" value={ticketId} />
      <FormRow
        control={form.control}
        name="body"
        data-tour="tickets.reply.body"
        label="Répondre"
        description={`Envoyé par e-mail depuis l'adresse du site, signé de votre nom. ${
          mailIntake
            ? "S'il répond à cet e-mail, sa réponse s'ajoutera ici."
            : `S'il répond, sa réponse arrivera à ${replyTo}.`
        }`}
        renderField={(field, a11y) => (
          <textarea
            {...a11y}
            {...field}
            className="min-h-44 w-full resize-y rounded-md border border-border bg-background p-3 text-sm focus:outline-none focus:ring-2 focus:ring-ring"
          />
        )}
      />
      {errMsg && <p className="mt-2 text-sm text-destructive">{errMsg}</p>}
      {notice && <p className="mt-2 text-sm text-success">{notice}</p>}
      <button
        type="submit"
        data-tour="tickets.reply.send"
        disabled={isPending}
        className="mt-3 rounded-md bg-brand px-5 py-2 text-sm font-medium text-brand-foreground hover:bg-brand/90 disabled:cursor-not-allowed disabled:opacity-50"
      >
        {isPending ? "Envoi…" : "Envoyer la réponse"}
      </button>
    </form>
  );
}
