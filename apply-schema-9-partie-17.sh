#!/usr/bin/env bash
# Doc — schéma au fil des chapitres : les envois (partie 17)
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"apps/web/content/docs/dev/envois/sept-portes-trois-familles.mdx" 2>/dev/null | grep -qF "migration: logos"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "migration: date_de_depot" "apps/web/content/docs/dev/finder/un-composant-des-adaptateurs.mdx" 2>/dev/null || { echo "lancez d'abord apply-schema-8-parties-15-16.sh"; exit 1; }
MODIFIED=("apps/web/content/docs/dev/envois/sept-portes-trois-familles.mdx" "apps/web/content/docs/dev/envois/un-fichier-un-usage.mdx")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; echo "  ↩ fichiers restaurés"; }
if grep -qF "migration: logos" "apps/web/content/docs/dev/envois/sept-portes-trois-familles.mdx" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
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
sub('apps/web/content/docs/dev/envois/sept-portes-trois-familles.mdx', 'ICAgICAgICBjYWxsOiBzaXRlU2V0dGluZ3MudXBsb2FkTG9nbwogICAgICAgIHNlY3Rpb246IFVuZSBwb3J0ZSByZXN0w6llIGVudHJvdXZlcnRlCi0tLQoK',
    'ICAgICAgICBjYWxsOiBzaXRlU2V0dGluZ3MudXBsb2FkTG9nbwogICAgICAgIHNlY3Rpb246IFVuZSBwb3J0ZSByZXN0w6llIGVudHJvdXZlcnRlCnNjaGVtYToKICBtaWdyYXRpb246IGxvZ29zCiAgYWRkczoKICAgIFNpdGVTZXR0aW5nczogW2xvZ29LZXldCiAgICBTaXRlUGFydG5lcjogW2lkLCBuYW1lLCBsb2dvRGF0YSwgbG9nb01pbWUsIGxvZ29VcGRhdGVkQXQsIHBvc2l0aW9uLCBpc0FjdGl2ZSwgY3JlYXRlZEF0LCB1cGRhdGVkQXRdCi0tLQoK')
sub('apps/web/content/docs/dev/envois/sept-portes-trois-familles.mdx', 'TGVzIGxvZ29zIGRlcyBwYXJ0ZW5haXJlcyBzb250IHJhbmfDqXMgZGFucyBsYSBiYXNlIChgbG9nb0RhdGFgLCBlbiBvY3RldHMpIGV0IHNlcnZpcyBwYXIgYC9hcGkvc2l0ZS1wYXJ0bmVycy97aWR9L2xvZ29gIDsgY2VsdWkgZHUgc2l0ZSwgZGFucyB1bmUgY2zDqSByw6lzZXJ2w6llIGR1IHN0b2NrYWdlLCBgc3lzdGVtL2xvZ28uc3ZnYCwgaG9ycyBkZSBs4oCZYXJib3Jlc2NlbmNlIGR1IGZpbmRlciwgZXQgc2VydmkgcGFyIGAvYXBpL21lZGlhL3NpdGUtbG9nb2AuIERhbnMgbGVzIGRldXggY2FzLCBsYSByw6lwb25zZSBwb3J0ZSBgQ29udGVudC1TZWN1cml0eS1Qb2xpY3k6IHNhbmRib3hgIGV0IGBYLUNvbnRlbnQtVHlwZS1PcHRpb25zOiBub3NuaWZmYCA6IHVuIFNWRyBvdXZlcnQgZGlyZWN0ZW1lbnQgZGFucyB1biBvbmdsZXQgbmUgcGV1dCByaWVuIGV4w6ljdXRlci4KCiMjIFVuZSBwb3J0ZSByZXN0w6llIGVudHJvdXZlcnRlCgo=',
    'TGVzIGxvZ29zIGRlcyBwYXJ0ZW5haXJlcyBzb250IHJhbmfDqXMgZGFucyBsYSBiYXNlIChgbG9nb0RhdGFgLCBlbiBvY3RldHMpIGV0IHNlcnZpcyBwYXIgYC9hcGkvc2l0ZS1wYXJ0bmVycy97aWR9L2xvZ29gIDsgY2VsdWkgZHUgc2l0ZSwgZGFucyB1bmUgY2zDqSByw6lzZXJ2w6llIGR1IHN0b2NrYWdlLCBgc3lzdGVtL2xvZ28uc3ZnYCwgaG9ycyBkZSBs4oCZYXJib3Jlc2NlbmNlIGR1IGZpbmRlciwgZXQgc2VydmkgcGFyIGAvYXBpL21lZGlhL3NpdGUtbG9nb2AuIERhbnMgbGVzIGRldXggY2FzLCBsYSByw6lwb25zZSBwb3J0ZSBgQ29udGVudC1TZWN1cml0eS1Qb2xpY3k6IHNhbmRib3hgIGV0IGBYLUNvbnRlbnQtVHlwZS1PcHRpb25zOiBub3NuaWZmYCA6IHVuIFNWRyBvdXZlcnQgZGlyZWN0ZW1lbnQgZGFucyB1biBvbmdsZXQgbmUgcGV1dCByaWVuIGV4w6ljdXRlci4KCkRldXggY2hvc2VzIG5haXNzZW50IGljaS4gYFNpdGVTZXR0aW5nc2AsIGxhIGxpZ25lIGRlcyByw6lnbGFnZXMsIHJlw6dvaXQgc29uIGRldXhpw6htZSByw6lnbGFnZSA6IGxhIGNsw6kgZHUgbG9nbyBkYW5zIGxlIHN0b2NrYWdlLCB2aWRlIHRhbnQgcXVlIGxlIHNpdGUgZ2FyZGUgbGUgbG9nbyBlbWJhcnF1w6kuCgo8U2NoZW1hTW9kZWwgbW9kZWw9IlNpdGVTZXR0aW5ncyIgc2hvd3M9ImlkIiAvPgoKTGVzIHBhcnRlbmFpcmVzIGR1IHBpZWQgZGUgcGFnZSBvbnQgbGV1ciB0YWJsZSwgYXZlYyBsZXVyIGxvZ28gZW4gb2N0ZXRzLCBzb24gdHlwZSwgZXQgbGEgZGF0ZSBxdWkgc2VydCBkZSB2ZXJzaW9uIMOgIHNvbiBhZHJlc3NlLiBVbiBwYXJ0ZW5haXJlIGEgYXVzc2kgdW4gcsO0bGUsIHVuZSBkZXNjcmlwdGlvbiBldCBkZXMgbGllbnMgOiBpbHMgdmllbmRyb250IGF2ZWMgbGEgZ2VzdGlvbiBkZXMgcGFydGVuYWlyZXMgZWxsZS1tw6ptZS4KCjxTY2hlbWFNb2RlbCBtb2RlbD0iU2l0ZVBhcnRuZXIiIC8+Cgo8U2NoZW1hTWlncmF0aW9uIC8+CgojIyBVbmUgcG9ydGUgcmVzdMOpZSBlbnRyb3V2ZXJ0ZQoK')
sub('apps/web/content/docs/dev/envois/un-fichier-un-usage.mdx', 'ICAgICAgICBjYWxsOiBtZW1iZXJEb2N1bWVudC5kZXBvc2l0VG9Hcm91cFNwYWNlCiAgICAgICAgc2VjdGlvbjogVW4gUERGIGRhbnMgdW4gZXNwYWNlIGRlIGdyb3VwZQotLS0KCg==',
    'ICAgICAgICBjYWxsOiBtZW1iZXJEb2N1bWVudC5kZXBvc2l0VG9Hcm91cFNwYWNlCiAgICAgICAgc2VjdGlvbjogVW4gUERGIGRhbnMgdW4gZXNwYWNlIGRlIGdyb3VwZQpzY2hlbWE6CiAgbWlncmF0aW9uOiBhdmF0YXIKICBhZGRzOgogICAgVXNlcjogW2F2YXRhcl0KLS0tCgo=')
sub('apps/web/content/docs/dev/envois/un-fichier-un-usage.mdx', 'CkxhIHpvbmUgZGUgZMOpcMO0dCBhY2NlcHRlICoqdW5lKiogaW1hZ2UgKGBtdWx0aXBsZTogZmFsc2VgKSBldCBuZSBz4oCZb3V2cmUgcGFzIGF1IGNsaWMgKGBub0NsaWNrYCkgOiBsZSBwb3J0cmFpdCByZXN0ZSBjbGlxdWFibGUgcG91ciBhdXRyZSBjaG9zZSwgZXQgbGUgY2hvaXggZOKAmXVuIGZpY2hpZXIgcGFzc2UgcGFyIHVuIGJvdXRvbiBleHBsaWNpdGUuIExlIHJlY2FkcmFnZSwgY29tbXVuIMOgIHRvdXRlcyBsZXMgaW1hZ2VzIGR1IHNpdGUsIGEgc2EgcHJvcHJlIHBhcnRpZSA7IGVuIG1vZGUgYXZhdGFyLCBpbCBwcm9kdWl0IHVuIGNhcnLDqSwgYWZmaWNow6kgZW4gY2VyY2xlIG91IGVuIGNhcnLDqSBhcnJvbmRpLgoKIyMgTGEgY2Ftw6lyYSBmcm9udGFsZQo=',
    'CkxhIHpvbmUgZGUgZMOpcMO0dCBhY2NlcHRlICoqdW5lKiogaW1hZ2UgKGBtdWx0aXBsZTogZmFsc2VgKSBldCBuZSBz4oCZb3V2cmUgcGFzIGF1IGNsaWMgKGBub0NsaWNrYCkgOiBsZSBwb3J0cmFpdCByZXN0ZSBjbGlxdWFibGUgcG91ciBhdXRyZSBjaG9zZSwgZXQgbGUgY2hvaXggZOKAmXVuIGZpY2hpZXIgcGFzc2UgcGFyIHVuIGJvdXRvbiBleHBsaWNpdGUuIExlIHJlY2FkcmFnZSwgY29tbXVuIMOgIHRvdXRlcyBsZXMgaW1hZ2VzIGR1IHNpdGUsIGEgc2EgcHJvcHJlIHBhcnRpZSA7IGVuIG1vZGUgYXZhdGFyLCBpbCBwcm9kdWl0IHVuIGNhcnLDqSwgYWZmaWNow6kgZW4gY2VyY2xlIG91IGVuIGNhcnLDqSBhcnJvbmRpLgoKTGUgcsOpc3VsdGF0LCBjw7R0w6kgYmFzZSwgdGllbnQgZW4gdW5lIGNvbG9ubmUgZGUgYFVzZXJgIDogbGEgY2zDqSBkZSBs4oCZaW1hZ2UgcmVjYWRyw6llIGRhbnMgbGUgc3RvY2thZ2UuIEzigJlhZHJlc3NlIHB1YmxpcXVlIGR1IHBvcnRyYWl0IHBvcnRlIGzigJlpZGVudGlmaWFudCBkdSBtZW1icmUsIGphbWFpcyBjZXR0ZSBjbMOpLgoKPFNjaGVtYU1vZGVsIG1vZGVsPSJVc2VyIiBzaG93cz0iaWQsZmlyc3ROYW1lLGxhc3ROYW1lLGltYWdlIiAvPgoKYGltYWdlYCwgbGEgdHJhY2UgdnVlIGF2ZWMgbOKAmWF1dGhlbnRpZmljYXRpb24sIG5lIHNlcnQgcGx1cyBxdeKAmWVuIHJlcGxpIHF1YW5kIGBhdmF0YXJgIGVzdCB2aWRlLgoKPFNjaGVtYU1pZ3JhdGlvbiAvPgoKIyMgTGEgY2Ftw6lyYSBmcm9udGFsZQo=')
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
Doc — 17.1 : SiteSettings.logoKey et SitePartner pour les logos (logos) ; 17.4 : User.avatar (avatar)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."