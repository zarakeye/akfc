import { notFound } from "next/navigation";
import type { JSX } from "react";

import { prisma } from "@akfc/backend/prisma.ts";
import { audienceFor, DraftBanner, draftAccess, isLive } from "#features/editorial/editorialGate.tsx";
import { PageRenderer } from "#features/page-builder/PageRenderer.tsx";
import { parsePageContentV1 } from "@akfc/contracts/page/index.ts";
import { endTimeOf } from "@akfc/contracts/time/timeSlot.ts";
import { formatHHMM } from "#lib/time/formatHHMM.ts";
import { AddToCalendarLinks } from "#features/calendar/AddToCalendarLinks.tsx";
import {
  formatUserName,
  formatSessionDate,
  AUDIENCE_LABELS,
} from "#lib/format/index.ts";
import type { Metadata } from "next";

/* ─────────────────────────────────────────────────────────────────────── */
/*  Page                                                                   */
/* ─────────────────────────────────────────────────────────────────────── */

/**
 * Page publique d'un Stage par slug — `/seminars/[slug]`.
 *
 * Rend les deux composites (description et program) édités au PageBuilder,
 * plus l'en-tête riche (rattachement, animateurs, prérequis) et la liste
 * des sessions associées.
 *
 * **Garde de publication** : un Stage dont `publicationDate` est `null`
 * (brouillon) ou dans le futur (programmé) n'est pas visible publiquement
 * → `notFound()`. Cohérent avec le filtrage public du router.
 */

export async function generateMetadata({
  params,
}: {
  params: Promise<{ slug: string }>;
}): Promise<Metadata> {
  const { slug } = await params;
  const entity = await prisma.seminar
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
  const description = `${name} — stage à l'AKFC, association de kung-fu de Chambéry. Présentation, informations et actualités.`;
  const url = `/seminars/${slug}`;

  return {
    title: name,
    description,
    alternates: { canonical: url },
    openGraph: { type: "article", url, title: name, description },
  };
}

export default async function PublicStagePage({
  params,
}: {
  params: Promise<{ slug: string }>;
}): Promise<JSX.Element> {
  const { slug } = await params;

  const stage = await prisma.seminar.findUnique({
    where: { slug },
    include: {
      discipline: {
        select: { id: true, name: true, publicationDate: true },
      },
      origin: {
        select: { id: true, name: true, slug: true, flag: true, region: true },
      },
      primaryAnimator: {
        select: {
          firstName: true,
          lastName: true,
          pseudo: true,
        },
      },
      animators: {
        select: {
          id: true,
          firstName: true,
          lastName: true,
          pseudo: true,
        },
      },
      sessions: {
        orderBy: [{ date: "asc" }, { beginTime: "asc" }],
      },
    },
  });

  if (!stage) notFound();

  // Garde de publication : brouillon (null) ou programmé (futur) → 404, sauf pour un
  // administrateur (aperçu).
  const access = await draftAccess(isLive(stage.publicationDate));
  if (!access) notFound();

  // Discipline affichée seulement si elle est publiée : le nom d'un brouillon n'a pas à sortir.
  const now = new Date();
  const discipline =
    stage.discipline?.publicationDate && stage.discipline.publicationDate <= now
      ? stage.discipline
      : null;

  const description = parsePageContentV1(stage.description);
  const program = parsePageContentV1(stage.program);
  const primaryAnimatorName = formatUserName(stage.primaryAnimator);

  // Co-animateurs = animators[] moins le primaryAnimator
  const coAnimators = stage.animators
    .filter((a) => a.id !== stage.primaryAnimatorId)
    .map((a) => formatUserName(a))
    .filter((n): n is string => Boolean(n));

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
          Stage • {AUDIENCE_LABELS[stage.audience] ?? stage.audience}
        </p>
        <h1 className="text-3xl font-bold">{stage.label}</h1>

        <dl className="mt-4 grid grid-cols-1 gap-2 text-sm sm:grid-cols-2">
          {discipline && (
            <div>
              <dt className="font-medium text-muted-foreground">Discipline</dt>
              <dd>{discipline.name}</dd>
            </div>
          )}
          {stage.externalDisciplineLabel && (
            <div>
              <dt className="font-medium text-muted-foreground">
                Discipline (externe)
              </dt>
              <dd>{stage.externalDisciplineLabel}</dd>
            </div>
          )}
          {stage.origin && (
            <div>
              <dt className="font-medium text-muted-foreground">
                Origine culturelle
              </dt>
              <dd>
                {stage.origin.flag ? `${stage.origin.flag} ` : ""}
                {stage.origin.name}
              </dd>
            </div>
          )}
          {primaryAnimatorName && (
            <div>
              <dt className="font-medium text-muted-foreground">
                Animateur principal
              </dt>
              <dd>{primaryAnimatorName}</dd>
            </div>
          )}
          {coAnimators.length > 0 && (
            <div className="sm:col-span-2">
              <dt className="font-medium text-muted-foreground">
                Co-animateurs
              </dt>
              <dd>{coAnimators.join(", ")}</dd>
            </div>
          )}
          {stage.preRegistered.length > 0 && (
            <div className="sm:col-span-2">
              <dt className="font-medium text-muted-foreground">Prérequis</dt>
              <dd>
                <ul className="list-inside list-disc">
                  {stage.preRegistered.map((req, i) => (
                    <li key={i}>{req}</li>
                  ))}
                </ul>
              </dd>
            </div>
          )}
        </dl>
      </header>

      {/* ── Description ──────────────────────────────────────────────── */}
      <section className="mb-10">
        <h2 className="mb-4 text-2xl font-bold">Présentation</h2>
        <PageRenderer content={description} audience={audienceFor(access)} />
      </section>

      {/* ── Programme ────────────────────────────────────────────────── */}
      <section className="mb-10">
        <h2 className="mb-4 text-2xl font-bold">Programme</h2>
        <PageRenderer content={program} audience={audienceFor(access)} />
      </section>

      {/* ── Sessions ─────────────────────────────────────────────────── */}
      <section>
        <div className="mb-4 flex items-center justify-between">
          <h2 className="text-2xl font-bold">Sessions</h2>
          {stage.sessions.length > 0 && (
            <a
              href={`/api/calendar/seminars/${stage.id}`}
              download
              className="inline-flex items-center gap-2 rounded-md border border-border px-3 py-1.5 text-sm font-medium transition-colors hover:bg-muted"
            >
              Ajouter à mon agenda
            </a>
          )}
        </div>
        {stage.sessions.length === 0 ? (
          <p className="rounded-lg border border-dashed border-border p-6 text-sm text-muted-foreground">
            Pas encore de sessions programmées.
          </p>
        ) : (
          <ul className="flex flex-col gap-3">
            {stage.sessions.map((session) => (
              <li
                key={session.id}
                className="flex items-start justify-between gap-4 rounded-lg border border-border p-4"
              >
                <div className="min-w-0">
                  <p className="font-medium capitalize">
                    {formatSessionDate(session.date)}
                  </p>
                  <p className="text-sm text-muted-foreground">
                    {formatHHMM(session.beginTime)}–
                    {formatHHMM(endTimeOf(session))}
                    {session.location && ` • ${session.location}`}
                  </p>
                  {session.notes && (
                    <p className="mt-2 text-sm">{session.notes}</p>
                  )}
                </div>
                <div className="shrink-0">
                  <AddToCalendarLinks
                    event={{
                      title: stage.label,
                      date: session.date,
                      beginTime: session.beginTime,
                      durationMinutes: session.durationMinutes,
                      location: session.location,
                      description: session.notes,
                    }}
                  />
                </div>
              </li>
            ))}
          </ul>
        )}
      </section>
    </article>
  );
}
