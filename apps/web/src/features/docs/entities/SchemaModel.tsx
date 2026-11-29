import type { JSX } from "react";

import { renderCodeBlockHtml } from "#features/docs/ui/CodeBlock.tsx";
import { CodeBlockFrame } from "#features/docs/ui/CodeBlockFrame.tsx";
import { getEntityMap, readSchemaSource, type EntityField } from "#features/docs/entities/prismaSchema.ts";
import type { SchemaStage } from "#features/docs/entities/schemaTimeline.ts";

/*
 * Un modèle Prisma tel que le lecteur le connaît à ce chapitre : les propriétés déjà présentées qui
 * servent ici (`shows`), puis, surlignées, celles que le chapitre fait naître (en-tête `schema:`).
 * Les lignes viennent du vrai prisma/schema.prisma, commentaires `///` compris : rien n'est recopié
 * à la main, rien ne peut dériver. Les propriétés déjà présentées qui ne servent pas ici tiennent en
 * une ligne de commentaire.
 *
 *   <SchemaModel model="Ticket" shows="id,subject,status" />
 *
 * La page (app/docs/[...slug]/page.tsx) fournit `stage` ; scripts/check-doc-schema.mjs vérifie
 * `model` et `shows`.
 */

type RawLine = { text: string; kind: "doc" | "field" | "block" | "other"; field?: string; blockFields?: string[] };

/** Les lignes du modèle `name` dans le schéma, telles qu'écrites (indentation comprise). */
function rawModelLines(source: string, name: string): RawLine[] | null {
  const lines = source.split(/\r?\n/);
  const start = lines.findIndex((l) => new RegExp(`^model\\s+${name}\\s*\\{`).test(l.trim()));
  if (start === -1) return null;
  const out: RawLine[] = [];
  for (const text of lines.slice(start + 1)) {
    const t = text.trim();
    if (t === "}") break;
    if (t.startsWith("///")) out.push({ text, kind: "doc" });
    else if (t.startsWith("@@")) {
      const inner = /\[([^\]]*)\]/.exec(t)?.[1] ?? "";
      out.push({ text, kind: "block", blockFields: inner.split(",").map((f) => f.trim().split(/[\s(]/)[0]).filter(Boolean) });
    } else if (t && !t.startsWith("//")) out.push({ text, kind: "field", field: t.split(/\s+/)[0] });
    else out.push({ text, kind: "other" });
  }
  return out;
}

export type SchemaModelProps = { model: string; shows?: string; title?: string };

export async function SchemaModel({ model, shows, title, stage }: SchemaModelProps & { stage: SchemaStage | null }): Promise<JSX.Element> {
  const raw = rawModelLines(readSchemaSource(), model);
  const fail = (why: string) => (
    <div className="my-6 rounded-xl border border-destructive/40 bg-destructive-muted px-4 py-3 text-sm text-destructive">
      ⚠ SchemaModel « {model} » : {why}
    </div>
  );
  if (!stage) return fail("à utiliser dans un chapitre de la documentation.");
  if (!raw) return fail("modèle absent de prisma/schema.prisma.");

  const before = stage.before.get(model) ?? new Set<string>();
  const added = new Set(stage.adds.get(model) ?? []);
  const born = new Set([...before, ...added]);
  if (born.size === 0) return fail("ce modèle n’est pas encore né à ce chapitre (en-tête schema: adds:).");
  const wanted = new Set((shows ?? "").split(",").map((s) => s.trim()).filter(Boolean));
  const unknown = [...wanted].filter((f) => !born.has(f));
  if (unknown.length) return fail(`pas encore présenté à ce chapitre : ${unknown.join(", ")}.`);

  const visible = (f: string) => added.has(f) || wanted.has(f);
  const hidden = [...before].filter((f) => !visible(f)).length;

  const code: string[] = [`model ${model} {`];
  const highlight: number[] = [];
  let docs: string[] = [];
  let placeholderDone = false;
  const placeholder = () => {
    if (hidden && !placeholderDone) {
      code.push(`  // … ${hidden} ${hidden > 1 ? "propriétés déjà présentées, sans rôle ici" : "propriété déjà présentée, sans rôle ici"}`);
      placeholderDone = true;
    }
  };
  for (const line of raw) {
    if (line.kind === "doc") {
      docs.push(line.text);
      continue;
    }
    if (line.kind === "field" && line.field && visible(line.field)) {
      // À la naissance du modèle, tout est nouveau : rien à surligner, le badge le dit.
      const isNew = added.has(line.field) && before.size > 0;
      for (const d of [...docs, line.text]) {
        code.push(d);
        if (isNew) highlight.push(code.length);
      }
    } else if (line.kind === "field" && line.field && before.has(line.field)) {
      placeholder();
    } else if (line.kind === "block" && line.blockFields?.length && line.blockFields.every((f) => born.has(f))) {
      placeholder();
      const isNew = before.size > 0 && line.blockFields.some((f) => added.has(f));
      code.push(line.text);
      if (isNew) highlight.push(code.length);
    }
    docs = [];
  }
  placeholder();
  code.push("}");

  const isBirth = before.size === 0;
  const html = await renderCodeBlockHtml({ code: code.join("\n"), language: "prisma", highlightLines: highlight, showLineNumbers: false });
  const badge = isBirth ? "Nouveau modèle" : added.size ? `+${added.size} ${added.size > 1 ? "propriétés" : "propriété"}` : null;

  return (
    <div className="my-6 overflow-hidden rounded-2xl border border-white/10 bg-black/40 shadow-sm">
      <div className="flex items-center justify-between gap-3 border-b border-white/10 px-4 py-3">
        <div className="min-w-0">
          <p className="truncate text-sm font-semibold text-white/90">{title ?? `Le modèle ${model}, à ce chapitre`}</p>
          <p className="mt-1 text-xs text-white/55">prisma/schema.prisma (extrait)</p>
        </div>
        {badge ? (
          <span className="shrink-0 rounded-full border border-success/30 bg-success-muted px-2.5 py-1 text-xs text-success">{badge}</span>
        ) : null}
      </div>
      <CodeBlockFrame html={html} />
    </div>
  );
}

/** Ajout qu'une table déjà remplie ne peut pas recevoir tel quel : obligatoire, sans valeur par défaut. */
function needsDefault(field: EntityField): boolean {
  if (field.kind === "relation" || field.optional || field.list) return false;
  return !field.attributes.some((a) => a.startsWith("@default") || a === "@updatedAt" || a.startsWith("@id"));
}

/**
 * La mise à jour de la base, pour ce que le chapitre ajoute au schéma : la liste des ajouts, et les
 * commandes, dans l'ordre du projet (partie « Données (2) ») : écrire la migration sans l'appliquer,
 * la relire, l'appliquer, régénérer le client.
 *
 *   <SchemaMigration />
 */
export async function SchemaMigration({ stage }: { stage: SchemaStage | null }): Promise<JSX.Element | null> {
  if (!stage || stage.adds.size === 0 || !stage.migration) {
    return (
      <div className="my-6 rounded-xl border border-destructive/40 bg-destructive-muted px-4 py-3 text-sm text-destructive">
        ⚠ SchemaMigration : ce chapitre ne déclare ni ajout ni migration (en-tête schema:).
      </div>
    );
  }
  const map = getEntityMap();
  const rows: { model: string; birth: boolean; fields: string[]; warn: string[] }[] = [];
  for (const [model, fields] of stage.adds) {
    const entity = map.models.find((m) => m.name === model);
    const birth = !stage.before.has(model);
    const warn = birth ? [] : fields.filter((f) => {
      const field = entity?.fields.find((x) => x.name === f);
      return field ? needsDefault(field) : false;
    });
    rows.push({ model, birth, fields, warn });
  }
  const name = stage.migration;
  const commands = [
    `# Écrire la migration sans l'appliquer : prisma/migrations/<horodatage>_${name}/migration.sql`,
    `pnpm prisma migrate dev --create-only --name ${name}`,
    "# … la relire, puis l'appliquer à la base de développement",
    "pnpm db:migrate",
    "# Le client Prisma connaît les nouvelles propriétés",
    "pnpm prisma generate",
  ].join("\n");
  const html = await renderCodeBlockHtml({ code: commands, language: "bash", showLineNumbers: false });
  const warned = rows.flatMap((r) => r.warn.map((f) => `${r.model}.${f}`));

  return (
    <div className="my-6 overflow-hidden rounded-2xl border border-white/10 bg-black/40 shadow-sm">
      <div className="border-b border-white/10 px-4 py-3">
        <p className="text-sm font-semibold text-white/90">Mettre la base à jour</p>
        <ul className="mt-2 space-y-1 text-xs text-white/70">
          {rows.map((r) => (
            <li key={r.model}>
              <span className="font-mono text-white/90">{r.model}</span>
              {r.birth ? " — nouveau modèle : " : " — s’enrichit de "}
              <span className="font-mono">{r.fields.join(", ")}</span>
            </li>
          ))}
        </ul>
      </div>
      <CodeBlockFrame html={html} />
      {warned.length ? (
        <p className="border-t border-white/10 px-4 py-3 text-xs text-warning">
          {warned.join(", ")} : obligatoire et sans valeur par défaut. La table a déjà des lignes : la migration doit donner une valeur aux lignes existantes (une valeur par défaut, ou une colonne d’abord facultative, remplie, puis rendue obligatoire).
        </p>
      ) : null}
    </div>
  );
}
