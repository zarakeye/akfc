"use client";

import { JSX, useState } from "react";
import Link from "next/link";
import { ArrowLeft } from "lucide-react";

import { trpc } from "#core/trpc/trpcClient.ts";
import { EventForm } from "#features/admin/events/forms/EventForm.tsx";
import type { EventInput } from "@akfc/contracts/events/event.schema.ts";
import { SuccessRedirect } from "#features/admin/common/components/SuccessRedirect.tsx";

/** Création d'un évènement — `/(admin)/dashboard/events/create`. */
export default function CreateEventPage(): JSX.Element {
  const utils = trpc.useUtils();
  const createMutation = trpc.event.create.useMutation();
  const [createdId, setCreatedId] = useState<number | null>(null);

  const handleSubmit = async (input: EventInput): Promise<void> => {
    const created = await createMutation.mutateAsync(input);
    await utils.event.getAllAdmin.invalidate();
    await utils.event.getAll.invalidate();
    setCreatedId(created.id);
  };

  return (
    <div>
      <Link
        href="/dashboard/events"
        className="mb-4 inline-flex items-center gap-1 text-sm text-muted-foreground hover:text-foreground"
      >
        <ArrowLeft className="h-4 w-4" />
        Retour à la liste
      </Link>
      <h2 className="mb-4 text-2xl font-bold">Créer un évènement</h2>

      {createdId != null ? (
        <SuccessRedirect
          target={`/dashboard/events/${createdId}`}
          message="Évènement créé."
        />
      ) : (
        <EventForm onSubmit={handleSubmit} submitLabel="Créer" />
      )}
    </div>
  );
}