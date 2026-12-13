import { minutesToHhmm } from "@akfc/contracts/time/timeSlot.ts";

/**
 * Convertit une valeur HHMM en chaîne d'affichage « 18h30 ». À utiliser
 * dans les pages publiques (Server Components) et toute UI qui montre des
 * horaires.
 *
 *   formatHHMM(0)     // "0h00"
 *   formatHHMM(905)   // "9h05"
 *   formatHHMM(1830)  // "18h30"
 *   formatHHMM(2359)  // "23h59"
 *
 * Module neutre (pas de "use client") : importable depuis un Server Component
 * comme depuis un Client Component.
 */
export function formatHHMM(hhmm: number): string {
  const h = Math.floor(hhmm / 100);
  const m = hhmm % 100;
  return `${h}h${String(m).padStart(2, "0")}`;
}

/**
 * Variante compacte : les minutes nulles sont omises.
 *
 *   formatHHMMCompact(1800)  // "18h"
 *   formatHHMMCompact(1830)  // "18h30"
 */
export function formatHHMMCompact(hhmm: number): string {
  const h = Math.floor(hhmm / 100);
  const m = hhmm % 100;
  return m === 0 ? `${h}h` : `${h}h${String(m).padStart(2, "0")}`;
}

/**
 * Une durée en minutes, pour l'affichage : écrite comme une heure du site, ou en minutes sous
 * une heure.
 *
 *   formatDuration(45)   // "45 min"
 *   formatDuration(60)   // "1h"
 *   formatDuration(90)   // "1h30"
 *   formatDuration(125)  // "2h05"
 */
export function formatDuration(minutes: number): string {
  return minutes < 60 ? `${minutes} min` : formatHHMMCompact(minutesToHhmm(minutes));
}
