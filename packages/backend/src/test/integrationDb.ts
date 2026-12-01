/**
 * La base des tests d'intégration : `akfc_integration`, dans le Postgres local de
 * docker-compose.dev.yml (le même que celui des tests de bout en bout, port 5435), jamais ailleurs.
 * Le nom et l'adresse sont écrits ici, en dur : aucune variable d'environnement ne peut faire
 * pointer ces tests vers la base de développement ou la production.
 */
export const INTEGRATION_DB = {
  host: "127.0.0.1",
  port: 5435,
  user: "akfc",
  password: "akfc-dev",
  database: "akfc_integration",
} as const;

export const INTEGRATION_DATABASE_URL = `postgresql://${INTEGRATION_DB.user}:${INTEGRATION_DB.password}@${INTEGRATION_DB.host}:${INTEGRATION_DB.port}/${INTEGRATION_DB.database}?schema=public`;

/** Refuse toute adresse qui ne serait pas locale, ou une autre base que celle des tests. */
export function assertIntegrationDb(url: string): void {
  const local = /^postgresql:\/\/[^@/]*@(127\.0\.0\.1|localhost):\d+\/akfc_integration\?/.test(url);
  if (!local) throw new Error(`Base des tests d'intégration refusée : ${url.replace(/:[^:@/]*@/, ":***@")}`);
}
