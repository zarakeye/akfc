import { PictureItem } from "#features/gallery-crop/types/picture.types.ts";

export type Shape = "rect" | "circle";

/** Grille de cropper : position et taille du rectangle de crop. */
export type CropGrid = {
  x: number;
  y: number;
  width: number;
  height: number;
};

/** Grille en FRACTIONS (0–1) du workspace → indépendante de l'écran. */
export type GridFraction = {
  x: number;
  y: number;
  width: number;
  height: number;
};

/** La « recette » : de quoi rouvrir le cropper exactement dans le même état. */
export type CropRecipe = {
  zoom: number;
  rotation: number;
  gridFrac: GridFraction;
  shape: Shape;
};

/** Résultat du cropper : le fichier produit et la recette pour rouvrir le cropper. */
export type CropResult = {
  pictureId: string;
  croppedFile: File;
  /** Présent seulement si le consommateur exploite la recette (avatar). */
  recipe?: CropRecipe;
};

/** Valeurs de transformation du viewport (zoom, rotation, dimensions). */
export type CropperProps = {
  picture: PictureItem;
  onCancel: () => void;
  onCrop: (result: CropResult) => void;
  /** Active le thème clair/sombre du cropper (+ toggle lune/soleil). */
  enableTheme?: boolean;
  /** Disposition des curseurs. Défaut "horizontal" (galerie). */
  controls?: "horizontal" | "responsive";
  /** Forme du masque d'affichage. Défaut "rect". */
  shape?: Shape;
  /** Fourni → affiche les boutons cercle/carré. */
  onShapeChange?: (shape: Shape) => void;
  /** Seed initial (rouvrir sur une recette). */
  initialTransform?: {
    zoom: number;
    rotation: number;
    gridFrac: GridFraction;
  };
  /** Formats essayés, dans l'ordre (le premier que le navigateur sait écrire). Défaut : AVIF, WebP, JPEG. */
  outputTypes?: readonly string[];
  /** Côté le plus long du fichier produit, en pixels. Défaut : 4096. */
  maxOutputSide?: number;
};

/** Valeurs de transformation du viewport (zoom, rotation, dimensions). */
export type ViewportTransform = {
  zoom: number;
  rotation: number;
  workspaceWidth: number;
  workspaceHeight: number;
  imageWidth: number;
  imageHeight: number;
};
