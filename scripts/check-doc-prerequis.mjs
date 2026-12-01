#!/usr/bin/env node
/**
 * La doc se lit-elle aussi dans le désordre ?
 *
 * Prérequis (en-tête `prerequis: [chemins]`, les prérequis DIRECTS d'un chapitre) :
 * - chacun vise une page qui existe, du même espace ;
 * - chacun la PRÉCÈDE dans l'ordre de lecture (un renvoi vers l'avant est une promesse, pas un
 *   prérequis) ; il ne peut donc pas y avoir de cycle ;
 * - un prérequis déjà supposé par un autre de la liste est signalé (sans échec) : la liste reste
 *   courte, la chaîne complète étant calculée à l'affichage.
 *
 * Plans (`kind: plan`) : au plus un par partie, et il cite par <Chapitre vers="…"> TOUS les
 * chapitres de sa partie ; un chapitre ajouté ne peut pas être oublié du plan.
 *
 * Les parties sans numéro (introduction, annexe) ne sont pas comptées.
 *
 * Étapes de lecture (features/docs/lib/etapes.json) : chaque partie numérotée de la doc dev
 * appartient à une étape et une seule ; une étape réunit des parties CONSÉCUTIVES, et les étapes
 * se suivent dans l'ordre de lecture, numérotées 1, 2, 3… (le hors-parcours, sans numéro, en
 * dernier). Chaque étape a sa page d'ouverture (`kind: etape`), rangée dans sa première partie.
 * Une page d'ouverture n'est ni un chapitre ni un plan : elle n'entre pas dans les comptes.
 *
 * Parcours express (features/docs/lib/parcoursExpress.json) : sa page et ses chapitres existent ;
 * le bandeau de chaque chapitre cite (`sautes`) exactement ses prérequis directs hors du parcours,
 * et son texte les appelle tous ({0}, {1}…), chacun une fois.
 *
 * Un chapitre sans en-tête de prérequis, une partie sans plan ne sont pas des erreurs : la doc s'en
 * dote à son rythme. La couverture est affichée.
 */
import { readFileSync, readdirSync } from "node:fs";
import { join, relative } from "node:path";
import { createRequire } from "node:module";

// gray-matter est une dépendance de apps/web : on la résout depuis là.
const matter = createRequire(new URL("../apps/web/package.json", import.meta.url))("gray-matter");

const ROOT = process.cwd();
const DOCS = join(ROOT, "apps/web/content/docs");

// L'ordre de lecture : les parties de docs.navigation.ts, le plan en tête, puis `order`.
const nav = readFileSync(join(ROOT, "apps/web/src/features/docs/lib/docs.navigation.ts"), "utf8");
// Les parties sans numéro (l’introduction, l’annexe) n’ont pas de plan à écrire.
const UNNUMBERED = [...(/const UNNUMBERED_SECTIONS[^=]*= \[([^\]]*)\]/.exec(nav)?.[1] ?? "").matchAll(/"([^"]+)"/g)].map((m) => m[1]);
const SECTION_ORDER = [...(/const SECTION_ORDER = \[([\s\S]*?)\] as const/.exec(nav)?.[1] ?? "").matchAll(/"([^"]+)"/g)].map((m) => m[1]);
const walk = (dir) =>
  readdirSync(dir, { withFileTypes: true }).flatMap((d) =>
    d.isDirectory() ? walk(join(dir, d.name)) : d.name.endsWith(".mdx") ? [join(dir, d.name)] : [],
  );
const pages = walk(DOCS)
  .map((file) => {
    const { data, content } = matter(readFileSync(file, "utf8"));
    const key = relative(DOCS, file).replace(/\.mdx$/, "");
    const rank = SECTION_ORDER.indexOf(data.section);
    return {
      key,
      space: key.split("/")[0],
      data,
      content,
      plan: data.kind === "plan",
      rank: rank === -1 ? SECTION_ORDER.length : rank,
      order: data.order ?? 9999,
    };
  })
  .sort(
    (a, b) =>
      a.space.localeCompare(b.space) ||
      a.rank - b.rank ||
      (a.data.section ?? "").localeCompare(b.data.section ?? "") ||
      Number(b.plan) - Number(a.plan) ||
      a.order - b.order ||
      String(a.data.title).localeCompare(String(b.data.title)),
  );
// --- Étapes de lecture (avant de retirer leurs pages des comptes de chapitres).
const errors = [];
const notes = [];
const ETAPES = JSON.parse(readFileSync(join(ROOT, "apps/web/src/features/docs/lib/etapes.json"), "utf8"));
{
  const devParts = [...new Set(pages.filter((p) => p.space === "dev" && p.data.section && !UNNUMBERED.includes(p.data.section)).map((p) => p.data.section))]
    .sort((a, b) => SECTION_ORDER.indexOf(a) - SECTION_ORDER.indexOf(b));
  const flat = ETAPES.flatMap((e) => e.sections);
  for (const part of devParts) {
    const n = flat.filter((s) => s === part).length;
    if (n !== 1) errors.push(`étapes : la partie « ${part} » est dans ${n} étape(s) (il en faut une)`);
  }
  for (const s of flat) if (!devParts.includes(s)) errors.push(`étapes : « ${s} » n'est pas une partie de la doc dev`);
  if (flat.join("|") !== devParts.join("|")) errors.push("étapes : les parties ne s'y suivent pas dans l'ordre de lecture (une étape réunit des parties consécutives)");
  ETAPES.forEach((e, i) => {
    const expected = i === ETAPES.length - 1 && e.numero === null ? null : i + 1;
    if (e.numero !== expected) errors.push(`étapes : « ${e.titre} » porte le numéro ${e.numero}, attendu ${expected}`);
    const page = pages.find((p) => p.key === e.page);
    if (!page) errors.push(`étapes : la page d'ouverture « ${e.page} » n'existe pas`);
    else if (page.data.kind !== "etape" || page.data.section !== e.sections[0])
      errors.push(`étapes : « ${e.page} » doit porter kind: etape et la section « ${e.sections[0]} »`);
  });
  for (const p of pages.filter((p) => p.data.kind === "etape" && !ETAPES.some((e) => e.page === p.key)))
    errors.push(`étapes : « ${p.key} » (kind: etape) n'est déclarée dans aucune étape`);
}
// --- Parcours express.
const EXPRESS = JSON.parse(readFileSync(join(ROOT, "apps/web/src/features/docs/lib/parcoursExpress.json"), "utf8"));
{
  const inPath = new Set(EXPRESS.chapitres.map((c) => c.vers));
  if (!pages.some((p) => p.key === EXPRESS.page)) errors.push(`parcours express : la page « ${EXPRESS.page} » n'existe pas`);
  for (const c of EXPRESS.chapitres) {
    const page = pages.find((p) => p.key === c.vers);
    if (!page) { errors.push(`parcours express : « ${c.vers} » n'existe pas`); continue; }
    const expected = (page.data.prerequis ?? []).filter((d) => !inPath.has(d)).sort();
    const declared = [...c.sautes].sort();
    if (expected.join("|") !== declared.join("|"))
      errors.push(`parcours express : le bandeau de « ${c.vers} » doit citer ${expected.length ? expected.join(", ") : "aucun chapitre"} (cite : ${declared.join(", ") || "rien"})`);
    const used = [...c.texte.matchAll(/\{(\d+)\}/g)].map((m) => Number(m[1])).sort((a, b) => a - b);
    if (used.join(",") !== c.sautes.map((_, i) => i).join(","))
      errors.push(`parcours express : le texte du bandeau de « ${c.vers} » doit appeler {0}…{${c.sautes.length - 1}}, chacun une fois`);
  }
}

// Les pages d'ouverture ne sont ni des chapitres ni des plans.
pages.splice(0, pages.length, ...pages.filter((p) => p.data.kind !== "etape"));

const position = new Map(pages.map((p, i) => [p.key, i]));
const byKey = new Map(pages.map((p) => [p.key, p]));

// --- Prérequis.
const closure = (key, seen = new Set()) => {
  for (const dep of byKey.get(key)?.data.prerequis ?? []) {
    if (seen.has(dep)) continue;
    seen.add(dep);
    closure(dep, seen);
  }
  return seen;
};
const count = new Map(); // espace → { chapters, declared, parts, planned }
const tally = (space) => count.get(space) ?? count.set(space, { chapters: 0, declared: 0, parts: 0, planned: 0 }).get(space);
for (const p of pages) {
  if (!p.data.section || p.key.endsWith("/index") || UNNUMBERED.includes(p.data.section)) continue;
  if (!p.plan) tally(p.space).chapters += 1;
  const list = p.data.prerequis;
  if (list === undefined) continue;
  if (!Array.isArray(list)) { errors.push(`${p.key} : prerequis doit être une liste`); continue; }
  if (!p.plan) tally(p.space).declared += 1;
  for (const dep of list) {
    const target = byKey.get(dep);
    if (!target) { errors.push(`${p.key} : prérequis « ${dep} » introuvable`); continue; }
    if (target.space !== p.space) errors.push(`${p.key} : prérequis « ${dep} » hors de l'espace ${p.space}`);
    if (position.get(dep) >= position.get(p.key)) {
      errors.push(`${p.key} : prérequis « ${dep} » vient APRÈS dans l'ordre de lecture (une promesse, pas un prérequis)`);
    }
  }
  for (const dep of list) {
    const viaOther = list.find((other) => other !== dep && closure(other).has(dep));
    if (viaOther) notes.push(`${p.key} : « ${dep} » est déjà supposé par « ${viaOther} »`);
  }
}

// --- Plans.
const parts = new Map(); // "espace|partie" → pages
for (const p of pages) {
  if (!p.data.section || p.key.endsWith("/index") || UNNUMBERED.includes(p.data.section)) continue;
  const id = `${p.space}|${p.data.section}`;
  parts.set(id, [...(parts.get(id) ?? []), p]);
}
for (const [id, members] of parts) {
  tally(id.split("|")[0]).parts += 1;
  const plans = members.filter((p) => p.plan);
  if (plans.length > 1) errors.push(`${id.replace("|", " · ")} : ${plans.length} plans (${plans.map((p) => p.key).join(", ")})`);
  if (plans.length !== 1) continue;
  tally(id.split("|")[0]).planned += 1;
  const cited = new Set([...plans[0].content.matchAll(/<Chapitre\b[^>]*vers="([^"]*)"/g)].map((m) => m[1]));
  for (const ch of members.filter((p) => !p.plan)) {
    if (!cited.has(ch.key)) errors.push(`${plans[0].key} : le plan ne cite pas « ${ch.key} » (<Chapitre vers="${ch.key}" />)`);
  }
}

if (errors.length) {
  console.error(`✗ prérequis et plans : ${errors.length} problème(s)`);
  for (const e of errors.slice(0, 20)) console.error(`  - ${e}`);
  process.exit(1);
}
for (const n of notes.slice(0, 10)) console.log(`  ℹ ${n}`);
const summary = [...count].map(([space, c]) => `${space} : prérequis ${c.declared}/${c.chapters} chapitres, plans ${c.planned}/${c.parts} parties`);
console.log(`✓ prérequis et plans — ${summary.join(" ; ")} ; ${ETAPES.length} étapes de lecture ; parcours express de ${EXPRESS.chapitres.length} chapitres`);
