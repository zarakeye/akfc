import { describe, expect, it } from "vitest";

import { emptyPageContentV1 } from "#page/index.ts";
import { END_AFTER_BEGIN_MESSAGE } from "#time/hhmm.schema.ts";
import { courseFormSchema, createCourseSchema, requisitesFromText } from "./course.schema.ts";

/**
 * Les règles d'un cours, partagées par le formulaire et par le serveur. Un même jeu de valeurs
 * doit être accepté ou refusé de la même façon des deux côtés, avec l'erreur sur le bon champ.
 */
const valid = {
  disciplineId: 3,
  audience: "ADULTS",
  day: "THURSDAY",
  beginTime: 1830,
  endTime: 2000,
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

  it("refuse une fin avant le début, sous le champ de fin", () => {
    const r = courseFormSchema.safeParse({ ...valid, beginTime: 2000, endTime: 1830, requisitesText: "" });
    expect(errorPaths(r)).toEqual(["endTime"]);
    expect(r.error!.issues[0].message).toBe(END_AFTER_BEGIN_MESSAGE);
  });

  it("refuse une heure impossible (18h60)", () => {
    expect(errorPaths(courseFormSchema.safeParse({ ...valid, endTime: 1860, requisitesText: "" }))).toEqual(["endTime"]);
  });
});

describe("createCourseSchema : l'entrée du serveur suit les mêmes règles", () => {
  it("accepte le même cours, prérequis en tableau (vide par défaut)", () => {
    const r = createCourseSchema.safeParse(valid);
    expect(r.success).toBe(true);
    expect(r.data!.requisites).toEqual([]);
  });

  it("refuse la même fin avant le début", () => {
    expect(errorPaths(createCourseSchema.safeParse({ ...valid, beginTime: 2000, endTime: 1830 }))).toEqual(["endTime"]);
  });
});

describe("requisitesFromText : du texte saisi au tableau", () => {
  it("une ligne par prérequis, espaces retirés, lignes vides ignorées", () => {
    expect(requisitesFromText("  Kimono \n\nCeinture jaune\n   ")).toEqual(["Kimono", "Ceinture jaune"]);
  });

  it("un texte vide donne un tableau vide", () => {
    expect(requisitesFromText("")).toEqual([]);
  });
});
