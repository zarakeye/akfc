#!/usr/bin/env bash
# apply-12-creneau-fonctions.sh
# Étape 1 du passage « début + durée » (additif : rien n'utilise encore ces fonctions).
#   - contracts/time/timeSlot.ts : conversions HHMM ↔ minutes, endTimeOf, la règle « finit avant
#     minuit », les champs d'un créneau pour les schémas ; et ses tests ;
#   - lib/time/formatHHMM.ts : formatDuration (90 → « 1h30 ») ;
#   - DurationInput : saisie d'une durée, construite sur TimeInput.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

TS=packages/contracts/src/time/timeSlot.ts
if [ -f "$TS" ]; then echo "✔ déjà appliqué"; exit 0; fi

BACKUP="$(mktemp -d)"
NEW_FILES=("$TS" packages/contracts/src/time/timeSlot.test.ts apps/web/src/features/admin/common/components/DurationInput.tsx)
FMT=apps/web/src/lib/time/formatHHMM.ts
cp "$FMT" "$BACKUP/formatHHMM.ts"
restore() { rm -f "${NEW_FILES[@]}"; cp "$BACKUP/formatHHMM.ts" "$FMT"; echo "↩ fichiers restaurés dans leur état d'avant le script"; }
trap 'restore' ERR

cat > "$TS" <<'__TIMESLOT__'
import { z } from "zod";

import { hhmmSchema } from "#time/hhmm.schema.ts";

/**
 * Le créneau horaire d'un cours ou d'une séance : une heure de début et une durée.
 *
 * L'heure de fin n'est pas stockée : elle se déduit des deux (`endTimeOf`). Une seule source pour
 * une seule information, et une fin qui suit toujours le début, par construction.
 *
 * Deux unités cohabitent, chacune à sa place :
 *   - les heures de la journée sont au format HHMM (1830 = 18h30), lisible en base ;
 *   - les durées sont en minutes (90 = 1h30), parce qu'on les additionne.
 * `hhmmToMinutes` et `minutesToHhmm` passent de l'une à l'autre.
 */

/** Minutes dans une journée. */
export const MINUTES_PER_DAY = 24 * 60;

/** Une heure HHMM en minutes depuis minuit : 1830 → 1110. */
export function hhmmToMinutes(hhmm: number): number {
  return Math.floor(hhmm / 100) * 60 + (hhmm % 100);
}

/** Des minutes depuis minuit en heure HHMM : 1110 → 1830. */
export function minutesToHhmm(minutes: number): number {
  return Math.floor(minutes / 60) * 100 + (minutes % 60);
}

/** Un créneau : ce que stockent `Course`, `SeminarSession` et `EventSession`. */
export interface TimeSlot {
  /** Heure de début, au format HHMM. */
  beginTime: number;
  /** Durée, en minutes. */
  durationMinutes: number;
}

/** L'heure de fin d'un créneau, au format HHMM : { 1830, 90 } → 2000. */
export function endTimeOf(slot: TimeSlot): number {
  return minutesToHhmm(hhmmToMinutes(slot.beginTime) + slot.durationMinutes);
}

/**
 * Un créneau se termine le jour même, au plus tard à 23h59 : son heure de fin reste une heure HHMM
 * valide. C'est la seule règle qui lie le début et la durée.
 */
export function endsBeforeMidnight(slot: TimeSlot): boolean {
  return hhmmToMinutes(slot.beginTime) + slot.durationMinutes < MINUTES_PER_DAY;
}

/** L'erreur est rattachée à la durée : c'est sous elle que le formulaire l'affiche. */
export const ENDS_BEFORE_MIDNIGHT_ISSUE = {
  message: "Le créneau doit se terminer avant minuit : raccourcissez la durée ou avancez le début.",
  path: ["durationMinutes"],
};

/** Une durée : un nombre entier de minutes, au moins une. */
export const durationMinutesSchema = z
  .number()
  .int()
  .min(1, { error: "La durée doit être d’au moins une minute." });

/**
 * Les deux champs d'un créneau, à étaler dans un schéma d'objet, suivi de
 * `.refine(endsBeforeMidnight, ENDS_BEFORE_MIDNIGHT_ISSUE)`.
 */
export const timeSlotFields = {
  beginTime: hhmmSchema,
  durationMinutes: durationMinutesSchema,
};
__TIMESLOT__

cat > packages/contracts/src/time/timeSlot.test.ts <<'__TIMESLOT_TEST__'
import { describe, expect, it } from "vitest";
import { z } from "zod";

import {
  ENDS_BEFORE_MIDNIGHT_ISSUE,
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

  it("refuse un créneau qui passe minuit, sous la durée", () => {
    expect(paths({ beginTime: 2300, durationMinutes: 90 })).toEqual(["durationMinutes"]);
  });

  it("refuse une heure de début impossible (18h60)", () => {
    expect(paths({ beginTime: 1860, durationMinutes: 30 })).toEqual(["beginTime"]);
  });
});
__TIMESLOT_TEST__

cat > apps/web/src/features/admin/common/components/DurationInput.tsx <<'__DURATION__'
// "use client";

import { hhmmToMinutes, minutesToHhmm } from "@akfc/contracts/time/timeSlot.ts";

import { TimeInput, type TimeInputProps } from "#features/admin/common/components/TimeInput.tsx";

export interface DurationInputProps extends Omit<TimeInputProps, "value" | "onChange"> {
  /** Durée en minutes (90 = 1h30). */
  value: number;
  /** Notifié avec la nouvelle durée, en minutes. */
  onChange: (minutes: number) => void;
}

/**
 * Saisie d'une durée en heures et minutes (1h30), tenue en minutes (90).
 *
 * Une durée se saisit comme une heure : deux champs, heures et minutes. Le composant réutilise donc
 * `TimeInput` et ne fait que convertir, à l'entrée et à la sortie, entre minutes et HHMM.
 */
export function DurationInput({ value, onChange, ...rest }: DurationInputProps) {
  return (
    <TimeInput
      {...rest}
      value={minutesToHhmm(value)}
      onChange={(hhmm) => onChange(hhmmToMinutes(hhmm))}
    />
  );
}
__DURATION__

python3 - "$FMT" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1]); s = p.read_text()
a = "/**\n * Convertit une valeur HHMM en chaîne d'affichage « 18h30 »."
assert s.count(a) == 1, "formatHHMM.ts : début du fichier inattendu"
s = 'import { minutesToHhmm } from "@akfc/contracts/time/timeSlot.ts";\n\n' + s
a = "  return m === 0 ? `${h}h` : `${h}h${String(m).padStart(2, \"0\")}`;\n}\n"
assert s.count(a) == 1 and s.endswith(a), "formatHHMM.ts : fin du fichier inattendue"
s += """
/**
 * Une durée en minutes, pour l'affichage : écrite comme une heure du site, ou en minutes sous
 * une heure.
 *
 *   formatDuration(45)   // "45 min"
 *   formatDuration(60)   // "1h"
 *   formatDuration(90)   // "1h30"
 *   formatDuration(125)  // "2h05"
 */
export function formatDuration(minutes: number): string {
  return minutes < 60 ? `${minutes} min` : formatHHMMCompact(minutesToHhmm(minutes));
}
"""
p.write_text(s)
print("✔ formatDuration ajouté")
PY

trap - ERR
if [ -n "${AKFC_APPLY_ONLY:-}" ]; then echo "AKFC_APPLY_ONLY : pas de vérification ni de commit"; exit 0; fi

trap 'restore' ERR
pnpm vitest run packages/contracts/src/time/timeSlot.test.ts
pnpm check
trap - ERR

git add -A
git commit -q -F - <<'MSG'
Créneaux : fonctions « début + durée » (conversions, fin calculée, règle de minuit), DurationInput

Étape additive : rien ne les utilise encore. La bascule des modèles suit.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "✔ commit : $(git log --oneline -1)"