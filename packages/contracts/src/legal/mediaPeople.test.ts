import { describe, expect, it } from "vitest";

import { IMAGE_USAGE_VALUES, type ImageUsageValue } from "./imageConsent";
import {
  blockingMessage,
  checkDestinations,
  galleryAlternative,
  galleryDestinations,
  mediaPositions,
  mediaVerdicts,
  personUsageState,
  type PersonConsent,
  type RightsIssue,
  type UsageVerdict,
} from "./mediaPeople";

/**
 * Le droit à l'image, de la personne à la galerie. Ces règles décident de ce que le site a le droit
 * de montrer : un test cassé ici, c'est potentiellement une photo publiée contre l'avis de quelqu'un.
 */

const consent = (over: Partial<PersonConsent> = {}): PersonConsent => ({ formUsages: null, status: "UNKNOWN", ...over });
const all = (verdict: UsageVerdict) =>
  Object.fromEntries(IMAGE_USAGE_VALUES.map((u) => [u, verdict])) as Record<ImageUsageValue, UsageVerdict>;

describe("personUsageState : une personne, pour un usage", () => {
  it("un usage coché dans le formulaire est accordé", () => {
    expect(personUsageState(consent({ formUsages: ["PUBLIC_SITE"] }), "PUBLIC_SITE")).toBe("OK");
  });

  it("un usage non coché dans le formulaire est refusé", () => {
    expect(personUsageState(consent({ formUsages: ["PUBLIC_SITE"] }), "PRESS")).toBe("REFUSED");
  });

  it("sans formulaire, le statut saisi par le club vaut pour tous les usages", () => {
    for (const u of IMAGE_USAGE_VALUES) {
      expect(personUsageState(consent({ status: "GRANTED" }), u)).toBe("OK");
      expect(personUsageState(consent({ status: "REFUSED" }), u)).toBe("REFUSED");
      expect(personUsageState(consent({ status: "UNKNOWN" }), u)).toBe("MISSING");
    }
  });

  it("le formulaire fait foi sur le statut", () => {
    expect(personUsageState(consent({ formUsages: ["PUBLIC_SITE"], status: "GRANTED" }), "PRESS")).toBe("REFUSED");
  });

  it("un refus de CETTE photo l'emporte sur un accord général", () => {
    expect(personUsageState(consent({ status: "GRANTED", refusedThisMedia: true }), "MEMBER_SPACE")).toBe("REFUSED");
  });

  it("un refus de cette photo restreint, il n'accorde jamais", () => {
    expect(personUsageState(consent({ refusedThisMedia: true }), "PUBLIC_SITE")).toBe("REFUSED");
  });
});

describe("mediaVerdicts : une photo, usage par usage", () => {
  it("sans personne taguée, la photo est « à taguer »", () => {
    expect(mediaVerdicts({ people: [], noRecognizablePerson: false })).toEqual(all("UNTAGGED"));
  });

  it("« aucune personne reconnaissable » rend la photo libre, même avec des tags", () => {
    expect(mediaVerdicts({ people: [consent({ status: "REFUSED" })], noRecognizablePerson: true })).toEqual(all("OK"));
  });

  it("une absence de réponse l'emporte sur un accord", () => {
    const v = mediaVerdicts({ people: [consent({ status: "GRANTED" }), consent()], noRecognizablePerson: false });
    expect(v.PUBLIC_SITE).toBe("MISSING");
  });

  it("un refus l'emporte sur une absence de réponse", () => {
    const v = mediaVerdicts({ people: [consent(), consent({ status: "REFUSED" })], noRecognizablePerson: false });
    expect(v.PUBLIC_SITE).toBe("REFUSED");
  });

  it("tout le monde d'accord : la photo est en règle", () => {
    const v = mediaVerdicts({ people: [consent({ status: "GRANTED" }), consent({ status: "GRANTED" })], noRecognizablePerson: false });
    expect(v).toEqual(all("OK"));
  });

  it("le verdict suit l'usage", () => {
    const v = mediaVerdicts({ people: [consent({ formUsages: ["MEMBER_SPACE"] })], noRecognizablePerson: false });
    expect(v.MEMBER_SPACE).toBe("OK");
    expect(v.PUBLIC_SITE).toBe("REFUSED");
  });
});

describe("galleryDestinations : où une galerie montre ses photos", () => {
  it("une galerie publique va sur le site public", () => {
    expect(galleryDestinations({ slug: "stage-ete", visibility: "PUBLIC" })).toEqual(["PUBLIC_SITE"]);
  });

  it("une galerie réservée aux membres va dans l'espace membres", () => {
    expect(galleryDestinations({ slug: "stage-ete", visibility: "MEMBERS" })).toEqual(["MEMBER_SPACE"]);
  });

  it("le carrousel d'accueil est toujours public", () => {
    expect(galleryDestinations({ slug: "home-carousel", visibility: "MEMBERS" })).toEqual(["PUBLIC_SITE"]);
  });
});

describe("checkDestinations : ce qui bloque, ce qui avertit", () => {
  const refused = all("REFUSED");
  const missing = all("MISSING");

  it("un refus bloque une destination publique", () => {
    const c = checkDestinations({ a: refused }, ["a"], ["PUBLIC_SITE"]);
    expect(c.blocking).toEqual([{ mediaAssetId: "a", usage: "PUBLIC_SITE", verdict: "REFUSED" }]);
    expect(c.warnings).toEqual([]);
  });

  it("un refus n'avertit que pour l'espace membres, sans bloquer", () => {
    const c = checkDestinations({ a: refused }, ["a"], ["MEMBER_SPACE"]);
    expect(c.blocking).toEqual([]);
    expect(c.warnings).toHaveLength(1);
  });

  it("une absence de réponse avertit, sans jamais bloquer", () => {
    const c = checkDestinations({ a: missing }, ["a"], ["PUBLIC_SITE"]);
    expect(c.blocking).toEqual([]);
    expect(c.warnings).toEqual([{ mediaAssetId: "a", usage: "PUBLIC_SITE", verdict: "MISSING" }]);
  });

  it("une photo non taguée est seulement « à taguer »", () => {
    const c = checkDestinations({ a: all("UNTAGGED") }, ["a"], ["PUBLIC_SITE"]);
    expect(c).toEqual({ blocking: [], warnings: [], untagged: ["a"] });
  });

  it("une photo présente deux fois ne compte qu'une fois", () => {
    expect(checkDestinations({ a: refused }, ["a", "a"], ["PUBLIC_SITE"]).blocking).toHaveLength(1);
  });

  it("une photo sans verdict connu est ignorée", () => {
    expect(checkDestinations({}, ["inconnue"], ["PUBLIC_SITE"])).toEqual({ blocking: [], warnings: [], untagged: [] });
  });
});

describe("le message d'un enregistrement refusé", () => {
  const issue = (id: string): RightsIssue => ({ mediaAssetId: id, usage: "PUBLIC_SITE", verdict: "REFUSED" });
  const ids = ["a", "b", "c", "d", "e", "f"];

  it("donne la position des photos, à partir de 1", () => {
    expect(mediaPositions(ids, [issue("b"), issue("e")])).toBe("Médias n° 2 et 5");
  });

  it("parle au singulier pour une seule photo", () => {
    expect(mediaPositions(ids, [issue("c")])).toBe("Média n° 3");
  });

  it("trie les positions", () => {
    expect(mediaPositions(ids, [issue("f"), issue("a"), issue("d")])).toBe("Médias n° 1, 4 et 6");
  });

  it("cite l'usage refusé et propose de réserver la galerie aux membres", () => {
    const msg = blockingMessage(ids, [issue("b")], galleryAlternative("stage-ete"));
    expect(msg).toContain("« Site public »");
    expect(msg).toContain("ou réserve la galerie aux membres");
  });

  it("ne propose rien pour le carrousel, qui ne peut pas devenir privé", () => {
    expect(galleryAlternative("home-carousel")).toBeUndefined();
  });
});
