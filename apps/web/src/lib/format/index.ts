/**
 * lib/format
 *
 * Helpers de formatage partagés par les pages publiques (détail
 * discipline / stage / event, et à venir les listings). Regroupés ici
 * pour éviter la duplication entre Server Components.
 */

/* ─────────────────────────────────────────────────────────────────────── */
/*  Labels de domaine (enums Prisma → libellés FR)                         */
/* ─────────────────────────────────────────────────────────────────────── */

// Les valeurs et les libellés vivent dans `packages/contracts/src/shared` : écrits une seule fois,
// typés `Record<Valeur, string>` (une valeur sans libellé ne compile pas), partagés par le
// serveur, les formulaires et les pages. Ce module les ré-exporte pour l'affichage.
export { AUDIENCE_LABELS } from "@akfc/contracts/shared/audience.ts";
export { DAY_LABELS } from "@akfc/contracts/shared/weekday.ts";
export { DISCIPLINE_TYPE_LABELS } from "@akfc/contracts/shared/disciplineType.ts";
export { VISIBILITY_LABELS } from "@akfc/contracts/shared/visibility.ts";

/**
 * Les options d'une liste de choix, construites à partir des valeurs (dans leur ordre) et de
 * leurs libellés : `optionsOf(DAY_VALUES, DAY_LABELS)` → `[{ value: "MONDAY", label: "Lundi" }, …]`.
 *
 * `V` est le type des valeurs (par exemple `"MONDAY" | … | "SUNDAY"`) : TypeScript vérifie que
 * les libellés couvrent exactement ces valeurs, et `value` garde ce type précis.
 */
export function optionsOf<V extends string>(
  values: readonly V[],
  labels: Record<V, string>,
): { value: V; label: string }[] {
  return values.map((value) => ({ value, label: labels[value] }));
}

/* ─────────────────────────────────────────────────────────────────────── */
/*  Utilisateurs                                                           */
/* ─────────────────────────────────────────────────────────────────────── */

export type UserNameParts = {
  firstName: string | null;
  lastName: string | null;
  pseudo: string | null;
};

/**
 * Nom affichable d'un utilisateur : « Prénom Nom » si disponible, sinon le
 * pseudo. `null` si l'utilisateur est absent ou n'a ni nom ni pseudo : ces
 * helpers servent des pages PUBLIQUES, où l'adresse e-mail d'un membre n'a
 * jamais à apparaître, même en dernier recours.
 */
export function formatUserName(user: UserNameParts | null): string | null {
  if (!user) return null;
  const parts = [user.firstName, user.lastName]
    .filter((p): p is string => Boolean(p?.trim()))
    .join(" ")
    .trim();
  return parts || user.pseudo?.trim() || null;
}

/* ─────────────────────────────────────────────────────────────────────── */
/*  Dates et heures                                                        */
/* ─────────────────────────────────────────────────────────────────────── */

/** Heure au format HHMM (1830) → « 18h30 ». Une seule implémentation, dans lib/time. */
export { formatHHMM as formatTime } from "#lib/time/formatHHMM.ts";

const SESSION_DATE_FMT = new Intl.DateTimeFormat("fr-FR", {
  weekday: "long",
  day: "numeric",
  month: "long",
  year: "numeric",
});

/** Date d'une séance → « samedi 14 mars 2026 ». */
export function formatSessionDate(date: Date): string {
  return SESSION_DATE_FMT.format(date);
}