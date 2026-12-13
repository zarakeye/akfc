"use client";

import { JSX, use, useState } from "react";
import Link from "next/link";
import { ArrowLeft, Trash2 } from "lucide-react";

import { trpc } from "#core/trpc/trpcClient.ts";
import { EventForm } from "#features/admin/events/forms/EventForm.tsx";
import type { EventInput } from "@akfc/contracts/events/event.schema.ts";
import { SuccessRedirect } from "#features/admin/common/components/SuccessRedirect.tsx";
import { SessionsManager } from "#features/admin/common/components/SessionsManager.tsx";
import { useConfirm } from "#components/ui/useConfirm.tsx";

/**
 * Édition d'un évènement — `/(admin)/dashboard/events/[id]/edit`.
 * `getById` → `EventForm initial` → `event.update` → invalidation
 * (`getAllAdmin` + `getById`) → `SuccessRedirect` vers la fiche.
 */
export default function EditEventPage({
  params,
}: {
  params: Promise<{ id: string }>;
}): JSX.Element {
  const { id } = use(params);
  const { confirm, dialog: confirmDialog } = useConfirm();
  const eventId = Number(id);
  const utils = trpc.useUtils();
  const updateMutation = trpc.event.update.useMutation();
  const deleteMutation = trpc.event.delete.useMutation();
  const [done, setDone] = useState(false);
  const [deleted, setDeleted] = useState(false);
  const [deleting, setDeleting] = useState(false);

  const {
    data: event,
    isLoading,
    isError,
  } = trpc.event.getByIdAdmin.useQuery(
    { id: eventId },
    { enabled: Number.isFinite(eventId) && eventId > 0 },
  );

  if (isLoading) return <div>Chargement de l&apos;évènement…</div>;
  if (isError || !event) {
    return <div className="text-destructive">Évènement introuvable.</div>;
  }

  const handleSubmit = async (input: EventInput): Promise<void> => {
    await updateMutation.mutateAsync({ id: eventId, ...input });
    // La liste admin lit `getAllAdmin` (brouillons inclus) ; on invalide
    // les deux par sûreté.
    await utils.event.getAllAdmin.invalidate();
    await utils.event.getAll.invalidate();
    await utils.event.getByIdAdmin.invalidate({ id: eventId });
    setDone(true);
  };

  const handleDelete = async (): Promise<void> => {
    if (!(await confirm({ title: "Supprimer cet évènement ?", description: "Cette action est irréversible." }))) return;
    setDeleting(true);
    try {
      await deleteMutation.mutateAsync({ id: eventId });
      await utils.event.getAllAdmin.invalidate();
      await utils.event.getAll.invalidate();
      setDeleted(true);
    } finally {
      setDeleting(false);
    }
  };

  return (
    <div>
      {confirmDialog}
      <Link
        href={`/dashboard/events/${eventId}`}
        className="mb-4 inline-flex items-center gap-1 text-sm text-muted-foreground hover:text-foreground"
      >
        <ArrowLeft className="h-4 w-4" />
        Retour à la fiche
      </Link>
      <h2 className="mb-4 text-2xl font-bold">Éditer l&apos;évènement</h2>

      {done ? (
        <SuccessRedirect
          target={`/dashboard/events/${eventId}`}
          message="Évènement mis à jour."
        />
      ) : deleted ? (
        <SuccessRedirect target="/dashboard/events" message="Évènement supprimé." />
      ) : (
        <>
          <EventForm
            initial={event}
            onSubmit={handleSubmit}
            submitLabel="Enregistrer"
          />
          <EventSessions eventId={eventId} />
          <div className="mt-8 border-t pt-4">
            <button
              type="button"
              onClick={handleDelete}
              disabled={deleting}
              className="inline-flex items-center gap-1 rounded-md border border-destructive/40 px-3 py-2 text-sm font-medium text-destructive hover:bg-destructive-muted disabled:opacity-50"
            >
              <Trash2 className="h-4 w-4" />
              {deleting ? "Suppression…" : "Supprimer l'évènement"}
            </button>
          </div>
        </>
      )}
    </div>
  );
}

/**
 * Les séances datées du évènement : chacune s'enregistre aussitôt (procédures `eventSession.*`),
 * indépendamment du formulaire au-dessus. Sans séance, il n'apparaît pas dans l'agenda.
 */
function EventSessions({ eventId }: { eventId: number }): JSX.Element {
  const utils = trpc.useUtils();
  const sessions = trpc.eventSession.getAllByEvent.useQuery({ eventId });
  const create = trpc.eventSession.create.useMutation();
  const update = trpc.eventSession.update.useMutation();
  const remove = trpc.eventSession.delete.useMutation();
  const refresh = async (): Promise<void> => {
    await utils.eventSession.getAllByEvent.invalidate({ eventId });
    await utils.event.getByIdAdmin.invalidate({ id: eventId });
  };

  return (
    <div data-tour="events.sessions">
      <SessionsManager
        sessions={sessions.data ?? []}
        onCreate={async (draft) => {
          await create.mutateAsync({ eventId, ...draft });
          await refresh();
        }}
        onUpdate={async (id, draft) => {
          await update.mutateAsync({ id, ...draft });
          await refresh();
        }}
        onDelete={async (id) => {
          await remove.mutateAsync({ id });
          await refresh();
        }}
      />
    </div>
  );
}
