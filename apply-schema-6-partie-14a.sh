#!/usr/bin/env bash
# Doc — schéma au fil des chapitres : le fichier entre en base (partie 14, 1/2)
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"apps/web/content/docs/dev/stockage/signer-un-envoi.mdx" 2>/dev/null | grep -qF "migration: segments_de_stockage"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "migration: authentification" "apps/web/content/docs/dev/auth/le-modele-et-le-contrat.mdx" 2>/dev/null || { echo "lancez d'abord apply-schema-5-partie-12.sh"; exit 1; }
MODIFIED=("apps/web/content/docs/dev/stockage/signer-un-envoi.mdx" "apps/web/content/docs/dev/stockage/enregistrer-ce-qui-est-arrive.mdx")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; echo "  ↩ fichiers restaurés"; }
if grep -qF "migration: segments_de_stockage" "apps/web/content/docs/dev/stockage/signer-un-envoi.mdx" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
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
sub('apps/web/content/docs/dev/stockage/signer-un-envoi.mdx', 'ICAgICAgICBjYWxsOiBzdG9yYWdlLmNyZWF0ZVIyVXBsb2FkCiAgICAgICAgc2VjdGlvbjogTGEgcHJvY8OpZHVyZSBxdWkgc2lnbmUKLS0tCgo=',
    'ICAgICAgICBjYWxsOiBzdG9yYWdlLmNyZWF0ZVIyVXBsb2FkCiAgICAgICAgc2VjdGlvbjogTGEgcHJvY8OpZHVyZSBxdWkgc2lnbmUKc2NoZW1hOgogIG1pZ3JhdGlvbjogc2VnbWVudHNfZGVfc3RvY2thZ2UKICBhZGRzOgogICAgQ2F0ZWdvcnk6IFtzdG9yYWdlU2VnbWVudF0KICAgIERpc2NpcGxpbmU6IFtzdG9yYWdlU2VnbWVudF0KLS0tCgo=')
sub('apps/web/content/docs/dev/stockage/signer-un-envoi.mdx', 'TGUgbm9tIGByZXNvbHZlUGVuZGluZ1VwbG9hZEZvbGRlcmAgZXN0IGhpc3RvcmlxdWUuIEF1IHRlbXBzIGRlIENsb3VkaW5hcnksIHRvdXQgZW52b2kgYXR0ZXJyaXNzYWl0IHNvdXMgdW4gZG9zc2llciBgcGVuZGluZy9gLCBldCBsYSB2YWxpZGF0aW9uICoqZMOpcGxhw6dhaXQqKiBsZSBmaWNoaWVyIHZlcnMgYHB1Ymxpc2hlZC9gLiBBdWpvdXJk4oCZaHVpLCBsZSBzdGF0dXQgdml0IGRhbnMgdW5lIGNvbG9ubmUgKGBNZWRpYUFzc2V0LnN0YXR1c2ApIGV0IGxlIGRvc3NpZXIgcmVuZHUgaWNpIGVzdCBs4oCZZW1wbGFjZW1lbnQgZMOpZmluaXRpZiBkdSBmaWNoaWVyIDogdmFsaWRlciBuZSBkw6lwbGFjZSBwbHVzIHJpZW4uCjwvQ2FsbG91dD4KCiMjIyBVbiBlc3BhY2UgcGVyc29ubmVsIHF1aSBzdXJ2aXQgw6AgdW4gY2hhbmdlbWVudCBkZSBub20K',
    'TGUgbm9tIGByZXNvbHZlUGVuZGluZ1VwbG9hZEZvbGRlcmAgZXN0IGhpc3RvcmlxdWUuIEF1IHRlbXBzIGRlIENsb3VkaW5hcnksIHRvdXQgZW52b2kgYXR0ZXJyaXNzYWl0IHNvdXMgdW4gZG9zc2llciBgcGVuZGluZy9gLCBldCBsYSB2YWxpZGF0aW9uICoqZMOpcGxhw6dhaXQqKiBsZSBmaWNoaWVyIHZlcnMgYHB1Ymxpc2hlZC9gLiBBdWpvdXJk4oCZaHVpLCBsZSBzdGF0dXQgdml0IGRhbnMgdW5lIGNvbG9ubmUgKGBNZWRpYUFzc2V0LnN0YXR1c2ApIGV0IGxlIGRvc3NpZXIgcmVuZHUgaWNpIGVzdCBs4oCZZW1wbGFjZW1lbnQgZMOpZmluaXRpZiBkdSBmaWNoaWVyIDogdmFsaWRlciBuZSBkw6lwbGFjZSBwbHVzIHJpZW4uCjwvQ2FsbG91dD4KCkxlIGRvc3NpZXIgZOKAmXVuZSBjYXTDqWdvcmllIGV0IGNlbHVpIGTigJl1bmUgZGlzY2lwbGluZSBuZSBzb250IHBhcyByZWNhbGN1bMOpcyDDoCBwYXJ0aXIgZGUgbGV1ciBub20gOiBsYSBiYXNlIGdhcmRlLCBwb3VyIGNoYWN1bmUsIGxlIHNlZ21lbnQgcXVpIGxhIGTDqXNpZ25lIGRhbnMgbGUgc3RvY2thZ2UuIERldXggY29sb25uZXMgbmFpc3NlbnQgaWNpLCB1bmUgc3VyIGBDYXRlZ29yeWAsIHVuZSBzdXIgYERpc2NpcGxpbmVgIDoKCjxTY2hlbWFNb2RlbCBtb2RlbD0iRGlzY2lwbGluZSIgc2hvd3M9ImlkLG5hbWUsc2x1ZyxjYXRlZ29yeUlkIiAvPgoKYHN0b3JhZ2VTZWdtZW50YCByZcOnb2l0IGxlIHNsdWcgZHUgbm9tIMOgIGxhIGNyw6lhdGlvbiwgcHVpcyBuZSBib3VnZSBwbHVzIDogcmVub21tZXIgbGEgZGlzY2lwbGluZSBuZSBkw6lwbGFjZSBhdWN1biBmaWNoaWVyLiBMYSBjb2xvbm5lIGVzdCBmYWN1bHRhdGl2ZSBwb3VyIHVuZSByYWlzb24gY29uY3LDqHRlIDogbGVzIGxpZ25lcyBkw6lqw6AgZW4gYmFzZSwgbsOpZXMgYXZhbnQgZWxsZSwgbGEgcmXDp29pdmVudCBhdSBkw6ltYXJyYWdlIGR1IHNpdGUgKGBlbnN1cmVTdG9yYWdlU2VnbWVudHNgKSwgYXZlYyBsZSBzZWdtZW50IHF14oCZZWxsZXMgdXRpbGlzYWllbnQgZMOpasOgLgoKPFNjaGVtYU1pZ3JhdGlvbiAvPgoKIyMjIFVuIGVzcGFjZSBwZXJzb25uZWwgcXVpIHN1cnZpdCDDoCB1biBjaGFuZ2VtZW50IGRlIG5vbQo=')
sub('apps/web/content/docs/dev/stockage/enregistrer-ce-qui-est-arrive.mdx', 'ICAgICAgICBjYWxsOiBzdG9yYWdlLnJlZ2lzdGVyUjJVcGxvYWQKICAgICAgICBzZWN0aW9uOiBSZWxpcmUgY2hleiBsZSBzdG9ja2FnZQotLS0KCg==',
    'ICAgICAgICBjYWxsOiBzdG9yYWdlLnJlZ2lzdGVyUjJVcGxvYWQKICAgICAgICBzZWN0aW9uOiBSZWxpcmUgY2hleiBsZSBzdG9ja2FnZQpzY2hlbWE6CiAgbWlncmF0aW9uOiBtZWRpYV9hc3NldAogIGFkZHM6CiAgICBNZWRpYUFzc2V0OiBbaWQsIGZ1bGxQYXRoLCBtaW1lVHlwZSwgZm9ybWF0LCBvcmlnaW5hbEZpbGVOYW1lLCBieXRlcywgd2lkdGgsIGhlaWdodCwgZHVyYXRpb24sIGFwcFJvb3QsIHN0YXR1cywgY2F0ZWdvcnlJZCwgY2F0ZWdvcnksIGRpc2NpcGxpbmVJZCwgZGlzY2lwbGluZSwgcHJvcG9zZWREaXNjaXBsaW5lTmFtZSwgZXZlbnREYXRlLCBldmVudElkLCBldmVudCwgdXBsb2FkZXJVc2VySWQsIHVwbG9hZGVyLCBjcmVhdGVkQXQsIHVwZGF0ZWRBdCwgbGVnYWN5Q2xvdWRpbmFyeVB1YmxpY0lkXQogICAgQ2F0ZWdvcnk6IFttZWRpYUFzc2V0c10KICAgIERpc2NpcGxpbmU6IFttZWRpYUFzc2V0c10KICAgIEV2ZW50OiBbbWVkaWFBc3NldHNdCiAgICBVc2VyOiBbdXBsb2FkZWRNZWRpYUFzc2V0c10KLS0tCgo=')
sub('apps/web/content/docs/dev/stockage/enregistrer-ce-qui-est-arrive.mdx', 'IyMgw4ljcmlyZSBsYSBsaWduZQoKVG91dCBhIMOpdMOpIHbDqXJpZmnDqSA7IGxhIGxpZ25lIHBldXQgc+KAmcOpY3JpcmUuCgo8Q29kZUV4YW1wbGUK',
    'IyMgw4ljcmlyZSBsYSBsaWduZQoKVG91dCBhIMOpdMOpIHbDqXJpZmnDqSA7IGxhIGxpZ25lIHBldXQgc+KAmcOpY3JpcmUuIEVuY29yZSBmYXV0LWlsIHVuZSB0YWJsZSBwb3VyIGxhIHJlY2V2b2lyIDogYE1lZGlhQXNzZXRgLCBsYSBmaWNoZSBk4oCZdW4gZmljaGllciBkdSBzdG9ja2FnZS4gRWxsZSBuYcOudCBpY2ksIGF2ZWMgdG91dCBjZSBxdWUgbOKAmWFkbWlzc2lvbiBzYWl0IGTigJl1biBmaWNoaWVyIDoKCjxTY2hlbWFNb2RlbCBtb2RlbD0iTWVkaWFBc3NldCIgLz4KCmBmdWxsUGF0aGAgZXN0IGxhIGNsw6kgZGUgbOKAmW9iamV0IGRhbnMgbGUgc3RvY2thZ2UsIHVuaXF1ZSA6IGPigJllc3QgcGFyIGVsbGUgcXVlIGxhIGxpZ25lIGV0IGzigJlvYmpldCBzZSByZXRyb3V2ZW50LiBgc3RhdHVzYCBkaXQgc2kgbGUgZmljaGllciBlc3QgdmFsaWTDqSA7IGlsIG5hw650IGBwZW5kaW5nYCAobm91cyB5IHZlbm9ucykuIFRhaWxsZSwgZm9ybWF0IGV0IGRpbWVuc2lvbnMgdmllbm5lbnQgZHUgc3RvY2thZ2UsIHJlbHUuIFVuIGZpY2hpZXIgcGV1dCBzZXJ2aXIgdW5lIGNhdMOpZ29yaWUsIHVuZSBkaXNjaXBsaW5lIG91IHVuIMOpdsOpbmVtZW50IDogdHJvaXMgcmVsYXRpb25zIGZhY3VsdGF0aXZlcywgcXVpIGRpc2VudCBvw7kgaWwgaXJhLCBldCB1bmUgcXVhdHJpw6htZSB2ZXJzIGxlIG1lbWJyZSBxdWkgbOKAmWEgZMOpcG9zw6kuCgo8U2NoZW1hRGlhZ3JhbSAvPgoKPFNjaGVtYU1pZ3JhdGlvbiAvPgoKTGEgdGFibGUgZXhpc3RlIDsgdm9pY2kgbOKAmcOpY3JpdHVyZSBlbGxlLW3Dqm1lLgoKPENvZGVFeGFtcGxlCg==')
print("  édits ok (4 substitutions, 0 fichiers créés, 0 remplacés)")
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
Doc — 14.2 : storageSegment de Category et Discipline (segments_de_stockage) ; 14.3 : MediaAsset naît, avec ses relations (media_asset)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."