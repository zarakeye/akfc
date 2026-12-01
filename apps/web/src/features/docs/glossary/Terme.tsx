import type { ReactNode } from "react"

import { GLOSSARIES, type GlossarySpace } from "#features/docs/glossary/glossary.ts"

/**
 * Un terme du glossaire dans le texte d'un chapitre. Inséré par `remarkGlossary`, jamais écrit à la
 * main. C'est un simple lien, sans JavaScript à lui : la carte du survol, le geste au doigt et le
 * retour sont gérés une seule fois pour toute la page par `GlossaireCartes`, qui reconnaît les
 * termes à leur attribut `data-glossaire`. Une page peut citer plus de cent termes : une carte par
 * occurrence, c'était autant de composants à hydrater et de définitions recopiées.
 */
export function Terme({
  id,
  anchor,
  space = "dev",
  discret = false,
  children,
}: {
  id: string
  anchor: string
  /** L'espace du glossaire : un même identifiant peut exister dans le Guide et dans l'Admin. */
  space?: GlossarySpace
  /** Un mot courant déjà souligné plus haut dans la section : souligné au survol seulement. */
  discret?: boolean
  children: ReactNode
}) {
  const glossary = GLOSSARIES[space]
  if (!glossary.entry(id)) return <>{children}</>
  return (
    <a
      id={anchor}
      href={glossary.href(id)}
      data-glossaire={id}
      className={`scroll-mt-24 cursor-help rounded-sm text-inherit underline decoration-dotted decoration-1 underline-offset-[3px] hover:decoration-foreground target:bg-warning-muted ${discret ? "decoration-transparent" : "decoration-muted-foreground/60"}`}
    >
      {children}
    </a>
  )
}
