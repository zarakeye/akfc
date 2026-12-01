"use client"

import { useSyncExternalStore } from "react"

/**
 * La pile des retours de lecture : d'où vient le lecteur qui a suivi un renvoi.
 *
 * Chaque clic sur un renvoi interne (un `Cf`, un `Chapitre`, une `Promesse`, un lien vers la doc, un
 * terme du glossaire ou un lien de son infobulle) empile l'endroit qu'on quitte : la page, le titre
 * de section le plus proche, et le rang du paragraphe. La pastille « Reprendre la lecture » dépile,
 * un niveau à la fois : on revient de 6.4 à 11.6, puis de 11.6 à 22.1.
 *
 * Gardée pour l'onglet (sessionStorage) : elle survit au changement de page et au rechargement, pas
 * à la fermeture. Un état React ne survivrait pas à la navigation, et un pourcentage de lecture ne
 * tombe pas au même endroit sur un téléphone et sur un grand écran : on garde une ancre.
 */
export interface ReadingOrigin {
  /** La page et l'ancre où revenir : `/docs/dev/…#section` ou l'ancre exacte d'un terme. */
  href: string
  /** « 22.1 Publier une actualité » : ce que dit la pastille. */
  label: string
  /** Le rang du paragraphe dans la page, pour revenir plus près qu'au titre de section. */
  block?: number
}

const KEY = "akfc-docs-retour"
const RESUME_KEY = "akfc-docs-reprise"
const EVENT = "akfc-docs-retour"
/** Au-delà, les plus anciens tombent : un retour sert à reprendre une lecture, pas à refaire un trajet. */
const MAX = 5
/** Les blocs de texte qu'on sait retrouver : les mêmes, dans le même ordre, à chaque rendu. */
export const BLOCK_SELECTOR = "p, li, td, blockquote, pre, h2, h3"
export const CONTENT_ID = "docs-content-scroll"

function read(): string {
  try {
    return window.sessionStorage.getItem(KEY) ?? "[]"
  } catch {
    return "[]"
  }
}

function parse(raw: string): ReadingOrigin[] {
  try {
    const value: unknown = JSON.parse(raw)
    return Array.isArray(value)
      ? value.filter((o): o is ReadingOrigin => typeof o?.href === "string" && typeof o?.label === "string")
      : []
  } catch {
    return []
  }
}

function write(stack: ReadingOrigin[]) {
  try {
    window.sessionStorage.setItem(KEY, JSON.stringify(stack.slice(-MAX)))
  } catch {
    // Stockage refusé (navigation privée stricte) : le retour du navigateur reste disponible.
  }
  window.dispatchEvent(new Event(EVENT))
}

const pathOf = (href: string) => href.split("#")[0]

/** Empile une origine. Une nouvelle origine sur la même page remplace la précédente : pas de doublon. */
export function pushReadingOrigin(origin: ReadingOrigin) {
  const stack = parse(read())
  if (stack.length && pathOf(stack[stack.length - 1].href) === pathOf(origin.href)) stack.pop()
  write([...stack, origin])
}

/** Dépile le dernier retour et le note comme reprise à faire à l'arrivée. */
export function popReadingOrigin(): ReadingOrigin | null {
  const stack = parse(read())
  const top = stack.pop() ?? null
  write(stack)
  if (top?.block !== undefined) {
    try {
      window.sessionStorage.setItem(RESUME_KEY, JSON.stringify({ path: pathOf(top.href), block: top.block }))
    } catch {
      // Sans stockage, l'ancre de section suffit.
    }
  }
  return top
}

export function clearReadingOrigins() {
  write([])
}

/** La reprise attendue sur cette page (le rang du paragraphe), consommée une seule fois. */
export function takeResume(path: string): number | null {
  try {
    const raw = window.sessionStorage.getItem(RESUME_KEY)
    if (!raw) return null
    const value = JSON.parse(raw) as { path?: string; block?: number }
    if (value.path !== path || typeof value.block !== "number") return null
    window.sessionStorage.removeItem(RESUME_KEY)
    return value.block
  } catch {
    return null
  }
}

function subscribe(onChange: () => void) {
  window.addEventListener(EVENT, onChange)
  window.addEventListener("storage", onChange)
  return () => {
    window.removeEventListener(EVENT, onChange)
    window.removeEventListener("storage", onChange)
  }
}

/** Le dernier retour empilé, ou null (et null pendant le rendu serveur). */
export function useReadingOrigin(): ReadingOrigin | null {
  const raw = useSyncExternalStore(subscribe, read, () => "[]")
  const stack = parse(raw)
  return stack[stack.length - 1] ?? null
}

/** Le libellé de la page courante, tel que son titre l'affiche (numéro compris). */
export function currentLabel(): string {
  return document.querySelector("[data-doc-label]")?.getAttribute("data-doc-label") ?? document.title
}

/** L'origine d'un clic sur un lien du texte : le titre de section au-dessus, et le rang du bloc. */
export function originOf(link: Element): ReadingOrigin {
  const content = document.getElementById(CONTENT_ID)
  const block = link.closest(BLOCK_SELECTOR) ?? link
  const blocks = content ? Array.from(content.querySelectorAll(BLOCK_SELECTOR)) : []
  const index = blocks.indexOf(block)
  let heading: Element | null = null
  for (const h of content?.querySelectorAll("h2[id], h3[id]") ?? []) {
    if (h.compareDocumentPosition(block) & Node.DOCUMENT_POSITION_FOLLOWING || h === block) heading = h
  }
  return {
    href: `${window.location.pathname}${heading ? `#${heading.id}` : ""}`,
    label: currentLabel(),
    block: index >= 0 ? index : undefined,
  }
}
