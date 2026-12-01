import { describe, expect, it } from "vitest";

import { hashResetToken } from "#modules/auth/services/passwordReset.service.ts";
import { isSafeHttpUrl, parseLinks } from "#modules/sitePartners/sitePartners.service.ts";
import { purgeAtOf } from "#modules/trash/services/trashRetention.service.ts";
import { monthsAgo } from "#modules/privacy/retention.service.ts";

/** Les jetons, les adresses des partenaires et les durées : des règles du backend sans base. */
describe("hashResetToken : un jeton n'est gardé que sous forme de hash", () => {
  const token = "a".repeat(64);

  it("le même jeton donne toujours le même hash", () => {
    expect(hashResetToken(token)).toBe(hashResetToken(token));
  });

  it("64 caractères hexadécimaux (SHA-256), jamais le jeton lui-même", () => {
    expect(hashResetToken(token)).toMatch(/^[0-9a-f]{64}$/);
    expect(hashResetToken(token)).not.toBe(token);
  });
});

describe("les adresses des partenaires", () => {
  it.each(["https://ffk.fr", "http://exemple.org"])("accepte « %s »", (url) => expect(isSafeHttpUrl(url)).toBe(true));

  it.each(["javascript:alert(1)", "ftp://exemple.org", "pas une adresse"])("refuse « %s »", (url) =>
    expect(isSafeHttpUrl(url)).toBe(false),
  );

  it("une liste stockée garde ses liens valides et ignore les autres", () => {
    const links = parseLinks([{ label: "FFK", url: "https://ffk.fr" }, { label: "piège", url: "javascript:x" }, "n'importe quoi"]);
    expect(links).toEqual([{ label: "FFK", url: "https://ffk.fr" }]);
  });
});

describe("les durées de conservation", () => {
  it("jeté le 1er décembre, gardé 90 jours : effacé le 1er mars", () => {
    expect(purgeAtOf(new Date("2026-12-01T00:00:00Z"), 90)).toEqual(new Date("2027-03-01T00:00:00Z"));
  });

  it("douze mois moyens font 365 jours et 6 heures", () => {
    const now = new Date("2026-12-01T00:00:00Z");
    expect(now.getTime() - monthsAgo(now, 12).getTime()).toBe((365 * 24 + 6) * 3600 * 1000);
  });
});
