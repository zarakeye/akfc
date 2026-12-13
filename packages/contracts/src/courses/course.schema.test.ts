import { describe, expect, it } from "vitest";

import { emptyPageContentV1 } from "#page/index.ts";
import { ENDS_BEFORE_MIDNIGHT_MESSAGE } from "#time/timeSlot.ts";
import { courseFormSchema, courseInputSchema } from "./course.schema.ts";

/**
 * Les règles d'un cours, partagées par le formulaire et par le serveur. Un même jeu de valeurs
 * doit être accepté ou refusé de la même façon des deux côtés, avec l'erreur sur le bon champ.
 */
const valid = {
  disciplineId: 3,
  audience: "ADULTS",
  day: "THURSDAY",
  beginTime: 1830,
  durationMinutes: 90,
  instructorId: null,
  content: emptyPageContentV1(),
} as const;

/** Les chemins (`path`) des erreurs : c'est par eux que le formulaire place chaque message. */
const errorPaths = (result: { success: boolean; error?: { issues: { path: PropertyKey[] }[] } }) =>
  result.success ? [] : result.error!.issues.map((i) => i.path.join("."));

describe("courseFormSchema : les valeurs du formulaire", () => {
  it("accepte un cours complet", () => {
    expect(courseFormSchema.safeParse({ ...valid, requisitesText: "" }).success).toBe(true);
  });

  it("refuse l'absence de discipline (0 = « rien de sélectionné »), sous le champ discipline", () => {
    const r = courseFormSchema.safeParse({ ...valid, disciplineId: 0, requisitesText: "" });
    expect(errorPaths(r)).toEqual(["disciplineId"]);
    expect(r.error!.issues[0].message).toBe("Veuillez sélectionner une discipline.");
  });

  it("refuse un créneau qui passe minuit, sous le champ de durée", () => {
    const r = courseFormSchema.safeParse({ ...valid, beginTime: 2300, durationMinutes: 90, requisitesText: "" });
    expect(errorPaths(r)).toEqual(["durationMinutes"]);
    expect(r.error!.issues[0].message).toBe(ENDS_BEFORE_MIDNIGHT_MESSAGE);
  });

  it("refuse une heure impossible (18h60)", () => {
    expect(errorPaths(courseFormSchema.safeParse({ ...valid, beginTime: 1860, requisitesText: "" }))).toEqual(["beginTime"]);
  });
});

describe("courseInputSchema : l'entrée du serveur suit les mêmes règles", () => {
  it("accepte le même cours, prérequis en tableau (vide par défaut)", () => {
    const r = courseInputSchema.safeParse(valid);
    expect(r.success).toBe(true);
    expect(r.data!.requisites).toEqual([]);
  });

  it("refuse le même créneau qui passe minuit", () => {
    expect(errorPaths(courseInputSchema.safeParse({ ...valid, beginTime: 2300, durationMinutes: 90 }))).toEqual(["durationMinutes"]);
  });
});
