import Link from "next/link"

import { generateDocsIndex } from "#features/docs/lib/docs.index.ts"
import { ETAPES } from "#features/docs/lib/etapes.ts"

/**
 * Le contenu d'une étape de lecture, sur sa page d'ouverture : ses parties et leurs chapitres, avec
 * leurs numéros, calculés depuis la navigation (rien à tenir à jour à la main). `numero` absent : le
 * hors-parcours.
 */
export function EtapeSommaire({ numero }: { numero?: number }) {
  const etape = ETAPES.find((e) => e.numero === (numero ?? null))
  if (!etape) return null
  const { navigation } = generateDocsIndex("dev")
  const parts = navigation.filter((group) => etape.sections.includes(group.section))

  return (
    <div className="not-prose my-6 space-y-5 rounded-lg border bg-muted/30 p-5">
      <p className="text-sm font-semibold text-foreground">Au programme</p>
      {parts.map((part) => (
        <div key={part.section}>
          <p className="mb-1.5 text-sm font-semibold text-foreground">
            {part.number ? <span className="mr-1.5 tabular-nums">{part.number}.</span> : null}
            {part.section}
          </p>
          <ul className="ml-3 space-y-1 border-l pl-3 text-sm">
            {part.items
              .filter((doc) => doc.kind !== "etape")
              .map((doc) => (
                <li key={doc.slug.join("/")}>
                  <Link href={`/docs/${doc.slug.join("/")}`} className="text-muted-foreground hover:text-foreground hover:underline">
                    <span className="mr-1.5 text-xs tabular-nums">{doc.number ?? (doc.kind === "plan" ? "plan" : "")}</span>
                    {doc.title}
                  </Link>
                </li>
              ))}
          </ul>
        </div>
      ))}
    </div>
  )
}
