import { execFileSync } from "node:child_process";

import { PrismaClient } from "@prisma/client";

import { assertIntegrationDb, INTEGRATION_DATABASE_URL, INTEGRATION_DB } from "./integrationDb";

/**
 * Avant tous les tests d'intégration (globalSetup de vitest.integration.config.ts) : la base
 * `akfc_integration` est créée si elle n'existe pas, puis remise à zéro par les migrations. Chaque
 * fichier de test y construit ensuite son propre petit jeu de données, et l'efface en partant.
 */
export default async function setup(): Promise<void> {
  assertIntegrationDb(INTEGRATION_DATABASE_URL);
  const admin = new PrismaClient({
    datasourceUrl: INTEGRATION_DATABASE_URL.replace(`/${INTEGRATION_DB.database}?`, "/postgres?"),
  });
  try {
    const rows = await admin.$queryRaw<unknown[]>`select 1 from pg_database where datname = ${INTEGRATION_DB.database}`;
    if (rows.length === 0) await admin.$executeRawUnsafe(`create database "${INTEGRATION_DB.database}"`);
  } catch (err) {
    throw new Error(
      `Postgres injoignable sur ${INTEGRATION_DB.host}:${INTEGRATION_DB.port} : lancer « pnpm dev:infra ». (${err instanceof Error ? err.message.split("\n").at(-1) : err})`,
    );
  } finally {
    await admin.$disconnect();
  }
  execFileSync("pnpm", ["exec", "prisma", "migrate", "reset", "--force", "--skip-seed", "--skip-generate"], {
    stdio: ["ignore", "ignore", "inherit"],
    env: { ...process.env, DATABASE_URL: INTEGRATION_DATABASE_URL, DIRECT_DATABASE_URL: INTEGRATION_DATABASE_URL },
  });
}
