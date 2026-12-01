import data from "#features/docs/lib/parcoursExpress.json"

/**
 * Le parcours express de la doc développeur : onze chapitres existants, environ 4 heures, de la
 * page blanche à une fonctionnalité en production. Rien n'est réécrit : chaque chapitre du parcours
 * reçoit un bandeau (ui/BandeauExpress.tsx) qui dit sa place, le précédent et le suivant, et ce
 * qu'il suppose que le parcours a sauté.
 *
 * `sautes` : les prérequis DIRECTS du chapitre qui ne sont pas dans le parcours ; `texte` les cite
 * par {0}, {1}… (rendus comme des renvois numérotés). La garde (check-doc-prerequis) vérifie que
 * la liste suit les en-têtes des chapitres : un prérequis ajouté plus tard ne peut pas être oublié.
 */
export interface EtapeExpress {
  vers: string
  sautes: string[]
  texte: string
}

export const PARCOURS_EXPRESS: { page: string; chapitres: EtapeExpress[] } = data

/** La place d'un chapitre dans le parcours (0 pour le premier), ou -1. */
export function rangExpress(slug: string): number {
  return PARCOURS_EXPRESS.chapitres.findIndex((c) => c.vers === slug)
}
