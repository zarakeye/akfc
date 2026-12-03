#!/usr/bin/env bash
# Doc — schéma au fil des chapitres : SiteStyle (partie 9)
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"apps/web/content/docs/dev/donnees/ecrire-et-faire-evoluer.mdx" 2>/dev/null | grep -qF "migration: site_style"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "migration: domaine_du_club" "apps/web/content/docs/dev/domaine/comprendre-le-domaine.mdx" 2>/dev/null || { echo "lancez d'abord apply-schema-3-partie-7.sh"; exit 1; }
MODIFIED=("apps/web/content/docs/dev/donnees/ecrire-et-faire-evoluer.mdx" "apps/web/content/docs/dev/front/styles.mdx")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; echo "  ↩ fichiers restaurés"; }
if grep -qF "migration: site_style" "apps/web/content/docs/dev/donnees/ecrire-et-faire-evoluer.mdx" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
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
sub('apps/web/content/docs/dev/donnees/ecrire-et-faire-evoluer.mdx', 'c2VjdGlvbjogIkRvbm7DqWVzICgyKSA6IMOpY3JpcmUgZXQgZmFpcmUgw6l2b2x1ZXIiCm9yZGVyOiAxCi0tLQoK',
    'c2VjdGlvbjogIkRvbm7DqWVzICgyKSA6IMOpY3JpcmUgZXQgZmFpcmUgw6l2b2x1ZXIiCm9yZGVyOiAxCnNjaGVtYToKICBtaWdyYXRpb246IHNpdGVfc3R5bGUKICBhZGRzOgogICAgU2l0ZVN0eWxlOiBbaWQsIHZhcmlhYmxlcywgc3VtbWFyeU1heENoYXJzLCBjYXJkQ29sbGFwc2VkSGVpZ2h0LCB1cGRhdGVkQXRdCi0tLQoK')
sub('apps/web/content/docs/dev/donnees/ecrire-et-faire-evoluer.mdx', 'Lz4KCiMjIyBSZWxpcmUgbGEgbWlncmF0aW9uIDogbOKAmWV4ZW1wbGUgZOKAmXVuIHJlbm9tbWFnZQoK',
    'Lz4KCiMjIyBVbiBleGVtcGxlIDogbGEgbGlnbmUgZGVzIHN0eWxlcwoKTGVzIGNoYXBpdHJlcyBkZSBsYSBwYXJ0aWUgwqsgRG9ubsOpZXMgKDEpIMK7IGV0IGR1IGRvbWFpbmUgZHUgY2x1YiBzZSB0ZXJtaW5haWVudCBkw6lqw6AgcGFyIGNldHRlIMOpdGFwZS4gRMOpcm91bG9ucy1sYSBzdXIgdW4gbW9kw6hsZSBlbnRpZXIuIExlIGxhYm9yYXRvaXJlIGRlcyBzdHlsZXMgKHBhcnRpZSDCqyBGb25kYXRpb25zIGZyb250IMK7KSBlbnJlZ2lzdHJlIHNlcyByw6lnbGFnZXMgZGFucyB1bmUgbGlnbmUgdW5pcXVlLCBgU2l0ZVN0eWxlYCwgcXVlIG5vdXMgbuKAmWF2aW9ucyBwYXMgZW5jb3JlIGNyw6nDqWUgOgoKPFNjaGVtYU1vZGVsIG1vZGVsPSJTaXRlU3R5bGUiIC8+CgpVbiBpZGVudGlmaWFudCBmaXjDqSDDoCBgMWAgcGFyIGTDqWZhdXQgOiBpbCBu4oCZeSBhdXJhIGphbWFpcyBxdeKAmXVuZSBsaWduZSwgcXVlIGxlIHNpdGUgbGl0IGV0IHF1ZSBs4oCZYWRtaW5pc3RyYXRpb24gcmVtcGxhY2UuIExlcyB2YXJpYWJsZXMgZHUgdGjDqG1lIHNvbnQgdW4gb2JqZXQgYEpzb25gIDsgZGV1eCByw6lnbGFnZXMgZGVzIGNhcnRlcywgw6AgcGFydCwgc29udCBkZXMgbm9tYnJlcy4gTGEgbWlncmF0aW9uIGNyw6llIGxhIHRhYmxlIDoKCjxTY2hlbWFNaWdyYXRpb24gLz4KCkxlIGZpY2hpZXIgw6ljcml0IHBhciBsYSBwcmVtacOocmUgY29tbWFuZGUgY29udGllbnQgdW4gYENSRUFURSBUQUJMRSAiU2l0ZVN0eWxlImAsIGF2ZWMgc2VzIGNvbG9ubmVzIGV0IHNhIGNsw6kgcHJpbWFpcmUuIFJpZW4gw6AgY29ycmlnZXIgaWNpIDogYWpvdXRlciB1biBtb2TDqGxlIG5lIHRvdWNoZSBhdWN1bmUgZG9ubsOpZSBleGlzdGFudGUuIEPigJllc3QgcXVhbmQgb24gcmVub21tZSBvdSBxdeKAmW9uIHRyYW5zZm9ybWUgcXVlIGxhIHJlbGVjdHVyZSBkZXZpZW50IGTDqWNpc2l2ZS4KCiMjIyBSZWxpcmUgbGEgbWlncmF0aW9uIDogbOKAmWV4ZW1wbGUgZOKAmXVuIHJlbm9tbWFnZQoK')
sub('apps/web/content/docs/dev/front/styles.mdx', 'wqsgQXBwbGlxdWVyIGF1IHNpdGUgwrsgZW5yZWdpc3RyZSBsZSBqZXUgY29tcGxldCBkYW5zIHVuZSBsaWduZSB1bmlxdWUsIGBTaXRlU3R5bGVgLiBMZXMgdmFyaWFibGVzIHkgc29udCBzdG9ja8OpZXMgZW4gSlNPTiA6IGFqb3V0ZXIgdW4gY3Vyc2V1ciBhdSBsYWJvcmF0b2lyZSBuZSBkZW1hbmRlIHBhcyBkZSBtaWdyYXRpb24uCgpDZXMgdmFsZXVycyBmaW5pcm9udCBkYW5zIHVuZSBiYWxpc2UgYDxzdHlsZT5gIHNlcnZpZSDDoCB0b3VzIGxlcyB2aXNpdGV1cnMuIExlIHJvdXRldXIgY29udHLDtGxlIGRvbmMgc3RyaWN0ZW1lbnQgY2UgcXVpIHBldXQgeSBlbnRyZXIgOgoK',
    'wqsgQXBwbGlxdWVyIGF1IHNpdGUgwrsgZW5yZWdpc3RyZSBsZSBqZXUgY29tcGxldCBkYW5zIHVuZSBsaWduZSB1bmlxdWUsIGBTaXRlU3R5bGVgLiBMZXMgdmFyaWFibGVzIHkgc29udCBzdG9ja8OpZXMgZW4gSlNPTiA6IGFqb3V0ZXIgdW4gY3Vyc2V1ciBhdSBsYWJvcmF0b2lyZSBuZSBkZW1hbmRlIHBhcyBkZSBtaWdyYXRpb24uCgo8UHJvbWVzc2UgdmVycz0iZGV2L2Rvbm5lZXMvZWNyaXJlLWV0LWZhaXJlLWV2b2x1ZXIiIHNlY3Rpb249IlVuIGV4ZW1wbGUgOiBsYSBsaWduZSBkZXMgc3R5bGVzIj4KYFNpdGVTdHlsZWAgZXN0IHVuIG1vZMOobGUgUHJpc21hLCBj4oCZZXN0LcOgLWRpcmUgdW5lIHRhYmxlIGRlIGxhIGJhc2UuIE5vdXMgbGUgY3LDqWVyb25zIGRhbnMgbGEgcGFydGllIMKrIERvbm7DqWVzICgyKSDCuywgY29tbWUgcHJlbWllciBleGVtcGxlIGTigJl1bmUgbWlncmF0aW9uIHF1aSBham91dGUgdW4gbW9kw6hsZSBlbnRpZXIuCjwvUHJvbWVzc2U+CgpDZXMgdmFsZXVycyBmaW5pcm9udCBkYW5zIHVuZSBiYWxpc2UgYDxzdHlsZT5gIHNlcnZpZSDDoCB0b3VzIGxlcyB2aXNpdGV1cnMuIExlIHJvdXRldXIgY29udHLDtGxlIGRvbmMgc3RyaWN0ZW1lbnQgY2UgcXVpIHBldXQgeSBlbnRyZXIgOgoK')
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
Doc — 9.1 : SiteStyle naît comme premier exemple d'ajout d'un modèle entier (site_style) ; 5.3 y renvoie par une promesse

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."