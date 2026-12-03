#!/usr/bin/env bash
# E2E — le test de l'avatar attend la fin du chargement
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"e2e/avatar-sans-clignoter.spec.ts" 2>/dev/null | grep -qF "Premier test de la suite en CI"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "un tuto d'administration lancé en visiteur" "apps/web/src/features/demo/DemoTours.tsx" 2>/dev/null || { echo "lancez d'abord apply-demo-4a4-compte-du-tuto.sh"; exit 1; }
MODIFIED=("e2e/avatar-sans-clignoter.spec.ts")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; echo "  ↩ fichiers restaurés"; }
if grep -qF "Premier test de la suite en CI" "e2e/avatar-sans-clignoter.spec.ts" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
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
sub('e2e/avatar-sans-clignoter.spec.ts', 'ICB9KTsKICBhd2FpdCBwYWdlLmdvdG8oIi9wcm9maWwvZWRpdCIpOwoKICBjb25zdCBiYXNlNjQgPSBhd2FpdCBwYWdlLmV2YWx1YXRlKGFzeW5jICgpID0+IHsK',
    'ICB9KTsKICBhd2FpdCBwYWdlLmdvdG8oIi9wcm9maWwvZWRpdCIpOwogIC8vIFByZW1pZXIgdGVzdCBkZSBsYSBzdWl0ZSBlbiBDSSA6IGxlIHNlcnZldXIgZXN0IGVuY29yZSBmcm9pZCwgZXQgdW4gZmljaGllciBwb3PDqSBhdmFudCBxdWUKICAvLyBSZWFjdCBhaXQgYnJhbmNow6kgbGUgY2hhbXAgbidvdXZyZSByaWVuLiBPbiBhdHRlbmQgcXVlIGxhIHBhZ2UgYWl0IGZpbmkgZGUgY2hhcmdlci4KICBhd2FpdCBwYWdlLndhaXRGb3JMb2FkU3RhdGUoIm5ldHdvcmtpZGxlIik7CgogIGNvbnN0IGJhc2U2NCA9IGF3YWl0IHBhZ2UuZXZhbHVhdGUoYXN5bmMgKCkgPT4gewo=')
print("  édits ok (1 substitutions, 0 fichiers créés, 0 remplacés)")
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
e2e avatar : attendre la fin du chargement avant de poser le fichier (premier test de la suite, serveur froid en CI)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."