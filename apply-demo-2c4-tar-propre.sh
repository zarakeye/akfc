#!/usr/bin/env bash
# Démo 2c4 — paquet sans attributs macOS
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"prisma/seed.sandbox.pack.mjs" 2>/dev/null | grep -qF "on les ignore sans le dire"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "un nom de famille en capitales" "scripts/demo/export-demo-pack.mjs" 2>/dev/null || { echo "lancez d'abord apply-demo-2c3-noms-capitales.sh"; exit 1; }
MODIFIED=("prisma/seed.sandbox.pack.mjs" "scripts/demo/export-demo-pack.mjs")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; echo "  ↩ fichiers restaurés"; }
if grep -qF "on les ignore sans le dire" "prisma/seed.sandbox.pack.mjs" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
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
sub('prisma/seed.sandbox.pack.mjs', 'ICB9CiAgaWYgKCFhcmNoaXZlKSByZXR1cm4gbnVsbDsKICBleGVjRmlsZVN5bmMoInRhciIsIFsiLXh6ZiIsIGFyY2hpdmUsICItQyIsIGRpcl0pOwogIHJldHVybiBkaXI7Cn0K',
    'ICB9CiAgaWYgKCFhcmNoaXZlKSByZXR1cm4gbnVsbDsKICAvLyBVbiBwYXF1ZXQgZmFpdCBzdXIgdW4gTWFjIHBldXQgcG9ydGVyIGRlcyBhdHRyaWJ1dHMgcHJvcHJlcyDDoCBtYWNPUyA6IG9uIGxlcyBpZ25vcmUgc2FucyBsZSBkaXJlLgogIGV4ZWNGaWxlU3luYygidGFyIiwgWyItLXdhcm5pbmc9bm8tdW5rbm93bi1rZXl3b3JkIiwgIi14emYiLCBhcmNoaXZlLCAiLUMiLCBkaXJdKTsKICByZXR1cm4gZGlyOwp9Cg==')
sub('scripts/demo/export-demo-pack.mjs', 'ICApOwogIG1rZGlyU3luYyhwYXRoLmRpcm5hbWUoT1VUX0ZJTEUpLCB7IHJlY3Vyc2l2ZTogdHJ1ZSB9KTsKICBleGVjRmlsZVN5bmMoInRhciIsIFsiLWN6ZiIsIE9VVF9GSUxFLCAiLUMiLCBPVVRfRElSLCAiLiJdKTsKICBybVN5bmMoT1VUX0RJUiwgeyByZWN1cnNpdmU6IHRydWUsIGZvcmNlOiB0cnVlIH0pOwoK',
    'ICApOwogIG1rZGlyU3luYyhwYXRoLmRpcm5hbWUoT1VUX0ZJTEUpLCB7IHJlY3Vyc2l2ZTogdHJ1ZSB9KTsKICAvLyBTYW5zIGxlcyBhdHRyaWJ1dHMgw6l0ZW5kdXMgZHUgTWFjIChjb20uYXBwbGUucHJvdmVuYW5jZeKApikgbmkgc2VzIGZpY2hpZXJzIMKrIC5fIMK7IDogbGUgdGFyIGR1CiAgLy8gc2VlZGVyIChMaW51eCkgbGVzIHNpZ25hbGVyYWl0IHVuIHBhciB1bi4KICBleGVjRmlsZVN5bmMoInRhciIsIFsiLS1uby14YXR0cnMiLCAiLWN6ZiIsIE9VVF9GSUxFLCAiLUMiLCBPVVRfRElSLCAiLiJdLCB7CiAgICBlbnY6IHsgLi4ucHJvY2Vzcy5lbnYsIENPUFlGSUxFX0RJU0FCTEU6ICIxIiB9LAogIH0pOwogIHJtU3luYyhPVVRfRElSLCB7IHJlY3Vyc2l2ZTogdHJ1ZSwgZm9yY2U6IHRydWUgfSk7Cgo=')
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
demo:pack : archive sans attributs étendus ni fichiers ._ du Mac ; le seeder ignore ceux d'un ancien paquet sans les signaler

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."