"use client";

import type { ReactNode } from "react";
import { useFormContext, useWatch } from "react-hook-form";

import { plainTextFromPageContentV1, type PageContentV1 } from "@akfc/contracts/page/index.ts";
import { SummaryFieldset, useSummaryLimits } from "#features/admin/common/SummaryFieldset.tsx";

/** Les deux champs que la présentation synthétique lit et écrit dans un formulaire. */
type SummaryValues = { summary: PageContentV1; summaryMediaId: string | null };

/**
 * La présentation synthétique (carte de l'agenda ou de l'accueil), branchée sur un formulaire
 * React Hook Form : le résumé et son image sont lus en direct (`useWatch`) et écrits par
 * `setValue`, et l'erreur de longueur s'affiche dessous.
 *
 * Le formulaire qui l'utilise doit avoir deux champs, `summary` et `summaryMediaId`, et être
 * enveloppé dans `<Form {...form}>` : ce composant y retrouve le formulaire (`useFormContext`).
 * Écrit une fois pour l'événement, le stage et la discipline.
 */
export function SummaryFormFields({ legend, help }: { legend: string; help: ReactNode }) {
  // Hors du React Compiler : lit `formState` (l'erreur du résumé).
  "use no memo";
  const form = useFormContext<SummaryValues>();
  const summary = useWatch({ control: form.control, name: "summary" });
  const mediaId = useWatch({ control: form.control, name: "summaryMediaId" });
  const error = form.formState.errors.summary?.message;

  return (
    <div className="flex flex-col gap-2">
      <SummaryFieldset
        legend={legend}
        help={help}
        summary={summary}
        onSummaryChange={(next) => form.setValue("summary", next, { shouldDirty: true })}
        mediaId={mediaId}
        onMediaIdChange={(next) => form.setValue("summaryMediaId", next, { shouldDirty: true })}
      />
      {error && <p className="text-sm text-destructive">{error}</p>}
    </div>
  );
}

/**
 * La limite de longueur du résumé : un réglage du site, lu au chargement, donc pas une règle du
 * schéma partagé. Renvoie une fonction qui dit si un résumé la dépasse, avec le message à afficher
 * (`null` s'il tient). `detailPlace` dit où mettre le détail : « le contenu complet »…
 */
export function useSummaryLimitCheck(detailPlace: string) {
  const { maxChars } = useSummaryLimits();
  return (summary: PageContentV1): string | null =>
    plainTextFromPageContentV1(summary).length > maxChars
      ? `La présentation synthétique dépasse la limite de ${maxChars} caractères. Raccourcissez-la — le détail a sa place dans ${detailPlace}.`
      : null;
}
