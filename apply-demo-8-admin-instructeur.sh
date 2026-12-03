#!/usr/bin/env bash
# Démo — l'admin est un instructeur
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"prisma/seed.sandbox.pack.mjs" 2>/dev/null | grep -qF "const adminPersonKey"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "motion-safe:animate-demo-float" "apps/web/src/features/demo/DemoPanel.tsx" 2>/dev/null || { echo "lancez d'abord apply-demo-7-noms-et-pastille.sh"; exit 1; }
MODIFIED=("prisma/seed.sandbox.pack.mjs" "prisma/seed.sandbox.mjs")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; rmdir -p "apps/web/content/docs/dev/actualites" 2>/dev/null || true; echo "  ↩ fichiers restaurés"; }
if grep -qF "const adminPersonKey" "prisma/seed.sandbox.pack.mjs" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
if [ ${#MODIFIED[@]} -gt 0 ] && ! git diff --quiet HEAD -- "${MODIFIED[@]}" 2>/dev/null; then echo "❌ modifications non commitées dans des fichiers que ce script modifie (rien n'a été touché) :"; git diff --name-only HEAD -- "${MODIFIED[@]}" | head -5; exit 1; fi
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
sub('prisma/seed.sandbox.pack.mjs', 'CiAgICAvLyAyLiBMZXMgcGVyc29ubmVzIGZpY3RpdmVzLiBVbiBpbnN0cnVjdGV1ciBlc3QgYWRtaW5pc3RyYXRldXIsIGNvbW1lIGF1IGNsdWIgOiBzYSBiaW8gcGV1dAogICAgLy8gbW9udHJlciBkZXMgcGhvdG9zIGRlIGxhIGJpYmxpb3Row6hxdWUuCiAgICAvKiogQHR5cGUge01hcDxzdHJpbmcsIHsgaWQ6IHN0cmluZzsgZmlyc3ROYW1lOiBzdHJpbmc7IGxhc3ROYW1lOiBzdHJpbmc7IHBzZXVkbzogc3RyaW5nIHwgbnVsbDsgc3BhY2U6IHN0cmluZyB9Pn0gKi8KICAgIGNvbnN0IHBlcnNvbnMgPSBuZXcgTWFwKCk7Cg==',
    'CiAgICAvLyAyLiBMZXMgcGVyc29ubmVzIGZpY3RpdmVzLiBVbiBpbnN0cnVjdGV1ciBlc3QgYWRtaW5pc3RyYXRldXIsIGNvbW1lIGF1IGNsdWIgOiBzYSBiaW8gcGV1dAogICAgLy8gbW9udHJlciBkZXMgcGhvdG9zIGRlIGxhIGJpYmxpb3Row6hxdWUuIExlIHByZW1pZXIgaW5zdHJ1Y3RldXIgRVNUIGxlIGNvbXB0ZSBhZG1pbiBkZSBsYSBkw6ltbwogICAgLy8gKGFkbWluQOKApikgOiBjb21tZSBhdSBjbHViLCBjZWx1aSBxdWkgYWRtaW5pc3RyZSBsZSBzaXRlIGVzdCB1biBpbnN0cnVjdGV1ciwgYXZlYyBzZXMgY291cnMsCiAgICAvLyBzYSBiaW8gZXQgc29uIGF2YXRhci4gTGVzIGF1dHJlcyBvbnQgbGV1ciBwcm9wcmUgY29tcHRlLgogICAgY29uc3QgYWRtaW5QZXJzb25LZXkgPSBtYW5pZmVzdC5wZXJzb25zLmZpbmQoKHApID0+IHAuaW5zdHJ1Y3Rvcik/LmtleSA/PyBudWxsOwogICAgLyoqIEB0eXBlIHtNYXA8c3RyaW5nLCB7IGlkOiBzdHJpbmc7IGZpcnN0TmFtZTogc3RyaW5nOyBsYXN0TmFtZTogc3RyaW5nOyBwc2V1ZG86IHN0cmluZyB8IG51bGw7IHNwYWNlOiBzdHJpbmcgfT59ICovCiAgICBjb25zdCBwZXJzb25zID0gbmV3IE1hcCgpOwo=')
sub('prisma/seed.sandbox.pack.mjs', 'ICAgICAgY29uc3QgcHNldWRvID0gcC5pbnN0cnVjdG9yID8gZmlyc3ROYW1lIDogbnVsbDsKICAgICAgY29uc3QgZW1haWwgPSBgJHtzbHVnKGZpcnN0TmFtZSl9LiR7c2x1ZyhsYXN0TmFtZSl9QCR7RU1BSUxfRE9NQUlOfWA7CiAgICAgIGNvbnN0IHVzZXIgPSBhd2FpdCBwcmlzbWEudXNlci51cHNlcnQoewogICAgICAgIHdoZXJlOiB7IGVtYWlsIH0sCiAgICAgICAgdXBkYXRlOiB7IGZpcnN0TmFtZSwgbGFzdE5hbWUsIHBzZXVkbyB9LAo=',
    'ICAgICAgY29uc3QgcHNldWRvID0gcC5pbnN0cnVjdG9yID8gZmlyc3ROYW1lIDogbnVsbDsKICAgICAgY29uc3QgZW1haWwgPSBgJHtzbHVnKGZpcnN0TmFtZSl9LiR7c2x1ZyhsYXN0TmFtZSl9QCR7RU1BSUxfRE9NQUlOfWA7CiAgICAgIGNvbnN0IHVzZXIgPSBwLmtleSA9PT0gYWRtaW5QZXJzb25LZXkKICAgICAgICA/IGF3YWl0IHByaXNtYS51c2VyLnVwZGF0ZSh7IHdoZXJlOiB7IGlkOiBhZG1pbklkIH0sIGRhdGE6IHsgZmlyc3ROYW1lLCBsYXN0TmFtZSwgcHNldWRvIH0sIHNlbGVjdDogeyBpZDogdHJ1ZSB9IH0pCiAgICAgICAgOiBhd2FpdCBwcmlzbWEudXNlci51cHNlcnQoewogICAgICAgIHdoZXJlOiB7IGVtYWlsIH0sCiAgICAgICAgdXBkYXRlOiB7IGZpcnN0TmFtZSwgbGFzdE5hbWUsIHBzZXVkbyB9LAo=')
sub('prisma/seed.sandbox.mjs', 'Ly8gY2x1YiAoYXVjdW4gbmUgY29ycmVzcG9uZCDDoCB1biBtZW1icmUgcsOpZWwpLiBMYSBwYXN0aWxsZSBkdSBwYW5uZWF1IGRlIGxhIGTDqW1vIGRpdCwgZWxsZSwgcXVlbAovLyB0eXBlIGRlIHNlc3Npb24gZXN0IG91dmVydGUuIEVuIGTDqXZlbG9wcGVtZW50LCBsZXMgbm9tcyByZXN0ZW50IGNldXggcXVpIGRpc2VudCBsZSByw7RsZS4KY29uc3QgTkFNRVMgPSBJTl9TQU5EQk9YCiAgPyB7Cg==',
    'Ly8gY2x1YiAoYXVjdW4gbmUgY29ycmVzcG9uZCDDoCB1biBtZW1icmUgcsOpZWwpLiBMYSBwYXN0aWxsZSBkdSBwYW5uZWF1IGRlIGxhIGTDqW1vIGRpdCwgZWxsZSwgcXVlbAovLyB0eXBlIGRlIHNlc3Npb24gZXN0IG91dmVydGUuIEVuIGTDqXZlbG9wcGVtZW50LCBsZXMgbm9tcyByZXN0ZW50IGNldXggcXVpIGRpc2VudCBsZSByw7RsZS4KLy8gQXZlYyBsZSBwYXF1ZXQgZGUgZMOpbW8sIGwnYWRtaW4gcHJlbmQgbCdpZGVudGl0w6kgZHUgcHJlbWllciBpbnN0cnVjdGV1ciAoc2VlZC5zYW5kYm94LnBhY2subWpzKSA6Ci8vIGxlIG5vbSBjaS1kZXNzb3VzIG5lIHNlcnQgcXVlIGRhbnMgdW5lIHNhbmRib3ggc2FucyBwYXF1ZXQsIG/DuSBsJ2FkbWluIGRvbm5lIGTDqWrDoCB0b3VzIGxlcyBjb3Vycy4KY29uc3QgTkFNRVMgPSBJTl9TQU5EQk9YCiAgPyB7Cg==')
print("  édits ok (3 substitutions, 0 fichiers créés, 0 remplacés)")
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
Démo (sandbox) : avec le paquet de démo, le compte admin prend l'identité du premier instructeur fictif (nom, pseudo, cours, bio, avatar), comme au club ; sans paquet, il garde un nom inventé et donne déjà tous les cours

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."