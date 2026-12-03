import { z } from "zod";

/**
 * Le public d'une activité (cours, stage, événement) : ses valeurs et ses libellés, écrits une
 * seule fois pour tout le projet.
 *
 * Les valeurs reprennent l'enum Prisma `Audience`. Les libellés sont typés
 * `Record<AudienceValue, string>` : si une valeur s'ajoute sans libellé, ou si une clé est mal
 * orthographiée, TypeScript refuse de compiler.
 *
 * Les publics du club : les ados ont de 12 à 16 ans ; au-delà, c'est le cours adultes, où des
 * membres encore mineurs peuvent être inscrits. Pas de public « enfants ».
 */
export const AUDIENCE_VALUES = ["TEENAGERS", "ADULTS", "ALL_AGES"] as const;

export type AudienceValue = (typeof AUDIENCE_VALUES)[number];

export const audienceSchema = z.enum(AUDIENCE_VALUES);

export const AUDIENCE_LABELS: Record<AudienceValue, string> = {
  TEENAGERS: "Ados (12-16 ans)",
  ADULTS: "Adultes (17 ans et plus)",
  ALL_AGES: "Tous publics",
};
