import { describe, expect, it } from "vitest";

import { ageFromInput, creationLegalAge, creationLegalErrorFor, EMPTY_CREATION_LEGAL, type CreationLegalValue } from "./creationLegal";
import {
  ageOn,
  compareWishes,
  consentFromUsages,
  describeWishChanges,
  effectiveLegalAge,
  missingForMinor,
  parseGuardianBirthDate,
} from "./imageConsent";
import { isAdultGroup } from "../groups/systemGroups";

/**
 * L'âge, la majorité et le parent référent. Chaque test fixe sa date du jour (`now`) : le code la
 * reçoit en paramètre, et un test ne doit pas changer de résultat le jour d'un anniversaire.
 */

const day = (iso: string) => new Date(`${iso}T00:00:00Z`);

describe("ageOn : l’âge en années révolues", () => {
  it("la veille des 18 ans, on a 17 ans", () => {
    expect(ageOn(day("2008-06-15"), day("2026-06-14"))).toBe(17);
  });

  it("le jour des 18 ans, on a 18 ans", () => {
    expect(ageOn(day("2008-06-15"), day("2026-06-15"))).toBe(18);
  });

  it("né un 29 février : l'anniversaire passe le 1er mars des années non bissextiles", () => {
    expect(ageOn(day("2008-02-29"), day("2026-02-28"))).toBe(17);
    expect(ageOn(day("2008-02-29"), day("2026-03-01"))).toBe(18);
  });
});

describe("ageFromInput : la date saisie dans un formulaire", () => {
  const now = day("2026-12-01");
  it.each(["12/05/2010", "", "2030-01-01", "2026-13-40"])("« %s » ne donne pas d'âge", (input) => {
    expect(ageFromInput(input, now)).toBeNull();
  });

  it("une date valide donne l'âge", () => {
    expect(ageFromInput("2010-05-12", now)).toBe(16);
  });
});

describe("effectiveLegalAge : la majorité effective", () => {
  const now = day("2026-12-01");
  const adultBirth = day("2008-01-01");

  it("un mineur dont la date VÉRIFIÉE atteint 18 ans est majeur", () => {
    expect(effectiveLegalAge({ legalAge: "MINOR", birthDate: adultBirth, birthDateVerified: true }, now)).toBe("ADULT");
  });

  it("une date non vérifiée ne change rien", () => {
    expect(effectiveLegalAge({ legalAge: "MINOR", birthDate: adultBirth, birthDateVerified: false }, now)).toBe("MINOR");
  });

  it("la règle ne fait que monter vers la majorité", () => {
    expect(effectiveLegalAge({ legalAge: "ADULT", birthDate: day("2015-01-01"), birthDateVerified: true }, now)).toBe("ADULT");
  });
});

describe("la majorité à la création d'un compte", () => {
  const value = (over: Partial<CreationLegalValue>): CreationLegalValue => ({ ...EMPTY_CREATION_LEGAL, ...over });
  const minorBirth = `${new Date().getUTCFullYear() - 10}-01-01`;

  it("la date de naissance décide, même si « majeur » est choisi", () => {
    expect(creationLegalAge(value({ birthDate: minorBirth, choice: "ADULT" }))).toBe("MINOR");
  });

  it("sans date, le choix décide ; sans date ni choix, il manque une réponse", () => {
    expect(creationLegalAge(value({ choice: "ADULT" }))).toBe("ADULT");
    expect(creationLegalErrorFor(value({}), false)).toMatch(/^Renseignez la date de naissance/);
  });

  it("un mineur demande son parent, sa qualité, puis son e-mail, dans cet ordre", () => {
    const base = { choice: "MINOR" as const };
    expect(creationLegalErrorFor(value(base), false)).toBe("Indiquez le prénom et le nom du parent.");
    const named = { ...base, guardianFirstName: "Nathalie", guardianLastName: "Mercier" };
    expect(creationLegalErrorFor(value(named), false)).toBe("Indiquez la qualité du parent (mère, père…).");
    expect(creationLegalErrorFor(value({ ...named, guardianRelation: "mère" }), false)).toBe("Indiquez l'adresse e-mail du parent.");
  });

  it("un futur instructeur ou membre du bureau n'a rien à saisir", () => {
    expect(creationLegalErrorFor(value({}), true)).toBeNull();
  });

  it("un mineur ne peut pas entrer dans un groupe qui impose la majorité", () => {
    expect(creationLegalErrorFor(value({ birthDate: minorBirth }), true)).toBe(
      "Un mineur ne peut pas être administrateur, instructeur ou membre du bureau.",
    );
  });

  it("les groupes Administrateurs, Instructeurs et Bureau imposent la majorité, pas les autres", () => {
    expect(isAdultGroup({ isAdminGroup: true, systemKind: null })).toBe(true);
    expect(isAdultGroup({ isAdminGroup: false, systemKind: "INSTRUCTORS" })).toBe(true);
    expect(isAdultGroup({ isAdminGroup: false, systemKind: "BUREAU" })).toBe(true);
    expect(isAdultGroup({ isAdminGroup: false, systemKind: null })).toBe(false);
  });
});

describe("le parent référent", () => {
  const now = day("2026-12-01");

  it("dit exactement ce qui manque pour écrire au parent, espaces compris", () => {
    expect(
      missingForMinor({ firstName: "Léo", lastName: "Mercier", guardianName: "  ", guardianEmail: null, guardianRelation: "mère" }),
    ).toEqual(["nom du parent référent", "adresse e-mail du parent référent"]);
  });

  it("repère une date qui rend le membre majeur", () => {
    expect(parseGuardianBirthDate("2005-03-10", now)).toEqual({ date: day("2005-03-10"), adult: true });
    expect(parseGuardianBirthDate("2014-03-10", now)).toEqual({ date: day("2014-03-10"), adult: false });
  });

  it.each(["2030-01-01", "1890-01-01", "10/03/2014"])("refuse la date « %s »", (input) => {
    expect(parseGuardianBirthDate(input, now)).toBe("Date de naissance invalide.");
  });

  it("un formulaire vaut accord dès qu'un usage est coché, refus sinon", () => {
    expect(consentFromUsages(["MEMBER_SPACE"])).toBe("GRANTED");
    expect(consentFromUsages([])).toBe("REFUSED");
  });

  it("montre ce que le parent a changé aux souhaits de l'enfant, et seulement cela", () => {
    const rows = compareWishes(
      { usages: ["MEMBER_SPACE", "SOCIAL_NETWORKS"], keepAfterLeave: null },
      { usages: ["MEMBER_SPACE"], keepAfterLeave: true },
    );
    expect(describeWishChanges(rows)).toEqual([
      "Réseaux sociaux du club : souhaité Oui → Non",
      "Après le départ du club : souhaité Non précisé → Images conservées",
    ]);
  });
});
