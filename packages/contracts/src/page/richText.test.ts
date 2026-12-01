import { describe, expect, it } from "vitest";

import { isSafeHref, sanitizeRichText } from "./richText";

/**
 * Le texte riche vient de l'éditeur, donc du navigateur : tout ce qu'il contient peut avoir été
 * fabriqué à la main. Ces tests énumèrent ce qui doit être REFUSÉ autant que ce qui doit passer :
 * un oubli dans la liste des refus est une faille.
 */

const doc = (...content: unknown[]) => ({ type: "doc", content });
const p = (...content: unknown[]) => ({ type: "paragraph", content });
const linked = (href: string) => ({ type: "text", text: "ici", marks: [{ type: "link", attrs: { href } }] });

describe("isSafeHref : les liens permis", () => {
  it.each(["/agenda", "#horaires", "https://akfc.fr", "http://exemple.org", "mailto:contact@akfc.fr", "tel:+33600000000"])(
    "accepte « %s »",
    (href) => expect(isSafeHref(href)).toBe(true),
  );

  it.each(["javascript:alert(1)", "JaVaScRiPt:alert(1)", "data:text/html,<script>", "//site-pirate.com", "ftp://exemple.org"])(
    "refuse « %s »",
    (href) => expect(isSafeHref(href)).toBe(false),
  );

  it("refuse un lien démesuré, ou ce qui n'est pas du texte", () => {
    expect(isSafeHref(`https://a.fr/${"x".repeat(2000)}`)).toBe(false);
    expect(isSafeHref(42)).toBe(false);
  });
});

describe("sanitizeRichText : le document assaini", () => {
  it("un lien dangereux perd sa marque, le texte reste", () => {
    expect(sanitizeRichText(doc(p(linked("javascript:alert(1)"))))).toEqual(doc(p({ type: "text", text: "ici" })));
  });

  it("un lien sûr est gardé", () => {
    const out = sanitizeRichText(doc(p(linked("https://akfc.fr"))));
    expect(out).toEqual(doc(p({ type: "text", text: "ici", marks: [{ type: "link", attrs: { href: "https://akfc.fr" } }] })));
  });

  it("un type de nœud inconnu est retiré", () => {
    expect(sanitizeRichText(doc({ type: "script", content: [] }, p({ type: "text", text: "ok" })))).toEqual(
      doc(p({ type: "text", text: "ok" })),
    );
  });

  it("un attribut inconnu est retiré, l'alignement permis est gardé", () => {
    const out = sanitizeRichText(doc({ type: "paragraph", attrs: { textAlign: "center", onclick: "x()" }, content: [] }));
    expect(out).toEqual(doc({ type: "paragraph", attrs: { textAlign: "center" }, content: [] }));
  });

  it("un titre de niveau impossible revient au niveau 2", () => {
    expect(sanitizeRichText(doc({ type: "heading", attrs: { level: 9 }, content: [] }))).toEqual(
      doc({ type: "heading", attrs: { level: 2 }, content: [] }),
    );
  });

  it("une imbrication démesurée est coupée", () => {
    let node: Record<string, unknown> = { type: "text", text: "fond" };
    for (let i = 0; i < 60; i += 1) node = { type: "blockquote", content: [node] };
    const depth = (n: unknown): number => {
      const c = (n as { content?: unknown[] }).content;
      return c && c.length ? 1 + depth(c[0]) : 0;
    };
    expect(depth(sanitizeRichText(doc(node)))).toBeLessThanOrEqual(41);
  });

  it("un document illisible devient un document vide", () => {
    expect(sanitizeRichText({ type: 42 } as unknown as Record<string, unknown>)).toEqual({ type: "doc", content: [] });
  });
});
