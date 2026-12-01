import { describe, expect, it } from "vitest";

import { slugify } from "./slugify";

describe("slugify : un texte libre devient une adresse", () => {
  it.each([
    ["Karaté Shotokan", "karate-shotokan"],
    ["L'été à la MJC", "l-ete-a-la-mjc"],
    ["--Stage  2026--", "stage-2026"],
  ])("« %s » → « %s »", (input, slug) => {
    expect(slugify(input)).toBe(slug);
  });
});
