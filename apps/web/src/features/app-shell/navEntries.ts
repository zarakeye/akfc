/**
 * Structure de la navigation publique.
 *
 * Consommée par les DEUX rendus du Header : la barre horizontale (à partir
 * de `xl`) et le panneau du menu burger (en dessous). Écrire la liste des
 * liens deux fois garantirait qu'on en ajoute un d'un seul côté.
 *
 * `activities` est une entrée à part parce que « Nos disciplines » n'est pas
 * une liste figée : il se construit sur les familles et disciplines chargées
 * depuis la base. C'est un composant, pas des données.
 */
export type NavEntry =
  | {
      kind: "link";
      href: string;
      label: string;
      /** Réservé aux personnes connectées. */
      requiresUser?: boolean;
    }
  | {
      kind: "menu";
      label: string;
      /**
       * Préfixe d'URL marquant le menu comme actif (`/about` rend actif
       * `/about/instructeurs`).
       */
      activePrefix: string;
      children: { href: string; label: string }[];
    }
  | { kind: "activities" };

export const NAV_ENTRIES: NavEntry[] = [
  { kind: "link", href: "/", label: "Accueil" },
  { kind: "activities" },
  { kind: "link", href: "/gallery", label: "Galeries" },
  { kind: "link", href: "/agenda", label: "Agenda" },
  {
    kind: "menu",
    label: "Qui sommes-nous ?",
    activePrefix: "/about",
    children: [
      { href: "/about", label: "L'association" },
      { href: "/about/instructeurs", label: "Nos instructeurs" },
    ],
  },
  { kind: "link", href: "/contacts", label: "Nous contacter" },
  { kind: "link", href: "/docs", label: "Aide" },
];

/**
 * Titre d'une rubrique de la barre : toujours sur une ligne, de plus en plus grand quand la place
 * le permet (1 280, 1 440 puis 1 800 px, connecté ou non).
 */
export const NAV_TITLE = "whitespace-nowrap text-base font-bold min-[1440px]:text-lg min-[1800px]:text-[20px]";

/**
 * Halo emerald au survol, commun à tous les items de la barre.
 */
export const NAV_GLOW =
  "text-white transition duration-300 hover:[text-shadow:0_0_15px_#34d399,0_0_30px_#10b981,0_0_60px_#059669]";

/**
 * État actif d'un item.
 *
 * Gras + souligné, à TAILLE CONSTANTE. L'ancien `text-[40px]` sur « Accueil »
 * poussait ses voisins et cassait une barre déjà serrée ; en panneau mobile,
 * il devenait ingérable.
 */
export const NAV_ACTIVE = "font-bold underline underline-offset-4";

/**
 * Item de SOUS-MENU correspondant à la page courante — sans gras.
 * Barre (déroulant clair) : fond émeraude + liseré gauche en ombre interne
 * (pas de bordure : le texte ne se décale pas). Panneau (fond noir) : texte émeraude.
 *
 * ⚠ Ne jamais poser NAV_ACTIVE sur un CONTENEUR qui englobe un déroulant : la
 * graisse s'hérite à tous ses items. L'état actif d'un menu se pose sur son libellé.
 */
export const NAV_SUB_ACTIVE_BAR =
  "bg-success-muted text-success shadow-[inset_4px_0_0_#059669] hover:bg-success-muted";
export const NAV_SUB_ACTIVE_PANEL = "text-emerald-400";
