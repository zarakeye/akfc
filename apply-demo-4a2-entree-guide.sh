#!/usr/bin/env bash
# Démo 4a2 — Entrée ne valide une étape qu'en tuto guidé
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"apps/web/src/features/tours/TourOverlay.tsx" 2>/dev/null | grep -qF "Hors tuto guidé, Entrée ne fait rien"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "il ne clique ni ne valide jamais" "apps/web/src/features/tours/TourOverlay.tsx" 2>/dev/null || { echo "lancez d'abord apply-demo-4a-tuto-guide.sh"; exit 1; }
MODIFIED=("apps/web/src/features/tours/TourOverlay.tsx")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; echo "  ↩ fichiers restaurés"; }
if grep -qF "Hors tuto guidé, Entrée ne fait rien" "apps/web/src/features/tours/TourOverlay.tsx" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
if ! git diff --quiet HEAD -- "${MODIFIED[@]}" 2>/dev/null; then echo "❌ modifications non commitées dans des fichiers que ce script modifie (rien n'a été touché) :"; git diff --name-only HEAD -- "${MODIFIED[@]}" | head -5; exit 1; fi
trap 'restore' ERR


python3 - <<'PY'
import base64
spec_skip_done = False
def sub(path, old, new):
    old, new = base64.b64decode(old).decode(), base64.b64decode(new).decode()
    s = open(path, encoding="utf-8").read()
    if s.count(old) == 0 and s.count(new) == 1 and spec_skip_done: return  # déjà fait par un script précédent
    assert s.count(old) == 1, (path, old[:80], s.count(old))
    open(path, "w", encoding="utf-8").write(s.replace(old, new))
sub('apps/web/src/features/tours/TourOverlay.tsx', 'ICAgIGNvbnN0IG9uS2V5ID0gKGU6IEtleWJvYXJkRXZlbnQpID0+IHsKICAgICAgaWYgKGUua2V5ID09PSAiRXNjYXBlIikgdG91clN0b3JlLnN0b3AoKTsKICAgICAgLy8gRW50csOpZSBkYW5zIGxlIGNoYW1wIGQndW5lIMOpdGFwZSDCqyBpbnB1dCDCuyA6IHZhbGlkZSBsJ8OpdGFwZSAoZXQgamFtYWlzIGxlIGZvcm11bGFpcmUpLgogICAgICBpZiAoZS5rZXkgPT09ICJFbnRlciIgJiYgIWV4cGxhaW5zICYmIGZpbmRUYXJnZXQoc3RlcC50YXJnZXQpPy5jb250YWlucyhlLnRhcmdldCBhcyBOb2RlIHwgbnVsbCkpIHsKICAgICAgICBjb25zdCBmaWVsZCA9IGUudGFyZ2V0OwogICAgICAgIGlmIChmaWVsZCBpbnN0YW5jZW9mIEhUTUxJbnB1dEVsZW1lbnQgJiYgaW5wdXRPa1JlZi5jdXJyZW50KSB7Cg==',
    'ICAgIGNvbnN0IG9uS2V5ID0gKGU6IEtleWJvYXJkRXZlbnQpID0+IHsKICAgICAgaWYgKGUua2V5ID09PSAiRXNjYXBlIikgdG91clN0b3JlLnN0b3AoKTsKICAgICAgLy8gVHV0byBndWlkw6kgOiBFbnRyw6llIGRhbnMgbGUgY2hhbXAgZCd1bmUgw6l0YXBlIMKrIGlucHV0IMK7IHZhbGlkZSBsJ8OpdGFwZSAoamFtYWlzIGxlCiAgICAgIC8vIGZvcm11bGFpcmUpLiBIb3JzIHR1dG8gZ3VpZMOpLCBFbnRyw6llIG5lIGZhaXQgcmllbiA6IG9uIHBhc3NlIHBhciDCqyBTdWl2YW50IMK7LgogICAgICBpZiAoY3Vyc29yICYmIGUua2V5ID09PSAiRW50ZXIiICYmICFleHBsYWlucyAmJiBmaW5kVGFyZ2V0KHN0ZXAudGFyZ2V0KT8uY29udGFpbnMoZS50YXJnZXQgYXMgTm9kZSB8IG51bGwpKSB7CiAgICAgICAgY29uc3QgZmllbGQgPSBlLnRhcmdldDsKICAgICAgICBpZiAoZmllbGQgaW5zdGFuY2VvZiBIVE1MSW5wdXRFbGVtZW50ICYmIGlucHV0T2tSZWYuY3VycmVudCkgewo=')
sub('apps/web/src/features/tours/TourOverlay.tsx', 'ICAgICAgZG9jdW1lbnQucmVtb3ZlRXZlbnRMaXN0ZW5lcigiZm9jdXNpbiIsIG9uRm9jdXMpOwogICAgfTsKICB9LCBbc3RlcC50YXJnZXQsIGV4cGxhaW5zLCBpbmRleF0pOwoKICAvLyBBdWN1biBmb3JtdWxhaXJlIG5lIHBhcnQgcGVuZGFudCB1bmUgw6l0YXBlIHF1aSBuJ2F0dGVuZCBuaSBjbGljIG5pIHBhZ2UgOiBFbnRyw6llIGRhbnMgdW4gY2hhbXAK',
    'ICAgICAgZG9jdW1lbnQucmVtb3ZlRXZlbnRMaXN0ZW5lcigiZm9jdXNpbiIsIG9uRm9jdXMpOwogICAgfTsKICB9LCBbc3RlcC50YXJnZXQsIGV4cGxhaW5zLCBpbmRleCwgY3Vyc29yXSk7CgogIC8vIEF1Y3VuIGZvcm11bGFpcmUgbmUgcGFydCBwZW5kYW50IHVuZSDDqXRhcGUgcXVpIG4nYXR0ZW5kIG5pIGNsaWMgbmkgcGFnZSA6IEVudHLDqWUgZGFucyB1biBjaGFtcAo=')
print("  édits ok (2 substitutions, 0 fichiers créés, 0 remplacés)")
PY
trap - ERR

[ "${AKFC_APPLY_ONLY:-0}" = "1" ] && { echo "Appliqué (sans vérification ni commit)."; exit 0; }
node scripts/build-procedure-map.mjs --write >/dev/null 2>&1 || { echo "❌ carte des procédures : échec"; restore; exit 1; }
echo "== pnpm check =="
if pgrep -f "next dev" >/dev/null 2>&1; then
  echo "  (pnpm dev tourne : vérification sans effacer .next)"
  CHECK="node scripts/check-next-conventions.mjs && node scripts/check-tour-targets.mjs && node scripts/check-doc-entities.mjs && node scripts/check-doc-snippets.mjs && node scripts/check-doc-components.mjs && node scripts/check-doc-installs.mjs && pnpm typecheck && pnpm lint"
else
  CHECK="pnpm check"
fi
if ! bash -c "$CHECK" > /tmp/akfc_tc.log 2>&1; then
  echo "❌ check ÉCHOUÉ :"
  grep -nE "error TS|✗ |ERR_|Error:|EACCES|Permission denied" /tmp/akfc_tc.log | head -12
  echo "  … fin du journal :"; grep -v '^[[:space:]]*$' /tmp/akfc_tc.log | tail -15
  restore; exit 1
fi
echo "  ✅ check OK"
git add -- "${MODIFIED[@]}" "${CREATED[@]}" apps/web/src/features/docs/entities/procedureMap.generated.json
git commit -F - >/tmp/c.log 2>&1 <<'MSG' && echo "✅ commit $(git rev-parse --short HEAD)" || { echo "commit KO"; tail -3 /tmp/c.log; }
Tutos : Entrée valide une étape seulement en tuto guidé ; les tutos du site restent sur « Suivant » (tutos-parcours e2e)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."