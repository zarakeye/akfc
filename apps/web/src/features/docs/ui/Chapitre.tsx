import Link from "next/link"

import { resolveDocRef } from "#features/docs/ui/docRef.ts"

interface ChapitreProps {
  /** Le chapitre cité, chemin complet sans extension : "dev/actualites/publier-une-actualite". */
  vers: string
}

/**
 * Un chapitre cité par son titre, dans la prose d'un plan de partie : « 22.1 Publier une
 * actualité », en lien. Le numéro et le titre viennent du chapitre lui-même : un titre changé ou
 * un chapitre déplacé se répercutent ici sans réécriture. check-doc-prerequis vérifie qu'un plan
 * cite tous les chapitres de sa partie.
 */
export function Chapitre({ vers }: ChapitreProps) {
  const target = resolveDocRef(vers)
  if (!target) return <span className="font-semibold text-destructive">⚠ chapitre introuvable : {vers}</span>
  return (
    <Link href={target.href} className="font-medium underline underline-offset-2 hover:text-foreground">
      {target.page.number ? <span className="tabular-nums">{target.page.number}</span> : null}
      {target.page.number ? " " : ""}« {target.page.title} »
    </Link>
  )
}
