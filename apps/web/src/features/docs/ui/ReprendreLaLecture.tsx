"use client"

import { usePathname, useRouter } from "next/navigation"
import { useEffect } from "react"

import {
  BLOCK_SELECTOR,
  CONTENT_ID,
  clearReadingOrigins,
  originOf,
  popReadingOrigin,
  pushReadingOrigin,
  takeResume,
  useReadingOrigin,
} from "#features/docs/lib/readingReturn.ts"

/** Un renvoi interne vers une autre page de la doc, cliqué normalement (pas d'onglet, pas de touche). */
function docLinkOf(e: MouseEvent): HTMLAnchorElement | null {
  if (e.defaultPrevented || e.button !== 0 || e.metaKey || e.ctrlKey || e.shiftKey || e.altKey) return null
  const link = (e.target as Element | null)?.closest?.("a[href^='/docs/']") as HTMLAnchorElement | null
  if (!link || link.target === "_blank") return null
  // Les termes du glossaire et les liens de leur infobulle notent eux-mêmes leur ancre exacte.
  if (link.hasAttribute("data-glossaire") || link.closest("[data-glossaire-carte]")) return null
  if (!link.closest(`#${CONTENT_ID}`)) return null
  const target = new URL(link.href, window.location.href)
  return target.pathname === window.location.pathname ? null : link
}

/**
 * « ← Reprendre la lecture de 22.1 … » : la pastille qui ramène là où l'on a quitté une page en
 * suivant un renvoi. Monté une fois pour toute la doc ; il écoute les clics sur les liens du texte,
 * affiche le dernier retour empilé, et, à l'arrivée, fait défiler jusqu'au paragraphe d'origine.
 */
export function ReprendreLaLecture() {
  const origin = useReadingOrigin()
  const pathname = usePathname()
  const router = useRouter()

  useEffect(() => {
    const onClick = (e: MouseEvent) => {
      const link = docLinkOf(e)
      if (link) pushReadingOrigin(originOf(link))
    }
    document.addEventListener("click", onClick)
    return () => document.removeEventListener("click", onClick)
  }, [])

  // À l'arrivée d'un retour : le paragraphe d'origine, plus précis que le titre de section.
  useEffect(() => {
    const block = takeResume(pathname)
    if (block === null) return
    const id = window.setTimeout(() => {
      const el = document.getElementById(CONTENT_ID)?.querySelectorAll(BLOCK_SELECTOR)[block]
      if (!(el instanceof HTMLElement)) return
      el.scrollIntoView({ block: "center" })
      el.classList.add("bg-warning-muted")
      window.setTimeout(() => el.classList.remove("bg-warning-muted"), 1600)
    }, 50)
    return () => window.clearTimeout(id)
  }, [pathname])

  if (!origin || origin.href.split("#")[0] === pathname) return null

  return (
    <div className="fixed bottom-4 right-4 z-40 flex max-w-[min(90vw,26rem)] items-center gap-1 rounded-full border bg-background/95 py-1 pl-4 pr-1 text-sm shadow-md backdrop-blur">
      <button
        type="button"
        onClick={() => {
          const back = popReadingOrigin()
          if (back) router.push(back.href)
        }}
        className="truncate text-left hover:underline"
      >
        <span aria-hidden>← </span>Reprendre la lecture de <strong>{origin.label}</strong>
      </button>
      <button
        type="button"
        onClick={clearReadingOrigins}
        aria-label="Oublier les retours de lecture"
        className="rounded-full px-2 py-1 text-muted-foreground hover:bg-muted hover:text-foreground"
      >
        ✕
      </button>
    </div>
  )
}
