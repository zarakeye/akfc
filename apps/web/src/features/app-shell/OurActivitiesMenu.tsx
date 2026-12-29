'use client';
import { JSX, useState } from "react";
import Link from "next/link";
import Image from "next/image";
import { usePathname } from "next/navigation";
import {
  NAV_ACTIVE,
  NAV_SUB_ACTIVE_BAR,
  NAV_SUB_ACTIVE_PANEL,
  NAV_TITLE,
} from "#features/app-shell/navEntries.ts";
import { trpc } from "#core/trpc/trpcClient.ts";
import { useDisclosure } from "#features/app-shell/useDisclosure.ts";
import { compareFamilies, compareNames } from "#features/app-shell/disciplineOrder.ts";

/**
 * Menu public « Nos disciplines ».
 *
 * En tête : deux accès directs aux listes publiques — « Tous les stages »
 * (`/seminars`) et « Tous les évènements » (`/events`). En dessous, les
 * disciplines regroupées par famille (familles triées par `sortOrder`,
 * disciplines par nom, les sans-famille sous « Autres »), liens vers
 * `/disciplines/[slug]`.
 *
 * Calqué sur les menus de la barre du Header : survol et clavier (useDisclosure :
 * le titre est un bouton), texte blanc + halo emerald au survol,
 * chevron `chevron-white.svg` qui pivote, panneau `bg-secondary` à liens
 * `text-foreground hover:bg-muted`.
 */
export default function OurActivitiesMenu({
  variant = "bar",
}: {
  /**
   * `bar` : déroulé au SURVOL ou au clavier, pour la barre horizontale du desktop.
   * `panel` : déroulé à l'APPUI, pour le panneau du menu burger — un écran
   * tactile n'a pas de survol, et ce menu y était donc inatteignable.
   */
  variant?: "bar" | "panel";
} = {}): JSX.Element {
  // Panneau : déroulé à l'appui. Barre : survol et clavier.
  const [hover, setHover] = useState<boolean>(false);
  const bar = useDisclosure();
  // Page active : le libellé s'active sur toute page discipline, l'item sur SA discipline.
  const pathname = usePathname();
  const onDisciplines = pathname.startsWith("/disciplines/");
  const isCurrent = (slug: string): boolean => pathname === `/disciplines/${slug}`;
  // Fetch des familles et disciplines pour construire le menu. On ne fait rien côté erreur : on n'affiche rien.
  const { data: familiesData } = trpc.disciplineFamily.getAll.useQuery();
  const { data: disciplinesData } = trpc.discipline.getAllForMenu.useQuery();
  const families = familiesData ?? [];
  // Une discipline sans slug n'a pas de page : son lien mènerait à /disciplines/null.
  // (Les admins reçoivent aussi les brouillons.) Le type guard rend `slug` non nul.
  type MenuDiscipline = NonNullable<typeof disciplinesData>[number];
  const disciplines = (disciplinesData ?? []).filter(
    (d): d is MenuDiscipline & { slug: string } => d.slug !== null,
  );
  
  // On regroupe les disciplines par famille, dans l'ordre du site (disciplineOrder.ts) : familles
  // par rang puis par nom, disciplines par nom. Les familles sans discipline sont filtrées.
  const groups = [...families]
    .sort(compareFamilies)
    .map((f) => ({
      id: f.id,
      name: f.name,
      disciplines: disciplines
        .filter((d) => d.familyId === f.id)
        .sort((a, b) => compareNames(a.name, b.name)),
    }))
    .filter((g) => g.disciplines.length > 0);

  // Les disciplines sans famille sont regroupées sous « Autres ».
  const orphans = disciplines
    .filter((d) => d.familyId == null)
    .sort((a, b) => compareNames(a.name, b.name));
  if (orphans.length > 0) {
    groups.push({ id: -1, name: "Autres", disciplines: orphans });
  }

  // ─── Variante panneau ───────────────────────────────────────────────
  // Même contenu, déroulé à l'appui et posé dans le flux plutôt qu'en
  // superposition : dans un panneau qui défile déjà, un sous-menu absolu
  // sortirait de l'écran.
  if (variant === "panel") {
    return (
      <div className="flex flex-col">
        <button
          type="button"
          onClick={() => setHover(!hover)}
          aria-expanded={hover}
          data-tour-row=""
          className={`flex items-center justify-between py-3 text-left text-lg text-white ${onDisciplines ? NAV_ACTIVE : ""}`}
        >
          <span>Nos disciplines</span>
          <Image
            src="/chevron-white.svg"
            alt=""
            aria-hidden="true"
            width={26}
            height={26}
            className={`transition-transform duration-300 ${hover ? "rotate-180" : ""}`}
          />
        </button>

        {hover && (
          <div className="flex flex-col border-l border-gray-700 pl-4" data-tour="header.submenu">
            {/* <Link href="/agenda" className="block py-2 text-white/80">
              Agenda — stages et évènements
            </Link> */}
            {groups.map((family) => (
              <div key={family.id} className="mt-2">
                <p className="text-sm font-bold uppercase tracking-wide text-muted-foreground">
                  {family.name}
                </p>
                {family.disciplines.map((d) => (
                  <Link
                    key={d.id}
                    href={`/disciplines/${d.slug}`}
                    aria-current={isCurrent(d.slug) ? "page" : undefined}
                    className={`block py-2 ${isCurrent(d.slug) ? NAV_SUB_ACTIVE_PANEL : "text-white/80"}`}
                  >
                    {d.name}
                  </Link>
                ))}
              </div>
            ))}
          </div>
        )}
      </div>
    );
  }

  return (
    <div
      {...bar.rootProps}
      className="relative flex text-white items-center transition duration-700 hover:[text-shadow:0_0_15px_#34d399,0_0_30px_#10b981,0_0_60px_#059669]"
    >
      <button
        type="button"
        {...bar.buttonProps}
        data-tour-row=""
        className="flex items-center rounded focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring"
      >
        <span className={`${NAV_TITLE} ${onDisciplines ? NAV_ACTIVE : ""}`}>Nos disciplines</span>
        <Image
          src="/chevron-white.svg"
          alt=""
          aria-hidden="true"
          width={22}
          height={22}
          className={`shrink-0 transition-transform duration-300 ${bar.open ? "rotate-180" : ""}`}
        />
      </button>
      <div
        {...bar.menuProps}
        data-tour="header.submenu"
        className={`${bar.open ? "block" : "hidden"} absolute z-20 top-full left-1/2 transform -translate-x-1/2 min-w-[18rem] bg-secondary border-4 rounded shadow-md opacity-90 hover:opacity-100 transition-opacity duration-300`}
      >
        {/* Accès direct à l'agenda.
            « Tous les stages » et « Tous les évènements » ont fusionné ici :
            deux liens vers la même chose, séparés par une distinction que le
            visiteur ne fait pas, valaient moins qu'un seul. */}
        {/* <ul className="border-b border-border">
          <li>
            <Link
              href="/agenda"
              className="block px-4 py-2 font-semibold text-foreground hover:bg-muted"
            >
              Agenda — stages et évènements
            </Link>
          </li>
        </ul> */}

        {/* Disciplines par famille */}
        {groups.length === 0 ? (
          <p className="px-4 py-2 text-foreground">Bientôt disponible.</p>
        ) : (
          <div className="grid gap-2 p-2 sm:grid-cols-2">
            {groups.map((family) => (
              <div key={family.id}>
                <p className="px-6 pt-2 text-sm font-bold uppercase underline tracking-wide text-muted-foreground">
                  {family.name}
                </p>
                <ul>
                  {family.disciplines.map((d) => (
                    <li key={d.id}>
                      <Link
                        href={`/disciplines/${d.slug}`}
                        aria-current={isCurrent(d.slug) ? "page" : undefined}
                        className={`block px-4 py-2 ${isCurrent(d.slug) ? NAV_SUB_ACTIVE_BAR : "text-foreground hover:bg-muted"}`}
                      >
                        {d.name}
                      </Link>
                    </li>
                  ))}
                </ul>
              </div>
            ))}
          </div>
        )}
      </div>
    </div>
  );
}