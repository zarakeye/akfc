import { z } from "zod";

/**
 * Le public d'une activité (cours, stage, événement) : ses valeurs et ses libellés, écrits une
 * seule fois pour tout le projet.
 *
 * Les valeurs reprennent l'enum Prisma `Audience`. Les libellés sont typés
 * `Record<AudienceValue, string>` : si une valeur s'ajoute sans libellé, ou si une clé est mal
 * orthographiée, TypeScript refuse de compiler.
 */
export const AUDIENCE_VALUES = ["KIDS", "TEENAGERS", "ADULTS", "ALL_AGES"] as const;

export type AudienceValue = (typeof AUDIENCE_VALUES)[number];

export const audienceSchema = z.enum(AUDIENCE_VALUES);

export const AUDIENCE_LABELS: Record<AudienceValue, string> = {
  KIDS: "Enfants",
  TEENAGERS: "Ados",
  ADULTS: "Adultes",
  ALL_AGES: "Tous publics",
};
