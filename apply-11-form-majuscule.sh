#!/usr/bin/env bash
# apply-11-form-majuscule.sh
# Le fichier est suivi par git sous le nom components/ui/form.tsx (minuscule), mais tous les imports
# écrivent #components/ui/Form.tsx. Sur le Mac (disque insensible à la casse) ça passe ; sous Linux
# (serveur, Docker, CI), le module est introuvable et la construction échoue.
# On renomme le fichier dans git en Form.tsx, comme les autres composants (Button.tsx, Label.tsx…).
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

D=apps/web/src/components/ui
if ! git ls-files "$D" | grep -qx "$D/form.tsx"; then echo "✔ déjà appliqué (git suit Form.tsx)"; exit 0; fi

# En deux temps : un renommage qui ne change que la casse n'est pas fiable sur un disque
# insensible à la casse.
git mv -f "$D/form.tsx" "$D/form-renommage.tsx"
git mv -f "$D/form-renommage.tsx" "$D/Form.tsx"
git ls-files "$D" | grep -qx "$D/Form.tsx"
echo "✔ git suit désormais $D/Form.tsx"

if [ -n "${AKFC_APPLY_ONLY:-}" ]; then echo "AKFC_APPLY_ONLY : pas de vérification ni de commit"; exit 0; fi

pnpm check

git add -A
git commit -q -F - <<'MSG'
UI : form.tsx renommé Form.tsx, comme ses imports (casse cassée sous Linux)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "✔ commit : $(git log --oneline -1)"