#!/usr/bin/env bash
# Prépare la démo d'AKFC dans GitHub Codespaces, ou la relance après une pause, puis donne son adresse.
# Lancé par .devcontainer/demo/devcontainer.json à chaque ouverture. Trace : /tmp/akfc-demo.log
set -euo pipefail
cd "$(dirname "$0")/../.."
[ -n "${CODESPACE_NAME:-}" ] || { echo "✗ À lancer dans un Codespace. En local : voir docker-compose.sandbox.yml"; exit 1; }

export AKFC_PUBLIC_HOST="$CODESPACE_NAME-8080.${GITHUB_CODESPACES_PORT_FORWARDING_DOMAIN:-app.github.dev}"
export AKFC_SITE_URL="https://$AKFC_PUBLIC_HOST"
export AKFC_STORAGE_URL="$AKFC_SITE_URL"
export AKFC_MAIL_URL="$AKFC_SITE_URL/mailpit"
export AKFC_IMAGES="ghcr.io/zarakeye/akfc"
export AKFC_DEMO_PACK_URL="https://github.com/zarakeye/akfc/releases/download/demo-pack-1/demo-pack.tar.gz"
LOG=/tmp/akfc-demo.log
START=$SECONDS

mkdir -p demo-data
echo "Préparation de la démo AKFC : téléchargement, base de données, photos…"
echo "Quelques minutes la première fois, moins ensuite. Gardez cet onglet ouvert."
for _ in $(seq 1 30); do docker info >/dev/null 2>&1 && break; sleep 2; done

docker compose -f docker-compose.sandbox.yml -f docker-compose.sandbox.images.yml \
  -f docker-compose.sandbox.codespaces.yml up -d >"$LOG" 2>&1 &
UP=$!
while kill -0 "$UP" 2>/dev/null; do printf '.'; sleep 3; done
if ! wait "$UP"; then
  printf '\n✗ Le démarrage a échoué. Les dernières lignes :\n'; tail -15 "$LOG"; exit 1
fi
for _ in $(seq 1 60); do
  code=$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:8080/ || true)
  [ "$code" = 200 ] && break
  printf '.'; sleep 2
done
[ "$code" = 200 ] || { printf '\n✗ Le site ne répond pas (code %s). Détails : tail -30 %s\n' "$code" "$LOG"; exit 1; }

cat <<TXT


✅ La démo est prête (en $((SECONDS - START)) s). Ouvrez-la (Ctrl + clic, ou Cmd + clic sur Mac) :

   $AKFC_SITE_URL

   La boîte mail de la démo : $AKFC_MAIL_URL
   Mot de passe de tous les comptes : sandbox-demo

Quand vous avez fini, supprimez cette machine sur https://github.com/codespaces
TXT
