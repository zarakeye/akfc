import etapesJson from "#features/docs/lib/etapes.json"

/**
 * Les étapes de lecture de la doc développeur : des parties consécutives regroupées autour d'une
 * question (« Qui a le droit ? »), de 2 à 5 heures chacune. Un itinéraire conseillé, superposé aux
 * parties : il ne change ni leur ordre ni la numérotation des chapitres. Le dernier groupe, sans
 * numéro, est le hors-parcours (les études de cas).
 *
 * La donnée est en JSON pour que la garde (scripts/check-doc-etapes.mjs) la lise telle quelle :
 * chaque partie numérotée appartient à une étape et une seule, dans l'ordre de lecture, et chaque
 * étape a sa page d'ouverture (`kind: etape`).
 */
export interface Etape {
  /** Rang de l'étape ; null pour le hors-parcours. */
  numero: number | null
  titre: string
  /** La page d'ouverture, chemin complet sans extension. */
  page: string
  /** Les parties de l'étape, par leur nom (`section`), dans l'ordre de lecture. */
  sections: string[]
}

export const ETAPES: readonly Etape[] = etapesJson as Etape[]

/** « Étape 3 · Dialoguer avec le serveur », ou « Hors-parcours · Les outils du projet ». */
export function etapeLabel(etape: Etape): string {
  return `${etape.numero === null ? "Hors-parcours" : `Étape ${etape.numero}`} · ${etape.titre}`
}

/** L'étape d'une partie, s'il y en a une (l'introduction et l'annexe n'en ont pas). */
export function etapeOfSection(section: string): Etape | null {
  return ETAPES.find((e) => e.sections.includes(section)) ?? null
}
