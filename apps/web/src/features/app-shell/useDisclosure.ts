"use client";

import { useEffect, useId, useRef, useState, type FocusEvent, type KeyboardEvent, type MouseEvent } from "react";

/**
 * Menu déroulant du header, utilisable à la souris ET au clavier (modèle « disclosure navigation »
 * des pratiques WAI-ARIA).
 *
 * - Souris : ouverture au survol, fermeture en sortant, comme avant.
 * - Clavier : le titre est un vrai `<button>` (atteint par Tab), qui ouvre et ferme par Entrée ou
 *   Espace et annonce son état (`aria-expanded`). Échap ferme et rend le curseur au bouton ; quitter
 *   le menu avec Tab le ferme.
 * - Clic ailleurs dans la page : ferme.
 * - Lien choisi dans le menu : ferme. Le header reste en place d'une page à l'autre : sans cela, un
 *   menu épinglé resterait ouvert par-dessus la nouvelle page. Au clavier, le curseur revient au
 *   titre : le lien qui le portait vient d'être masqué.
 *
 * Un clic de SOURIS sur le titre n'inverse pas l'état : le survol a déjà ouvert le menu, l'inverser
 * le refermerait sous le pointeur. Seul un « clic » produit par le clavier (Entrée, Espace :
 * `detail === 0`) bascule. Il l'épingle en revanche : ouvert d'un clic, le menu ne se referme plus
 * en sortant, mais au clic ailleurs, à Échap ou en le quittant au clavier (un tuto guidé fait
 * cliquer le titre, puis lire sa bulle, loin du menu).
 */
/**
 * `hover: false` : le menu ne s'ouvre et ne se ferme qu'à l'appui, jamais au survol. C'est le cas
 * dans le panneau des petits écrans, où l'on fait défiler sous le doigt (ou sous une souris immobile) :
 * un défilement y faisait « sortir » le pointeur du menu, qui se refermait.
 */
export function useDisclosure({ hover = true }: { hover?: boolean } = {}) {
  const [open, setOpenState] = useState(false);
  const [pinned, setPinned] = useState(false);
  // Toute fermeture désépingle.
  const setOpen = (next: boolean | ((o: boolean) => boolean)): void => {
    setOpenState(next);
    if (next === false) setPinned(false);
  };
  const rootRef = useRef<HTMLDivElement>(null);
  const buttonRef = useRef<HTMLButtonElement>(null);
  const menuId = useId();

  // Clic ou appui hors du menu : fermeture. Un effet est ici à sa place : il synchronise React
  // avec un système extérieur (les évènements du document), et seulement tant que le menu est ouvert.
  useEffect(() => {
    if (!open) return;
    const onPointerDown = (e: PointerEvent): void => {
      if (!rootRef.current?.contains(e.target as Node)) setOpen(false);
    };
    document.addEventListener("pointerdown", onPointerDown);
    return () => document.removeEventListener("pointerdown", onPointerDown);
  }, [open]);

  return {
    open,
    /** À poser sur l'élément qui contient le bouton ET le menu. */
    rootProps: {
      ref: rootRef,
      onMouseEnter: hover ? (): void => setOpen(true) : undefined,
      onMouseLeave: hover ? (): void => (pinned ? undefined : setOpen(false)) : undefined,
      onKeyDown: (e: KeyboardEvent): void => {
        if (e.key === "Escape" && open) {
          e.stopPropagation();
          setOpen(false);
          buttonRef.current?.focus();
        }
      },
      onBlur: (e: FocusEvent): void => {
        // Le curseur clavier sort du menu (vers un élément extérieur, ou nulle part).
        if (!rootRef.current?.contains(e.relatedTarget as Node | null)) setOpen(false);
      },
    },
    /** À poser sur le `<button type="button">` titre du menu (le type s'écrit dans le JSX, où le lint le voit). */
    buttonProps: {
      ref: buttonRef,
      "aria-expanded": open,
      "aria-controls": menuId,
      onClick: (e: MouseEvent): void => {
        if (e.detail === 0) setOpen((o) => !o);
        else {
          setOpen(true);
          setPinned(true);
        }
      },
    },
    /** À poser sur le conteneur des liens du menu. */
    menuProps: {
      id: menuId,
      onClick: (e: MouseEvent): void => {
        if (!(e.target as Element).closest("a")) return;
        setOpen(false);
        if (e.detail === 0) buttonRef.current?.focus();
      },
    },
  };
}
