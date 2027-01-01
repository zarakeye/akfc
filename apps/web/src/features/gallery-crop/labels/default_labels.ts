/** Tous les textes du cropper, visibles ou lus par un lecteur d'écran. */
export const DEFAULT_LABELS = {
  // Curseurs
  zoom: "Zoom",
  rotation: "Rotation",
  /** Ajouté au nom du curseur pour nommer son champ de saisie : « Zoom, valeur ». */
  value: "valeur",
  undo: "Défaire",
  reset: "Réinitialiser",
  resetAll: "Tout réinitialiser",

  // Barre d'outils
  shape: "Forme",
  circle: "Cercle",
  square: "Carré",
  toggleTheme: "Basculer le thème",
  lightTheme: "Thème clair",
  darkTheme: "Thème sombre",

  // Aperçu et boutons du bas
  preview: "Aperçu",
  cancel: "Annuler",
  crop: "Recadrer",
  /** Remplace `crop` pendant la production du fichier. */
  cropping: "Recadrage…",

  // Erreurs
  imageUnreadable: "Le navigateur ne sait pas lire cette image : elle ne peut pas être recadrée.",
  cropFailed: "L'image recadrée n'a pas pu être produite. Réessayez avec un cadre plus petit ou une photo plus légère.",
};

export type CropperLabels = typeof DEFAULT_LABELS;