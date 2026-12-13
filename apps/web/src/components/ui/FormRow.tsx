"use client";

import { useId, type ReactElement } from "react";
import {
  Controller,
  type ControllerProps,
  type ControllerRenderProps,
  type FieldPath,
  type FieldValues,
} from "react-hook-form";

import { cn } from "#lib/utils/utils.ts";
import { Label } from "#components/ui/Label.tsx";

/**
 * Une ligne de formulaire : un libellé, un champ, une aide facultative et l'erreur du champ.
 *
 * C'est un `Controller` de React Hook Form, plus ce que chaque champ demandait d'écrire à la main :
 * l'`id` partagé par le libellé et le champ, `aria-invalid`, `aria-describedby`, le message
 * d'erreur. Tout passe par des props visibles : pas de contexte caché.
 *
 *   <FormRow control={form.control} name="beginTime" label="Début"
 *     render={(field, a11y) => <TimeInput {...a11y} value={field.value} onChange={field.onChange} />} />
 *
 * Aucun générique n'est écrit à l'usage : TypeScript les déduit de `control` et de `name`.
 */

/**
 * Les attributs d'accessibilité calculés par `FormRow`, à étaler (`{...a11y}`) sur le champ.
 * Un composant maison doit les accepter et les poser sur son élément de saisie.
 */
export interface A11yProps {
  /** L'id que le libellé désigne par `htmlFor`. */
  id: string;
  /** Vrai quand la valeur est refusée : le lecteur d'écran l'annonce. */
  "aria-invalid": boolean;
  /** Les ids de l'aide et du message d'erreur, lus par le lecteur d'écran sur le champ. */
  "aria-describedby"?: string;
}

/**
 * Les props de `FormRow`.
 *
 * - `TFieldValues` : le type des valeurs du formulaire (ici `CourseFormValues`), lu sur `control`.
 * - `TName` : le nom exact du champ, l'un des noms de `FieldPath<TFieldValues>` ; TypeScript refuse
 *   un nom qui n'existe pas. Le retenir permet de donner à `field.value` le type de CE champ.
 * - `TTransformedValues` : le type des valeurs après le schéma (Zod peut les transformer), lu lui
 *   aussi sur `control`. Le `=` donne une valeur par défaut : sans transformation, c'est le même type.
 *
 * On reprend toutes les props d'un `Controller` (`control`, `name`…) sauf `render`, remplacé par le
 * nôtre, qui reçoit en plus les attributs d'accessibilité.
 */
export type FormRowProps<
  TFieldValues extends FieldValues,
  TName extends FieldPath<TFieldValues>,
  TTransformedValues = TFieldValues,
> = Omit<ControllerProps<TFieldValues, TName, TTransformedValues>, "render"> & {
  /** Le texte du libellé. Un simple texte : il n'entre dans aucun calcul de type. */
  label: string;
  /** Une aide facultative, affichée sous le champ et reliée à lui par `aria-describedby`. */
  description?: string;
  /** Classes de la ligne (par exemple `col-span-full`). */
  className?: string;
  /**
   * Dessine le champ. `field` porte `value` (du type du champ `TName`), `onChange`, `onBlur`, `name`
   * et `ref` ; `a11y` porte l'id et les attributs d'accessibilité.
   */
  render: (field: ControllerRenderProps<TFieldValues, TName>, a11y: A11yProps) => ReactElement;
};

export function FormRow<
  TFieldValues extends FieldValues,
  TName extends FieldPath<TFieldValues>,
  TTransformedValues = TFieldValues,
>({
  label,
  description,
  className,
  render,
  ...controllerProps
}: FormRowProps<TFieldValues, TName, TTransformedValues>) {
  // Un id unique et stable par ligne : le même côté serveur et côté navigateur.
  const id = useId();
  const descriptionId = `${id}-description`;
  const errorId = `${id}-error`;

  return (
    <Controller
      {...controllerProps}
      render={({ field, fieldState }) => {
        const message = fieldState.error?.message;
        // On ne désigne que ce qui est affiché : un id sans élément ne servirait à rien.
        const describedBy =
          [description ? descriptionId : null, message ? errorId : null].filter(Boolean).join(" ") ||
          undefined;

        return (
          <div className={cn("grid gap-1", className)}>
            <Label
              htmlFor={id}
              data-error={fieldState.invalid}
              className="data-[error=true]:text-destructive"
            >
              {label}
            </Label>
            {render(field, { id, "aria-invalid": fieldState.invalid, "aria-describedby": describedBy })}
            {description && (
              <p id={descriptionId} className="text-sm text-muted-foreground">
                {description}
              </p>
            )}
            {message && (
              <p id={errorId} className="text-sm text-destructive">
                {message}
              </p>
            )}
          </div>
        );
      }}
    />
  );
}
