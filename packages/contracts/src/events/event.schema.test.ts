import { describe, expect, it } from "vitest";

import { emptyPageContentV1 } from "#page/index.ts";
import { createEventSchema, eventFormSchema } from "./event.schema.ts";

/** Les champs d'un événement valide, sans rattachement : chaque test ajoute le sien. */
const base = {
  label: "Forum des associations",
  slug: "forum-des-associations",
  audience: "ALL_AGES",
  organizerId: "u1",
  content: emptyPageContentV1(),
  summary: emptyPageContentV1(),
  summaryMediaId: null,
  disciplineIds: [] as number[],
  externalDisciplineLabels: [] as string[],
  originId: null,
  publicationDateValue: "",
} as const;

const paths = (r: { success: boolean; error?: { issues: { path: PropertyKey[] }[] } }) =>
  r.success ? [] : r.error!.issues.map((i) => i.path.join("."));

describe("eventFormSchema : au moins un rattachement", () => {
  it("refuse un événement sans aucun rattachement, sous les disciplines", () => {
    expect(paths(eventFormSchema.safeParse(base))).toEqual(["disciplineIds"]);
  });

  it.each([
    ["une discipline du club", { disciplineIds: [3] }],
    ["une discipline extérieure", { externalDisciplineLabels: ["Calligraphie chinoise"] }],
    ["une origine", { originId: 2 }],
  ])("accepte %s seule", (_, attachment) => {
    expect(eventFormSchema.safeParse({ ...base, ...attachment }).success).toBe(true);
  });
});

describe("eventFormSchema : les champs obligatoires", () => {
  it("refuse un label vide et l'absence d'organisateur, chacun sous son champ", () => {
    const r = eventFormSchema.safeParse({ ...base, originId: 2, label: " ", organizerId: "" });
    expect(paths(r).sort()).toEqual(["label", "organizerId"]);
  });

  it("refuse un slug qui n'est pas un slug", () => {
    expect(paths(eventFormSchema.safeParse({ ...base, originId: 2, slug: "Forum Été" }))).toEqual(["slug"]);
  });
});

describe("createEventSchema : l'entrée du serveur suit la même règle", () => {
  /** Les mêmes champs, sans la date du formulaire. */
  const server = {
    label: base.label,
    slug: base.slug,
    audience: base.audience,
    organizerId: base.organizerId,
    content: base.content,
    summary: base.summary,
    summaryMediaId: base.summaryMediaId,
    disciplineIds: base.disciplineIds,
    externalDisciplineLabels: base.externalDisciplineLabels,
    originId: base.originId,
  };

  it("refuse le même événement sans rattachement", () => {
    expect(paths(createEventSchema.safeParse(server))).toEqual(["disciplineIds"]);
  });

  it("accepte des listes et un résumé absents, s'il reste un rattachement", () => {
    const minimal = { label: base.label, slug: base.slug, audience: base.audience, organizerId: "u1", content: base.content };
    expect(createEventSchema.safeParse({ ...minimal, originId: 2 }).success).toBe(true);
  });
});
