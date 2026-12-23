"use client";

import { trpc } from "#core/trpc/trpcClient.ts";
import type { A11yProps } from "#components/ui/FormRow.tsx";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Types                                                                  */
/* ─────────────────────────────────────────────────────────────────────── */

/**
 * `id`, `aria-invalid`, `aria-describedby` : posés sur le `<select>`, pour qu'un libellé le désigne
 * et qu'un lecteur d'écran annonce son erreur. `FormRow` les fournit (`a11y`).
 */
export interface FamilySelectProps extends Partial<A11yProps> {
  /** Famille sélectionnée (`null` = aucune). */
  value: number | null;
  /** Appelée au changement. `null` quand l'admin choisit « Aucune ». */
  onChange: (value: number | null) => void;
}

/* ─────────────────────────────────────────────────────────────────────── */
/*  Composant                                                              */
/* ─────────────────────────────────────────────────────────────────────── */

/**
 * Sélecteur de `DisciplineFamily`, branché sur `disciplineFamily.getAll`, comme les autres
 * sélecteurs de `features/admin/common/components/` (`OriginSelect`, `CategorySelect`…).
 *
 * La famille est **optionnelle** sur une discipline, d'où l'option
 * « Aucune » (value `0` côté DOM, mappée vers `null`). Calqué sur le
 * contrat de `OriginSelect` : `value: number | null` / `onChange`.
 */
export function FamilySelect({ value, onChange, ...aria }: FamilySelectProps) {
  const { data: families, isLoading } = trpc.disciplineFamily.getAll.useQuery();

  return (
    <select
      {...aria}
      value={value ?? 0}
      onChange={(e) => {
        const next = Number(e.target.value);
        onChange(next === 0 ? null : next);
      }}
      disabled={isLoading}
      className="rounded border border-input bg-background px-2 py-1 disabled:opacity-50"
    >
      <option value={0}>{isLoading ? "Chargement…" : "Aucune"}</option>
      {families?.map((family) => (
        <option key={family.id} value={family.id}>
          {family.name}
        </option>
      ))}
    </select>
  );
}
