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
