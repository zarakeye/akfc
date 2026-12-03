/**
 * Le champ `<input type="datetime-local">` parle en texte : `"2026-12-24T18:30"`, sans fuseau,
 * à l'heure de l'appareil. Ces deux fonctions font le passage avec une `Date`, dans le navigateur
 * (donc à l'heure de l'administrateur qui saisit). Une chaîne vide veut dire « pas de date ».
 *
 * Écrites une seule fois : les formulaires des actualités, des événements et des flashs info s'en
 * servent tous.
 */

/** `Date` → valeur du champ (`YYYY-MM-DDTHH:mm`, heure locale). `null` → `""`. */
export function toDatetimeLocalValue(date: Date | null): string {
  if (!date) return "";
  const pad = (n: number) => String(n).padStart(2, "0");
  return (
    `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())}` +
    `T${pad(date.getHours())}:${pad(date.getMinutes())}`
  );
}

/** Valeur du champ → `Date`, lue à l'heure locale. `""` → `null`. */
export function fromDatetimeLocalValue(value: string): Date | null {
  return value === "" ? null : new Date(value);
}
