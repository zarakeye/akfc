import "server-only";

import { IS_DEMO } from "#config/siteUrl.ts";

/**
 * Ce que le panneau de la démo affiche, lu AU LANCEMENT du serveur (pas au build : l'image est la
 * même pour toutes les démos) : DEMO_MAIL_URL, l'adresse de Mailpit vue par le navigateur.
 */
const runtimeEnv = process.env;

export type DemoInfo = { mailUrl: string };

export function getDemoInfo(): DemoInfo | null {
  if (!IS_DEMO) return null;
  return { mailUrl: (runtimeEnv.DEMO_MAIL_URL || "http://localhost:8025").replace(/\/+$/, "") };
}
