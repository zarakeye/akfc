import type { AudienceValue } from "#shared/audience.ts";
import type { DayValue } from "#shared/weekday.ts";

/**
 * Inscription d'un membre à un créneau : ce que le front et le backend partagent.
 *
 * Un créneau pour enfants ou adolescents est un INDICE de minorité : à la création d'un compte,
 * il pré-coche « Mineur » (l'administrateur garde le dernier mot).
 */
// `satisfies` : TypeScript vérifie que ce sont bien des publics existants, sans élargir le type.
export const MINOR_AUDIENCES = ["KIDS", "TEENAGERS"] as const satisfies readonly AudienceValue[];

export function isMinorAudience(audience: string): boolean {
  return (MINOR_AUDIENCES as readonly string[]).includes(audience);
}

/** Un créneau tel que le propose la liste d'inscription. */
export interface EnrollableCourse {
  id: number;
  disciplineName: string;
  day: DayValue;
  beginTime: number;
  endTime: number;
  audience: AudienceValue;
  /** Instructeur effectif : celui du créneau, sinon celui de la discipline. */
  instructorId: string | null;
  instructorName: string | null;
  /** L'instructeur vient de la discipline (le créneau n'en a pas d'attitré). */
  instructorFromDiscipline: boolean;
}
