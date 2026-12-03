import { z } from "zod";

/**
 * Qui peut voir une galerie : ses valeurs (enum Prisma `Visibility`) et ses libellés, écrits une
 * seule fois. Libellés typés : une valeur oubliée ne compile pas.
 */
export const VISIBILITY_VALUES = ["PUBLIC", "MEMBERS"] as const;

export type VisibilityValue = (typeof VISIBILITY_VALUES)[number];

export const visibilitySchema = z.enum(VISIBILITY_VALUES);

export const VISIBILITY_LABELS: Record<VisibilityValue, string> = {
  PUBLIC: "Public",
  MEMBERS: "Membres",
};
