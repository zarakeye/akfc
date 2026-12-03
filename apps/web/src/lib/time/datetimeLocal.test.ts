import { describe, expect, it } from "vitest";

import { fromDatetimeLocalValue, toDatetimeLocalValue } from "./datetimeLocal.ts";

describe("datetime-local : le texte du champ et la Date", () => {
  it("une date devient le texte du champ, à l'heure locale, sans secondes", () => {
    expect(toDatetimeLocalValue(new Date(2026, 11, 4, 9, 5, 42))).toBe("2026-12-04T09:05");
  });

  it("le texte du champ redevient la même date (à la minute)", () => {
    expect(fromDatetimeLocalValue("2026-12-04T09:05")).toEqual(new Date(2026, 11, 4, 9, 5));
  });

  it("pas de date ↔ champ vide", () => {
    expect(toDatetimeLocalValue(null)).toBe("");
    expect(fromDatetimeLocalValue("")).toBeNull();
  });
});
