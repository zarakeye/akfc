#!/usr/bin/env node
// Garde du schéma « construit au fil de la doc » (lancée par `pnpm check`).
//
// Chaque chapitre peut déclarer, dans son en-tête, ce qu'il ajoute au schéma Prisma :
//
//   schema:
//     migration: tickets_echeance        ← nom de la migration (minuscules, chiffres, _)
//     adds:
//       Ticket: [dueAt, reminderSentAt]  ← propriétés qui naissent ici
//
// et montrer un modèle à son état du moment : <SchemaModel model="Ticket" shows="id,subject" />,
// puis la mise à jour de la base : <SchemaMigration />.
//
// Dans l'ordre de lecture (celui de la barre latérale, SECTION_ORDER puis `order`), cette garde
// vérifie que :
//   - chaque modèle et chaque propriété ajoutés existent dans prisma/schema.prisma ;
//   - une propriété ne naît qu'une fois, et un modèle naît avec sa clé (@id ou @@id) ;
//   - une relation ne naît qu'avec, ou après, le modèle à l'autre bout ;
//   - un chapitre qui ajoute a un nom de migration et un <SchemaMigration />, et réciproquement ;
//   - <SchemaDiagram /> ne sert que dans un chapitre qui ajoute ;
//   - <SchemaModel> ne montre qu'un modèle déjà né, et que des propriétés déjà présentées.
// Elle compte enfin les propriétés que la doc n'a pas encore présentées (information, pas erreur).
import { createRequire } from "node:module";
import { readFileSync, readdirSync } from "node:fs";
import { join, relative } from "node:path";

const ROOT = process.cwd();
const DOCS = join(ROOT, "apps/web/content/docs/dev");
const matter = createRequire(join(ROOT, "apps/web/package.json"))("gray-matter");

// --- Le schéma : modèles, propriétés, clés, relations.
const models = new Map(); // nom → { fields: Map<nom, type>, ids: string[] }
let current = null;
for (const raw of readFileSync(join(ROOT, "prisma/schema.prisma"), "utf8").split(/\r?\n/)) {
  const line = raw.trim();
  const open = /^model\s+(\w+)\s*\{/.exec(line);
  if (open) {
    current = { fields: new Map(), ids: [] };
    models.set(open[1], current);
    continue;
  }
  if (!current) continue;
  if (line === "}") {
    current = null;
    continue;
  }
  const compoundId = /^@@id\(\s*(?:fields:\s*)?\[([^\]]*)\]/.exec(line);
  if (compoundId) current.ids.push(...compoundId[1].split(",").map((f) => f.trim()));
  if (!line || line.startsWith("//") || line.startsWith("@@")) continue;
  const [name, type = ""] = line.split(/\s+/);
  current.fields.set(name, type.replace(/[?[\]]/g, ""));
  if (/\s@id\b/.test(line)) current.ids.push(name);
}

// --- L'ordre de lecture : les parties de docs.navigation.ts, puis `order` dans chaque partie.
const nav = readFileSync(join(ROOT, "apps/web/src/features/docs/lib/docs.navigation.ts"), "utf8");
const SECTION_ORDER = [...(/const SECTION_ORDER = \[([\s\S]*?)\] as const/.exec(nav)?.[1] ?? "").matchAll(/"([^"]+)"/g)].map((m) => m[1]);
const walk = (dir) =>
  readdirSync(dir, { withFileTypes: true }).flatMap((d) =>
    d.isDirectory() ? walk(join(dir, d.name)) : d.name.endsWith(".mdx") ? [join(dir, d.name)] : [],
  );
const chapters = walk(DOCS)
  .map((file) => {
    const { data, content } = matter(readFileSync(file, "utf8"));
    const rank = SECTION_ORDER.indexOf(data.section);
    return { file: relative(ROOT, file), data, content, rank: rank === -1 ? SECTION_ORDER.length : rank, order: data.order ?? 0 };
  })
  .sort((a, b) => a.rank - b.rank || a.order - b.order);

const errors = [];
const born = new Map(); // modèle → Set<propriété>
const birthplace = new Map(); // "Modèle.prop" → fichier

for (const ch of chapters) {
  const adds = ch.data.schema?.adds ?? {};
  const migration = ch.data.schema?.migration;
  const hasAdds = Object.keys(adds).length > 0;
  const usesMigration = /<SchemaMigration\b/.test(ch.content);
  const err = (msg) => errors.push(`${ch.file} : ${msg}`);

  if (hasAdds && !migration) err("schema.adds sans schema.migration");
  if (migration && !/^[a-z0-9_]+$/.test(migration)) err(`migration « ${migration} » : minuscules, chiffres et _ seulement`);
  if (hasAdds !== usesMigration) err(hasAdds ? "ajoute au schéma sans <SchemaMigration />" : "<SchemaMigration /> sans schema.adds");
  if (!hasAdds && /<SchemaDiagram\b/.test(ch.content)) err("<SchemaDiagram /> sans schema.adds");

  // Les ajouts du chapitre, vérifiés puis enregistrés.
  const addedHere = new Map();
  for (const [model, fields] of Object.entries(adds)) {
    const m = models.get(model);
    if (!m) {
      err(`modèle inconnu du schéma : ${model}`);
      continue;
    }
    if (!Array.isArray(fields) || fields.length === 0) {
      err(`${model} : liste de propriétés vide`);
      continue;
    }
    const isBirth = !born.has(model);
    for (const f of fields) {
      if (!m.fields.has(f)) err(`${model}.${f} : propriété inconnue du schéma`);
      else if (born.get(model)?.has(f)) err(`${model}.${f} : déjà née dans ${birthplace.get(`${model}.${f}`)}`);
    }
    if (isBirth) {
      const missingIds = m.ids.filter((id) => !fields.includes(id));
      if (missingIds.length) err(`${model} naît sans sa clé : ${missingIds.join(", ")}`);
    }
    addedHere.set(model, fields);
  }
  for (const [model, fields] of addedHere) {
    const known = born.get(model) ?? new Set();
    for (const f of fields) {
      known.add(f);
      birthplace.set(`${model}.${f}`, ch.file);
    }
    born.set(model, known);
  }
  // Une relation : le modèle à l'autre bout est né (avant, ou dans ce chapitre).
  for (const [model, fields] of addedHere) {
    for (const f of fields) {
      const target = models.get(model)?.fields.get(f);
      if (target && models.has(target) && !born.has(target)) err(`${model}.${f} : relation vers ${target}, pas encore né`);
    }
  }

  // <SchemaModel model="…" shows="…" />
  for (const tag of ch.content.matchAll(/<SchemaModel\b([^>]*)\/>/g)) {
    const model = /model="([^"]+)"/.exec(tag[1])?.[1];
    if (!model) {
      err("<SchemaModel> sans model");
      continue;
    }
    if (!born.has(model)) {
      err(`<SchemaModel model="${model}"> : modèle pas encore né à ce chapitre`);
      continue;
    }
    const shows = (/shows="([^"]*)"/.exec(tag[1])?.[1] ?? "").split(",").map((s) => s.trim()).filter(Boolean);
    for (const f of shows) {
      if (!born.get(model).has(f)) err(`<SchemaModel model="${model}"> : ${f} pas encore présentée`);
    }
  }
}

const total = [...models.values()].reduce((n, m) => n + m.fields.size, 0);
const presented = [...born.values()].reduce((n, s) => n + s.size, 0);
if (errors.length) {
  console.error(`❌ check-doc-schema : ${errors.length} problème(s)\n  - ${errors.join("\n  - ")}`);
  process.exit(1);
}
console.log(`✓ check-doc-schema : ${born.size}/${models.size} modèles, ${presented}/${total} propriétés présentées au fil de la doc`);
