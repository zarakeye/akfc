import { describe, expect, it } from "vitest";

import { isDropAllowed, type DragItem } from "./payload.ts";

const item = (path: string, type: DragItem["type"] = "file"): DragItem => ({ id: path, path, type });

describe("isDropAllowed", () => {
  it("accepte un autre dossier", () => {
    expect(isDropAllowed("AKFC/stages", [item("AKFC/cours/a.jpg")])).toBe(true);
  });

  it("refuse un dossier sur lui-même ou dans son propre sous-arbre", () => {
    expect(isDropAllowed("AKFC/cours", [item("AKFC/cours", "folder")])).toBe(false);
    expect(isDropAllowed("AKFC/cours/2026", [item("AKFC/cours", "folder")])).toBe(false);
  });

  it("ne confond pas deux dossiers dont l'un commence comme l'autre", () => {
    expect(isDropAllowed("AKFC/cours-2", [item("AKFC/cours", "folder")])).toBe(true);
  });

  it("refuse le dossier où tout est déjà, mais pas s'il manque un seul élément", () => {
    expect(isDropAllowed("AKFC/cours", [item("AKFC/cours/a.jpg")])).toBe(false);
    expect(isDropAllowed("AKFC/cours", [item("AKFC/cours/a.jpg"), item("AKFC/stages/b.jpg")])).toBe(true);
  });
});
