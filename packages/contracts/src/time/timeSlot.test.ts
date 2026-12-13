import { describe, expect, it } from "vitest";
import { z } from "zod";

import {
  ENDS_BEFORE_MIDNIGHT_ISSUE,
  ENDS_BEFORE_MIDNIGHT_MESSAGE,
  endTimeOf,
  endsBeforeMidnight,
  hhmmToMinutes,
  minutesToHhmm,
  timeSlotFields,
} from "./timeSlot.ts";

describe("conversions HHMM ↔ minutes", () => {
  it.each([
    [0, 0],
    [905, 545],
    [1830, 1110],
    [2359, 1439],
  ])("%i ↔ %i minutes", (hhmm, minutes) => {
    expect(hhmmToMinutes(hhmm)).toBe(minutes);
    expect(minutesToHhmm(minutes)).toBe(hhmm);
  });
});

describe("endTimeOf : la fin se déduit du début et de la durée", () => {
  it("18h30 + 1h30 = 20h00", () => {
    expect(endTimeOf({ beginTime: 1830, durationMinutes: 90 })).toBe(2000);
  });

  it("passe l'heure : 9h45 + 30 min = 10h15", () => {
    expect(endTimeOf({ beginTime: 945, durationMinutes: 30 })).toBe(1015);
  });
});

describe("endsBeforeMidnight : le créneau finit le jour même", () => {
  it("accepte une fin à 23h59", () => {
    expect(endsBeforeMidnight({ beginTime: 2300, durationMinutes: 59 })).toBe(true);
  });

  it("refuse une fin à minuit ou après", () => {
    expect(endsBeforeMidnight({ beginTime: 2300, durationMinutes: 60 })).toBe(false);
    expect(endsBeforeMidnight({ beginTime: 2300, durationMinutes: 90 })).toBe(false);
  });
});

describe("timeSlotFields : les champs d'un créneau dans un schéma", () => {
  const schema = z.object(timeSlotFields).refine(endsBeforeMidnight, ENDS_BEFORE_MIDNIGHT_ISSUE);
  const paths = (v: unknown) => {
    const r = schema.safeParse(v);
    return r.success ? [] : r.error.issues.map((i) => i.path.join("."));
  };

  it("accepte un créneau complet", () => {
    expect(paths({ beginTime: 1830, durationMinutes: 90 })).toEqual([]);
  });

  it("refuse une durée nulle, sous la durée", () => {
    expect(paths({ beginTime: 1830, durationMinutes: 0 })).toEqual(["durationMinutes"]);
  });

  it("refuse un créneau qui passe minuit, sous la durée, avec son message", () => {
    expect(paths({ beginTime: 2300, durationMinutes: 90 })).toEqual(["durationMinutes"]);
    const r = schema.safeParse({ beginTime: 2300, durationMinutes: 90 });
    expect(r.error!.issues[0].message).toBe(ENDS_BEFORE_MIDNIGHT_MESSAGE);
  });

  it("refuse une heure de début impossible (18h60)", () => {
    expect(paths({ beginTime: 1860, durationMinutes: 30 })).toEqual(["beginTime"]);
  });
});
