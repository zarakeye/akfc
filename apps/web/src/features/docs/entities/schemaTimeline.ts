import { cache } from "react";

import { generateDocsIndex } from "#features/docs/lib/docs.index.ts";
import type { DocSpaceId } from "#features/docs/lib/docs.spaces.ts";
import type { DocPage } from "#features/docs/lib/docs.types.ts";

/*
 * Le schéma, tel que la doc l'a construit jusqu'à un chapitre.
 *
 * Chaque chapitre déclare dans son en-tête ce qu'il ajoute au schéma (`schema: adds:`). En suivant
 * l'ordre de lecture (celui de la barre latérale), on sait, à chaque chapitre, quelles propriétés
 * le lecteur connaît déjà et lesquelles naissent ici. Le modèle complet reste dans
 * prisma/schema.prisma : cet ordre est celui dans lequel il se comprend, pas l'historique des
 * migrations du dépôt.
 */

export type SchemaStage = {
  /** Propriétés présentées par les chapitres précédents, par modèle. */
  before: Map<string, Set<string>>;
  /** Propriétés que ce chapitre fait naître, par modèle. */
  adds: Map<string, string[]>;
  /** Nom de la migration du chapitre. */
  migration: string | null;
};

/** L'état du schéma au chapitre `slugKey` (« dev/donnees/le-noyau ») de l'espace `space`. */
export const getSchemaStage = cache((space: DocSpaceId, slugKey: string): SchemaStage => {
  const before = new Map<string, Set<string>>();
  for (const group of generateDocsIndex(space).navigation) {
    for (const page of group.items as DocPage[]) {
      const adds = page.schema?.adds ?? {};
      if (page.slug.join("/") === slugKey) {
        return { before, adds: new Map(Object.entries(adds)), migration: page.schema?.migration ?? null };
      }
      for (const [model, fields] of Object.entries(adds)) {
        const known = before.get(model) ?? new Set<string>();
        for (const f of fields) known.add(f);
        before.set(model, known);
      }
    }
  }
  return { before, adds: new Map(), migration: null };
});
