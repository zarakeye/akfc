"use client";

import { JSX, useSyncExternalStore } from "react";
import { Moon, Sun } from "lucide-react";

import { trpc } from "#core/trpc/trpcClient.ts";
import { useSessionStore } from "#lib/stores/useSessionStore.ts";

import { DEFAULT_THEME, applyTheme, readTheme, subscribeTheme, type Theme } from "./theme";

/**
 * Interrupteur clair / sombre. Il lit l'état directement sur <html> (store externe), là où
 * le layout a posé la classe `dark` (d'après le compte du membre, sinon le cookie). Pendant
 * l'hydratation, React utilise l'instantané serveur (le thème par défaut, sombre) puis relit
 * <html> : l'icône se corrige au premier rendu client, sans erreur d'hydratation ni effet qui
 * recopierait l'état.
 *
 * Changer de thème met à jour la classe et le cookie aussitôt ; pour un membre connecté, le
 * choix est en plus enregistré sur son compte (`user.setMyTheme`), pour ses autres appareils.
 *
 * `tone` : « onDark » pour un fond toujours noir (header), « auto » ailleurs.
 */
export function ThemeToggle({ tone = "auto" }: { tone?: "onDark" | "auto" }): JSX.Element {
  const theme = useSyncExternalStore<Theme>(subscribeTheme, readTheme, () => DEFAULT_THEME);
  const isMember = useSessionStore((s) => !!s.session?.user);
  const saveTheme = trpc.user.setMyTheme.useMutation();
  const next: Theme = theme === "dark" ? "light" : "dark";
  const label = next === "dark" ? "Passer en mode sombre" : "Passer en mode clair";

  return (
    <button
      type="button"
      onClick={() => {
        applyTheme(next);
        // L'affichage n'attend pas le serveur ; un échec d'enregistrement laisse le cookie en place.
        if (isMember) saveTheme.mutate({ dark: next === "dark" });
      }}
      aria-label={label}
      title={label}
      className={`flex h-9 w-9 shrink-0 items-center justify-center rounded-full transition-colors ${
        tone === "onDark"
          ? "text-white hover:bg-white/15"
          : "text-muted-foreground hover:bg-muted hover:text-foreground"
      }`}
    >
      {theme === "dark" ? <Sun className="h-5 w-5" /> : <Moon className="h-5 w-5" />}
    </button>
  );
}
