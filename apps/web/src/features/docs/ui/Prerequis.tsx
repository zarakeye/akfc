import Link from "next/link"

import { generateDocsIndex } from "#features/docs/lib/docs.index.ts"
import { getSpace } from "#features/docs/lib/docs.spaces.ts"
import type { DocPage } from "#features/docs/lib/docs.types.ts"
import { docLabel } from "#features/docs/ui/docRef.ts"

interface PrerequisProps {
  /** Le chapitre courant, chemin complet (« dev/actualites/reagir-et-voter »). */
  slug: string
  /** Ses prérequis directs, tels que son en-tête les déclare. */
  direct: string[]
}

/**
 * « Avant ce chapitre » : les chapitres à avoir lus pour suivre celui-ci, pour qui ne lit pas la doc
 * dans l'ordre. Chaque chapitre ne déclare que ses prérequis directs ; la chaîne complète (ce que
 * ceux-ci supposent à leur tour) est calculée ici, et rangée dans l'ordre de lecture. Les directs
 * sont mis en avant. Une liste vide : le chapitre se lit seul.
 */
export function Prerequis({ slug, direct }: PrerequisProps) {
  const space = getSpace(slug.split("/")[0])
  if (!space) return null
  const { navigation, bySlug } = generateDocsIndex(space.id)
  const reading = navigation.flatMap((group) => group.items)
  const rank = new Map(reading.map((page, i) => [page.slug.join("/"), i]))
  const numbered = new Map(reading.map((page) => [page.slug.join("/"), page]))

  // La chaîne complète : on remonte les prérequis des prérequis.
  const all = new Set<string>()
  const stack = [...direct]
  while (stack.length) {
    const key = stack.pop()!
    if (all.has(key) || key === slug) continue
    all.add(key)
    stack.push(...(bySlug.get(key)?.prerequis ?? []))
  }
  const pages = [...all]
    .map((key) => numbered.get(key))
    .filter((page): page is DocPage => page !== undefined)
    .sort((a, b) => (rank.get(a.slug.join("/")) ?? 0) - (rank.get(b.slug.join("/")) ?? 0))
  const isDirect = new Set(direct)
  const isPlan = bySlug.get(slug)?.kind === "plan"

  return (
    <aside aria-label="Prérequis" className="mt-6 rounded-lg border border-border bg-muted px-4 py-3 text-sm">
      <p className="font-semibold text-foreground">{isPlan ? "Avant cette partie" : "Avant ce chapitre"}</p>
      {pages.length === 0 ? (
        <p className="mt-1 text-muted-foreground">Se lit seul : aucun chapitre à avoir lu avant.</p>
      ) : (
          <ul className="mt-2 flex flex-col gap-1">
            {pages.map((page) => {
              const key = page.slug.join("/")
              return (
                <li key={key} className={isDirect.has(key) ? "text-foreground" : "text-muted-foreground"}>
                  <Link href={`/docs/${key}`} className="underline-offset-2 hover:underline">
                    {docLabel(page)}
                  </Link>
                  {isDirect.has(key) ? null : <span className="ml-2 text-xs italic">(supposé par un prérequis)</span>}
                </li>
              )
            })}
          </ul>
      )}
    </aside>
  )
}
