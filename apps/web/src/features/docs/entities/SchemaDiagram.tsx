import type { JSX } from "react";

import { layoutGraph, type Point } from "#features/docs/entities/layoutGraph.ts";
import { getEntityMap, type EntityLink } from "#features/docs/entities/prismaSchema.ts";
import type { SchemaStage } from "#features/docs/entities/schemaTimeline.ts";

/*
 * Le schéma à ce chapitre, autour de ce qu'il ajoute : les modèles que le chapitre fait naître ou
 * enrichit, les modèles déjà nés qui leur sont reliés, et les relations déjà nées entre eux. Ce qui
 * naît ici est en vert : un modèle, une propriété, une relation.
 *
 *   <SchemaDiagram />
 *
 * Une relation n'apparaît que lorsque ses deux modèles sont nés et que sa propriété de relation
 * l'est aussi : le dessin suit la doc, pas le schéma complet.
 */

const W = 210;
const LINE = 17;
const MAX_LINES = 6;

type Box = { name: string; isNew: boolean; lines: { text: string; isNew: boolean }[]; h: number };

/** Le point où la droite du centre de `a` vers `b` sort du rectangle de `a`. */
function border(a: Point, b: Point, h: number): Point {
  const dx = b.x - a.x;
  const dy = b.y - a.y;
  if (dx === 0 && dy === 0) return a;
  const sx = W / 2 / Math.abs(dx || 1e-9);
  const sy = h / 2 / Math.abs(dy || 1e-9);
  const s = Math.min(sx, sy);
  return { x: a.x + dx * s, y: a.y + dy * s };
}

export function SchemaDiagram({ stage }: { stage: SchemaStage | null }): JSX.Element {
  if (!stage || stage.adds.size === 0) {
    return (
      <div className="my-6 rounded-xl border border-destructive/40 bg-destructive-muted px-4 py-3 text-sm text-destructive">
        ⚠ SchemaDiagram : ce chapitre n’ajoute rien au schéma (en-tête schema: adds:).
      </div>
    );
  }
  const map = getEntityMap();
  const known = (model: string) => new Set([...(stage.before.get(model) ?? []), ...(stage.adds.get(model) ?? [])]);
  const isBorn = (model: string) => known(model).size > 0;
  const linkBorn = (l: EntityLink) => isBorn(l.from) && isBorn(l.to) && known(l.from).has(l.fromField);
  const linkNew = (l: EntityLink) =>
    (stage.adds.get(l.from) ?? []).includes(l.fromField) || (!!l.toField && (stage.adds.get(l.to) ?? []).includes(l.toField));

  // Les modèles du chapitre, puis leurs voisins déjà nés.
  const focus = [...stage.adds.keys()];
  const links = map.links.filter((l) => linkBorn(l) && (focus.includes(l.from) || focus.includes(l.to)));
  const names = [...new Set([...focus, ...links.flatMap((l) => [l.from, l.to])])];

  const boxes = new Map<string, Box>();
  for (const name of names) {
    const added = stage.adds.get(name) ?? [];
    const before = stage.before.get(name)?.size ?? 0;
    const lines = added.slice(0, MAX_LINES).map((f) => ({ text: `+ ${f}`, isNew: true }));
    if (added.length > MAX_LINES) lines.push({ text: `+ ${added.length - MAX_LINES} autres`, isNew: true });
    if (before) lines.push({ text: `${before} ${before > 1 ? "propriétés déjà connues" : "propriété déjà connue"}`, isNew: false });
    boxes.set(name, { name, isNew: before === 0, lines, h: 34 + lines.length * LINE + 8 });
  }

  const pos = layoutGraph(
    names.map((id) => ({ id, radius: Math.hypot(W, boxes.get(id)!.h) / 2 + 24, mass: focus.includes(id) ? 3 : 1 })),
    links.map((l) => ({ source: l.from, target: l.to, length: 300 })),
  );

  const xs = names.flatMap((n) => [pos.get(n)!.x - W / 2, pos.get(n)!.x + W / 2]);
  const ys = names.flatMap((n) => [pos.get(n)!.y - boxes.get(n)!.h / 2, pos.get(n)!.y + boxes.get(n)!.h / 2]);
  const pad = 30;
  const minX = Math.min(...xs) - pad;
  const minY = Math.min(...ys) - pad;
  const width = Math.max(...xs) - minX + pad;
  const height = Math.max(...ys) - minY + pad;

  return (
    <figure className="my-6 overflow-x-auto rounded-2xl border border-border bg-card p-3">
      <svg viewBox={`${minX} ${minY} ${width} ${height}`} className="mx-auto block h-auto w-full" style={{ maxWidth: width, minWidth: Math.min(width, 520) }} role="img" aria-label="Le schéma à ce chapitre">
        {links.map((l) => {
          const a = pos.get(l.from)!;
          const b = pos.get(l.to)!;
          const p = border(a, b, boxes.get(l.from)!.h);
          const q = border(b, a, boxes.get(l.to)!.h);
          const fresh = linkNew(l);
          return (
            <g key={l.id}>
              <line x1={p.x} y1={p.y} x2={q.x} y2={q.y} className={fresh ? "stroke-success" : "stroke-muted-foreground/50"} strokeWidth={fresh ? 2.5 : 1.5} />
              <text x={(p.x + q.x) / 2} y={(p.y + q.y) / 2 - 6} textAnchor="middle" paintOrder="stroke" strokeWidth={5} className={fresh ? "fill-success stroke-card text-[12px]" : "fill-muted-foreground stroke-card text-[12px]"}>
                {`${l.fromField} · ${l.cardinality === "N-1" ? "N–1" : l.cardinality === "1-1" ? "1–1" : "N–N"}`}
              </text>
            </g>
          );
        })}
        {names.map((name) => {
          const box = boxes.get(name)!;
          const { x, y } = pos.get(name)!;
          const left = x - W / 2;
          const top = y - box.h / 2;
          return (
            <g key={name}>
              <rect x={left} y={top} width={W} height={box.h} rx={10} className={box.isNew ? "fill-success-muted stroke-success" : "fill-background stroke-border"} strokeWidth={box.isNew ? 2 : 1.5} />
              <text x={left + 12} y={top + 22} className="fill-foreground text-[14px] font-semibold">
                {name}
              </text>
              {box.lines.map((ln, i) => (
                <text key={ln.text} x={left + 12} y={top + 42 + i * LINE} className={ln.isNew ? "fill-success font-mono text-[12px]" : "fill-muted-foreground text-[12px]"}>
                  {ln.text}
                </text>
              ))}
            </g>
          );
        })}
      </svg>
      <figcaption className="mt-2 text-center text-xs text-muted-foreground">
        Le schéma à ce chapitre : en vert, ce qui naît ici ; les relations portent le nom de leur propriété.
      </figcaption>
    </figure>
  );
}
