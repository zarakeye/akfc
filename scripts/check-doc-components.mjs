#!/usr/bin/env node
/**
 * Les composants de la doc tiennent-ils leurs promesses ?
 *
 * - Chaque <Promesse vers="…"> vise un chapitre qui existe (apps/web/content/docs/<vers>.mdx) et, si
 *   elle nomme une section, un titre « ## » ou « ### » de ce chapitre portant exactement ce texte.
 * - De même pour chaque <Cf vers="…" section="…"> (un renvoi « cf. ») et chaque <Chapitre vers="…">
 *   (un chapitre cité dans un plan de partie).
 * - Chaque lien Markdown vers la doc, `[texte](/docs/espace/page#ancre)`, vise une page qui existe
 *   (page.mdx ou page/index.mdx) et, s’il a une ancre, un titre de cette page dont c’est le slug.
 *   Un lien n’a pas de numéro qui se périme, mais une page renommée le casse sans bruit.
 * - Chaque <Callout type="…"> utilise un type connu du composant (sinon il s'affiche sans couleur).
 * - Chaque terme d'un glossaire (glossary.<espace>.json : dev, guide, admin) a une définition courte,
 *   un « défini en » qui vise une section existante de son espace (et un « approfondi en » aussi,
 *   s'il en a un), et des variantes que ne revendique aucun autre terme du même glossaire : sinon le
 *   même mot mènerait à deux définitions. Un mot « courant » (souligné une fois par section) n'existe
 *   que dans la doc dev, et chaque expression « sauf » contient bien une variante du terme.
 *
 * Une promesse se déplace avec la doc : son numéro est calculé à l'affichage, mais sa cible doit
 * exister. C'est ce que cette garde vérifie, à chaque pnpm check.
 */
import fs from "node:fs";
import path from "node:path";

const ROOT = process.cwd();
const DOCS = path.join(ROOT, "apps/web/content/docs");
const CALLOUT = fs.readFileSync(path.join(ROOT, "apps/web/src/features/docs/ui/Callout.tsx"), "utf8");
const TYPES = new Set([...(CALLOUT.match(/CALLOUT_TYPES = \[([^\]]*)\]/)?.[1] ?? "").matchAll(/"([^"]+)"/g)].map((m) => m[1]));

function walk(dir) {
  return fs.readdirSync(dir, { withFileTypes: true }).flatMap((d) =>
    d.isDirectory() ? walk(path.join(dir, d.name)) : d.name.endsWith(".mdx") ? [path.join(dir, d.name)] : [],
  );
}
const headings = (src) =>
  new Set(src.split("\n").filter((l) => /^#{2,3} /.test(l)).map((l) => l.replace(/^#{2,3} /, "").trim()));

const errors = [];
let promises = 0;
let callouts = 0;
let refs = 0;
let links = 0;
// Même calcul que slugifyHeading.ts (les ancres des titres).
const slugify = (text) =>
  text.toLowerCase().normalize("NFD").replace(/[\u0300-\u036f]/g, "").replace(/`([^`]+)`/g, "$1")
    .replace(/\[([^\]]+)\]\([^)]+\)/g, "$1").replace(/\//g, "-").replace(/[^\w\s-]/g, "").trim()
    .replace(/\s+/g, "-").replace(/-+/g, "-");
for (const file of walk(DOCS)) {
  const src = fs.readFileSync(file, "utf8");
  const rel = path.relative(ROOT, file);
  for (const m of src.matchAll(/<Promesse\b([^>]*)>/g)) {
    promises += 1;
    const vers = m[1].match(/vers="([^"]*)"/)?.[1];
    const section = m[1].match(/section="([^"]*)"/)?.[1];
    if (!vers) { errors.push(`${rel} : <Promesse> sans attribut vers`); continue; }
    const target = path.join(DOCS, `${vers}.mdx`);
    if (!fs.existsSync(target)) { errors.push(`${rel} : promesse vers « ${vers} », chapitre introuvable`); continue; }
    if (section && !headings(fs.readFileSync(target, "utf8")).has(section)) {
      errors.push(`${rel} : promesse vers « ${vers} », section « ${section} » introuvable`);
    }
  }
  // Hors code : un exemple écrit entre accents graves n'est pas un renvoi.
  const prose = src.replace(/```[\s\S]*?```/g, "").replace(/`[^`\n]*`/g, "");
  for (const m of prose.matchAll(/\]\(\/docs\/([^)#\s]+)(?:#([^)\s]+))?\)/g)) {
    links += 1;
    const [, target, anchor] = m;
    const file = [path.join(DOCS, `${target}.mdx`), path.join(DOCS, target, "index.mdx")].find((f) => fs.existsSync(f));
    if (!file) { errors.push(`${rel} : lien vers « /docs/${target} », page introuvable`); continue; }
    if (anchor && ![...headings(fs.readFileSync(file, "utf8"))].some((h) => slugify(h) === anchor)) {
      errors.push(`${rel} : lien vers « /docs/${target}#${anchor} », section introuvable`);
    }
  }
  for (const m of prose.matchAll(/<(Cf|Chapitre)\b([^>]*)>/g)) {
    refs += 1;
    const vers = m[2].match(/vers="([^"]*)"/)?.[1];
    const section = m[2].match(/section="([^"]*)"/)?.[1];
    if (!vers) { errors.push(`${rel} : <${m[1]}> sans attribut vers`); continue; }
    const target = path.join(DOCS, `${vers}.mdx`);
    if (!fs.existsSync(target)) { errors.push(`${rel} : <${m[1]}> vers « ${vers} », chapitre introuvable`); continue; }
    if (section && !headings(fs.readFileSync(target, "utf8")).has(section)) {
      errors.push(`${rel} : <${m[1]}> vers « ${vers} », section « ${section} » introuvable`);
    }
  }
  for (const m of src.matchAll(/<Callout\s+type="([^"]*)"/g)) {
    callouts += 1;
    if (!TYPES.has(m[1])) errors.push(`${rel} : <Callout type="${m[1]}"> inconnu (types : ${[...TYPES].join(", ")})`);
  }
}

const isAcronym = (v) => (v.match(/\p{Lu}/gu) ?? []).length >= 2;
const checkTarget = (where, target) => {
  if (!target?.vers) { errors.push(`${where} : renvoi sans chapitre`); return; }
  const file = path.join(DOCS, `${target.vers}.mdx`);
  if (!fs.existsSync(file)) { errors.push(`${where} : chapitre « ${target.vers} » introuvable`); return; }
  if (target.section && !headings(fs.readFileSync(file, "utf8")).has(target.section)) {
    errors.push(`${where} : section « ${target.section} » introuvable dans ${target.vers}`);
  }
};
let terms = 0;
for (const space of ["dev", "guide", "admin"]) {
const GLOSSARY = JSON.parse(fs.readFileSync(path.join(ROOT, `apps/web/src/features/docs/glossary/glossary.${space}.json`), "utf8"));
const ids = new Set();
const claimed = new Map();
terms += GLOSSARY.length;
for (const entry of GLOSSARY) {
  const where = `glossaire ${space}, « ${entry.terme ?? entry.id} »`;
  for (const t of [entry.definiEn, entry.approfondiEn].filter(Boolean)) {
    if (t.vers && !t.vers.startsWith(`${space}/`)) errors.push(`${where} : renvoi hors de l'espace (« ${t.vers} »)`);
  }
  if (!entry.id || ids.has(entry.id)) errors.push(`${where} : identifiant absent ou en double`);
  ids.add(entry.id);
  if (!entry.definition?.trim()) errors.push(`${where} : définition courte vide`);
  if (!entry.variantes?.length) errors.push(`${where} : aucune variante à reconnaître`);
  if (entry.courant !== undefined && (entry.courant !== true || space !== "dev")) errors.push(`${where} : « courant » vaut true, et seulement dans la doc dev (le Guide et l'Admin ne soulignent déjà qu'une fois par page)`);
  for (const phrase of entry.sauf ?? []) {
    if (!(entry.variantes ?? []).some((v) => phrase.toLowerCase().includes(v.toLowerCase()))) errors.push(`${where} : l'expression écartée « ${phrase} » ne contient aucune variante du terme`);
  }
  checkTarget(`${where} (défini en)`, entry.definiEn);
  if (entry.approfondiEn) checkTarget(`${where} (approfondi en)`, entry.approfondiEn);
  for (const v of entry.variantes ?? []) {
    const key = isAcronym(v) ? v : v.toLowerCase();
    if (claimed.has(key) && claimed.get(key) !== entry.id) errors.push(`${where} : « ${v} » déjà revendiqué par « ${claimed.get(key)} »`);
    claimed.set(key, entry.id);
  }
}
}

if (errors.length) {
  console.error(`✗ composants de la doc : ${errors.length} problème(s)`);
  for (const e of errors.slice(0, 20)) console.error(`  - ${e}`);
  process.exit(1);
}
console.log(`✓ composants de la doc : ${promises} promesse(s), ${refs} renvoi(s), ${links} lien(s), ${callouts} encadré(s), ${terms} terme(s) dans les glossaires, tout existe`);
