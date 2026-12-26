#!/usr/bin/env bash
# apply-42-react-ts-tab-lib-1-12.sh
# AKFC passe à react-ts-tab-lib 1.12.0 : cellules des tableaux plus aérées (px-4 py-2 par défaut).
# Aucun changement de code : TABLE_STYLES ne fixe pas la marge intérieure des cellules, la nouvelle
# valeur par défaut de la bibliothèque s'applique partout, doc comprise.
#
# À lancer dans le repo AKFC sur le Mac, APRÈS la publication de react-ts-tab-lib 1.12.0 sur npm.
# Prérequis : apply-41 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q '"react-ts-tab-lib": "^1.12' apps/web/package.json; then echo "✔ déjà appliqué"; exit 0; fi
grep -q '"react-ts-tab-lib": "^1.11' apps/web/package.json || { echo "✖ lance d'abord apply-41-tableaux-cellules.sh"; exit 1; }
[ -n "$(npm view react-ts-tab-lib@1.12.0 version 2>/dev/null)" ] \
  || { echo "✖ react-ts-tab-lib 1.12.0 n'est pas encore sur npm : publie-la d'abord"; exit 1; }
if [ -n "${AKFC_APPLY_ONLY:-}" ]; then echo "AKFC_APPLY_ONLY : rien à modifier hors installation"; exit 0; fi

restore() {
  git checkout -q -- apps/web/package.json pnpm-lock.yaml
  pnpm install --frozen-lockfile >/dev/null 2>&1 || true
  echo "↩ modifications du script retirées"
}
trap 'restore' ERR
pnpm --filter web add react-ts-tab-lib@^1.12.0
pnpm check
trap - ERR

git add -A
git commit -q -F - <<'MSG'
react-ts-tab-lib 1.12.0 : cellules des tableaux plus aérées

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"