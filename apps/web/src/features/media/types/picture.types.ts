import type { PictureItem } from '#features/gallery-crop/types/picture.types.ts';

export type PictureWithOriginal = PictureItem & { originalFile: File };