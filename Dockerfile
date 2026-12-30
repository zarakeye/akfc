# syntax=docker/dockerfile:1

# ══════════════════════════════════════════════════════════════════════════
#  AKFC — image de production
#
#  Deux cibles depuis une seule construction :
#    - `migrator` : schéma + migrations + outil Prisma, lancé une fois avant
#                   le démarrage du service ;
#    - `runner`   : le serveur Next autonome, sans outillage.
#
#  Debian (`slim`) et non Alpine : la bibliothèque C d'Alpine (musl) oblige
#  Prisma à un moteur différent, à déclarer dans `binaryTargets` et à
#  resurveiller à chaque montée de version. Quelques dizaines de mégaoctets
#  de plus valent mieux que cette catégorie d'ennuis.
# ══════════════════════════════════════════════════════════════════════════

ARG NODE_VERSION=22

# ─── Base commune : Node + pnpm à la version épinglée du dépôt ─────────────
FROM node:${NODE_VERSION}-slim AS base
RUN apt-get update \
  && apt-get install -y --no-install-recommends openssl ca-certificates \
  && rm -rf /var/lib/apt/lists/*
# Corepack à une version connue : avant la 0.34.5, il ne sait pas lancer pnpm 12.
RUN npm install -g corepack@0.34.5 && corepack enable
# Les dépendances viennent de l'étape deps : pnpm ne doit ni les revérifier ni les réinstaller avant
# chaque commande, et surtout pas au moment d'une migration en production.
ENV pnpm_config_verify_deps_before_run=false
WORKDIR /app

# ─── Dépendances ──────────────────────────────────────────────────────────
FROM base AS deps
COPY package.json pnpm-lock.yaml pnpm-workspace.yaml ./
COPY prisma.config.ts ./
COPY prisma ./prisma
COPY apps/web/package.json ./apps/web/
COPY packages/backend/package.json ./packages/backend/
COPY packages/contracts/package.json ./packages/contracts/
COPY packages/finder-core/package.json ./packages/finder-core/
COPY packages/config/package.json ./packages/config/
RUN --mount=type=cache,id=pnpm,target=/pnpm/store \
  pnpm config set store-dir /pnpm/store \
  && pnpm install --frozen-lockfile

# ─── Construction ─────────────────────────────────────────────────────────
FROM base AS builder
COPY --from=deps /app/node_modules ./node_modules
COPY --from=deps /app/apps/web/node_modules ./apps/web/node_modules
COPY --from=deps /app/packages ./packages
COPY . .
RUN rm -rf node_modules/.pnpm/@prisma+client@*/node_modules/.prisma/client \
  node_modules/.prisma/client 2>/dev/null || true
RUN pnpm prisma generate --schema=prisma/schema.prisma
ENV NEXT_TELEMETRY_DISABLED=1
# Défaut = la racine de stockage du club : un argument de build oublié ne fait plus chercher les
# fichiers sous une autre racine (sans défaut, ENV recevait une chaîne VIDE).
ARG NEXT_PUBLIC_APP_SHORT_NAME=AKFC
ENV NEXT_PUBLIC_APP_SHORT_NAME=${NEXT_PUBLIC_APP_SHORT_NAME}
RUN pnpm --filter web build && node scripts/docs/collect-cited-sources.mjs
# sharp avec ses dépendances (detect-libc, semver, @img/*) à plat : le traçage Next ne les emporte pas.
# Le build échoue ici si sharp ne se charge pas, plutôt que l'API en production.
RUN set -e; S=$(ls -d node_modules/.pnpm/sharp@*/node_modules | head -1); \
  cp -rL "$S/sharp" /opt/sharp; mkdir -p /opt/sharp/node_modules; \
  for d in "$S"/*; do [ "$(basename "$d")" = sharp ] || cp -rL "$d" /opt/sharp/node_modules/; done; \
  node -e "require('/opt/sharp'); console.log('sharp ok')"

# ─── Migrateur ────────────────────────────────────────────────────────────
FROM base AS migrator
ENV NODE_ENV=production
COPY --from=deps /app/node_modules ./node_modules
COPY prisma ./prisma
COPY prisma.config.ts package.json ./
# pnpm (version épinglée par packageManager) téléchargé au BUILD : une migration lancée en
# production ne dépend plus du registre npm.
RUN corepack install
# Ni avis de mise à jour, ni vérification en ligne à chaque migration : la version de Prisma est
# celle du fichier de verrouillage, elle change par une modification du dépôt, pas au déploiement.
ENV PRISMA_HIDE_UPDATE_MESSAGE=1 CHECKPOINT_DISABLE=1
CMD ["pnpm", "prisma", "migrate", "deploy"]

# ─── Service ──────────────────────────────────────────────────────────────
FROM base AS runner
ENV NODE_ENV=production
ENV NEXT_TELEMETRY_DISABLED=1
ENV HOSTNAME=0.0.0.0
ENV PORT=3000

# Un utilisateur sans privilèges, sous lequel tourne le site. (Le service ne lance jamais pnpm :
# pas de cache Corepack à préparer pour lui.)
RUN groupadd --system --gid 1001 nodejs \
  && useradd --system --uid 1001 --gid nodejs --create-home nextjs

# ffmpeg : affiches des vidéos stockées sur R2 ; libheif : photos HEIC d'iPhone (service mediaDerivatives).
# AVANT la copie de l'application : cette couche (la plus lourde) ne change pas d'un déploiement à
# l'autre et reste en cache ; après la copie, elle était refaite à chaque modification du code.
RUN apt-get update \
  && apt-get install -y --no-install-recommends ffmpeg libheif-examples \
     $(apt-cache show libheif-plugin-libde265 >/dev/null 2>&1 && echo libheif-plugin-libde265) \
  && (command -v heif-dec || command -v heif-convert) \
  && rm -rf /var/lib/apt/lists/*

COPY --from=builder --chown=nextjs:nodejs /app/apps/web/.next/standalone ./
COPY --from=builder --chown=nextjs:nodejs /app/apps/web/.next/static ./apps/web/.next/static
COPY --from=builder --chown=nextjs:nodejs /app/apps/web/public ./apps/web/public
COPY --from=builder --chown=nextjs:nodejs /opt/sharp ./node_modules/sharp

USER nextjs
EXPOSE 3000
CMD ["node", "apps/web/server.js"]
