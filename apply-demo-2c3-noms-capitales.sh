#!/usr/bin/env bash
# Démo 2c3 — noms en capitales, cause des photos illisibles
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"scripts/demo/export-demo-pack.mjs" 2>/dev/null | grep -qF "un nom de famille en capitales"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "Le décor de la médiathèque, sur les photos du paquet" "prisma/seed.sandbox.decor.mjs" 2>/dev/null || { echo "lancez d'abord apply-demo-2c2-mediatheque.sh"; exit 1; }
MODIFIED=("scripts/demo/export-demo-pack.mjs")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; echo "  ↩ fichiers restaurés"; }
if grep -qF "un nom de famille en capitales" "scripts/demo/export-demo-pack.mjs" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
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
sub('scripts/demo/export-demo-pack.mjs', 'ICBmb3IgKGNvbnN0IHRleHQgb2YgdGV4dHMpIHsKICAgIC8vIFVuIG1vdCBjb21wb3PDqSAowqsgSmVhbi1NYXJjIMK7KSByZXN0ZSB1biBzZXVsIG1vdC4KICAgIGZvciAoY29uc3QgbSBvZiB0ZXh0Lm1hdGNoQWxsKC8oPzwhW1xwe0x9XHB7Tn17LV0pXHB7THV9XHB7TGx9W1xwe0x9J+KAmV0qKD86LVxwe0x1fVxwe0xsfVtccHtMfSfigJldKikqKD86IFxwe0x1fVxwe0xsfVtccHtMfSfigJldKig/Oi1ccHtMdX1ccHtMbH1bXHB7TH0n4oCZXSopKil7MCwyfS9ndSkpIHsKICAgICAgY29uc3Qgd29yZHMgPSBtWzBdLnNwbGl0KCIgIikuZmlsdGVyKGlzTmFtZSk7CiAgICAgIGlmICh3b3Jkcy5sZW5ndGggPT09IDApIGNvbnRpbnVlOwogICAgICBjb25zdCBiZWZvcmUgPSB0ZXh0LnNsaWNlKDAsIG0uaW5kZXggPz8gMCk7CiAgICAgIGNvbnN0IHNlbnRlbmNlU3RhcnQgPSAvKF58Wy4hPzo7XVxzKnxcblxzKikkLy50ZXN0KGJlZm9yZSk7CiAgICAgIGlmICh3b3Jkcy5sZW5ndGggPT09IDEgJiYgc2VudGVuY2VTdGFydCkgY29udGludWU7Cg==',
    'ICBmb3IgKGNvbnN0IHRleHQgb2YgdGV4dHMpIHsKICAgIC8vIFVuIG1vdCBjb21wb3PDqSAowqsgSmVhbi1NYXJjIMK7KSByZXN0ZSB1biBzZXVsIG1vdC4KICAgIC8vIFVuIG1vdCA6IMKrIFBhdWwgwrssIMKrIEplYW4tTWFyYyDCuywgb3UgdW4gbm9tIGRlIGZhbWlsbGUgZW4gY2FwaXRhbGVzICjCqyBEVVJBTkQgwrspLgogICAgY29uc3Qgd29yZCA9ICIoPzpcXHB7THV9XFxwe0xsfVtcXHB7TH0n4oCZXSooPzotXFxwe0x1fVxccHtMbH1bXFxwe0x9J+KAmV0qKSp8XFxwe0x1fXsyLH0oPzotXFxwe0x1fXsyLH0pKikiOwogICAgZm9yIChjb25zdCBtIG9mIHRleHQubWF0Y2hBbGwobmV3IFJlZ0V4cChgKD88IVtcXHB7TH1cXHB7Tn17LV0pJHt3b3JkfSg/OiAke3dvcmR9KXswLDJ9KD8hW1xccHtMfVxccHtOfV0pYCwgImd1IikpKSB7CiAgICAgIGNvbnN0IGJlZm9yZSA9IHRleHQuc2xpY2UoMCwgbS5pbmRleCA/PyAwKTsKICAgICAgLy8gRGVzIGNhcGl0YWxlcyBzZXVsZXMgc29udCB1biBzaWdsZSAowqsgRkZLIMK7LCDCqyBCUEpFUFMgwrspIDsgw6AgY8O0dMOpIGQndW4gcHLDqW5vbSwgb3UgYXByw6hzIHVuCiAgICAgIC8vIHRpdHJlLCB1biBub20gZGUgZmFtaWxsZS4KICAgICAgY29uc3QgY2FwcyA9ICgvKiogQHR5cGUge3N0cmluZ30gKi8gdykgPT4gL15bXHB7THV9LV0rJC91LnRlc3Qodyk7CiAgICAgIGNvbnN0IG1peGVkID0gbVswXS5zcGxpdCgiICIpLnNvbWUoKHcpID0+ICFjYXBzKHcpKTsKICAgICAgY29uc3Qgd29yZHMgPSBtWzBdLnNwbGl0KCIgIikuZmlsdGVyKCh3KSA9PiBpc05hbWUodykgJiYgKCFjYXBzKHcpIHx8IG1peGVkIHx8IFRJVExFUy50ZXN0KGJlZm9yZSkpKTsKICAgICAgaWYgKHdvcmRzLmxlbmd0aCA9PT0gMCkgY29udGludWU7CiAgICAgIGNvbnN0IHNlbnRlbmNlU3RhcnQgPSAvKF58Wy4hPzo7XVxzKnxcblxzKikkLy50ZXN0KGJlZm9yZSk7CiAgICAgIGlmICh3b3Jkcy5sZW5ndGggPT09IDEgJiYgc2VudGVuY2VTdGFydCkgY29udGludWU7Cg==')
sub('scripts/demo/export-demo-pack.mjs', 'ICBjb25zdCB0YWtlbiA9IG5ldyBTZXQoKTsKICBsZXQgZmFpbGVkID0gMDsKICBsZXQgbiA9IDA7CiAgY29uc3QgbmV4dEZpbGUgPSAoKSA9PiBgcGhvdG8tJHtTdHJpbmcoKytuKS5wYWRTdGFydCg0LCAiMCIpfS5qcGdgOwo=',
    'ICBjb25zdCB0YWtlbiA9IG5ldyBTZXQoKTsKICBsZXQgZmFpbGVkID0gMDsKICAvKiogTGEgY2F1c2UgZHUgcHJlbWllciDDqWNoZWMgKGNvZGUgZCdlcnJldXIgc2V1bGVtZW50IDogcGFzIGRlIGNoZW1pbiwgcXVpIHBldXQgcG9ydGVyIHVuIG5vbSkuICovCiAgbGV0IGZpcnN0RXJyb3IgPSAiIjsKICBjb25zdCBmYWlsID0gKC8qKiBAdHlwZSB7dW5rbm93bn0gKi8gZXJyb3IpID0+IHsKICAgIGZhaWxlZCArPSAxOwogICAgaWYgKCFmaXJzdEVycm9yKSB7CiAgICAgIGNvbnN0IGUgPSAvKiogQHR5cGUge3sgbmFtZT86IHN0cmluZzsgY29kZT86IHN0cmluZzsgQ29kZT86IHN0cmluZzsgbWVzc2FnZT86IHN0cmluZyB9fSAqLyAoZXJyb3IpOwogICAgICBmaXJzdEVycm9yID0gZT8uQ29kZSA/PyBlPy5jb2RlID8/IGU/Lm5hbWUgPz8gImVycmV1ciI7CiAgICB9CiAgfTsKICBsZXQgbiA9IDA7CiAgY29uc3QgbmV4dEZpbGUgPSAoKSA9PiBgcGhvdG8tJHtTdHJpbmcoKytuKS5wYWRTdGFydCg0LCAiMCIpfS5qcGdgOwo=')
sub('scripts/demo/export-demo-pack.mjs', 'ICAgICAgcGhvdG9zLnB1c2goeyBmaWxlLCBwYXRoOiBwYWNrUGF0aCwgd2lkdGg6IGluZm8ud2lkdGgsIGhlaWdodDogaW5mby5oZWlnaHQgfSk7CiAgICAgIG1lZGlhUGF0aHMuc2V0KGFzc2V0LmlkLCBwYWNrUGF0aCk7CiAgICB9IGNhdGNoIHsKICAgICAgZmFpbGVkICs9IDE7CiAgICB9CiAgfQo=',
    'ICAgICAgcGhvdG9zLnB1c2goeyBmaWxlLCBwYXRoOiBwYWNrUGF0aCwgd2lkdGg6IGluZm8ud2lkdGgsIGhlaWdodDogaW5mby5oZWlnaHQgfSk7CiAgICAgIG1lZGlhUGF0aHMuc2V0KGFzc2V0LmlkLCBwYWNrUGF0aCk7CiAgICB9IGNhdGNoIChlcnJvcikgewogICAgICBmYWlsKGVycm9yKTsKICAgIH0KICB9Cg==')
sub('scripts/demo/export-demo-pack.mjs', 'ICAgICAgY29uc3QgcGVyc29uID0ga2V5T2YoInBlcnNvbiIsIHVzZXIuaWQpOwogICAgICBhdmF0YXJzLnB1c2goeyBwZXJzb24sIGZpbGUsIHBhdGg6IGpwZ1BhdGgoYGF2YXRhcnMveyR7cGVyc29ufX0vJHtwYXRoLnBvc2l4LmJhc2VuYW1lKGtleSl9YCwgdGFrZW4pIH0pOwogICAgfSBjYXRjaCB7CiAgICAgIGZhaWxlZCArPSAxOwogICAgfQogIH0K',
    'ICAgICAgY29uc3QgcGVyc29uID0ga2V5T2YoInBlcnNvbiIsIHVzZXIuaWQpOwogICAgICBhdmF0YXJzLnB1c2goeyBwZXJzb24sIGZpbGUsIHBhdGg6IGpwZ1BhdGgoYGF2YXRhcnMveyR7cGVyc29ufX0vJHtwYXRoLnBvc2l4LmJhc2VuYW1lKGtleSl9YCwgdGFrZW4pIH0pOwogICAgfSBjYXRjaCAoZXJyb3IpIHsKICAgICAgZmFpbChlcnJvcik7CiAgICB9CiAgfQo=')
sub('scripts/demo/export-demo-pack.mjs', 'ICAgICAgYCR7Ymlvcy5sZW5ndGh9IGJpb3MsICR7c3BhY2VzLmxlbmd0aH0gZXNwYWNlcyBkZSBncm91cGVgLAogICk7CiAgaWYgKGZhaWxlZCkgY29uc29sZS5sb2coYCAgICR7ZmFpbGVkfSBpbGxpc2libGVzIChvYmpldCBhYnNlbnQgZHUgc3RvY2thZ2UsIG91IGZpY2hpZXIgYWLDrm3DqSlgKTsKICBpZiAoc3VnZ2VzdGVkKSB7CiAgICBjb25zb2xlLmxvZyhgXG4gICAke3N1Z2dlc3RlZH0gbm9tcyByZXDDqXLDqXMgZGFucyBsZXMgYmlvcyBldCByZW1wbGFjw6lzIHBhciBkZXMgbm9tcyBmaWN0aWZzIDogJHtOQU1FU19GSUxFfS5gKTsK',
    'ICAgICAgYCR7Ymlvcy5sZW5ndGh9IGJpb3MsICR7c3BhY2VzLmxlbmd0aH0gZXNwYWNlcyBkZSBncm91cGVgLAogICk7CiAgaWYgKGZhaWxlZCkgewogICAgY29uc29sZS5sb2coYCAgICR7ZmFpbGVkfSBpbGxpc2libGVzIChvYmpldCBhYnNlbnQgZHUgc3RvY2thZ2UsIG91IGZpY2hpZXIgYWLDrm3DqSkgOyBwcmVtacOocmUgY2F1c2UgOiAke2ZpcnN0RXJyb3J9YCk7CiAgICBpZiAocGhvdG9zLmxlbmd0aCA9PT0gMCkgY29uc29sZS5sb2coIiAgIEF1Y3VuZSBwaG90byBsdWUgOiBsZSBzdG9ja2FnZSBkZSBkw6l2ZWxvcHBlbWVudCB0b3VybmUtdC1pbCAoZG9ja2VyIGNvbXBvc2UgLWYgZG9ja2VyLWNvbXBvc2UuZGV2LnltbCBwcykgPyIpOwogIH0KICBpZiAoc3VnZ2VzdGVkKSB7CiAgICBjb25zb2xlLmxvZyhgXG4gICAke3N1Z2dlc3RlZH0gbm9tcyByZXDDqXLDqXMgZGFucyBsZXMgYmlvcyBldCByZW1wbGFjw6lzIHBhciBkZXMgbm9tcyBmaWN0aWZzIDogJHtOQU1FU19GSUxFfS5gKTsK')
print("  édits ok (5 substitutions, 0 fichiers créés, 0 remplacés)")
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
demo:pack : repère les noms de famille en capitales à côté d'un prénom ou après un titre (les sigles restent) ; donne la cause du premier fichier illisible

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."