'use client';

import { JSX } from 'react';
import { useRouter } from 'next/navigation';
import { trpc } from '#core/trpc/trpcClient.ts';
import { Table, type Column } from '@zarakeye/react-table';
import { TABLE_STYLES } from '#components/ui/tableStyles.ts';
import { TABLE_TEXTS } from '#components/ui/tableTexts.ts';
import type { DisciplineFamily } from '@prisma/client';
import { deleteColumn } from "#features/admin/common/delete/index.ts";

type FamilyRow = DisciplineFamily & { supprimer: number };

/**
 * DisciplineFamiliesTable
 *
 * Liste les familles de disciplines via `trpc.disciplineFamily.getAll.useQuery()`,
 * rendues avec `@zarakeye/react-table`. Mêmes conventions que CategoriesTable.
 */
export default function DisciplineFamiliesTable(): JSX.Element {
  const router = useRouter();
  const utils = trpc.useUtils();
  const remove = trpc.disciplineFamily.delete.useMutation();
  const { data: families, isLoading, isError } = trpc.disciplineFamily.getAll.useQuery();

  if (isLoading) return <div>Chargement…</div>;
  if (isError) return <div>Erreur lors du chargement des familles.</div>;

  const rows: FamilyRow[] = (families ?? []).map((f) => ({ ...f, supprimer: f.id }));

  const columns: Column<FamilyRow>[] = [
    { property: 'id', displayName: 'ID', type: 'number' },
    { property: 'name', displayName: 'Nom', type: 'string' },
    { property: 'slug', displayName: 'Slug', type: 'string' },
    { property: 'sortOrder', displayName: 'Ordre', type: 'number' },
    deleteColumn(rows, {
      entityLabel: 'la famille',
      nameOf: (r) => r.name,
      consequence: 'Refusée tant que des disciplines y sont rattachées.',
      onDelete: async (r) => {
        await remove.mutateAsync({ id: r.id });
        await utils.disciplineFamily.getAll.invalidate();
      },
    }),
  ];

  return (
    <Table
      styleClassNames={TABLE_STYLES}
      textContent={TABLE_TEXTS}
      columns={columns}
      rows={rows}
      onRowClick={(row: FamilyRow | null) => {
        if (row) router.push(`/dashboard/discipline-families/${row.id}`);
      }}
    />
  );
}