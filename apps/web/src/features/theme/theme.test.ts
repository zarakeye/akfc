import { describe, expect, it } from "vitest";

import { resolveTheme } from "./theme.ts";

describe("resolveTheme : le thème servi par le serveur", () => {
  it("sans compte ni cookie : sombre, le thème par défaut", () => {
    expect(resolveTheme(null, undefined)).toBe("dark");
  });

  it("un visiteur anonyme : le cookie décide", () => {
    expect(resolveTheme(null, "light")).toBe("light");
    expect(resolveTheme(null, "dark")).toBe("dark");
  });

  it("un cookie inconnu est ignoré", () => {
    expect(resolveTheme(null, "bleu")).toBe("dark");
  });

  it("un membre connecté : son compte l'emporte sur le cookie de l'appareil", () => {
    expect(resolveTheme(false, "dark")).toBe("light");
    expect(resolveTheme(true, "light")).toBe("dark");
  });
});
