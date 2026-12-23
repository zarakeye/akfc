"use client";

import { useState, type ComponentProps, type JSX } from "react";
import { Eye, EyeOff } from "lucide-react";

import { cn } from "#lib/utils/utils.ts";

/**
 * Un champ de mot de passe, masqué, avec son bouton œil (afficher / masquer).
 *
 * Le champ seul : le libellé, l'aide et l'erreur sont ceux de la ligne (`FormRow`). Il reçoit tout
 * ce qu'un `<input>` accepte (`name`, `value`, `onChange`, `ref`… et les attributs `a11y` de la
 * ligne), et les pose sur l'élément de saisie. `className` complète ses classes : une classe de
 * même rôle (une marge intérieure, un fond) remplace la sienne.
 *
 * Le bouton œil sort de l'ordre de tabulation (`tabIndex={-1}`) : on passe du champ au suivant
 * sans s'y arrêter ; il dit son état aux lecteurs d'écran (`aria-pressed`).
 */
export function PasswordInput({ className, ...inputProps }: ComponentProps<"input">): JSX.Element {
  const [show, setShow] = useState(false);
  return (
    <div className="relative">
      <input
        {...inputProps}
        type={show ? "text" : "password"}
        className={cn("w-full rounded border px-3 py-2 pr-10", className)}
      />
      <button
        type="button"
        tabIndex={-1}
        onClick={() => setShow((s) => !s)}
        aria-label={show ? "Masquer le mot de passe" : "Afficher le mot de passe"}
        aria-pressed={show}
        className="absolute inset-y-0 right-0 flex items-center px-3 text-muted-foreground transition-colors hover:text-foreground"
      >
        {show ? <EyeOff className="h-4 w-4" /> : <Eye className="h-4 w-4" />}
      </button>
    </div>
  );
}
