import { describe, expect, it } from "vitest";

import { toVirtualPath } from "./virtual-path";

/** Un chemin venu de l'interface ne doit jamais sortir de l'arbre du site. */
describe("toVirtualPath : un chemin bien formé", () => {
  it("accepte un chemin ordinaire tel quel", () => {
    expect(toVirtualPath("AKFC/photos/stage.jpg")).toBe("AKFC/photos/stage.jpg");
  });

  it("refuse la remontée « .. »", () => {
    expect(() => toVirtualPath("AKFC/../secret")).toThrow(/path traversal/);
  });

  it.each(["", "AKFC//photos", "AKFC/photos/"])("refuse « %s »", (raw) => {
    expect(() => toVirtualPath(raw)).toThrow();
  });
});
