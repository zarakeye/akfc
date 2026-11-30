import { generateDocsIndex } from "#features/docs/lib/docs.index.ts"
import { getNumberedDoc } from "#features/docs/lib/docs.navigation.ts"
import { getSpace } from "#features/docs/lib/docs.spaces.ts"
import { slugifyHeading } from "#features/docs/lib/slugifyHeading.ts"
import type { DocPage } from "#features/docs/lib/docs.types.ts"

/**
 * Un chapitre visé par son chemin (« dev/api/valider-l-entree ») : la page numérotée par la
 * navigation (son numéro suit les déplacements) et le lien, vers une section s'il y en a une.
 * null si le chapitre n'existe pas (check-doc-components l'aurait refusé).
 */
export function resolveDocRef(vers: string, section?: string): { page: DocPage; href: string } | null {
  const slug = vers.split("/").filter(Boolean)
  const space = getSpace(slug[0])
  const target = space ? getNumberedDoc(generateDocsIndex(space.id).pages, slug) : null
  if (!target) return null
  return { page: target.page, href: `/docs/${slug.join("/")}${section ? `#${slugifyHeading(section)}` : ""}` }
}

/** « 22.1 Publier une actualité », ou le seul titre pour une page sans numéro (un plan). */
export const docLabel = (page: DocPage): string => (page.number ? `${page.number} ${page.title}` : page.title)
