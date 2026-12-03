import { z } from "zod";

/**
 * Les jours de la semaine d'un créneau : leurs valeurs et leurs libellés, écrits une seule fois.
 *
 * Les valeurs reprennent l'enum Prisma `Day`, dans l'ordre de la semaine (l'ordre des listes
 * déroulantes). Libellés typés `Record<DayValue, string>` : un jour oublié ne compile pas.
 */
export const DAY_VALUES = [
  "MONDAY",
  "TUESDAY",
  "WEDNESDAY",
  "THURSDAY",
  "FRIDAY",
  "SATURDAY",
  "SUNDAY",
] as const;

export type DayValue = (typeof DAY_VALUES)[number];

export const daySchema = z.enum(DAY_VALUES);

export const DAY_LABELS: Record<DayValue, string> = {
  MONDAY: "Lundi",
  TUESDAY: "Mardi",
  WEDNESDAY: "Mercredi",
  THURSDAY: "Jeudi",
  FRIDAY: "Vendredi",
  SATURDAY: "Samedi",
  SUNDAY: "Dimanche",
};
