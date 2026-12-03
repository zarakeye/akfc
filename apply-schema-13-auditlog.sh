#!/usr/bin/env bash
# Doc — schéma au fil des chapitres : AuditLog, une trace de plus (12.2)
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"apps/web/content/docs/dev/auth/le-modele-et-le-contrat.mdx" 2>/dev/null | grep -qF "AuditLog: [id, createdAt, actorUserId"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "migration: droit_a_l_image" "apps/web/content/docs/dev/legal/droit-a-l-image.mdx" 2>/dev/null || { echo "lancez d'abord apply-schema-12-partie-27.sh"; exit 1; }
MODIFIED=("apps/web/content/docs/dev/auth/le-modele-et-le-contrat.mdx")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; echo "  ↩ fichiers restaurés"; }
if grep -qF "AuditLog: [id, createdAt, actorUserId" "apps/web/content/docs/dev/auth/le-modele-et-le-contrat.mdx" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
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
sub('apps/web/content/docs/dev/auth/le-modele-et-le-contrat.mdx', 'ICBtaWdyYXRpb246IGF1dGhlbnRpZmljYXRpb24KICBhZGRzOgogICAgVXNlcjogW2VtYWlsVmVyaWZpZWQsIGxhc3RMb2dpbkF0LCBpbWFnZSwgcHJlZmVyZW5jZXMsIHBhc3N3b3JkUmVzZXRUb2tlbnNdCiAgICBQYXNzd29yZFJlc2V0VG9rZW46IFtpZCwgY3JlYXRlZEF0LCBleHBpcmVzQXQsIHVzZWRBdCwgdG9rZW5IYXNoLCB1c2VySWQsIHVzZXIsIHJlcXVlc3RJcCwgdXNlckFnZW50XQogICAgVmVyaWZpY2F0aW9uOiBbaWQsIGlkZW50aWZpZXIsIHZhbHVlLCBleHBpcmVzQXQsIGNyZWF0ZWRBdCwgdXBkYXRlZEF0XQogICAgUHJlZmVyZW5jZXM6IFtpZCwgZGlzcGxheUVtYWlsLCBkaXNwbGF5UGhvbmUsIGRhcmtNb2RlLCB1c2VySWQsIGRlc2NyaXB0aW9uLCB1c2VyXQotLS0KCg==',
    'ICBtaWdyYXRpb246IGF1dGhlbnRpZmljYXRpb24KICBhZGRzOgogICAgVXNlcjogW2VtYWlsVmVyaWZpZWQsIGxhc3RMb2dpbkF0LCBpbWFnZSwgcHJlZmVyZW5jZXMsIHBhc3N3b3JkUmVzZXRUb2tlbnMsIGF1ZGl0TG9nc0FzQWN0b3IsIGF1ZGl0TG9nc0FzVGFyZ2V0VXNlcl0KICAgIFBhc3N3b3JkUmVzZXRUb2tlbjogW2lkLCBjcmVhdGVkQXQsIGV4cGlyZXNBdCwgdXNlZEF0LCB0b2tlbkhhc2gsIHVzZXJJZCwgdXNlciwgcmVxdWVzdElwLCB1c2VyQWdlbnRdCiAgICBWZXJpZmljYXRpb246IFtpZCwgaWRlbnRpZmllciwgdmFsdWUsIGV4cGlyZXNBdCwgY3JlYXRlZEF0LCB1cGRhdGVkQXRdCiAgICBQcmVmZXJlbmNlczogW2lkLCBkaXNwbGF5RW1haWwsIGRpc3BsYXlQaG9uZSwgZGFya01vZGUsIHVzZXJJZCwgZGVzY3JpcHRpb24sIHVzZXJdCiAgICBBdWRpdExvZzogW2lkLCBjcmVhdGVkQXQsIGFjdG9yVXNlcklkLCBhY3RvckVtYWlsLCBhY3Rpb24sIHRhcmdldFVzZXJJZCwgbWV0YSwgYWN0b3IsIHRhcmdldFVzZXJdCi0tLQoK')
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
Doc — 12.2 : AuditLog, déjà dans le tableau des traces, naît avec elles (migration authentification)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."