import type { TableProps } from "@zarakeye/react-table";

// La bibliothèque n'exporte pas ce type sous son nom : on le lit sur les props du tableau.
type StyleClassNames = NonNullable<TableProps<Record<string, unknown>>["styleClassNames"]>;

/**
 * Habillage commun des tableaux `@zarakeye/react-table`, sur les rôles du thème.
 *
 * Les classes par défaut de la bibliothèque sont générées grâce au `@source` de globals.css.
 * On garde son en-tête (bandeau gris foncé arrondi, texte blanc), lisible en clair comme en
 * sombre ; on remplace ce qui est écrit pour un fond sombre fixe (lignes en texte blanc, champ de
 * recherche blanc, menus et pagination gris foncé) par les rôles du thème.
 * Les icônes de navigation sont des SVG dont la couleur est un attribut `fill` :
 * `currentColor` leur fait suivre la couleur du texte.
 *
 * Survol : depuis la 1.10, toute la ligne réagit (chaque `<tr>` est un `group` Tailwind), d'où
 * les classes `group-hover:` ; sans elles, la bibliothèque mettrait ses gris par défaut. Il prend
 * une teinte de la couleur du club, pour se distinguer des lignes paires (`bg-muted`).
 * Depuis la 1.11, ces couleurs peignent la cellule entière, et non plus un bloc autour du texte.
 */
export const TABLE_STYLES: StyleClassNames = {
  tableBorders: "border border-border",
  tableRounded: "rounded-md overflow-hidden",
  rows: {
    oddRowBackgroundColor: "bg-card",
    evenRowBackgroundColor: "bg-muted",
    textColor: "text-foreground",
    hoverBackgroundColor: "group-hover:bg-brand/15",
    hoverTextColor: "group-hover:text-foreground",
  },
  rangeLengthOptions: {
    buttonBackgroundColor: "bg-card hover:bg-muted",
    buttonText: "text-center text-foreground",
    buttonBorderColor: "border-border",
    menuBackgroundColor: "bg-card hover:bg-muted",
    menuTextColor: "text-foreground",
    menuBorderColor: "border-border",
  },
  searchBar: {
    label: "text-sm text-muted-foreground",
    inputBorder: "border",
    inputRounded: "rounded-md",
    inputBackgroundColor: "bg-background",
    inputBorderColor: "border-border hover:border-ring",
    inputTextColor: "text-foreground",
  },
  pagination: {
    buttonBackgroundColor: "bg-card",
    buttonBackgroundColorHover: "hover:bg-muted py-[9px]",
    buttonBorderColor: "border-border",
    textColor: "text-foreground",
    navButtonsColor: "currentColor",
    currentPageButton: "bg-brand text-brand-foreground first:rounded-l-[20px] last:rounded-r-[20px]",
    otherpages: "text-foreground hover:bg-muted first:rounded-l-[20px] last:rounded-r-[20px] cursor-pointer",
  },
};
