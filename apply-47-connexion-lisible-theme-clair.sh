#!/usr/bin/env bash
# apply-47-connexion-lisible-theme-clair.sh
# Thème clair : dans le bandeau, noir quel que soit le thème, le formulaire de connexion gardait les
# couleurs du thème clair. « Mot de passe oublié ? » était en bleu foncé sur noir (contraste 3,07
# pour 4,5 demandés par le WCAG AA), « Se souvenir de mon adresse » à 4,34. Il prend maintenant
# toujours les couleurs du thème sombre, sur ordinateur comme dans le menu du téléphone.
#
# À lancer dans le repo AKFC sur le Mac, après « git pull ».
# AKFC_APPLY_ONLY=1 : modification du code seulement, ni check, ni commit.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

FILE=apps/web/src/features/app-shell/Header.tsx
[ -f "$FILE" ] || { echo "✖ à lancer dans le repo AKFC"; exit 1; }
if grep -q 'HeaderLoginForm' "$FILE"; then echo "✔ déjà appliqué"; exit 0; fi
pending=$(git status --porcelain --untracked-files=no | wc -l | tr -d ' ')
[ "$pending" = 0 ] || { echo "✖ $pending fichier(s) suivi(s) modifié(s) : committe-les ou annule-les d'abord"; exit 1; }

restore() { trap - ERR; git checkout -q -- "$FILE"; echo "↩ modification retirée"; }
trap 'restore' ERR

python3 - "$FILE" <<'PY'
import re, sys
path = sys.argv[1]
s = open(path, encoding="utf-8").read()
for old, new in [(": <LoginForm compact />", ": <HeaderLoginForm compact />"), (": <LoginForm />", ": <HeaderLoginForm />")]:
    assert s.count(old) == 1, old
    s = s.replace(old, new)
s = s.rstrip("\n") + '''

/** Le bandeau est noir dans les deux thèmes : son formulaire garde donc toujours les couleurs sombres. */
function HeaderLoginForm({ compact }: { compact?: boolean }) {
  return (
    <div className="dark text-foreground">
      <LoginForm compact={compact} />
    </div>
  );
}
'''
open(path, "w", encoding="utf-8").write(s)
PY
echo "✔ $FILE"
if [ -n "${AKFC_APPLY_ONLY:-}" ]; then echo "AKFC_APPLY_ONLY : ni check, ni commit"; exit 0; fi

pnpm check
trap - ERR
git add -- "$FILE"
git commit -q -F - <<'MSG'
Thème clair : formulaire de connexion du bandeau à nouveau lisible

Co-Authored-By: Claude Opus 5.6 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"
echo "  ensuite : git push"