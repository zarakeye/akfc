import Link from "next/link"
import type { ReactNode } from "react"

import { generateDocsIndex } from "#features/docs/lib/docs.index.ts"
import { PARCOURS_EXPRESS, rangExpress } from "#features/docs/lib/parcoursExpress.ts"
import { docLabel } from "#features/docs/ui/docRef.ts"

/** Un chapitre de la doc dev, par son numéro et son titre (« 1.2 Les outils »). */
function makeLabel() {
  const { navigation } = generateDocsIndex("dev")
  const pages = new Map(navigation.flatMap((g) => g.items).map((p) => [p.slug.join("/"), p]))
  return (slug: string) => {
    const page = pages.get(slug)
    return page ? docLabel(page) : slug
  }
}

/** Le texte d'un bandeau : {n} devient un lien vers le chapitre sauté, `x` du code. */
function renderTexte(texte: string, sautes: string[], label: (slug: string) => string): ReactNode[] {
  return texte.split(/(\{\d+\}|`[^`]+`)/).map((part, i) => {
    const ref = /^\{(\d+)\}$/.exec(part)
    if (ref) {
      const slug = sautes[Number(ref[1])]
      return (
        <Link key={i} href={`/docs/${slug}`} className="font-medium text-foreground underline underline-offset-2">
          {label(slug)}
        </Link>
      )
    }
    if (part.startsWith("`")) return <code key={i}>{part.slice(1, -1)}</code>
    return part
  })
}

/**
 * En tête d'un chapitre du parcours express : sa place (« Parcours express · 4/11 »), le précédent
 * et le suivant du parcours, et ce que le chapitre suppose que le parcours a sauté. Rien ailleurs.
 */
export function BandeauExpress({ slug }: { slug: string }) {
  const rang = rangExpress(slug)
  if (rang === -1) return null
  const { chapitres, page } = PARCOURS_EXPRESS
  const etape = chapitres[rang]
  const label = makeLabel()
  const prev = chapitres[rang - 1]
  const next = chapitres[rang + 1]

  return (
    <aside aria-label="Parcours express" className="mt-6 rounded-lg border border-brand/40 bg-brand/5 px-4 py-3 text-sm">
      <div className="flex flex-wrap items-center justify-between gap-2">
        <Link href={`/docs/${page}`} className="font-semibold text-brand hover:underline">
          Parcours express · {rang + 1}/{chapitres.length}
        </Link>
        <span className="flex gap-3 text-muted-foreground">
          {prev ? (
            <Link href={`/docs/${prev.vers}`} className="hover:text-foreground hover:underline">
              ← {label(prev.vers)}
            </Link>
          ) : null}
          {next ? (
            <Link href={`/docs/${next.vers}`} className="hover:text-foreground hover:underline">
              {label(next.vers)} →
            </Link>
          ) : null}
        </span>
      </div>
      <p className="mt-2 text-muted-foreground">{renderTexte(etape.texte, etape.sautes, label)}</p>
    </aside>
  )
}

/** Sur la page du parcours : la liste des onze chapitres, numéros et titres calculés. */
export function ParcoursExpressListe() {
  const label = makeLabel()
  return (
    <ol className="not-prose my-6 space-y-1.5 rounded-lg border bg-muted/30 p-5 text-sm">
      {PARCOURS_EXPRESS.chapitres.map((c, i) => (
        <li key={c.vers} className="flex gap-2">
          <span className="w-6 shrink-0 text-right tabular-nums text-muted-foreground">{i + 1}.</span>
          <Link href={`/docs/${c.vers}`} className="text-foreground hover:underline">
            {label(c.vers)}
          </Link>
        </li>
      ))}
    </ol>
  )
}
