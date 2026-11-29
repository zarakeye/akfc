import type { ChapterEntities } from "#features/docs/entities/chapterGraph.ts"

export interface DocFrontmatter {
  title: string
  description?: string
  section?: string
  order?: number
  /** Entités du schéma Prisma mobilisées par le chapitre, et leurs propriétés citées (carte des entités). */
  entities?: ChapterEntities | null
  /** Parcours du chapitre, tels qu'écrits dans l'en-tête (résolus par features/docs/entities/stories). */
  stories?: unknown
  /**
   * Ce que le chapitre ajoute au schéma Prisma, dans l'ordre de lecture de la doc : les propriétés
   * qu'il fait naître, par modèle (un modèle naît avec ses premières propriétés), et le nom de la
   * migration correspondante. Lu par features/docs/entities/schemaTimeline.ts, vérifié par
   * scripts/check-doc-schema.mjs.
   */
  schema?: ChapterSchema | null
}

export interface ChapterSchema {
  /** Nom de la migration (`prisma migrate dev --name …`) : minuscules, chiffres et `_`. */
  migration?: string
  /** Propriétés que le chapitre fait naître, par modèle. */
  adds?: Record<string, string[]>
}

export interface DocPage extends DocFrontmatter {
  slug: string[]
  /** Numéro du chapitre dans son espace (« 7.2 »), calculé par la navigation ; absent pour l'accueil. */
  number?: string
}

export interface TocItem {
  id: string
  depth: number
  value: string
  displayValue: string
}
