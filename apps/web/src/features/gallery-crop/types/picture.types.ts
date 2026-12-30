// src/types/picture.ts
/**
 * Represents a picture item with its associated metadata.
 */
export type PictureItem = {
  /** Unique identifier for the picture. */
  id: string;
  /** The current version of the file to be submitted. */
  file: File;
  /** The original version of the file for reset purposes. */
  originalFile: File;
  /** A preview URL generated using URL.createObjectURL(file) for displaying the image. */
  previewUrl: string;
};
