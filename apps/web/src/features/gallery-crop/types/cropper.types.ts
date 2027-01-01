import { PictureItem } from "#features/gallery-crop/types/picture.types.ts";
import { CropperLabels } from "#features/gallery-crop/labels/default_labels.ts";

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
  recipe: CropRecipe;
};

/** Ce que l'appelant donne au cropper. */
export type CropperProps = {
  picture: PictureItem;
  onCancel: () => void;
  onCrop: (result: CropResult) => void;
  /** Thème à l'ouverture ; le bouton lune/soleil le change ensuite. Défaut "dark". */
  defaultTheme?: "light" | "dark";
  /** Disposition des curseurs. Défaut "horizontal" (galerie). */
  controls?: "horizontal" | "responsive";
  /** Forme du masque d'affichage. Défaut "rect". */
  shape?: Shape;
  /** Fourni → affiche les boutons cercle/carré. */
  onShapeChange?: (shape: Shape) => void;
  /** Seed initial (rouvrir sur une recette). */
  initialTransform?: Omit<CropRecipe, "shape">;
  /** Formats essayés, dans l'ordre (le premier que le navigateur sait écrire). Défaut : AVIF, WebP, JPEG. */
  outputTypes?: readonly string[];
  /** Côté le plus long du fichier produit, en pixels. Défaut : 4096. */
  maxOutputSide?: number;
  /** Libellés personnalisés. Défaut : DEFAULT_LABELS. */
  labels?: Partial<CropperLabels>;
};
