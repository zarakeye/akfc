import { describe, expect, it } from "vitest";

import { createThrottle } from "./throttle";

/**
 * La limite de tentatives protège la connexion et le « mot de passe oublié » contre les essais en
 * rafale. Chaque test passe l'heure (`now`) : rien n'attend pour de vrai.
 */
const MINUTE = 60_000;
let n = 0;
/** Un nom neuf par test : les compteurs vivent sur globalThis et survivraient d'un test à l'autre. */
const fresh = () => createThrottle({ name: `test-${(n += 1)}`, limit: 5, windowMs: 15 * MINUTE });

describe("createThrottle : la limite de tentatives", () => {
  it("permet 5 essais, refuse le 6e dans la fenêtre", () => {
    const t = fresh();
    for (let i = 0; i < 5; i += 1) expect(t.hit(["a@akfc.fr"], i * MINUTE)).toBe(false);
    expect(t.hit(["a@akfc.fr"], 6 * MINUTE)).toBe(true);
  });

  it("permet de nouveau une fois les essais sortis de la fenêtre (fenêtre glissante)", () => {
    const t = fresh();
    for (let i = 0; i < 5; i += 1) t.hit(["a@akfc.fr"], 0);
    expect(t.isLimited(["a@akfc.fr"], 15 * MINUTE - 1)).toBe(true);
    expect(t.isLimited(["a@akfc.fr"], 15 * MINUTE)).toBe(false);
  });

  it("une seule clé à la limite suffit (l'adresse e-mail ou l'adresse IP)", () => {
    const t = fresh();
    for (let i = 0; i < 5; i += 1) t.record(["203.0.113.7"], 0);
    expect(t.isLimited(["nouvelle@akfc.fr", "203.0.113.7"], 1)).toBe(true);
  });

  it("ignore les clés absentes", () => {
    const t = fresh();
    for (let i = 0; i < 10; i += 1) t.record([null, undefined, ""], 0);
    expect(t.isLimited([null], 1)).toBe(false);
  });

  it("repart de zéro après une réussite (clear)", () => {
    const t = fresh();
    for (let i = 0; i < 5; i += 1) t.record(["a@akfc.fr"], 0);
    t.clear(["a@akfc.fr"]);
    expect(t.isLimited(["a@akfc.fr"], 1)).toBe(false);
  });

  it("deux limiteurs ne partagent pas leurs compteurs", () => {
    const login = fresh();
    const reset = fresh();
    for (let i = 0; i < 5; i += 1) login.record(["a@akfc.fr"], 0);
    expect(reset.isLimited(["a@akfc.fr"], 1)).toBe(false);
  });
});
