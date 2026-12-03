import { describe, expect, it } from "vitest";

import { emptyPageContentV1 } from "#page/index.ts";
import { createPostSchema, postFormSchema } from "./post.schema.ts";

const content = emptyPageContentV1();

describe("postFormSchema : les valeurs du formulaire", () => {
  it("accepte une actualité en brouillon (date vide)", () => {
    expect(postFormSchema.safeParse({ title: "Reprise des cours", content, publicationDateValue: "" }).success).toBe(true);
  });

  it("refuse un titre vide ou fait d'espaces, sous le champ titre", () => {
    const r = postFormSchema.safeParse({ title: "   ", content, publicationDateValue: "" });
    expect(r.success).toBe(false);
    expect(r.error!.issues.map((i) => [i.path.join("."), i.message])).toEqual([["title", "Le titre est obligatoire."]]);
  });

  it("rend le titre sans ses espaces autour", () => {
    expect(postFormSchema.parse({ title: "  Résultats  ", content, publicationDateValue: "" }).title).toBe("Résultats");
  });
});

describe("createPostSchema : l'entrée du serveur suit les mêmes règles", () => {
  it("refuse le même titre vide", () => {
    expect(createPostSchema.safeParse({ title: " ", content }).success).toBe(false);
  });

  it("accepte une date ou null (brouillon)", () => {
    expect(createPostSchema.parse({ title: "A", content, publicationDate: null }).publicationDate).toBeNull();
    expect(createPostSchema.parse({ title: "A", content, publicationDate: new Date(2026, 0, 1) }).publicationDate).toEqual(new Date(2026, 0, 1));
  });
});
