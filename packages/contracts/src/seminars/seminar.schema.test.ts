import { describe, expect, it } from "vitest";

import { emptyPageContentV1 } from "#page/index.ts";
import { createSeminarSchema, seminarFormSchema } from "./seminar.schema.ts";

/** Un stage valide côté formulaire, rattaché à une origine. */
const form = {
  label: "Stage Sensei Tanaka 2026",
  slug: "stage-sensei-tanaka-2026",
  audience: "ADULTS",
  primaryAnimatorId: "u1",
  coAnimatorIds: ["u2"],
  disciplineId: null,
  externalDisciplineLabel: "",
  originId: 4,
  description: emptyPageContentV1(),
  program: emptyPageContentV1(),
  summary: emptyPageContentV1(),
  summaryMediaId: null,
  preRegisteredText: "",
  publicationDateValue: "",
} as const;

const paths = (r: { success: boolean; error?: { issues: { path: PropertyKey[] }[] } }) =>
  r.success ? [] : r.error!.issues.map((i) => i.path.join("."));

describe("seminarFormSchema : au moins un rattachement", () => {
  it("refuse un stage sans rattachement, sous la discipline", () => {
    expect(paths(seminarFormSchema.safeParse({ ...form, originId: null }))).toEqual(["disciplineId"]);
  });

  it("un libellé extérieur fait d'espaces ne compte pas", () => {
    expect(paths(seminarFormSchema.safeParse({ ...form, originId: null, externalDisciplineLabel: "   " }))).toEqual(["disciplineId"]);
  });

  it.each([
    ["une discipline du club", { disciplineId: 5 }],
    ["un libellé extérieur", { externalDisciplineLabel: "Calligraphie chinoise" }],
  ])("accepte %s seul", (_, attachment) => {
    expect(seminarFormSchema.safeParse({ ...form, originId: null, ...attachment }).success).toBe(true);
  });
});

describe("seminarFormSchema : les animateurs", () => {
  it("refuse l'absence d'animateur principal, sous son champ", () => {
    expect(paths(seminarFormSchema.safeParse({ ...form, primaryAnimatorId: "" }))).toEqual(["primaryAnimatorId"]);
  });

  it("refuse le principal parmi les co-animateurs, sous les co-animateurs", () => {
    expect(paths(seminarFormSchema.safeParse({ ...form, coAnimatorIds: ["u2", "u1"] }))).toEqual(["coAnimatorIds"]);
  });

  it("refuse un co-animateur cité deux fois", () => {
    expect(paths(seminarFormSchema.safeParse({ ...form, coAnimatorIds: ["u2", "u2"] }))).toEqual(["coAnimatorIds"]);
  });
});

describe("createSeminarSchema : l'entrée du serveur suit les mêmes règles", () => {
  const server = {
    label: form.label,
    slug: form.slug,
    audience: form.audience,
    primaryAnimatorId: "u1",
    description: form.description,
    program: form.program,
  };

  it("refuse le même stage sans rattachement", () => {
    expect(paths(createSeminarSchema.safeParse(server))).toEqual(["disciplineId"]);
  });

  it("accepte un stage minimal rattaché à une discipline extérieure, co-animateurs vides par défaut", () => {
    const r = createSeminarSchema.safeParse({ ...server, externalDisciplineLabel: "Calligraphie chinoise" });
    expect(r.success).toBe(true);
    expect(r.data!.coAnimatorIds).toEqual([]);
  });

  it("refuse les mêmes co-animateurs en double", () => {
    expect(paths(createSeminarSchema.safeParse({ ...server, originId: 4, coAnimatorIds: ["u2", "u2"] }))).toEqual(["coAnimatorIds"]);
  });
});
