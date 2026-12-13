"use client";

import { JSX, useEffect, useState } from "react";
import { useSessionStore } from "#lib/stores/useSessionStore.ts";
import Image from "next/image";
import { useRouter, usePathname } from "next/navigation";
import { trpc } from "#core/trpc/trpcClient.ts";
import { PAGE_REGISTRY } from "#config/pageRegistry.ts";

/**
 * Barre latérale du centre de contrôle (admin).
 *
 * Items regroupés par thèmes (voir `SECTIONS`), sections pliables/dépliables
 * (état persistant en localStorage ; la section de la route courante reste
 * ouverte). L'item courant est surligné PLEINE LIGNE en couleurs inversées,
 * bouton « + » compris.
 */

type NavItem = {
  label: string;
  href: string;
  createHref?: string;
  createAlt?: string;
  badge?: number;
};

type NavSection = { title: string; items: NavItem[] };

const GLOW =
  "transition duration-300 hover:[text-shadow:0_0_15px_#34d399,0_0_30px_#10b981,0_0_60px_#059669]";

const COLLAPSE_KEY = "cp-sidebar-collapsed";

export default function ControlPanelSidebar(): JSX.Element {
  const router = useRouter();
  const pathname = usePathname();
  const isAdmin = useSessionStore(
    (state) => state.session?.user?.isAdmin ?? false,
  );

  const pageVis = trpc.pageVisibility.all.useQuery(undefined, {
    enabled: isAdmin,
  });
  // Demandes : admins ET membres d'un groupe responsable (Support…). Le serveur décide.
  const isLoggedIn = useSessionStore((state) => Boolean(state.session?.user));
  const ticketAccess = trpc.ticket.access.useQuery(undefined, { enabled: isLoggedIn });
  const canHandleTickets = ticketAccess.data?.canHandle === true;
  const editorialDraftCount = PAGE_REGISTRY.filter(
    (pg) => !(pageVis.data ?? []).some((v: { key: string; published: boolean }) => v.key === pg.key && v.published),
  ).length;

  // Sections repliées (par titre). Persistant, chargé après montage pour éviter
  // tout décalage d'hydratation.
  const [collapsed, setCollapsed] = useState<Set<string>>(new Set());
  useEffect(() => {
    // Lecture unique au montage d'un état CLIENT-ONLY (localStorage). Pas
    // d'initializer paresseux dans useState : le serveur n'a pas localStorage,
    // l'état initial diffèrerait entre SSR (vide) et client → mismatch
    // d'hydratation. Le setState au montage est donc le pattern SSR-safe.
    try {
      const raw = localStorage.getItem(COLLAPSE_KEY);
      if (raw) {
        // eslint-disable-next-line react-hooks/set-state-in-effect
        setCollapsed(new Set<string>(JSON.parse(raw) as string[]));
      }
    } catch {
      /* localStorage indisponible : on reste tout déplié. */
    }
  }, []);

  const toggle = (title: string): void => {
    setCollapsed((prev) => {
      const next = new Set(prev);
      if (next.has(title)) next.delete(title);
      else next.add(title);
      try {
        localStorage.setItem(COLLAPSE_KEY, JSON.stringify([...next]));
      } catch {
        /* pas de persistance : sans conséquence fonctionnelle. */
      }
      return next;
    });
  };

  if (!isAdmin && !canHandleTickets) {
    return <aside className="w-60 bg-gray-800 text-white p-5"></aside>;
  }

  const TICKETS_SECTION: NavSection = {
    title: "Demandes",
    items: [{ label: "Demandes reçues", href: "/dashboard/tickets", badge: ticketAccess.data?.open ?? 0 }],
  };

  const ADMIN_SECTIONS: NavSection[] = [
    {
      title: "Membres & accès",
      items: [
        { label: "Utilisateurs", href: "/dashboard/users", createHref: "/dashboard/users/create", createAlt: "Ajouter un utilisateur" },
        { label: "Groupes de membres", href: "/dashboard/groups", createHref: "/dashboard/groups/create", createAlt: "Créer un groupe de membres" },
      ],
    },
    {
      title: "Catalogue des activités",
      items: [
        { label: "Familles", href: "/dashboard/discipline-families", createHref: "/dashboard/discipline-families/create", createAlt: "Créer une famille de disciplines" },
        { label: "Disciplines", href: "/dashboard/disciplines", createHref: "/dashboard/disciplines/create", createAlt: "Créer une discipline" },
        { label: "Catégories d'activités", href: "/dashboard/categories", createHref: "/dashboard/categories/create", createAlt: "Créer un type d'activité" },
        { label: "Origines", href: "/dashboard/origins", createHref: "/dashboard/origins/create", createAlt: "Créer une origine culturelle" },
      ],
    },
    {
      title: "Programme",
      items: [
        { label: "Cours", href: "/dashboard/courses", createHref: "/dashboard/courses/create", createAlt: "Créer un cours" },
        { label: "Stages", href: "/dashboard/seminars", createHref: "/dashboard/seminars/create", createAlt: "Créer un nouveau stage" },
        { label: "Évènements", href: "/dashboard/events", createHref: "/dashboard/events/create", createAlt: "Créer un nouvel évènement" },
      ],
    },
    {
      title: "Éditorial & pages",
      items: [
        { label: "Pages éditoriales", href: "/dashboard/pages", badge: editorialDraftCount },
        { label: "Posts", href: "/dashboard/posts", createHref: "/dashboard/posts/create", createAlt: "Créer un post" },
        { label: "Flash info", href: "/dashboard/breaking-news", createHref: "/dashboard/breaking-news/create", createAlt: "Créer un flash info" },
      ],
    },
    {
      title: "Médiathèque",
      items: [
        { label: "Bibliothèque", href: "/dashboard/library", createHref: "/dashboard/library/add", createAlt: "Ajouter une image ou une vidéo" },
        { label: "Galeries", href: "/dashboard/galleries", createHref: "/dashboard/galleries/create", createAlt: "Créer une galerie" },
        { label: "Droit à l'image", href: "/dashboard/droit-image" },
      ],
    },
    {
      title: "Configuration & outils",
      items: [
        { label: "Réglages du site", href: "/dashboard/settings" },
        { label: "Registre RGPD", href: "/dashboard/rgpd" },
        { label: "Laboratoire de rendu", href: "/dashboard/design-lab" },
        { label: "Doc admin", href: "/docs/admin" },
        { label: "Doc dev", href: "/docs/dev" },
      ],
    },
  ];

  const SECTIONS: NavSection[] = [
    ...(canHandleTickets ? [TICKETS_SECTION] : []),
    ...(isAdmin ? ADMIN_SECTIONS : []),
  ];

  const isActive = (href: string): boolean =>
    pathname === href || (pathname?.startsWith(`${href}/`) ?? false);

  return (
    <aside className="w-60 bg-gray-800 text-white p-5 h-full overflow-y-auto">
      <h2 className="font-bold text-lg mb-4">Panneau de contrôle</h2>

      <nav className="space-y-4">
        {SECTIONS.map((section) => {
          const hasActive = section.items.some((it) => isActive(it.href));
          const open = hasActive || !collapsed.has(section.title);
          return (
            <div key={section.title}>
              <button
                type="button"
                onClick={() => toggle(section.title)}
                className="mb-1 flex w-full items-center justify-between text-[11px] font-semibold uppercase tracking-wide text-gray-400 hover:text-gray-200"
              >
                <span>{section.title}</span>
                <svg
                  viewBox="0 0 24 24"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth={2}
                  strokeLinecap="round"
                  strokeLinejoin="round"
                  className={`h-3 w-3 shrink-0 transition-transform ${
                    open ? "rotate-90" : ""
                  }`}
                >
                  <path d="M9 6l6 6-6 6" />
                </svg>
              </button>

              {open && (
                <ul className="space-y-0.5">
                  {section.items.map((item) => {
                    const active = isActive(item.href);
                    return (
                      <li key={item.href}>
                        <div
                          className={`flex items-stretch rounded-r-full rounded-l-full ${
                            // Couleurs en valeurs fixes, pas les rôles du thème : la barre reste sombre
                            // dans les deux thèmes, l'élément actif reste donc blanc sur texte foncé.
                            active ? "bg-[#ffffff] text-[#111827]" : ""
                          }`}
                        >
                          <button
                            type="button"
                            className={`w-full py-1 pl-2 text-left cursor-pointer ${GLOW}`}
                            onClick={() => router.push(item.href)}
                          >
                            {item.label}
                            {typeof item.badge === "number" && item.badge > 0 ? (
                              <span className="ml-2 inline-flex h-5 min-w-5 items-center justify-center rounded-full bg-destructive px-1 text-[10px] font-bold text-destructive-foreground">
                                {item.badge}
                              </span>
                            ) : null}
                          </button>
                          {item.createHref ? (
                            <button
                              type="button"
                              className={`flex w-9 shrink-0 cursor-pointer items-center justify-center ${GLOW}`}
                              onClick={() => {
                                if (item.createHref) router.push(item.createHref);
                              }}
                            >
                              <Image
                                src="/add_circle.svg"
                                alt={item.createAlt ?? "Ajouter"}
                                width={16}
                                height={16}
                                className={active ? "invert" : undefined}
                              />
                            </button>
                          ) : null}
                        </div>
                      </li>
                    );
                  })}
                </ul>
              )}
            </div>
          );
        })}

        <button
          type="button"
          className="w-full text-center mt-2 cursor-pointer"
          onClick={() => router.push("/profil")}
        >
          Mon profil
        </button>
      </nav>
    </aside>
  );
}
