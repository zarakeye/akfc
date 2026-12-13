"use client";

import { JSX, use, useState } from "react";
import Link from "next/link";
import { ArrowLeft, Trash2 } from "lucide-react";

import { trpc } from "#core/trpc/trpcClient.ts";
import { SeminarForm } from "#features/admin/seminars/forms/SeminarForm.tsx";
import type { SeminarInput } from "@akfc/contracts/seminars/seminar.schema.ts";
import { SuccessRedirect } from "#features/admin/common/components/SuccessRedirect.tsx";
import { SessionsManager } from "#features/admin/common/components/SessionsManager.tsx";
import { useConfirm } from "#components/ui/useConfirm.tsx";

/**
 * Édition d'un stage — `/(admin)/dashboard/seminars/[id]/edit`.
 * `getById` (inclut `animators`) → `SeminarForm initial` → `stage.update` →
 * invalidation → `SuccessRedirect` vers la fiche.
 */
export default function EditStagePage({
  params,
}: {
  params: Promise<{ id: string }>;
}): JSX.Element {
  const { id } = use(params);
  const { confirm, dialog: confirmDialog } = useConfirm();
  const seminarId = Number(id);
  const utils = trpc.useUtils();
  const updateMutation = trpc.seminar.update.useMutation();
  const deleteMutation = trpc.seminar.delete.useMutation();
  const [done, setDone] = useState(false);
  const [deleted, setDeleted] = useState(false);
  const [deleting, setDeleting] = useState(false);

  const {
    data: stage,
    isLoading,
    isError,
  } = trpc.seminar.getByIdAdmin.useQuery(
    { id: seminarId },
    { enabled: Number.isFinite(seminarId) && seminarId > 0 },
  );

  if (isLoading) return <div>Chargement du stage…</div>;
  if (isError || !stage) {
    return <div className="text-destructive">Stage introuvable.</div>;
  }

  const handleSubmit = async (input: SeminarInput): Promise<void> => {
    await updateMutation.mutateAsync({ id: seminarId, ...input });
    await utils.seminar.getAllAdmin.invalidate();
    await utils.seminar.getByIdAdmin.invalidate({ id: seminarId });
    setDone(true);
  };

  const handleDelete = async (): Promise<void> => {
    if (!(await confirm({ title: "Supprimer ce stage ?", description: "Cette action est irréversible." }))) return;
    setDeleting(true);
    try {
      await deleteMutation.mutateAsync({ id: seminarId });
      await utils.seminar.getAllAdmin.invalidate();
      setDeleted(true);
    } finally {
      setDeleting(false);
    }
  };

  return (
    <div>
      {confirmDialog}
      <Link
        href={`/dashboard/seminars/${seminarId}`}
        className="mb-4 inline-flex items-center gap-1 text-sm text-muted-foreground hover:text-foreground"
      >
        <ArrowLeft className="h-4 w-4" />
        Retour à la fiche
      </Link>
      <h2 className="mb-4 text-2xl font-bold">Éditer le stage</h2>

      {done ? (
        <SuccessRedirect
          target={`/dashboard/seminars/${seminarId}`}
          message="Stage mis à jour."
        />
      ) : deleted ? (
        <SuccessRedirect target="/dashboard/seminars" message="Stage supprimé." />
      ) : (
        <>
          <SeminarForm
            initial={stage}
            onSubmit={handleSubmit}
            submitLabel="Enregistrer"
          />
          <SeminarSessions seminarId={seminarId} />
          <div className="mt-8 border-t pt-4">
            <button
              type="button"
              onClick={handleDelete}
              disabled={deleting}
              className="inline-flex items-center gap-1 rounded-md border border-destructive/40 px-3 py-2 text-sm font-medium text-destructive hover:bg-destructive-muted disabled:opacity-50"
            >
              <Trash2 className="h-4 w-4" />
              {deleting ? "Suppression…" : "Supprimer le stage"}
            </button>
          </div>
        </>
      )}
    </div>
  );
}

/**
 * Les séances datées du stage : chacune s'enregistre aussitôt (procédures `seminarSession.*`),
 * indépendamment du formulaire au-dessus. Sans séance, il n'apparaît pas dans l'agenda.
 */
function SeminarSessions({ seminarId }: { seminarId: number }): JSX.Element {
  const utils = trpc.useUtils();
  const sessions = trpc.seminarSession.getAllBySeminar.useQuery({ seminarId });
  const create = trpc.seminarSession.create.useMutation();
  const update = trpc.seminarSession.update.useMutation();
  const remove = trpc.seminarSession.delete.useMutation();
  const refresh = async (): Promise<void> => {
    await utils.seminarSession.getAllBySeminar.invalidate({ seminarId });
    await utils.seminar.getByIdAdmin.invalidate({ id: seminarId });
  };

  return (
    <div data-tour="seminars.sessions">
      <SessionsManager
        sessions={sessions.data ?? []}
        onCreate={async (draft) => {
          await create.mutateAsync({ seminarId, ...draft });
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
