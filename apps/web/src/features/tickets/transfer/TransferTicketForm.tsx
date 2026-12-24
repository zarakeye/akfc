"use client";

import { startTransition, useActionState, useEffect, useState, type JSX } from "react";
import { useForm } from "react-hook-form";
import { zodResolver } from "@hookform/resolvers/zod";

import { trpc } from "#core/trpc/trpcClient.ts";
import { transferTicketSchema, type TransferTicketInput } from "@akfc/contracts/tickets/ticket.schema.ts";
import { FormRow } from "#components/ui/FormRow.tsx";
import { transferTicketFormAction } from "#features/tickets/transfer/transferTicketForm.action.ts";
import {
  initialTransferTicketFormState,
  type TransferTicketField,
  type TransferTicketFormState,
} from "#features/tickets/transfer/transferTicketForm.types.ts";


/** Le bouton « Transférer… », qui ouvre le formulaire ; refermé, le formulaire repart de zéro. */
export function TransferTicketButton({ ticketId, onDone }: { ticketId: string; onDone: () => Promise<void> }): JSX.Element {
  const [open, setOpen] = useState(false);
  if (!open) {
    return (
      <button type="button" onClick={() => setOpen(true)} className="rounded-md border border-border px-3 py-1.5 text-sm hover:bg-muted">
        Transférer…
      </button>
    );
  }
  return (
    <TransferTicketForm
      ticketId={ticketId}
      onCancel={() => setOpen(false)}
      onDone={async () => {
        setOpen(false);
        await onDone();
      }}
    />
  );
}

/**
 * Passer le relais (page d'une demande) : le modèle hybride, React Hook Form + `useActionState` +
 * la server action `transferTicketFormAction`.
 *
 * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
 *   React. Le composant ne lit pas `formState` : chaque ligne (`FormRow`) s'abonne elle-même à son
 *   champ, et les erreurs de champ renvoyées par le serveur y sont rangées par `setError`. Il n'a
 *   donc pas besoin de `"use no memo"`.
 * - **Les règles** viennent du schéma partagé `transferTicketSchema` (packages/contracts) : la
 *   personne choisie doit traiter la catégorie (vérifié par le serveur), et une note est
 *   obligatoire. Le type des valeurs est l'entrée du transfert (`TransferTicketInput`).
 * - **Les champs** passent par `FormRow`, avec un libellé lu par les lecteurs d'écran mais masqué à
 *   l'écran (`labelSrOnly`) : les deux champs tiennent côte à côte, et chacun garde son nom
 *   accessible et son erreur, affichée dessous et reliée à lui. Chaque élément de saisie porte le
 *   `name` que `FormData` transporte jusqu'à la server action, avec l'`id` de la demande, caché.
 * - **L'envoi** : `onSubmit` lit le `FormData` tant que l'évènement est disponible, `handleSubmit`
 *   arrête l'envoi natif et valide, puis l'action n'est relancée que si tout est valide
 *   (`startTransition`).
 * - **Un vrai `<form>`**, envoyé par son bouton `type="submit"` ou par Entrée. « Annuler » déclare
 *   `type="button"`. `noValidate` : la validation est celle du schéma ; le navigateur n'y ajoute
 *   pas ses propres bulles.
 */
function TransferTicketForm({
  ticketId,
  onCancel,
  onDone,
}: {
  ticketId: string;
  onCancel: () => void;
  onDone: () => Promise<void>;
}): JSX.Element {
  const handlers = trpc.ticket.handlers.useQuery({ id: ticketId });

  const [state, formAction, isPending] = useActionState<TransferTicketFormState, FormData>(
    transferTicketFormAction,
    initialTransferTicketFormState,
  );

  const form = useForm<TransferTicketInput>({
    resolver: zodResolver(transferTicketSchema),
    defaultValues: { id: ticketId, toUserId: "", note: "" },
    // Erreurs au premier envoi, puis corrigées à la frappe (voir le chapitre sur React Hook Form).
    mode: "onSubmit",
    reValidateMode: "onChange",
  });
  const { setError } = form;

  useEffect(() => {
    if (state.status === "success") {
      void onDone();
      return;
    }
    if (state.status !== "error" || !state.fieldErrors) return;
    for (const [name, message] of Object.entries(state.fieldErrors)) {
      if (message) setError(name as TransferTicketField, { type: "server", message });
    }
  }, [state, onDone, setError]);

  const errMsg = state.status === "error" && !state.fieldErrors ? state.error : null;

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
      className="w-full rounded-md border border-border p-3"
    >
      {/* L'id de la demande : dans les valeurs pour la validation, dans ce champ caché pour l'envoi. */}
      <input type="hidden" name="id" value={ticketId} />
      <p className="mb-2 text-sm font-medium">Passer le relais</p>
      <div className="flex flex-col gap-2 sm:flex-row sm:items-start">
        <FormRow
          control={form.control}
          name="toUserId"
          label="Personne qui reprend la demande"
          labelSrOnly
          renderField={(field, a11y) => (
            <select
              {...a11y}
              {...field}
              className="rounded-md border border-border bg-background px-2 py-1.5 text-sm"
            >
              <option value="">Choisir une personne…</option>
              {(handlers.data ?? [])
                .filter((h) => !h.isSelf)
                .map((h) => (
                  <option key={h.id} value={h.id}>
                    {h.name}
                  </option>
                ))}
            </select>
          )}
        />
        <FormRow
          control={form.control}
          name="note"
          label="Note pour la personne"
          labelSrOnly
          className="min-w-0 flex-1"
          renderField={(field, a11y) => (
            <input
              {...a11y}
              {...field}
              placeholder="Note pour la personne (obligatoire)"
              className="min-w-0 rounded-md border border-border bg-background px-2 py-1.5 text-sm"
            />
          )}
        />
      </div>
      <p className="mt-1 text-xs text-muted-foreground">Le délai de réponse promis au demandeur ne change pas.</p>
      {errMsg && <p className="mt-1 text-sm text-destructive">{errMsg}</p>}
      <div className="mt-2 flex gap-2">
        <button
          type="submit"
          disabled={isPending}
          className="rounded-md bg-brand px-3 py-1.5 text-sm text-brand-foreground hover:bg-brand/90 disabled:opacity-50"
        >
          Transférer
        </button>
        <button type="button" onClick={onCancel} className="rounded-md px-3 py-1.5 text-sm hover:bg-muted">
          Annuler
        </button>
      </div>
    </form>
  );
}
