import type { PictureItem } from '#features/gallery-crop/types/picture.types.ts';

export type PictureWithOriginal = PictureItem & {
  // The original file that was uploaded, before any cropping or processing.
  originalFile: File
};