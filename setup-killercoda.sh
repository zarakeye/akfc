#!/usr/bin/env bash
# Crée, à côté du dépôt AKFC, le dépôt du scénario Killercoda : ../akfc-killercoda/akfc-demo/.
# À lancer depuis la racine du dépôt AKFC (il y lit l'adresse GitHub du dépôt, rien d'autre).
# Ne modifie pas le dépôt AKFC. Aucun secret : tout ce qu'il écrit est public.
set -euo pipefail

[ -f docker-compose.sandbox.yml ] || { echo "❌ À lancer depuis la racine du dépôt AKFC"; exit 1; }
remote=$(git remote get-url origin)
slug=$(printf '%s' "$remote" | sed -E 's#^(git@github\.com:|https://github\.com/)##; s#\.git$##')
owner=${slug%%/*}
repo=${slug#*/}
[ -n "$owner" ] && [ "$owner" != "$slug" ] || { echo "❌ Dépôt GitHub introuvable dans origin ($remote)"; exit 1; }
owner_lc=$(printf '%s' "$owner" | tr '[:upper:]' '[:lower:]')
PACK_TAG=${AKFC_PACK_TAG:-demo-pack-1}

dest=../akfc-killercoda
if [ -e "$dest/akfc-demo/index.json" ]; then
  echo "ℹ $dest/akfc-demo existe déjà : rien n'est écrasé (supprimez-le pour le refaire)"
  exit 0
fi
mkdir -p "$dest/akfc-demo"
cd "$dest"

cat > akfc-demo/index.json <<'EOF'
{
  "title": "AKFC — démo de l'application du club",
  "description": "Une instance complète et jetable de l'application AKFC (site public, espace membre, médiathèque, demandes au club), avec des données fictives. Une heure, rien à installer.",
  "details": {
    "intro": {
      "text": "intro.md",
      "background": "background.sh",
      "foreground": "foreground.sh"
    },
    "steps": [
      { "title": "Ouvrir le site", "text": "step1.md" }
    ],
    "finish": { "text": "finish.md" }
  },
  "backend": { "imageid": "ubuntu-4GB" }
}
EOF

cat > akfc-demo/background.sh <<EOF
#!/bin/bash
# Lancé par Killercoda à l'ouverture du scénario, sans être affiché. Trace : /tmp/akfc-setup.log
exec >/tmp/akfc-setup.log 2>&1
set -x
OWNER="$owner"
REPO="$repo"
IMAGES="ghcr.io/$owner_lc/akfc"
PACK_URL="https://github.com/$owner/$repo/releases/download/$PACK_TAG/demo-pack.tar.gz"
EOF
cat >> akfc-demo/background.sh <<'EOF'

mkdir -p /root/akfc && cd /root/akfc
# Le dépôt public, pour ses fichiers compose (les images, elles, sont déjà construites sur GHCR).
curl -fsSL "https://codeload.github.com/$OWNER/$REPO/tar.gz/refs/heads/main" | tar -xz --strip-components=1
mkdir -p demo-data

# Les adresses vues par le navigateur du visiteur : celles du proxy de Killercoda.
export AKFC_BIND=0.0.0.0
export AKFC_SITE_URL=$(sed 's/PORT/3010/g' /etc/killercoda/host)
export AKFC_STORAGE_URL=$(sed 's/PORT/9000/g' /etc/killercoda/host)
export AKFC_DEMO_PACK_URL="$PACK_URL"
export AKFC_IMAGES="$IMAGES"

docker compose -f docker-compose.sandbox.yml -f docker-compose.sandbox.images.yml up -d

# Prêt quand le site répond (premier démarrage : téléchargement des images, migrations, seed).
for _ in $(seq 1 120); do
  code=$(curl -s -o /dev/null -w '%{http_code}' http://127.0.0.1:3010/ || true)
  case "$code" in 200|30*) touch /tmp/akfc-ready; break ;; esac
  sleep 5
done
[ -f /tmp/akfc-ready ] || touch /tmp/akfc-failed
EOF

cat > akfc-demo/foreground.sh <<'EOF'
#!/bin/bash
clear
echo "Préparation de la démo AKFC : téléchargement, base de données, photos… (3 à 5 minutes)"
while [ ! -f /tmp/akfc-ready ] && [ ! -f /tmp/akfc-failed ]; do
  printf '.'
  sleep 5
done
echo
if [ -f /tmp/akfc-ready ]; then
  echo "✅ La démo est prête : passez à l'étape suivante (bouton « Start » / « Next »)."
else
  echo "❌ Le démarrage a échoué. Détails : tail -30 /tmp/akfc-setup.log"
fi
EOF

cat > akfc-demo/intro.md <<'EOF'
# La démo d'AKFC

AKFC est l'application de l'Association Kung Fu Chambéry : site public, espace membre,
médiathèque avec droits à l'image, construction de pages, groupes, et demandes au club.

Cette machine est **à vous seul, pour une heure** : vous pouvez tout essayer, rien ne touche
le vrai site. Les personnes, les noms et les demandes sont **fictifs** ; les photos ont des
visages modifiés.

Le terminal à droite montre la préparation (3 à 5 minutes). Quand il affiche ✅, continuez.
EOF

cat > akfc-demo/step1.md <<'EOF'
# Ouvrir le site

Attendez le ✅ dans le terminal, puis ouvrez :

- **[Le site AKFC]({{TRAFFIC_HOST1_3010}})**
- **[La boîte mail de la démo (Mailpit)]({{TRAFFIC_HOST1_8025}})** : tous les e-mails du site y arrivent.

Mot de passe pour tous les comptes : `sandbox-demo`

| Compte | Pour voir |
|---|---|
| `admin@sandbox.local` | l'administration : médiathèque, droits à l'image, pages, demandes |
| `membre@sandbox.local` | la vie d'un membre majeur : son espace, son droit à l'image |
| `mineur@sandbox.local` | un mineur : son parent valide par e-mail (dans Mailpit) |
| `support.sam@sandbox.local` | un bénévole du support, qui n'est pas administrateur |

Si une page reste blanche, rechargez-la : le site peut finir de démarrer.
EOF

cat > akfc-demo/finish.md <<'EOF'
# Merci !

La machine s'efface d'elle-même à la fin de l'heure. Le code et la documentation du projet sont
sur GitHub.
EOF

git init -q
git add -A
git commit -qm "Scénario Killercoda : démo AKFC"
echo "✅ Scénario créé dans $(pwd)/akfc-demo"
echo "   Images : ghcr.io/$owner_lc/akfc-runner, -migrator ; paquet : release $PACK_TAG de $owner/$repo"