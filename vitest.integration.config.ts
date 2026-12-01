import { defineConfig } from "vitest/config";

import { INTEGRATION_DATABASE_URL } from "./packages/backend/src/test/integrationDb";

/**
 * Les tests d'intégration : des règles qui se lisent dans la base (droits par les groupes,
 * corbeille, documents, majorité), sur la base `akfc_integration` du Postgres local. Ils demandent
 * que Docker tourne (`pnpm dev:infra`) : ils ne sont donc pas dans `pnpm check`, mais la CI les
 * lance à chaque envoi, avec les tests de bout en bout.
 */
export default defineConfig({
  test: {
    include: ["packages/*/src/**/*.int.test.ts"],
    environment: "node",
    globalSetup: ["packages/backend/src/test/integrationSetup.ts"],
    // Ce que le code lit dans l'environnement pointe aussi vers la base des tests, jamais ailleurs.
    env: { DATABASE_URL: INTEGRATION_DATABASE_URL, DIRECT_DATABASE_URL: INTEGRATION_DATABASE_URL, SMTP_HOST: "" },
    // Les fichiers partagent la base : l'un après l'autre.
    fileParallelism: false,
    testTimeout: 20_000,
  },
});
