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

/**
 * Une extrémité de relation. Côté destination (le modèle que désigne la clé étrangère), une flèche ;
 * des deux côtés, la cardinalité en clair : « N » (plusieurs), « 1 » (un), « 0..1 » (un, facultatif).
 * `at` est sur le bord de la boîte, `toward` vers l'autre bout.
 */
function RelationEnd({ at, toward, arrow, label, cls, textCls }: { at: Point; toward: Point; arrow: boolean; label: string; cls: string; textCls: string }): JSX.Element {
  const len = Math.hypot(toward.x - at.x, toward.y - at.y) || 1;
  const u = { x: (toward.x - at.x) / len, y: (toward.y - at.y) / len };
  const n = { x: -u.y, y: u.x };
  const pt = (along: number, side: number) => `${at.x + u.x * along + n.x * side},${at.y + u.y * along + n.y * side}`;
  return (
    <g>
      {arrow ? <polygon points={`${pt(0, 0)} ${pt(14, -7)} ${pt(14, 7)}`} className={cls} /> : null}
      <text x={at.x + u.x * 26 + n.x * 14} y={at.y + u.y * 26 + n.y * 14 + 4} textAnchor="middle" className={textCls}>
        {label}
      </text>
    </g>
  );
}

/** Un ordre pseudo-aléatoire mais fixe : le même identifiant et le même essai donnent le même rang. */
function hash(id: string, seed: number): number {
  let h = 2166136261 ^ seed;
  for (const ch of id) h = Math.imul(h ^ ch.charCodeAt(0), 16777619);
  return h >>> 0;
}

/** Deux segments se coupent-ils ? */
function crosses(a: Point, b: Point, c: Point, d: Point): boolean {
  const o = (p: Point, q: Point, r: Point) => Math.sign((q.x - p.x) * (r.y - p.y) - (q.y - p.y) * (r.x - p.x));
  return o(a, b, c) * o(a, b, d) < 0 && o(c, d, a) * o(c, d, b) < 0;
}

/** Le désordre d'un placement : relations qui traversent une boîte (lourd), puis relations qui se croisent. */
function clutter(pos: Map<string, Point>, edges: { source: string; target: string }[], boxes: Map<string, Box>): number {
  let score = 0;
  for (const e of edges) {
    const a = pos.get(e.source)!;
    const b = pos.get(e.target)!;
    for (const [name, box] of boxes) {
      if (name === e.source || name === e.target) continue;
      const c = pos.get(name)!;
      const x0 = c.x - W / 2 - 8, x1 = c.x + W / 2 + 8, y0 = c.y - box.h / 2 - 8, y1 = c.y + box.h / 2 + 8;
      const corners = [{ x: x0, y: y0 }, { x: x1, y: y0 }, { x: x1, y: y1 }, { x: x0, y: y1 }];
      if (corners.some((k, i) => crosses(a, b, k, corners[(i + 1) % 4]))) score += 10;
    }
  }
  for (let i = 0; i < edges.length; i++) {
    for (let j = i + 1; j < edges.length; j++) {
      const [e, f] = [edges[i], edges[j]];
      if (new Set([e.source, e.target, f.source, f.target]).size < 4) continue;
      if (crosses(pos.get(e.source)!, pos.get(e.target)!, pos.get(f.source)!, pos.get(f.target)!)) score += 1;
    }
  }
  return score;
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
  // Un modèle qui naît ici montre toutes ses relations ; un modèle seulement enrichi, ses relations
  // nouvelles : sinon `User`, que presque tout désigne, ramènerait tout le schéma à chaque chapitre.
  const bornHere = (m: string) => !stage.before.has(m) && stage.adds.has(m);
  const links = map.links.filter((l) => linkBorn(l) && (linkNew(l) || bornHere(l.from) || bornHere(l.to)));
  const names = [...new Set([...focus, ...links.flatMap((l) => [l.from, l.to])])];

  const boxes = new Map<string, Box>();
  for (const name of names) {
    const added = stage.adds.get(name) ?? [];
    const before = stage.before.get(name)?.size ?? 0;
    const lines = added.slice(0, MAX_LINES).map((f) => ({ text: `+ ${f}`, isNew: true }));
    if (added.length > MAX_LINES) lines.push({ text: `+ ${added.length - MAX_LINES} ${added.length - MAX_LINES > 1 ? "autres" : "autre"}`, isNew: true });
    if (before) lines.push({ text: `${before} ${before > 1 ? "propriétés déjà connues" : "propriété déjà connue"}`, isNew: false });
    boxes.set(name, { name, isNew: before === 0, lines, h: 34 + lines.length * LINE + 8 });
  }

  // Le placement par forces dépend de l'ordre de départ. Nous en essayons plusieurs, dans un ordre
  // fixe (le dessin reste le même d'un affichage à l'autre), et gardons celui où les relations
  // traversent le moins de boîtes et se croisent le moins.
  const layoutNodes = names.map((id) => ({ id, radius: Math.hypot(W, boxes.get(id)!.h) / 2 + 40, mass: focus.includes(id) ? 3 : 1 }));
  const layoutEdges = links.filter((l) => l.from !== l.to).map((l) => ({ source: l.from, target: l.to, length: 340 }));
  let pos = layoutGraph(layoutNodes, layoutEdges);
  let best = Number.POSITIVE_INFINITY;
  for (let attempt = 0; attempt < 24; attempt++) {
    const order = [...layoutNodes].sort((x, y) => hash(x.id, attempt) - hash(y.id, attempt));
    const candidate = layoutGraph(order, layoutEdges);
    const score = clutter(candidate, layoutEdges, boxes);
    if (score < best) {
      best = score;
      pos = candidate;
    }
  }

  const xs = names.flatMap((n) => [pos.get(n)!.x - W / 2, pos.get(n)!.x + W / 2]);
  const ys = names.flatMap((n) => [pos.get(n)!.y - boxes.get(n)!.h / 2, pos.get(n)!.y + boxes.get(n)!.h / 2]);
  const pad = links.some((l) => l.from === l.to) ? 110 : 30;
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
          const fresh0 = linkNew(l);
          if (l.from === l.to) {
            // Relation d'un modèle vers lui-même (un groupe parent) : une boucle sur le bord droit.
            const h = boxes.get(l.from)!.h;
            const x = a.x + W / 2;
            const y1 = a.y - h / 4;
            const y2 = a.y + h / 4;
            return (
              <g key={l.id}>
                <path d={`M ${x} ${y1} C ${x + 70} ${y1 - 30}, ${x + 70} ${y2 + 30}, ${x} ${y2}`} fill="none" className={fresh0 ? "stroke-success" : "stroke-muted-foreground/50"} strokeWidth={fresh0 ? 2.5 : 1.5} />
                <RelationEnd at={{ x, y: y1 }} toward={{ x: x + 40, y: y1 - 18 }} arrow={false} label="N" cls="" textCls={fresh0 ? "fill-success text-[12px] font-semibold" : "fill-muted-foreground text-[12px] font-semibold"} />
                <RelationEnd at={{ x, y: y2 }} toward={{ x: x + 40, y: y2 + 18 }} arrow label={l.required ? "1" : "0..1"} cls={fresh0 ? "fill-success" : "fill-muted-foreground"} textCls={fresh0 ? "fill-success text-[12px] font-semibold" : "fill-muted-foreground text-[12px] font-semibold"} />
                <text x={x + 58} y={a.y + 4} paintOrder="stroke" strokeWidth={5} className={fresh0 ? "fill-success stroke-card text-[12px]" : "fill-muted-foreground stroke-card text-[12px]"}>
                  {l.fromField}
                </text>
              </g>
            );
          }
          // Plusieurs relations entre les deux mêmes modèles : chacune sa courbe, écartée des autres.
          const pair = links.filter((x) => (x.from === l.from && x.to === l.to) || (x.from === l.to && x.to === l.from));
          const rank = pair.indexOf(l);
          const sign = l.from < l.to ? 1 : -1;
          const offset = (rank - (pair.length - 1) / 2) * 100 * sign;
          const len = Math.hypot(b.x - a.x, b.y - a.y) || 1;
          const c = { x: (a.x + b.x) / 2 - ((b.y - a.y) / len) * offset, y: (a.y + b.y) / 2 + ((b.x - a.x) / len) * offset };
          const p = border(a, c, boxes.get(l.from)!.h);
          const q = border(b, c, boxes.get(l.to)!.h);
          const mid = { x: 0.25 * p.x + 0.5 * c.x + 0.25 * q.x, y: 0.25 * p.y + 0.5 * c.y + 0.25 * q.y };
          const fresh = linkNew(l);
          return (
            <g key={l.id}>
              <path d={`M ${p.x} ${p.y} Q ${c.x} ${c.y} ${q.x} ${q.y}`} fill="none" className={fresh ? "stroke-success" : "stroke-muted-foreground/50"} strokeWidth={fresh ? 2.5 : 1.5} />
              {/* La flèche va du modèle qui porte la clé (from) vers celui qu'elle désigne (to). */}
              <RelationEnd at={p} toward={c} arrow={false} label={l.cardinality === "1-1" ? "1" : "N"} cls="" textCls={fresh ? "fill-success text-[12px] font-semibold" : "fill-muted-foreground text-[12px] font-semibold"} />
              <RelationEnd at={q} toward={c} arrow label={l.cardinality === "N-N" ? "N" : l.required ? "1" : "0..1"} cls={fresh ? "fill-success" : "fill-muted-foreground"} textCls={fresh ? "fill-success text-[12px] font-semibold" : "fill-muted-foreground text-[12px] font-semibold"} />
              <text x={mid.x} y={mid.y - 6} textAnchor="middle" paintOrder="stroke" strokeWidth={5} className={fresh ? "fill-success stroke-card text-[12px]" : "fill-muted-foreground stroke-card text-[12px]"}>
                {l.fromField}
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
        Le schéma à ce chapitre, en vert ce qui naît ici. Une flèche va du modèle qui porte la clé étrangère vers celui qu’elle désigne ; à chaque bout, combien : N (plusieurs), 1 (un), 0..1 (un, facultatif). Une session désigne son membre (1) ; un membre a plusieurs sessions (N). Chaque relation porte le nom de sa propriété.
      </figcaption>
    </figure>
  );
}
