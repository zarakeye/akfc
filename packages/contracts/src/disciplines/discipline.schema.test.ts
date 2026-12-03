import { describe, expect, it } from "vitest";

import { emptyPageContentV1 } from "#page/index.ts";
import { createDisciplineSchema, disciplineFormSchema } from "./discipline.schema.ts";

/** Une discipline valide côté formulaire. */
const form = {
  name: "Tchoy Lee Fut",
  slug: "tchoy-lee-fut",
  type: "MARTIAL_ART",
  categoryId: 1,
  instructorId: "u1",
  familyId: null,
  originId: null,
  school: "",
  classification: "",
  description: emptyPageContentV1(),
  summary: emptyPageContentV1(),
  summaryMediaId: null,
} as const;

const paths = (r: { success: boolean; error?: { issues: { path: PropertyKey[] }[] } }) =>
  r.success ? [] : r.error!.issues.map((i) => i.path.join("."));

describe("disciplineFormSchema : les valeurs du formulaire", () => {
  it("accepte une discipline complète, école et classification vides", () => {
    expect(disciplineFormSchema.safeParse(form).success).toBe(true);
  });

  it("refuse le nom vide, la catégorie non choisie (0) et l'absence d'instructeur, chacun sous son champ", () => {
    const r = disciplineFormSchema.safeParse({ ...form, name: " ", categoryId: 0, instructorId: "" });
    expect(paths(r).sort()).toEqual(["categoryId", "instructorId", "name"]);
  });

  it("refuse une école de plus de 120 caractères", () => {
    expect(paths(disciplineFormSchema.safeParse({ ...form, school: "x".repeat(121) }))).toEqual(["school"]);
  });
});

describe("createDisciplineSchema : l'entrée du serveur suit les mêmes règles", () => {
  const server = {
    name: form.name,
    slug: form.slug,
    type: form.type,
    categoryId: form.categoryId,
    instructorId: form.instructorId,
    description: form.description,
  };

  it("accepte une discipline minimale, publiée ou en brouillon", () => {
    expect(createDisciplineSchema.safeParse({ ...server, publicationDate: null }).success).toBe(true);
    expect(createDisciplineSchema.safeParse({ ...server, publicationDate: new Date() }).success).toBe(true);
  });

  it("refuse la même catégorie non choisie", () => {
    expect(paths(createDisciplineSchema.safeParse({ ...server, categoryId: 0 }))).toEqual(["categoryId"]);
  });

  it("refuse une école vide : le formulaire envoie null à la place", () => {
    expect(paths(createDisciplineSchema.safeParse({ ...server, school: "" }))).toEqual(["school"]);
  });
});
