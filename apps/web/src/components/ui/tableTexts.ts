import type { TextContentType } from "@zarakeye/react-table";

/**
 * Textes français communs aux tableaux `@zarakeye/react-table`, qui sont en anglais par défaut.
 * Les libellés des boutons de pagination ne se voient pas : ils sont lus par les lecteurs d'écran.
 */
export const TABLE_TEXTS: TextContentType = {
  searchLabel: "Rechercher",
  sampleLabelPrefix: "Afficher",
  sampleLabelSuffix: "lignes",
  emptyTableText: "Aucun résultat",
  rangeInfoText: {
    showEntries_altText: "Lignes ",
    to_altText: " à ",
    of_altText: " sur ",
    entries_altText: "",
  },
  previousPageButtonLabel: "Page précédente",
  nextPageButtonLabel: "Page suivante",
};
