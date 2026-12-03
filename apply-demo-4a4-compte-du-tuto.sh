#!/usr/bin/env bash
# Démo 4a4 — ▶ Guidé se connecte d'abord au bon compte
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"apps/web/src/features/demo/DemoTours.tsx" 2>/dev/null | grep -qF "un tuto d'administration lancé en visiteur"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "un tuto guidé le replie au démarrage" "apps/web/src/features/demo/demoPanelOpen.ts" 2>/dev/null || { echo "lancez d'abord apply-demo-4a3-precedent.sh"; exit 1; }
MODIFIED=("apps/web/src/features/demo/DemoTours.tsx")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; echo "  ↩ fichiers restaurés"; }
if grep -qF "un tuto d'administration lancé en visiteur" "apps/web/src/features/demo/DemoTours.tsx" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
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
sub('apps/web/src/features/demo/DemoTours.tsx', 'aW1wb3J0IHsgREVNT19UT1VSUywgdHlwZSBEZW1vVG91ciB9IGZyb20gIiNmZWF0dXJlcy9kZW1vL2RlbW9Ub3Vycy50cyI7CmltcG9ydCB7IHdyaXRlT3BlbiB9IGZyb20gIiNmZWF0dXJlcy9kZW1vL2RlbW9QYW5lbE9wZW4udHMiOwppbXBvcnQgeyBnZXRUb3VyIH0gZnJvbSAiI2ZlYXR1cmVzL3RvdXJzL3RvdXIucmVnaXN0cnkudHMiOwppbXBvcnQgeyB0b3VyU3RvcmUgfSBmcm9tICIjZmVhdHVyZXMvdG91cnMvdG91ci5zdG9yZS50cyI7Cg==',
    'aW1wb3J0IHsgREVNT19UT1VSUywgdHlwZSBEZW1vVG91ciB9IGZyb20gIiNmZWF0dXJlcy9kZW1vL2RlbW9Ub3Vycy50cyI7CmltcG9ydCB7IHdyaXRlT3BlbiB9IGZyb20gIiNmZWF0dXJlcy9kZW1vL2RlbW9QYW5lbE9wZW4udHMiOwppbXBvcnQgeyBzd2l0Y2hEZW1vQWNjb3VudEFjdGlvbiB9IGZyb20gIiNmZWF0dXJlcy9kZW1vL3N3aXRjaERlbW9BY2NvdW50LmFjdGlvbi50cyI7CmltcG9ydCB7IGdldFRvdXIgfSBmcm9tICIjZmVhdHVyZXMvdG91cnMvdG91ci5yZWdpc3RyeS50cyI7CmltcG9ydCB7IHRvdXJTdG9yZSB9IGZyb20gIiNmZWF0dXJlcy90b3Vycy90b3VyLnN0b3JlLnRzIjsK')
sub('apps/web/src/features/demo/DemoTours.tsx', 'ICBjb25zdCByb3V0ZXIgPSB1c2VSb3V0ZXIoKTsKICAvLyBVbiB0dXRvIGd1aWTDqSA6IGxlIGN1cnNldXIgdmEgZGUgY2libGUgZW4gY2libGUsIGxhIGJ1bGxlIGRpdCBxdW9pIGZhaXJlLCBsZSB2aXNpdGV1ciBhZ2l0LgogIGNvbnN0IGd1aWRlID0gKGlkOiBzdHJpbmcpOiB2b2lkID0+IHsKICAgIGNvbnN0IHQgPSBnZXRUb3VyKGlkKTsKICAgIGlmICghdCkgcmV0dXJuOwogICAgLy8gTGUgcGFubmVhdSBzZSByZXBsaWUgOiBpbCBuZSBkb2l0IHJpZW4gY2FjaGVyIGRlIGxhIHBhZ2UgcXVlIGxlIHR1dG8gZmFpdCBwYXJjb3VyaXIuCiAgICB3cml0ZU9wZW4oZmFsc2UpOwogICAgdG91clN0b3JlLnN0YXJ0KHQuaWQsIHsgY3Vyc29yOiB0cnVlIH0pOwogICAgcm91dGVyLnB1c2godC5zdGFydFJvdXRlKTsKICB9OwogIHJldHVybiAoCg==',
    'ICBjb25zdCByb3V0ZXIgPSB1c2VSb3V0ZXIoKTsKICAvLyBVbiB0dXRvIGd1aWTDqSA6IGxlIGN1cnNldXIgdmEgZGUgY2libGUgZW4gY2libGUsIGxhIGJ1bGxlIGRpdCBxdW9pIGZhaXJlLCBsZSB2aXNpdGV1ciBhZ2l0LgogIGNvbnN0IGd1aWRlID0gYXN5bmMgKGlkOiBzdHJpbmcpOiBQcm9taXNlPHZvaWQ+ID0+IHsKICAgIGNvbnN0IHQgPSBnZXRUb3VyKGlkKTsKICAgIGlmICghdCkgcmV0dXJuOwogICAgLy8gTGUgY29tcHRlIHF1J2lsIGZhdXQgcG91ciBzdWl2cmUgY2UgdHV0byA6IHVuIHR1dG8gZCdhZG1pbmlzdHJhdGlvbiBsYW5jw6kgZW4gdmlzaXRldXIKICAgIC8vIMOpY2hvdWVyYWl0IHN1ciBzYSBwcmVtacOocmUgcGFnZSAobGUgc2l0ZSBsZSByZW52ZXJyYWl0IGFpbGxldXJzKS4KICAgIGNvbnN0IG5lZWRzOiBEZW1vQWNjb3VudEtleSB8IG51bGwgPQogICAgICB0LmF1ZGllbmNlID09PSAiYWRtaW4iID8gKGN1cnJlbnRLZXkgPT09ICJhZG1pbiIgPyBudWxsIDogImFkbWluIikgOiB0LmF1ZGllbmNlID09PSAibWVtYmVyIiAmJiAhY3VycmVudEtleSA/ICJtZW1icmUiIDogbnVsbDsKICAgIC8vIExlIHBhbm5lYXUgc2UgcmVwbGllIDogaWwgbmUgZG9pdCByaWVuIGNhY2hlciBkZSBsYSBwYWdlIHF1ZSBsZSB0dXRvIGZhaXQgcGFyY291cmlyLgogICAgd3JpdGVPcGVuKGZhbHNlKTsKICAgIHRvdXJTdG9yZS5zdGFydCh0LmlkLCB7IGN1cnNvcjogdHJ1ZSB9KTsKICAgIGlmICghbmVlZHMpIHsKICAgICAgcm91dGVyLnB1c2godC5zdGFydFJvdXRlKTsKICAgICAgcmV0dXJuOwogICAgfQogICAgY29uc3QgcmVzdWx0ID0gYXdhaXQgc3dpdGNoRGVtb0FjY291bnRBY3Rpb24obmVlZHMpOwogICAgaWYgKCFyZXN1bHQub2spIHsKICAgICAgdG91clN0b3JlLnN0b3AoKTsKICAgICAgd3JpdGVPcGVuKHRydWUpOwogICAgICByZXR1cm47CiAgICB9CiAgICAvLyBOb3V2ZWF1IGNvbXB0ZSA6IGNoYXJnZW1lbnQgY29tcGxldCBkZSBsYSBwYWdlIGRlIGTDqXBhcnQgKGVuLXTDqnRlLCBtZW51cyBldCBkcm9pdHMgc3VpdmVudCkgOwogICAgLy8gbGUgdHV0bywgZ2FyZMOpIHBhciBsJ29uZ2xldCwgcmVwcmVuZCBkZXNzdXMuCiAgICB3aW5kb3cubG9jYXRpb24uYXNzaWduKG5ldyBVUkwodC5zdGFydFJvdXRlLCB3aW5kb3cubG9jYXRpb24ub3JpZ2luKSk7CiAgfTsKICByZXR1cm4gKAo=')
sub('apps/web/src/features/demo/DemoTours.tsx', 'ICAgICAgICAgICAgICAgICAgPGJ1dHRvbgogICAgICAgICAgICAgICAgICAgIHR5cGU9ImJ1dHRvbiIKICAgICAgICAgICAgICAgICAgICBvbkNsaWNrPXsoKSA9PiBndWlkZShzdGVwLnRvdXIgYXMgc3RyaW5nKX0KICAgICAgICAgICAgICAgICAgICBjbGFzc05hbWU9Im1sLTEgaW5saW5lLWZsZXggaXRlbXMtY2VudGVyIGdhcC0xIHJvdW5kZWQgYmctYnJhbmQgcHgtMS41IHRleHQteHMgdGV4dC1icmFuZC1mb3JlZ3JvdW5kIGhvdmVyOmJnLWJyYW5kLzkwIgogICAgICAgICAgICAgICAgICA+Cg==',
    'ICAgICAgICAgICAgICAgICAgPGJ1dHRvbgogICAgICAgICAgICAgICAgICAgIHR5cGU9ImJ1dHRvbiIKICAgICAgICAgICAgICAgICAgICBvbkNsaWNrPXsoKSA9PiB2b2lkIGd1aWRlKHN0ZXAudG91ciBhcyBzdHJpbmcpfQogICAgICAgICAgICAgICAgICAgIGNsYXNzTmFtZT0ibWwtMSBpbmxpbmUtZmxleCBpdGVtcy1jZW50ZXIgZ2FwLTEgcm91bmRlZCBiZy1icmFuZCBweC0xLjUgdGV4dC14cyB0ZXh0LWJyYW5kLWZvcmVncm91bmQgaG92ZXI6YmctYnJhbmQvOTAiCiAgICAgICAgICAgICAgICAgID4K')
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
Démo : ▶ Guidé connecte d'abord le compte qu'il faut (administrateur pour un tuto d'administration), puis ouvre la page de départ du tuto

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."