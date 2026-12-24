"use client";

import { useId, type ReactElement, type ReactNode } from "react";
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
 *     renderField={(field, a11y) => <TimeInput {...a11y} value={field.value} onChange={field.onChange} />} />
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
 * - `TFieldValues` : le type des valeurs du formulaire avant validation (celles du magasin de React
 *   Hook Form), lu sur `control`. Dans `CourseForm`, c'est la face d'entrée de `courseFormSchema`.
 * - `TName` : le nom exact du champ, l'un des noms de `FieldPath<TFieldValues>` ; TypeScript refuse
 *   un nom qui n'existe pas. Le retenir permet de donner à `field.value` le type de CE champ.
 * - `TTransformedValues` : le type des valeurs après validation (Zod peut les compléter ou les
 *   transformer), lu lui aussi sur `control`. Dans `CourseForm`, c'est `CourseFormValues`. Le `=`
 *   donne une valeur par défaut : quand le schéma ne change rien, c'est le même type.
 *
 * On reprend toutes les props d'un `Controller` (`control`, `name`…) sauf son `render`, que
 * `FormRow` fournit lui-même. À sa place, `renderField` : une autre fonction, d'une autre forme
 * (deux arguments, `field` et `a11y`, et non un objet `{ field, fieldState, formState }`), d'où
 * un autre nom.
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
  /**
   * Une action facultative, à droite du libellé (un bouton « régénérer »…). Elle reste hors du
   * `<label>` : un bouton dans un libellé serait annoncé avec lui et capterait ses clics.
   */
  labelAction?: ReactNode;
  /**
   * Libellé lu par les lecteurs d'écran mais masqué à l'écran (`sr-only`), pour un champ que sa
   * mise en page explique déjà (la connexion compacte de l'en-tête). Le champ garde son nom
   * accessible et son lien au libellé ; un placeholder ne les remplace pas.
   */
  labelSrOnly?: boolean;
  /**
   * La cible d'une visite guidée, posée sur la ligne entière (libellé, champ, aide, erreur) : la
   * visite la met en valeur, et un test trouve le champ dedans (`[data-tour="…"] input`).
   */
  "data-tour"?: string;
  /** Classes de la ligne (par exemple `col-span-full`). */
  className?: string;
  /**
   * Dessine le champ seul (le libellé, l'aide et l'erreur sont dessinés par `FormRow`). `field` porte
   * `value` (du type du champ `TName`), `onChange`, `onBlur`, `name` et `ref` ; `a11y` porte l'id et
   * les attributs d'accessibilité.
   */
  renderField: (
    field: ControllerRenderProps<TFieldValues, TName>, // `value` est du type exact de ce champ
    a11y: A11yProps // à étaler sur l'élément de saisie
  ) => ReactElement;
};

export function FormRow<
  TFieldValues extends FieldValues,
  TName extends FieldPath<TFieldValues>,
  TTransformedValues = TFieldValues,
>({
  label,
  description,
  labelAction,
  labelSrOnly = false,
  "data-tour": dataTour,
  className,
  renderField,
  ...controllerProps
}: FormRowProps<TFieldValues, TName, TTransformedValues>): ReactElement {
  // Un id unique et stable par ligne : le même côté serveur et côté navigateur.
  const id = useId();
  const descriptionId = `${id}-description`;
  const errorId = `${id}-error`;

  return (
    <Controller
      {...controllerProps} // `control`, `name`…

      /**
       * Le render du Controller : il dessine la ligne entière (libellé, champ, aide, erreur) et
       * appelle `renderField` pour le champ lui-même.
       * `field` porte `value`, `onChange`, `onBlur`, `name` et `ref` ; `fieldState` porte
       * `invalid` et `error` (le message d'erreur).
       * On calcule les attributs d'accessibilité à partir de l'id, de la présence d'une aide et de
       * la présence d'une erreur.
       * On ne désigne que ce qui est affiché : un id sans élément ne servirait à rien.
       * Le champ reçoit les attributs d'accessibilité et doit les poser sur son élément de saisie.
       */
      render={({ field, fieldState }) => {
        const message = fieldState.error?.message;
        // On ne désigne que ce qui est affiché : un id sans élément ne servirait à rien.
        const describedBy =
          [description ? descriptionId : null, message ? errorId : null].filter(Boolean).join(" ") ||
          undefined;

        const labelElement = (
          <Label
            htmlFor={id}
            data-error={fieldState.invalid}
            className={cn("data-[error=true]:text-destructive", labelSrOnly && "sr-only")}
          >
            {label}
          </Label>
        );

        return (
          <div className={cn("grid gap-1", className)} data-tour={dataTour}>
            {labelAction ? (
              <div className="flex items-center justify-between gap-2">
                {labelElement}
                {labelAction}
              </div>
            ) : (
              labelElement
            )}
            {renderField(field, { id, "aria-invalid": fieldState.invalid, "aria-describedby": describedBy })}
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
