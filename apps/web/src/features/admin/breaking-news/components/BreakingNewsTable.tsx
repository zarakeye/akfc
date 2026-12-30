"use client";

import { type JSX } from "react";
import { useRouter } from "next/navigation";
import { Table, type Column } from "@zarakeye/react-table";
import { TABLE_STYLES } from "#components/ui/tableStyles.ts";
import { TABLE_TEXTS } from "#components/ui/tableTexts.ts";
import { trpc } from "#core/trpc/trpcClient.ts";
import { deleteColumn } from "#features/admin/common/delete/index.ts";

type NewsRow = {
  id: number;
  title: string;
  statut: string;
  expiration: string;
  supprimer: number;
};

function formatDate(d: Date): string {
  return new Date(d).toLocaleDateString("fr-FR");
}

/** Statut lisible — l'expiration prime sur la publication. */
function statut(publicationDate: Date | null, expiresAt: Date | null): string {
  const now = new Date();
  if (expiresAt && new Date(expiresAt) <= now) return "Expirée";
  if (!publicationDate) return "Brouillon";
  return new Date(publicationDate) > now
    ? `Programmée le ${formatDate(publicationDate)}`
    : `Publiée le ${formatDate(publicationDate)}`;
}

/** Liste des flashs info — clic → édition directe (pas de fiche dédiée). */
export default function BreakingNewsTable(): JSX.Element {
  const router = useRouter();
  const utils = trpc.useUtils();
  const remove = trpc.breakingNews.delete.useMutation();
  const { data, isLoading, isError } = trpc.breakingNews.getAllAdmin.useQuery();

  if (isLoading) return <div>Chargement…</div>;
  if (isError) return <div>Erreur lors du chargement des flashs info.</div>;

  const rows: NewsRow[] = (data ?? []).map((n) => ({
    id: n.id,
    title: n.title,
    statut: statut(n.publicationDate, n.expiresAt),
    expiration: n.expiresAt ? formatDate(n.expiresAt) : "—",
    supprimer: n.id,
  }));

  const columns: Column<NewsRow>[] = [
    { property: "title", displayName: "Titre", type: "string" },
    { property: "statut", displayName: "Statut", type: "string" },
    { property: "expiration", displayName: "Expire le", type: "string" },
    deleteColumn(rows, {
      entityLabel: "le flash info",
      nameOf: (r) => r.title,
      onDelete: async (r) => {
        await remove.mutateAsync({ id: r.id });
        await Promise.all([utils.breakingNews.getAllAdmin.invalidate(), utils.breakingNews.getActive.invalidate()]);
      },
    }),
  ];

  return (
    <Table
      styleClassNames={TABLE_STYLES}
      textContent={TABLE_TEXTS}
      columns={columns}
      rows={rows}
      onRowClick={(row: NewsRow | null) => {
        if (row) router.push(`/dashboard/breaking-news/${row.id}/edit`);
      }}
    />
  );
}
