#!/usr/bin/env bash
# CI — les tests e2e trouvent next
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"playwright.config.ts" 2>/dev/null | grep -qF "que le PATH de la racine ne contient pas"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "sous lesquelles le site range les disciplines" "prisma/seed.sandbox.pack.mjs" 2>/dev/null || { echo "lancez d'abord apply-demo-2d1-site-vitrine.sh"; exit 1; }
MODIFIED=("playwright.config.ts")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; echo "  ↩ fichiers restaurés"; }
if grep -qF "que le PATH de la racine ne contient pas" "playwright.config.ts" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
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
sub('playwright.config.ts', 'ICogw6ljb3V0ZSBzdXIgbGUgcG9ydCAzMTAwIDogZWxsZSBuZSBnw6puZSBwYXMgYHBucG0gZGV2YCwgcXVpIGdhcmRlIC5uZXh0IGV0IGxlIHBvcnQgMzAwMC4KICovCmNvbnN0IGJ1aWxkID0gcHJvY2Vzcy5lbnYuRTJFX05PX0JVSUxEID09PSAiMSIgPyAiIiA6ICJuZXh0IGJ1aWxkIC0td2VicGFjayAmJiAiOwoKZXhwb3J0IGRlZmF1bHQgZGVmaW5lQ29uZmlnKHsK',
    'ICogw6ljb3V0ZSBzdXIgbGUgcG9ydCAzMTAwIDogZWxsZSBuZSBnw6puZSBwYXMgYHBucG0gZGV2YCwgcXVpIGdhcmRlIC5uZXh0IGV0IGxlIHBvcnQgMzAwMC4KICovCi8vIGBwbnBtIGV4ZWNgIDogbGUgYmluYWlyZSBuZXh0IGVzdCBjZWx1aSBkJ2FwcHMvd2ViLCBxdWUgbGUgUEFUSCBkZSBsYSByYWNpbmUgbmUgY29udGllbnQgcGFzIChsYSBDSSkuCmNvbnN0IGJ1aWxkID0gcHJvY2Vzcy5lbnYuRTJFX05PX0JVSUxEID09PSAiMSIgPyAiIiA6ICJwbnBtIGV4ZWMgbmV4dCBidWlsZCAtLXdlYnBhY2sgJiYgIjsKCmV4cG9ydCBkZWZhdWx0IGRlZmluZUNvbmZpZyh7Cg==')
sub('playwright.config.ts', 'ICBwcm9qZWN0czogW3sgbmFtZTogImNocm9taXVtIiwgdXNlOiB7IC4uLmRldmljZXNbIkRlc2t0b3AgQ2hyb21lIl0sIHZpZXdwb3J0OiB7IHdpZHRoOiAxNDQwLCBoZWlnaHQ6IDkwMCB9IH0gfV0sCiAgd2ViU2VydmVyOiB7CiAgICBjb21tYW5kOiBgJHtidWlsZH1uZXh0IHN0YXJ0IC0tcG9ydCAke0UyRV9QT1JUfWAsCiAgICBjd2Q6ICJhcHBzL3dlYiIsCiAgICB1cmw6IEUyRV9CQVNFX1VSTCwK',
    'ICBwcm9qZWN0czogW3sgbmFtZTogImNocm9taXVtIiwgdXNlOiB7IC4uLmRldmljZXNbIkRlc2t0b3AgQ2hyb21lIl0sIHZpZXdwb3J0OiB7IHdpZHRoOiAxNDQwLCBoZWlnaHQ6IDkwMCB9IH0gfV0sCiAgd2ViU2VydmVyOiB7CiAgICBjb21tYW5kOiBgJHtidWlsZH1wbnBtIGV4ZWMgbmV4dCBzdGFydCAtLXBvcnQgJHtFMkVfUE9SVH1gLAogICAgY3dkOiAiYXBwcy93ZWIiLAogICAgdXJsOiBFMkVfQkFTRV9VUkwsCg==')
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
e2e : next lancé par pnpm exec, depuis apps/web (le PATH de la racine, en CI, ne le contient pas)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."