"use client";

import { trpc } from "#core/trpc/trpcClient.ts";
import type { A11yProps } from "#components/ui/FormRow.tsx";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Props                                                                  */
/* ─────────────────────────────────────────────────────────────────────── */

/**
 * `id`, `aria-invalid`, `aria-describedby` : posés sur le `<select>`, pour qu'un libellé le désigne
 * et qu'un lecteur d'écran annonce son erreur. `FormRow` les fournit (`a11y`).
 */
export interface CategorySelectProps extends Partial<A11yProps> {
  /**
   * ID de la catégorie sélectionnée. `0` = placeholder (rien de choisi).
   * Convention alignée sur `DisciplineSelect`.
   */
  value: number;
  /** Notifié au changement avec le nouvel ID. */
  onChange: (value: number) => void;
  /** Optionnel : classes Tailwind supplémentaires. */
  className?: string;
}

/* ─────────────────────────────────────────────────────────────────────── */
/*  Composant                                                              */
/* ─────────────────────────────────────────────────────────────────────── */

/**
 * Sélecteur de Category branché sur `category.getAll`. Affiche le
 * `type` de chaque catégorie (qui sert de libellé d'affichage) et
 * retourne son `id`.
 *
 * Convention : `value === 0` représente « rien de sélectionné », et
 * fait apparaître une option placeholder en tête de liste. Le caller
 * doit valider que la valeur finale est différente de 0 avant de
 * soumettre (cf. DisciplineForm).
 *
 * Réutilisable dans tout formulaire qui doit sélectionner une catégorie.
 * Vit sous `features/admin/common/components/` parce qu'il n'est
 * spécifique à aucune entité métier.
 */
export function CategorySelect({
  value,
  onChange,
  className,
  ...aria
}: CategorySelectProps) {
  const { data: categories, isLoading } = trpc.category.getAll.useQuery();

  return (
    <select
      {...aria}
      value={String(value)}
      onChange={(e) => onChange(Number(e.target.value))}
      className={
        className ??
        "rounded border border-input bg-background px-2 py-1 text-sm"
      }
    >
      <option value="0">
        {isLoading ? "Chargement…" : "— Sélectionner une catégorie —"}
      </option>
      {categories?.map((c) => (
        <option key={c.id} value={String(c.id)}>
          {c.type}
        </option>
      ))}
    </select>
  );
}