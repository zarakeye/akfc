"use client";

import { useEffect, useState, useSyncExternalStore, useTransition, type JSX } from "react";
import { FlaskConical, Mail, UserRound, X } from "lucide-react";

import { DEMO_ACCOUNTS, DEMO_PASSWORD } from "#features/demo/demoAccounts.ts";
import { DemoTours, ROLE_BADGE } from "#features/demo/DemoTours.tsx";
import type { DemoRole } from "#features/demo/demoTours.ts";
import { readOpen, subscribeOpen, writeOpen } from "#features/demo/demoPanelOpen.ts";
import { markDemoMode } from "#features/demo/demoMode.ts";
import { useSessionStore } from "#lib/stores/useSessionStore.ts";
import { tourStore } from "#features/tours/tour.store.ts";
import { switchDemoAccountAction } from "#features/demo/switchDemoAccount.action.ts";
import type { DemoInfo } from "#features/demo/demoInfo.ts";

/**
 * Le type de la session ouverte, en clair : ce que flotte la pastille à côté du panneau replié.
 * Le nom du compte n'y figure pas : le site l'affiche déjà partout où il sert.
 */
const SESSION_LABEL: Record<Exclude<DemoRole, "parent">, string> = {
  visiteur: "Visiteur",
  admin: "Administrateur",
  membre: "Membre majeur",
  mineur: "Membre mineur",
  support: "Bénévole du support",
};

/**
 * La pastille du compte : flotte doucement (une bouée) pour rester visible sans rien demander.
 * `motion-safe:` : immobile pour qui a demandé moins d'animations à son système.
 */
function SessionBadge({ role, known }: { role: Exclude<DemoRole, "parent">; known: boolean }): JSX.Element {
  return (
    <span
      role="status"
      aria-label={`Session ouverte : ${known ? SESSION_LABEL[role] : "autre compte"}`}
      className={`pointer-events-none select-none rounded-full px-3 py-1 text-xs font-semibold shadow-md motion-safe:animate-demo-float ${ROLE_BADGE[role].className}`}
    >
      {known ? SESSION_LABEL[role] : "Autre compte"}
    </span>
  );
}

/** Masqué quand la fenêtre est peu haute : un ordinateur portable, par exemple. */
const SHORT_SCREEN_HIDDEN = "[@media(max-height:50rem)]:hidden";

/**
 * Le panneau de la démo, posé sur toutes les pages quand DEMO_MODE=1 : le compte connecté,
 * « Me connecter en tant que… », les parcours, et la boîte mail de la démo. Replié, il n'est qu'une
 * pastille en bas à gauche ; son état (ouvert, fermé) est retenu par le navigateur.
 *
 * Le coin lui-même est au bouton « ? » des tutoriels (TourLauncher) : la pastille se met à sa droite,
 * le panneau au-dessus. Il s'arrête sous le header, dont la hauteur suit la largeur de l'écran (les
 * trois `max-h`), pour ne jamais cacher le menu du site. Seule la liste des parcours défile ; sur un
 * écran peu haut (`SHORT_SCREEN_HIDDEN`), les textes d'aide s'effacent pour lui laisser la place.
 */
export function DemoPanel({ info, currentEmail }: { info: DemoInfo; currentEmail: string | null }): JSX.Element {
  // Le panneau n'existe que dans la démo : il le signale aux fichiers d'exemple (demoMode.ts).
  useEffect(() => markDemoMode(), []);
  // Pendant un tuto, le panneau reste replié : il ne doit rien cacher de la page parcourue.
  const touring = useSyncExternalStore(
    tourStore.subscribe,
    () => tourStore.getSnapshot() !== null,
    () => false,
  );
  const open = useSyncExternalStore(subscribeOpen, readOpen, () => true) && !touring;
  const [error, setError] = useState<string | null>(null);
  const [pending, startTransition] = useTransition();
  const toggle = writeOpen;

  // Le compte connecté : celui de la session côté navigateur, qui suit une connexion faite par le
  // formulaire (un tuto guidé) sans rechargement ; à défaut, celui du rendu serveur.
  const status = useSessionStore((st) => st.status);
  const liveEmail = useSessionStore((st) => st.session?.user?.email ?? null);
  const email = status === "authenticated" || status === "guest" ? liveEmail : currentEmail;
  const current = DEMO_ACCOUNTS.find((a) => a.email === email) ?? null;

  const switchTo = (key: string): void => {
    setError(null);
    startTransition(async () => {
      const result = await switchDemoAccountAction(key);
      // Rechargement complet : l'en-tête, les menus et les droits suivent le nouveau compte.
      if (result.ok) window.location.reload();
      else setError(result.error);
    });
  };

  if (!open) {
    // Un compte connecté hors de la liste (une personne du décor) : « Autre compte », en neutre.
    const role: Exclude<DemoRole, "parent"> = current?.key ?? "visiteur";
    return (
      <div className="fixed bottom-4 left-20 z-[60] flex h-12 items-center gap-3">
      <button
        type="button"
        onClick={() => toggle(true)}
        className="inline-flex items-center gap-2 rounded-full bg-primary px-4 py-2 text-sm font-medium text-primary-foreground shadow-lg hover:bg-primary/90"
        aria-label="Ouvrir le panneau de la démo"
      >
        <FlaskConical className="h-4 w-4" aria-hidden />
        Démo
      </button>
      <SessionBadge role={role} known={current !== null || !email} />
      </div>
    );
  }

  return (
    <aside
      aria-label="Panneau de la démo"
      className="fixed bottom-20 left-4 z-[60] flex max-h-[calc(100dvh-14rem)] w-96 max-w-[calc(100vw-2rem)] xl:max-h-[calc(100dvh-16rem)] 2xl:max-h-[calc(100dvh-18rem)] flex-col overflow-y-auto rounded-xl border border-border bg-popover text-sm text-popover-foreground shadow-2xl"
    >
      <header className="flex shrink-0 items-center justify-between gap-2 border-b border-border px-4 py-3">
        <span className="inline-flex items-center gap-2 font-semibold">
          <FlaskConical className="h-4 w-4" aria-hidden />
          Démo d&apos;AKFC
        </span>
        <button
          type="button"
          onClick={() => toggle(false)}
          className="rounded p-1 text-muted-foreground hover:bg-muted hover:text-foreground"
          aria-label="Replier le panneau"
        >
          <X className="h-4 w-4" aria-hidden />
        </button>
      </header>

      <section className="shrink-0 px-4 py-3">
        <p className="mb-3 flex items-center gap-2">
          <UserRound className="h-4 w-4 shrink-0 text-muted-foreground" aria-hidden />
          <span>
            Connecté en tant que : <strong>{current ? current.label : email ? email : "visiteur (non connecté)"}</strong>
          </span>
        </p>
        <h2 className="mb-2 text-xs font-semibold uppercase tracking-wide text-muted-foreground">Me connecter en tant que…</h2>
        <ul className="grid grid-cols-2 gap-1.5">
          {DEMO_ACCOUNTS.map((a) => {
            const active = a.email === email;
            return (
              <li key={a.key}>
                <button
                  type="button"
                  disabled={pending || active}
                  onClick={() => switchTo(a.key)}
                  className={`flex h-full w-full flex-col rounded-md border px-2.5 py-1.5 text-left transition ${
                    active
                      ? "border-success bg-success-muted"
                      : "border-border hover:border-ring hover:bg-muted disabled:opacity-60"
                  }`}
                >
                  <span className="block font-medium">{a.label}</span>
                  <span className={`block text-xs text-muted-foreground ${SHORT_SCREEN_HIDDEN}`}>{a.hint}</span>
                </button>
              </li>
            );
          })}
        </ul>
        {error && <p className="mt-2 text-xs text-destructive">{error}</p>}
        <p className="mt-2 text-xs text-muted-foreground">
          Mot de passe de tous les comptes : <code className="rounded bg-muted px-1">{DEMO_PASSWORD}</code>
        </p>
      </section>

      <section className="flex min-h-36 flex-col border-t border-border pt-3">
        <h2 className="mb-2 shrink-0 px-4 text-xs font-semibold uppercase tracking-wide text-muted-foreground">Parcours</h2>
        {/* La barre de défilement est toujours visible : macOS la cache d'ordinaire, et la suite de la liste avec. */}
        <div className="mr-1 min-h-0 overflow-y-auto pl-4 pr-2 pb-3 [&::-webkit-scrollbar-thumb]:rounded-full [&::-webkit-scrollbar-thumb]:bg-muted-foreground/60 [&::-webkit-scrollbar]:w-2">
          <DemoTours onSwitch={switchTo} currentKey={current?.key ?? null} pending={pending} />
        </div>
      </section>

      <section className="shrink-0 border-t border-border px-4 py-3">
        <a
          href={info.mailUrl}
          target="_blank"
          rel="noreferrer"
          className="inline-flex items-center gap-2 font-medium text-brand hover:underline"
        >
          <Mail className="h-4 w-4" aria-hidden />
          La boîte mail de la démo (Mailpit)
        </a>
        <p className={`mt-1 text-xs text-muted-foreground ${SHORT_SCREEN_HIDDEN}`}>Tous les e-mails envoyés par le site y arrivent.</p>
      </section>
    </aside>
  );
}
