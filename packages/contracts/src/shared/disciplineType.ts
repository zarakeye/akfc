import { z } from "zod";

/**
 * Le type d'une discipline : ses valeurs (enum Prisma `DisciplineType`) et ses libellés, écrits
 * une seule fois. Libellés typés : un type oublié ne compile pas.
 */
export const DISCIPLINE_TYPE_VALUES = ["MARTIAL_ART", "CALLIGRAPHY"] as const;

export type DisciplineTypeValue = (typeof DISCIPLINE_TYPE_VALUES)[number];

export const disciplineTypeSchema = z.enum(DISCIPLINE_TYPE_VALUES);

export const DISCIPLINE_TYPE_LABELS: Record<DisciplineTypeValue, string> = {
  MARTIAL_ART: "Art martial",
  CALLIGRAPHY: "Calligraphie",
};
