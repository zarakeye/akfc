import type { JSX } from "react";

import { VISIBILITY_VALUES, type VisibilityValue } from "@akfc/contracts/shared/visibility.ts";
import { VISIBILITY_LABELS } from "#lib/format/index.ts";

/** Ce que chaque public veut dire : une précision propre à ce choix, à côté du libellé partagé. */
const HINTS: Record<VisibilityValue, string> = {
  PUBLIC: "tout le monde",
  MEMBERS: "les membres connectés",
};

/** Les deux publics d'une galerie : valeurs et libellés partagés, plus leur précision. */
const OPTIONS = VISIBILITY_VALUES.map((value) => ({
  value,
  label: VISIBILITY_LABELS[value],
  hint: HINTS[value],
}));

export type GalleryVisibility = VisibilityValue;

/**
 * Le choix du public d'une galerie : deux boutons radio plutôt qu'une liste déroulante. Les deux
 * options restent visibles, avec ce qu'elles veulent dire, et un clic suffit pour passer de
 * l'une à l'autre (ce que fait la visite guidée de la démo, pour voir le tableau du droit à
 * l'image changer de couleur). Le champ envoyé par le formulaire garde son nom : `visibility`.
 *
 * Le groupe est nommé par la légende du `<fieldset>` qui l'entoure, dans le formulaire : les
 * boutons radio de même `name` forment déjà un groupe pour le navigateur et le lecteur d'écran.
 */
export function VisibilityChoice({
  name,
  value,
  onChange,
  onBlur,
}: {
  name: string;
  value: string | undefined;
  onChange: (value: GalleryVisibility) => void;
  onBlur?: () => void;
}): JSX.Element {
  return (
    <div className="flex gap-2">
      {OPTIONS.map((o) => (
        <label
          key={o.value}
          className="flex flex-1 cursor-pointer items-center gap-2 rounded border border-input px-3 py-2 text-sm has-[:checked]:border-brand has-[:checked]:bg-brand/10"
        >
          <input
            type="radio"
            name={name}
            value={o.value}
            checked={value === o.value}
            onChange={() => onChange(o.value)}
            onBlur={onBlur}
          />
          <span>
            {o.label} <span className="text-muted-foreground">({o.hint})</span>
          </span>
        </label>
      ))}
    </div>
  );
}
