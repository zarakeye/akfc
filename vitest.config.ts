import { defineConfig } from "vitest/config";

/**
 * Les tests unitaires : des fonctions pures (règles métier), sans base, sans stockage, sans
 * navigateur. Ils tournent en quelques secondes, dans `pnpm check` comme dans la CI. Les parcours
 * complets restent aux tests de bout en bout (Playwright, dossier e2e/).
 */
export default defineConfig({
  test: {
    include: ["packages/*/src/**/*.test.ts", "apps/web/src/**/*.test.ts"],
    // Les tests d'intégration ont leur propre configuration (vitest.integration.config.ts).
    exclude: ["**/node_modules/**", "**/*.int.test.ts"],
    environment: "node",
  },
});
