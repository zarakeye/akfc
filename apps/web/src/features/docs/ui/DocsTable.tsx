'use client';

import { Table, type Column } from '@zarakeye/react-table';
import { TABLE_STYLES } from "#components/ui/tableStyles.ts";
import { TABLE_TEXTS } from "#components/ui/tableTexts.ts";

interface DocsTableProps {
  /**
   * Columns header — accepts either:
   *  - a JSON string: '["Niveau","Question"]'
   *  - a JS array:    ["Niveau","Question"]
   */
  columnsJson: string | string[];
  /**
   * Rows content — accepts either:
   *  - a JSON string: '[["a","b"],["c","d"]]'
   *  - a JS 2D array: [["a","b"],["c","d"]]
   */
  rowsJson: string | string[][];
  title?: string;
}

/**
 * Parses a prop that can be either a JSON string or an already-parsed value.
 * Returns { value, error } where error is a human-readable message if parsing fails.
 */
function parseFlexibleJson<T>(
  input: unknown,
  propName: string,
): { value: T | null; error: string | null } {
  // Already an array — MDX may have pre-evaluated the expression.
  if (Array.isArray(input)) {
    return { value: input as T, error: null };
  }

  // String — standard JSON path.
  if (typeof input === 'string') {
    try {
      return { value: JSON.parse(input) as T, error: null };
    } catch (e) {
      const message = e instanceof Error ? e.message : String(e);
      return {
        value: null,
        error: `${propName}: JSON.parse failed — ${message}. Received: ${input.slice(0, 120)}${input.length > 120 ? '…' : ''}`,
      };
    }
  }

  return {
    value: null,
    error: `${propName}: expected string or array, got ${typeof input}`,
  };
}

export default function DocsTable({
  columnsJson,
  rowsJson,
  title,
}: DocsTableProps) {
  const { value: parsedColumns, error: columnsError } = parseFlexibleJson<
    string[]
  >(columnsJson, 'columnsJson');

  const { value: parsedRows, error: rowsError } = parseFlexibleJson<string[][]>(
    rowsJson,
    'rowsJson',
  );

  if (columnsError || rowsError || !parsedColumns || !parsedRows) {
    return (
      <div className="my-6 rounded-md border border-destructive/40 bg-destructive-muted p-4 text-sm text-destructive">
        <p className="font-semibold">DocsTable: invalid input</p>
        {columnsError ? (
          <p className="mt-2 opacity-80">{columnsError}</p>
        ) : null}
        {rowsError ? <p className="mt-2 opacity-80">{rowsError}</p> : null}
      </div>
    );
  }

  const columns: Column<Record<string, unknown>>[] = parsedColumns.map(
    (col, index) => ({
      property: `col_${index}`,
      displayName: col,
      type: 'string',
    }),
  );

  const rows: Record<string, unknown>[] = parsedRows.map((row, rowIndex) => {
    const obj: Record<string, unknown> = { __order: rowIndex };
    row.forEach((cell, index) => {
      obj[`col_${index}`] = cell;
    });
    return obj;
  });

  // Ordre de l'auteur conservé : la table trie par défaut sur sa première colonne. Trier sur
  // une propriété absente des colonnes ne compare rien (comparateur nul) → ordre d'origine.
  // Couleurs du thème (et non `text-white`, illisible sur le fond clair de la doc) ; cellules
  // à la ligne (`whitespace-normal`) pour les phrases longues. La marge intérieure des cellules
  // vient de la bibliothèque (rows.paddingX).
  //
  // En-tête NON collant : la bibliothèque pose `sticky top-0` sur la ligne d'en-tête, pensé pour une
  // table qui défile dans son propre cadre. Dans la doc, la table n'a pas de cadre qui défile : c'est
  // la page entière qui défile, et l'en-tête restait suspendu en haut de l'écran, par-dessus le
  // texte, tant que la table n'était pas sortie de la vue. `[&_thead_tr]:static` l'annule (sélecteur
  // plus précis que la classe `sticky` de la bibliothèque).
  return (
    <div className="my-6 w-full text-left [&_thead_tr]:static">
      {title ? (
        <p className="mb-3 text-sm font-semibold text-foreground">{title}</p>
      ) : null}
      <div className="my-6 rounded-2xl border border-border p-4 text-foreground">
        <Table
          columns={columns}
          rows={rows}
          defaultOrder={{ property: "__order", order: "asc" }}
          // Une table de doc s'affiche en entier : pas de pagination au-delà de 10 lignes.
          rangeLengthOptions={[Math.max(10, rows.length)]}
          styleClassNames={{ ...TABLE_STYLES, cells: "whitespace-normal align-top" }}
          textContent={TABLE_TEXTS}
        />
      </div>
    </div>
  );
}