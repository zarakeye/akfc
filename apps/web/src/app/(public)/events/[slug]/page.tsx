import { notFound } from "next/navigation";
import type { JSX } from "react";

import { prisma } from "@akfc/backend/prisma.ts";
import { audienceFor, DraftBanner, draftAccess, isLive } from "#features/editorial/editorialGate.tsx";
import { PageRenderer } from "#features/page-builder/PageRenderer.tsx";
import { parsePageContentV1 } from "@akfc/contracts/page/index.ts";
import { endTimeOf } from "@akfc/contracts/time/timeSlot.ts";
import {
  formatUserName,
  formatTime,
  formatSessionDate,
  AUDIENCE_LABELS,
} from "#lib/format/index.ts";
import type { Metadata } from "next";

/**
 * Page publique d'un Event par slug — `/events/[slug]`.
 *
 * Un seul composite (`content`), rendu via `PageRenderer`. Header de
 * métadonnées (rattachement, audience, organisateur) + sessions datées.
 *
 * **Garde de publication** : un Event dont `publicationDate` est `null`
 * (brouillon) ou dans le futur (programmé) n'est pas visible
 * publiquement → `notFound()`. Cohérent avec le filtre du `event.getAll`
 * du router ; la page lit la base elle-même, le contrôle se fait donc ici.
 */

export async function generateMetadata({
  params,
}: {
  params: Promise<{ slug: string }>;
}): Promise<Metadata> {
  const { slug } = await params;
  const entity = await prisma.event
    .findUnique({ where: { slug }, select: { label: true, publicationDate: true } })
    .catch(() => null);

  const published =
    !!entity &&
    !!entity.publicationDate &&
    entity.publicationDate <= new Date();

  if (!published || !entity) {
    return { robots: { index: false, follow: false } };
  }

  const name = entity.label;
  const description = `${name} — évènement à l'AKFC, association de kung-fu de Chambéry. Présentation, informations et actualités.`;
  const url = `/events/${slug}`;

  return {
    title: name,
    description,
    alternates: { canonical: url },
    openGraph: { type: "article", url, title: name, description },
  };
}

export default async function PublicEventPage({
  params,
}: {
  params: Promise<{ slug: string }>;
}): Promise<JSX.Element> {
  const { slug } = await params;

  const event = await prisma.event.findUnique({
    where: { slug },
    include: {
      // Disciplines enseignées (0..N) présentées lors de l'événement.
      // Les seules disciplines PUBLIÉES : le nom d'un brouillon n'a pas à sortir.
      disciplineLinks: {
        where: { discipline: { publicationDate: { not: null, lte: new Date() } } },
        select: { discipline: { select: { name: true, slug: true } } },
      },
      origin: { select: { name: true, slug: true, flag: true } },
      organizer: {
        select: { firstName: true, lastName: true, pseudo: true },
      },
      sessions: { orderBy: { date: "asc" } },
    },
  });

  if (!event) notFound();

  // Garde de publication : brouillon ou programmé → 404, sauf pour un administrateur (aperçu).
  const access = await draftAccess(isLive(event.publicationDate));
  if (!access) notFound();

  const content = parsePageContentV1(event.content);
  const organizerName = formatUserName(event.organizer);
  // Toutes les disciplines + tous les labels externes ; à défaut, l'origine.
  const rattachements = [
    ...event.disciplineLinks.map((l) => l.discipline.name),
    ...event.externalDisciplineLabels,
  ];
  const rattachement =
    rattachements.length > 0
      ? rattachements.join(', ')
      : (event.origin?.name ?? null);

  // `akfc-page` remplace `mx-auto max-w-3xl px-6` : ce plafond de 768px
  // bridait le rendu du builder AVANT que ses propres variables aient la
  // moindre prise, et laissait le contenu dans le tiers médian d'un grand
  // écran. Le puits est désormais réglable (68rem par défaut) et porte sa
  // marge d'écran fluide, d'où la disparition de `px-6`.
  //
  // Le texte, lui, reste plafonné à sa justification par `.akfc-prose` :
  // élargir le puits profite aux médias, pas à la longueur des lignes.
  return (
    <article className="akfc-page py-12">
      {access === "preview" && <DraftBanner />}
      <header className="mb-8 border-b border-border pb-6">
        <p className="mb-2 text-sm text-muted-foreground">
          Événement • {AUDIENCE_LABELS[event.audience] ?? event.audience}
        </p>
        <h1 className="text-3xl font-bold">{event.label}</h1>

        <dl className="mt-4 grid grid-cols-1 gap-2 text-sm sm:grid-cols-2">
          {rattachement && (
            <div>
              <dt className="font-medium text-muted-foreground">
                Rattachement
              </dt>
              <dd>
                {event.origin?.flag ? `${event.origin.flag} ` : ""}
                {rattachement}
              </dd>
            </div>
          )}
          {organizerName && (
            <div>
              <dt className="font-medium text-muted-foreground">
                Organisateur
              </dt>
              <dd>{organizerName}</dd>
            </div>
          )}
        </dl>

        {event.sessions.length > 0 && (
          <div className="mt-6">
            <h2 className="mb-2 text-sm font-medium text-muted-foreground">
              Dates
            </h2>
            <ul className="flex flex-col gap-1 text-sm">
              {event.sessions.map((s) => (
                <li key={s.id}>
                  <span className="font-medium capitalize">
                    {formatSessionDate(s.date)}
                  </span>{" "}
                  — {formatTime(s.beginTime)}–{formatTime(endTimeOf(s))}
                  {s.location && (
                    <span className="text-muted-foreground">
                      {" "}
                      · {s.location}
                    </span>
                  )}
                </li>
              ))}
            </ul>
          </div>
        )}
      </header>

      <PageRenderer content={content} audience={audienceFor(access)} />
    </article>
  );
}
