import Link from "next/link"

import { docLabel, resolveDocRef } from "#features/docs/ui/docRef.ts"

interface CfProps {
  /** Le chapitre auquel on renvoie, chemin complet sans extension : "dev/api/valider-l-entree". */
  vers: string
  /** Facultatif : le titre exact d'une section de ce chapitre (texte de son « ## »). */
  section?: string
}

/**
 * Un renvoi dans le fil du texte : « (cf. 10.7 Valider l'entrée) ». Contrairement à la promesse, il
 * n'explique rien et peut viser un chapitre passé comme à venir ; il permet de lire la doc dans le
 * désordre. Numéro calculé par la navigation ; cible vérifiée par check-doc-components.
 */
export function Cf({ vers, section }: CfProps) {
  const target = resolveDocRef(vers, section)
  if (!target) return <span className="font-semibold text-destructive">(cf. ⚠ chapitre introuvable : {vers})</span>
  return (
    <span className="whitespace-nowrap">
      (cf.{" "}
      <Link href={target.href} className="font-medium underline underline-offset-2 hover:text-foreground">
        {docLabel(target.page)}
        {section ? ` · ${section}` : ""}
      </Link>
      )
    </span>
  )
}
