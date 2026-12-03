import { describe, expect, it } from "vitest";

import { linesFromText, textFromLines } from "./lines.ts";

describe("linesFromText / textFromLines : une liste saisie ligne par ligne", () => {
  it("une ligne par entrée, espaces retirés, lignes vides ignorées", () => {
    expect(linesFromText("  Kimono \n\nCeinture jaune\n   ")).toEqual(["Kimono", "Ceinture jaune"]);
  });

  it("un texte vide donne un tableau vide", () => {
    expect(linesFromText("")).toEqual([]);
  });

  it("aller-retour : le tableau redevient le texte, puis le même tableau", () => {
    const lines = ["Ceinture jaune minimum", "Keikogi obligatoire"];
    expect(linesFromText(textFromLines(lines))).toEqual(lines);
  });
});
