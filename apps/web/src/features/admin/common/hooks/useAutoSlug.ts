"use client";

import { useState } from "react";
import type { FieldValues, Path, PathValue, UseFormReturn } from "react-hook-form";

import { slugify } from "@akfc/contracts/slug/slugify.ts";

/**
 * Un slug qui suit un titre, tant que l'administrateur n'y a pas touché.
 *
 * En création, taper le titre remplit le slug (`slugify`). Dès que l'administrateur modifie le
 * slug lui-même, celui-ci devient indépendant : il ne bouge plus au renommage, ce qui garde les
 * adresses stables. « Régénérer » le recalcule depuis le titre et le refait suivre. En édition,
 * le slug est indépendant d'emblée (`initiallyTouched`).
 *
 * Générique : `T` est le type des valeurs du formulaire, `source` et `target` deux de ses champs
 * (par exemple `"label"` et `"slug"`). TypeScript refuse un nom de champ qui n'existe pas.
 *
 * Usage : brancher `onSourceChange` et `onTargetChange` sur les deux champs, `regenerate` sur un
 * bouton.
 */
export function useAutoSlug<T extends FieldValues>(
  form: UseFormReturn<T>,
  source: Path<T>,
  target: Path<T>,
  initiallyTouched: boolean,
) {
  // Un état de l'INTERFACE (l'administrateur a-t-il pris la main ?), pas une donnée du formulaire.
  const [touched, setTouched] = useState(initiallyTouched);

  const setSlug = (text: string) =>
    form.setValue(target, slugify(text) as PathValue<T, Path<T>>, { shouldValidate: form.formState.isSubmitted });

  return {
    /** Le titre change : le slug suit, sauf si l'administrateur l'a modifié. */
    onSourceChange: (value: string) => {
      if (!touched) setSlug(value);
    },
    /** Le slug est modifié à la main : il devient indépendant. */
    onTargetChange: () => setTouched(true),
    /** Recalcule le slug depuis le titre, et le refait suivre. */
    regenerate: () => {
      setSlug(String(form.getValues(source) ?? ""));
      setTouched(false);
    },
  };
}
