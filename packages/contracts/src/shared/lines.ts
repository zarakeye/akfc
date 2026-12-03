/**
 * Une liste saisie dans une zone de texte, une entrée par ligne (les prérequis d'un cours, ceux
 * d'un stage) : le formulaire garde le texte tel quel, avec ses retours à la ligne, et le serveur
 * reçoit un tableau. Ces deux fonctions font le passage, dans les deux sens.
 */

/** Le texte saisi devient un tableau : une entrée par ligne, espaces retirés, lignes vides ignorées. */
export function linesFromText(text: string): string[] {
  return text
    .split("\n")
    .map((line) => line.trim())
    .filter((line) => line.length > 0);
}

/** Le tableau enregistré redevient le texte du champ, une entrée par ligne. */
export function textFromLines(lines: readonly string[]): string {
  return lines.join("\n");
}
