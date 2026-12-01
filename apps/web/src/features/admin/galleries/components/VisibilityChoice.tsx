import type { JSX } from "react";

/** Les deux publics d'une galerie, et ce que chacun veut dire. */
const OPTIONS = [
  { value: "PUBLIC", label: "Public", hint: "tout le monde" },
  { value: "MEMBERS", label: "Membres", hint: "les membres connectés" },
] as const;

export type GalleryVisibility = (typeof OPTIONS)[number]["value"];

/**
 * Le choix du public d'une galerie : deux boutons radio plutôt qu'une liste déroulante. Les deux
 * options restent visibles, avec ce qu'elles veulent dire, et un clic suffit pour passer de
 * l'une à l'autre (ce que fait la visite guidée de la démo, pour voir le tableau du droit à
 * l'image changer de couleur). Le champ envoyé par le formulaire garde son nom : `visibility`.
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
    <div role="radiogroup" aria-label="Visibilité" className="flex gap-2">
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
