/**
 * Thème clair / sombre.
 *
 * Le thème est une classe `dark` sur <html> : les variables de couleur de globals.css
 * (`--background`, `--foreground`, `--card`…) ont une valeur claire et une valeur sombre sous
 * `.dark`. Par défaut, le site est SOMBRE.
 *
 * Où vit le choix :
 *   - pour un membre connecté, sur son compte (`Preferences.darkMode`) : il le retrouve sur tous
 *     ses appareils ;
 *   - pour un visiteur anonyme, dans un COOKIE, et non dans localStorage : le layout racine, rendu
 *     sur le serveur, le lit et pose la classe dès le HTML envoyé. La page arrive donc directement
 *     dans le bon thème — pas de « flash » le temps que React démarre, et aucun script à exécuter
 *     avant l'hydratation. Le cookie suit aussi le choix d'un membre, pour l'affichage immédiat.
 *
 * Ce module ne dépend pas du navigateur pour `THEME_COOKIE`, `DEFAULT_THEME` et `resolveTheme` :
 * le layout serveur les importe.
 */
export type Theme = "light" | "dark";

export const THEME_COOKIE = "akfc-theme";

/** Le thème de qui n'a encore rien choisi. */
export const DEFAULT_THEME: Theme = "dark";

/**
 * Le thème à servir, décidé sur le serveur. Ordre de priorité :
 *   1. la préférence enregistrée sur le compte du membre connecté (`null` : pas de compte, ou
 *      jamais choisi) ;
 *   2. le cookie du navigateur, s'il contient une valeur connue ;
 *   3. le thème par défaut, sombre.
 */
export function resolveTheme(memberDarkMode: boolean | null, cookieValue: string | undefined): Theme {
  if (memberDarkMode !== null) return memberDarkMode ? "dark" : "light";
  if (cookieValue === "light" || cookieValue === "dark") return cookieValue;
  return DEFAULT_THEME;
}

export function readTheme(): Theme {
  return document.documentElement.classList.contains("dark") ? "dark" : "light";
}

export function applyTheme(theme: Theme): void {
  document.documentElement.classList.toggle("dark", theme === "dark");
  // Un an ; lisible par le serveur (pas HttpOnly : c'est une préférence d'affichage, pas un secret).
  document.cookie = `${THEME_COOKIE}=${theme}; path=/; max-age=31536000; samesite=lax`;
}

/** Abonnement aux changements de la classe de <html> (deux interrupteurs restent d'accord). */
export function subscribeTheme(onChange: () => void): () => void {
  const observer = new MutationObserver(onChange);
  observer.observe(document.documentElement, { attributes: true, attributeFilter: ["class"] });
  return () => observer.disconnect();
}
