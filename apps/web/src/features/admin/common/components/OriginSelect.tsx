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
export interface OriginSelectProps extends Partial<A11yProps> {
  /**
   * ID de l'origine sélectionnée. `null` = « Aucune » sélectionnée.
   * Sémantique métier : `null` est une valeur valide pour une discipline
   * sans origine renseignée, ou pour un stage/event sans rattachement
   * culturel.
   */
  value: number | null;
  /** Notifié au changement avec le nouvel ID ou `null`. */
  onChange: (value: number | null) => void;
  /** Optionnel : classes Tailwind supplémentaires. */
  className?: string;
  /** Optionnel : label pour l'option « Aucune ». Default "— Aucune —". */
  emptyLabel?: string;
}

/* ─────────────────────────────────────────────────────────────────────── */
/*  Composant                                                              */
/* ─────────────────────────────────────────────────────────────────────── */

/**
 * Sélecteur d'origine culturelle branché sur `origin.getAll`. Affiche
 * le `flag` (s'il existe) suivi du `name`. Le router retourne déjà les
 * origines triées par `sortOrder` puis `name`.
 *
 * `value === null` = « Aucune ». Aligne avec la sémantique métier :
 * `Discipline.originId`, `Stage.originId`, `Event.originId` sont tous
 * nullables.
 *
 * Utilisé par les formulaires des disciplines, des stages et des
 * évènements. Vit dans `features/admin/common/components/` parce qu'il
 * n'est spécifique à aucune entité métier, comme `DisciplineSelect` et
 * `InstructorSelect`.
 */
export function OriginSelect({
  value,
  onChange,
  className,
  emptyLabel = "— Aucune —",
  ...aria
}: OriginSelectProps) {
  const { data: origins, isLoading } = trpc.origin.getAll.useQuery();

  return (
    <select
      {...aria}
      value={value === null ? "" : String(value)}
      onChange={(e) =>
        onChange(e.target.value === "" ? null : Number(e.target.value))
      }
      className={
        className ??
        "rounded border border-input bg-background px-2 py-1 text-sm"
      }
    >
      <option value="">{isLoading ? "Chargement…" : emptyLabel}</option>
      {origins?.map((o) => (
        <option key={o.id} value={String(o.id)}>
          {o.flag ? `${o.flag} ${o.name}` : o.name}
        </option>
      ))}
    </select>
  );
}