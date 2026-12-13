import { z } from "zod";

import { hhmmSchema } from "#time/hhmm.schema.ts";

/**
 * Le créneau horaire d'un cours ou d'une séance : une heure de début et une durée.
 *
 * L'heure de fin n'est pas stockée : elle se déduit des deux (`endTimeOf`). Une seule source pour
 * une seule information, et une fin qui suit toujours le début, par construction.
 *
 * Deux unités cohabitent, chacune à sa place :
 *   - les heures de la journée sont au format HHMM (1830 = 18h30), lisible en base ;
 *   - les durées sont en minutes (90 = 1h30), parce qu'on les additionne.
 * `hhmmToMinutes` et `minutesToHhmm` passent de l'une à l'autre.
 */

/** Minutes dans une journée. */
export const MINUTES_PER_DAY = 24 * 60;

/** Une heure HHMM en minutes depuis minuit : 1830 → 1110. */
export function hhmmToMinutes(hhmm: number): number {
  return Math.floor(hhmm / 100) * 60 + (hhmm % 100);
}

/** Des minutes depuis minuit en heure HHMM : 1110 → 1830. */
export function minutesToHhmm(minutes: number): number {
  return Math.floor(minutes / 60) * 100 + (minutes % 60);
}

/** Un créneau : ce que stockent `Course`, `SeminarSession` et `EventSession`. */
export interface TimeSlot {
  /** Heure de début, au format HHMM. */
  beginTime: number;
  /** Durée, en minutes. */
  durationMinutes: number;
}

/** L'heure de fin d'un créneau, au format HHMM : { 1830, 90 } → 2000. */
export function endTimeOf(slot: TimeSlot): number {
  return minutesToHhmm(hhmmToMinutes(slot.beginTime) + slot.durationMinutes);
}

/**
 * Un créneau se termine le jour même, au plus tard à 23h59 : son heure de fin reste une heure HHMM
 * valide. C'est la seule règle qui lie le début et la durée.
 */
export function endsBeforeMidnight(slot: TimeSlot): boolean {
  return hhmmToMinutes(slot.beginTime) + slot.durationMinutes < MINUTES_PER_DAY;
}

export const ENDS_BEFORE_MIDNIGHT_MESSAGE =
  "Le créneau doit se terminer avant minuit : raccourcissez la durée ou avancez le début.";

/**
 * L'erreur est rattachée à la durée : c'est sous elle que le formulaire l'affiche.
 * Le texte passe par `error`, pas par `message` : Zod retire `message` de l'objet qu'on lui donne,
 * et cet objet est partagé par plusieurs schémas.
 */
export const ENDS_BEFORE_MIDNIGHT_ISSUE = {
  error: ENDS_BEFORE_MIDNIGHT_MESSAGE,
  path: ["durationMinutes"],
};

/** Une durée : un nombre entier de minutes, au moins une. */
export const durationMinutesSchema = z
  .number()
  .int()
  .min(1, { error: "La durée doit être d’au moins une minute." });

/**
 * Les deux champs d'un créneau, à étaler dans un schéma d'objet, suivi de
 * `.refine(endsBeforeMidnight, ENDS_BEFORE_MIDNIGHT_ISSUE)`.
 */
export const timeSlotFields = {
  beginTime: hhmmSchema,
  durationMinutes: durationMinutesSchema,
};
