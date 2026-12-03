#!/usr/bin/env bash
# Doc — la vérification des liens, dans « Les gardes maison »
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"apps/web/content/docs/dev/qualite/les-gardes-maison.mdx" 2>/dev/null | grep -qF "Elle relit de même les renvois"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "lien(s)" "scripts/check-doc-components.mjs" 2>/dev/null || { echo "lancez d'abord apply-parcours-18-liens-verifies.sh"; exit 1; }
MODIFIED=("apps/web/content/docs/dev/qualite/les-gardes-maison.mdx")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; rmdir -p "apps/web/content/docs/dev/actualites" 2>/dev/null || true; echo "  ↩ fichiers restaurés"; }
if grep -qF "Elle relit de même les renvois" "apps/web/content/docs/dev/qualite/les-gardes-maison.mdx" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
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
sub('apps/web/content/docs/dev/qualite/les-gardes-maison.mdx', 'YGNoZWNrLWRvYy1jb21wb25lbnRzLm1qc2AgcmVsaXQgY2VzIHRyb2lzIGNvbnRyYXRzIMOgIGNoYXF1ZSBgcG5wbSBjaGVja2AgOiB1bmUgcHJvbWVzc2UgdmVycyB1biBjaGFwaXRyZSBkw6lwbGFjw6ksIHVuIGVuY2FkcsOpIGTigJl1biB0eXBlIHF1ZSBsZSBjb21wb3NhbnQgbmUgY29ubmHDrnQgcGFzLCB1biB0ZXJtZSBkb250IGxhIGTDqWZpbml0aW9uIGEgZGlzcGFydSBvdSB1bmUgZm9ybWUgcmV2ZW5kaXF1w6llIHBhciBkZXV4IHRlcm1lcyBhcnLDqnRlbnQgbGEgY2hhw65uZS4gTGVzIHR5cGVzIGTigJllbmNhZHLDqSBuZSBzb250IHBhcyByZWNvcGnDqXMgZGFucyBsYSBnYXJkZSA6IGVsbGUgbGVzIGxpdCBkYW5zIGBDYWxsb3V0LnRzeGAsIGzDoCBvw7kgbGUgY29tcG9zYW50IGxlcyBkw6ljbGFyZS4KCjxDYWxsb3V0IHR5cGU9ImluZm8iPgpMZSBudW3DqXJvIGFmZmljaMOpIHBhciB1bmUgcHJvbWVzc2UgKMKrIEFwcHJvZm9uZGkgZW4gMTAuNyDCuykgbuKAmWVzdCDDqWNyaXQgbnVsbGUgcGFydCA6IGxlIGNvbXBvc2FudCBsZSBjYWxjdWxlIGF1IHJlbmR1LCDDoCBwYXJ0aXIgZHUgbWVudS4gQ+KAmWVzdCBjZSBxdWkgcGVybWV0IGRlIHLDqW9yZG9ubmVyIGxlcyBwYXJ0aWVzIHNhbnMgcsOpw6ljcmlyZSBsZXMgcmVudm9pcyA7IGxhIGdhcmRlLCBlbGxlLCB2w6lyaWZpZSBzZXVsZW1lbnQgcXVlIGxhIGNpYmxlIGV4aXN0ZS4K',
    'YGNoZWNrLWRvYy1jb21wb25lbnRzLm1qc2AgcmVsaXQgY2VzIHRyb2lzIGNvbnRyYXRzIMOgIGNoYXF1ZSBgcG5wbSBjaGVja2AgOiB1bmUgcHJvbWVzc2UgdmVycyB1biBjaGFwaXRyZSBkw6lwbGFjw6ksIHVuIGVuY2FkcsOpIGTigJl1biB0eXBlIHF1ZSBsZSBjb21wb3NhbnQgbmUgY29ubmHDrnQgcGFzLCB1biB0ZXJtZSBkb250IGxhIGTDqWZpbml0aW9uIGEgZGlzcGFydSBvdSB1bmUgZm9ybWUgcmV2ZW5kaXF1w6llIHBhciBkZXV4IHRlcm1lcyBhcnLDqnRlbnQgbGEgY2hhw65uZS4gTGVzIHR5cGVzIGTigJllbmNhZHLDqSBuZSBzb250IHBhcyByZWNvcGnDqXMgZGFucyBsYSBnYXJkZSA6IGVsbGUgbGVzIGxpdCBkYW5zIGBDYWxsb3V0LnRzeGAsIGzDoCBvw7kgbGUgY29tcG9zYW50IGxlcyBkw6ljbGFyZS4KCkVsbGUgcmVsaXQgZGUgbcOqbWUgbGVzIHJlbnZvaXMgYENmYCBldCBgQ2hhcGl0cmVgLCBwdWlzIGxlcyBsaWVucyBNYXJrZG93biB2ZXJzIGxhIGRvY3VtZW50YXRpb24sIGNvbW1lIGBbR8OpcmVyIHVuIGdyb3VwZV0oL2RvY3MvYWRtaW4vZ2VyZXItdW4tZ3JvdXBlKWAsIGRhbnMgbGVzIHRyb2lzIGVzcGFjZXMuIFVuIHRlbCBsaWVuIG7igJlhZmZpY2hlIGF1Y3VuIG51bcOpcm8gcXVpIHNlIHDDqXJpbWUsIG1haXMgdW5lIHBhZ2UgcmVub21tw6llIG91IHVuZSBzZWN0aW9uIHJldGl0csOpZSBsZSBjYXNzZSBzYW5zIGJydWl0LiBMYSBnYXJkZSB2w6lyaWZpZSBxdWUgbGEgcGFnZSB2aXPDqWUgZXhpc3RlIGV0LCBwb3VyIHVuIGxpZW4gdmVycyB1bmUgYW5jcmUgKGAj4oCmYCksIHF14oCZdW4gdGl0cmUgZGUgY2V0dGUgcGFnZSBwb3J0ZSBiaWVuIGNlIHNsdWcsIGNhbGN1bMOpIGNvbW1lIGxlIHNpdGUgY2FsY3VsZSBsZXMgYW5jcmVzIGRlIHNlcyB0aXRyZXMuCgo8Q2FsbG91dCB0eXBlPSJpbmZvIj4KTGUgbnVtw6lybyBhZmZpY2jDqSBwYXIgdW5lIHByb21lc3NlICjCqyBBcHByb2ZvbmRpIGVuIDEwLjcgwrspIG7igJllc3Qgw6ljcml0IG51bGxlIHBhcnQgOiBsZSBjb21wb3NhbnQgbGUgY2FsY3VsZSBhdSByZW5kdSwgw6AgcGFydGlyIGR1IG1lbnUuIEPigJllc3QgY2UgcXVpIHBlcm1ldCBkZSByw6lvcmRvbm5lciBsZXMgcGFydGllcyBzYW5zIHLDqcOpY3JpcmUgbGVzIHJlbnZvaXMgOyBsYSBnYXJkZSwgZWxsZSwgdsOpcmlmaWUgc2V1bGVtZW50IHF1ZSBsYSBjaWJsZSBleGlzdGUuCg==')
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
Doc : « Les gardes maison » décrit la vérification des renvois Cf/Chapitre et des liens Markdown vers la doc par check-doc-components

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."