"use client"

import { currentLabel, pushReadingOrigin } from "#features/docs/lib/readingReturn.ts"

/**
 * Le retour depuis le glossaire : un clic sur un terme (ou sur un lien de son infobulle) empile la
 * page et l'ancre EXACTE du terme cliqué dans la pile des retours de lecture (`readingReturn.ts`).
 * La pastille « Reprendre la lecture », commune à toute la doc, y ramène, sous le paragraphe qu'on
 * lisait.
 */
export function rememberTermOrigin(anchor: string, glossaryPath: string) {
  // Depuis le glossaire lui-même, on circule entre termes : rien à reprendre.
  if (window.location.pathname === glossaryPath) return
  pushReadingOrigin({ href: `${window.location.pathname}#${anchor}`, label: currentLabel() })
}
