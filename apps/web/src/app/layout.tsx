import { JSX } from "react"
import type { Metadata } from "next"
import { IS_DEMO, SITE_URL } from "#config/siteUrl.ts";
import { Geist, Geist_Mono } from "next/font/google"
import "./globals.css";
import "#styles/tiptap-variables.css";
import "#styles/dark.css";
import { cookies } from "next/headers";
import { THEME_COOKIE, resolveTheme } from "#features/theme/theme.ts";
import { prisma } from "@akfc/backend/prisma.ts"
import { AppProviders } from "#app/providers.tsx"
import { SessionLoader } from "#features/auth/SessionLoader.tsx"
import { getSessionFromRequest } from "@akfc/backend/modules/auth/getSessionFromRequest.ts"
import { DemoPanel } from "#features/demo/DemoPanel.tsx"
import { getDemoInfo } from "#features/demo/demoInfo.ts"

export const dynamic = 'force-dynamic';

const geistSans = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
})
const geistMono = Geist_Mono({
  variable: "--font-geist-mono",
  subsets: ["latin"],
})

export async function generateMetadata(): Promise<Metadata> {
  const settings = await prisma.siteSettings
    .findUnique({ where: { id: "site" }, select: { shortTitle: true, longTitle: true, tagline: true } })
    .catch(() => null);
  const shortTitle = settings?.shortTitle?.trim() || "AKFC";
  const longTitle =
    settings?.longTitle?.trim() || "Association de Kung Fu de Chambéry";
  const description = settings?.tagline?.trim() || longTitle;
  return {
    metadataBase: new URL(SITE_URL),
    title: { default: shortTitle, template: `%s · ${shortTitle}` },
    description,
    robots: IS_DEMO ? { index: false, follow: false } : { index: true, follow: true },
    openGraph: {
      type: "website",
      siteName: shortTitle,
      locale: "fr_FR",
      url: SITE_URL,
      title: longTitle,
      description,
      images: [
        { url: "/og-default.png", width: 1200, height: 630, alt: longTitle },
      ],
    },
    twitter: {
      card: "summary_large_image",
      title: longTitle,
      description,
      images: ["/og-default.png"],
    },
  };
}

interface RootLayoutProps {
  children: React.ReactNode
}

/**
 * Layout racine — minimal et NEUTRE en matière de hauteur/scroll.
 *
 * Il ne contraint PAS la hauteur du document : c'est à chaque famille de
 * routes (admin shell vs site public) de décider de son comportement de
 * scroll, via son propre layout. Mettre `overflow-hidden` / `h-dvh` ici
 * piégeait la home publique (page longue) dans la hauteur de l'écran et
 * masquait tout ce qui dépassait.
 */
/**
 * Sérialise le réglage enregistré en déclaration CSS.
 *
 * Sélecteur `html:root` et non `:root` : il pèse 0,0,2 contre 0,0,1, donc la
 * surcharge l'emporte par SPÉCIFICITÉ et non par ordre d'apparition. Next
 * déplace les feuilles au gré du bundling — se fier à l'ordre serait
 * fragile.
 *
 * Les noms et les valeurs sont déjà validés à l'écriture par
 * `siteStyle.save` (préfixe `--akfc-` imposé, jeu de caractères restreint) :
 * rien d'arbitraire ne peut atteindre cette balise.
 */
function serializeSiteStyle(variables: Record<string, string>): string {
  const body = Object.entries(variables)
    .map(([key, value]) => `${key}:${value};`)
    .join("");
  return `html:root{${body}}`;
}

export default async function RootLayout({
  children,
}: RootLayoutProps): Promise<JSX.Element> {
  // Lecture directe plutôt que par tRPC : on est dans un Server Component,
  // passer par HTTP pour interroger sa propre base n'aurait aucun sens.
  // Une ligne absente est le cas NORMAL tant que rien n'a été réglé — les
  // valeurs de globals.css s'appliquent alors.
  const siteStyle = await prisma.siteStyle
    .findUnique({ where: { id: 1 } })
    .catch(() => null);

  const styleOverride =
    siteStyle && siteStyle.variables
      ? serializeSiteStyle(siteStyle.variables as Record<string, string>)
      : null;

  // ⚠️ `href` doit CHANGER quand le réglage change.
  //
  // React considère que deux feuilles de même `href` sont la même feuille :
  // avec une valeur fixe, il gardait celle déjà insérée et ignorait la
  // nouvelle, dont seul le contenu avait bougé. C'est le comportement
  // documenté du hissage, et il est raisonnable — un `href` désigne
  // normalement une ressource immuable.
  //
  // `updatedAt` fait une clé naturelle : la colonne existe déjà et change
  // exactement quand il le faut.
  // Session lue ici, côté serveur : le header s'affiche d'emblée connecté ou non (voir
  // SessionLoader / useCurrentUser). Base indisponible → visiteur anonyme, pas d'erreur.
  const initialSession = await getSessionFromRequest().catch(() => null);

  // Le thème : celui du compte pour un membre connecté, sinon celui du cookie, sinon sombre.
  const memberId = initialSession?.user?.id;
  const memberDarkMode = memberId
    ? ((await prisma.preferences
        .findUnique({ where: { userId: memberId }, select: { darkMode: true } })
        .catch(() => null))?.darkMode ?? null)
    : null;
  const isDark = resolveTheme(memberDarkMode, (await cookies()).get(THEME_COOKIE)?.value) === "dark";

  // La démo (DEMO_MODE=1) : son panneau sur toutes les pages. Hors démo, rien.
  const demoInfo = getDemoInfo();

  const styleKey = siteStyle
    ? `akfc-site-style-${siteStyle.updatedAt.getTime()}`
    : "akfc-site-style";

  return (
    // Thème décidé sur le serveur (compte, sinon cookie, sinon sombre) : la classe `dark` est
    // posée dès le HTML envoyé.
    // suppressHydrationWarning : l'interrupteur change ensuite la classe côté client, sans
    // nouveau rendu serveur ; React ne doit pas s'en plaindre.
    <html lang="fr" className={isDark ? "dark" : undefined} suppressHydrationWarning>
      <body className={`${geistSans.variable} ${geistMono.variable} antialiased`}>
        {/*
          `href` + `precedence` : React 19 HISSE cette balise dans le
          `<head>` et la déduplique sur `href`. C'est la voie prévue pour
          injecter une feuille calculée au rendu serveur.

          Rendue depuis `<body>` et non depuis `<html>` : seuls `<head>` et
          `<body>` peuvent être enfants de `<html>`, et le navigateur
          déplaçait la balise au parsing — d'où l'erreur d'hydratation. React
          la hisse de toute façon ; en cas de non-hissage, elle reste ici à
          un endroit valide.

          Le CSS passe en ENFANT : React refuse `dangerouslySetInnerHTML` sur
          une balise hissée, et un nœud texte convient à du CSS.

          L'ORDRE d'insertion est indifférent — la surcharge l'emporte par
          spécificité (`html:root`, 0,0,2 contre 0,0,1), pas par position.
        */}
        {styleOverride && (
          <style href={styleKey} precedence="high">
            {styleOverride}
          </style>
        )}
        <AppProviders>
          <SessionLoader initialSession={initialSession}>{children}</SessionLoader>
        </AppProviders>
        {demoInfo && <DemoPanel info={demoInfo} currentEmail={initialSession?.user?.email ?? null} />}
      </body>
    </html>
  )
}
