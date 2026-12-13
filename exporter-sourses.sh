#!/usr/bin/env bash
# exporter-sources.sh
# Crée akfc-sources.zip à la racine du dépôt, pour que Claude travaille sur une copie complète du code.
#   - seulement les fichiers suivis par git (ni .env, ni node_modules) ;
#   - aucune image ni vidéo ;
#   - le zip est exclu de git (.git/info/exclude) : il ne sera jamais commité.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

OUT=akfc-sources.zip
grep -qxF "$OUT" .git/info/exclude 2>/dev/null || echo "$OUT" >> .git/info/exclude

# Ce qui n'est pas encore commité ne serait pas dans l'archive : on prévient.
if [ -n "$(git status --porcelain --untracked-files=no)" ]; then
  echo "⚠ des modifications ne sont pas commitées : elles ne seront pas dans l'archive."
fi

rm -f "$OUT"
git archive --format=zip -o "$OUT" HEAD -- . \
  ':(exclude,icase)*.jpg' ':(exclude,icase)*.jpeg' ':(exclude,icase)*.png' \
  ':(exclude,icase)*.webp' ':(exclude,icase)*.gif' ':(exclude,icase)*.heic' \
  ':(exclude,icase)*.heif' ':(exclude,icase)*.avif' ':(exclude,icase)*.tif' \
  ':(exclude,icase)*.tiff' ':(exclude,icase)*.bmp' ':(exclude,icase)*.mp4' \
  ':(exclude,icase)*.mov' ':(exclude,icase)*.webm' ':(exclude,icase)*.m4v' \
  ':(exclude,icase)*.avi' ':(exclude)*.env' ':(exclude).env*'

echo "✔ $OUT créé ($(du -h "$OUT" | cut -f1)), commit $(git log --oneline -1 | cut -c1-60)"