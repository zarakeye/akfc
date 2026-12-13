#!/usr/bin/env bash
# apply-formulaires-9-commentaire-fin-debut.sh
# Commentaire de endAfterBegin : expliquer pourquoi une heure absente renvoie true.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"
F=packages/contracts/src/courses/course.schema.ts

if grep -q 'Règle « la fin suit le début »' "$F"; then echo "✔ déjà appliqué"; exit 0; fi
if [ -z "${AKFC_APPLY_ONLY:-}" ] && [ -n "$(git status --porcelain)" ]; then
  echo "✖ des modifications non commitées sont présentes : commite ou mets-les de côté d'abord"; exit 1
fi
trap 'git checkout -- "$F"; echo "↩ fichier restauré"' ERR

python3 - "$F" <<'PY'
import sys
from pathlib import Path
p = Path(sys.argv[1]); s = p.read_text()
a = '/** « La fin suit le début », tolérante aux heures absentes (mise à jour partielle). */\n'
b = '''/**
 * Règle « la fin suit le début ».
 *
 * - À la création, les deux heures sont toujours présentes : la fonction les compare.
 * - À la modification, on n'envoie que ce qui change. Si une seule heure est fournie, l'autre est
 *   en base : le schéma ne peut pas comparer. Il renvoie alors `true`, qui veut dire « pas
 *   d'objection », pas « règle respectée ». La procédure `course.update` relit l'heure manquante
 *   en base et vérifie la combinaison qui sera réellement enregistrée.
 */
'''
assert s.count(a) == 1, "ancre introuvable : rien n'est modifié"
p.write_text(s.replace(a, b))
print("✔ commentaire remplacé")
PY

trap - ERR
if [ -n "${AKFC_APPLY_ONLY:-}" ]; then echo "AKFC_APPLY_ONLY : pas de vérification ni de commit"; exit 0; fi

trap 'git checkout -- "$F"; echo "↩ fichier restauré"' ERR
pnpm typecheck
trap - ERR

git add -A
git commit -q -F - <<'MSG'
Contrats : commentaire de endAfterBegin explicite sur les heures absentes

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "✔ commit : $(git log --oneline -1)"