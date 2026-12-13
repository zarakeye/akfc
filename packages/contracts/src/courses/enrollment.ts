import type { AudienceValue } from "#shared/audience.ts";
import type { DayValue } from "#shared/weekday.ts";
import type { TimeSlot } from "#time/timeSlot.ts";

/**
 * Inscription d'un membre à un créneau : ce que le front et le backend partagent.
 *
 * Un créneau pour adolescents (12-16 ans) est un INDICE de minorité : à la création d'un compte,
 * il pré-coche « Mineur » (l'administrateur garde le dernier mot). Un créneau adultes, lui,
 * n'indique rien : des mineurs peuvent y être inscrits.
 */
// `satisfies` : TypeScript vérifie que ce sont bien des publics existants, sans élargir le type.
export const MINOR_AUDIENCES = ["TEENAGERS"] as const satisfies readonly AudienceValue[];

export function isMinorAudience(audience: string): boolean {
  return (MINOR_AUDIENCES as readonly string[]).includes(audience);
}

/** Un créneau tel que le propose la liste d'inscription : son début et sa durée (`TimeSlot`). */
export interface EnrollableCourse extends TimeSlot {
  id: number;
  disciplineName: string;
  day: DayValue;
  audience: AudienceValue;
  /** Instructeur effectif : celui du créneau, sinon celui de la discipline. */
  instructorId: string | null;
  instructorName: string | null;
  /** L'instructeur vient de la discipline (le créneau n'en a pas d'attitré). */
  instructorFromDiscipline: boolean;
}
