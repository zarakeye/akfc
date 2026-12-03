#!/usr/bin/env bash
# Doc — schéma au fil des chapitres : finder et corbeille (parties 15 et 16)
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"apps/web/content/docs/dev/finder/un-composant-des-adaptateurs.mdx" 2>/dev/null | grep -qF "migration: date_de_depot"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "migration: dossiers_et_libelles" "apps/web/content/docs/dev/stockage/un-explorateur-sur-un-sac-de-cles.mdx" 2>/dev/null || { echo "lancez d'abord apply-schema-7-partie-14b.sh"; exit 1; }
MODIFIED=("apps/web/content/docs/dev/finder/un-composant-des-adaptateurs.mdx" "apps/web/content/docs/dev/corbeille/jeter-retrouver-effacer.mdx" "apps/web/content/docs/dev/corbeille/les-versions-d-un-fichier.mdx")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; echo "  ↩ fichiers restaurés"; }
if grep -qF "migration: date_de_depot" "apps/web/content/docs/dev/finder/un-composant-des-adaptateurs.mdx" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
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
sub('apps/web/content/docs/dev/finder/un-composant-des-adaptateurs.mdx', 'ICAgICAgICBjYWxsOiBzdG9yYWdlLmdldE1ldGFkYXRhCiAgICAgICAgc2VjdGlvbjogQ2UgcXVlIGzigJlhZGFwdGF0ZXVyIHByb21ldAotLS0KCg==',
    'ICAgICAgICBjYWxsOiBzdG9yYWdlLmdldE1ldGFkYXRhCiAgICAgICAgc2VjdGlvbjogQ2UgcXVlIGzigJlhZGFwdGF0ZXVyIHByb21ldApzY2hlbWE6CiAgbWlncmF0aW9uOiBkYXRlX2RlX2RlcG90CiAgYWRkczoKICAgIE1lZGlhQXNzZXQ6IFt1cGxvYWRlZEF0XQotLS0KCg==')
sub('apps/web/content/docs/dev/finder/un-composant-des-adaptateurs.mdx', 'LSAqKmxlIHRlc3QgYGhhc05ld0RhdGFgKiogOiBzaSBhdWN1bmUgZmljaGUgbuKAmWFwcG9ydGUgZGUgbm91dmVhdXTDqSAobcOqbWUgZGF0ZSBkZSBjcsOpYXRpb24sIG3Dqm1lIHN0YXR1dCksIGxlIHN0b3JlIG7igJllc3QgcGFzIHRvdWNow6ksIGV0IHJpZW4gbmUgc2UgcmVkZXNzaW5lLgoKPENhbGxvdXQgdHlwZT0iY29uY2VwdCI+CkzigJlvcmRyZSBkZXMgc291cmNlcyBlc3QgbGUgbcOqbWUgY8O0dMOpIG5hdmlnYXRldXIgcXVlIGPDtHTDqSBzZXJ2ZXVyIDogbGUgc3RvY2thZ2UgZOKAmWFib3JkLCBwYXJjZSBxdeKAmWlsIGZhaXQgZm9pIGRlIGzigJlleGlzdGVuY2UgOyBsYSBiYXNlIGVuc3VpdGUsIHBhcmNlIHF14oCZZWxsZSBham91dGUgZHUgc2Vucy4gVW4gZmljaGllciBzYW5zIGZpY2hlIHPigJlhZmZpY2hlIDsgdW5lIGZpY2hlIHNhbnMgZmljaGllciwgamFtYWlzLgo=',
    'LSAqKmxlIHRlc3QgYGhhc05ld0RhdGFgKiogOiBzaSBhdWN1bmUgZmljaGUgbuKAmWFwcG9ydGUgZGUgbm91dmVhdXTDqSAobcOqbWUgZGF0ZSBkZSBjcsOpYXRpb24sIG3Dqm1lIHN0YXR1dCksIGxlIHN0b3JlIG7igJllc3QgcGFzIHRvdWNow6ksIGV0IHJpZW4gbmUgc2UgcmVkZXNzaW5lLgoKTGUgwqsgcXVhbmQgwrsgZXN0IHVuZSBjb2xvbm5lIHF1ZSBsYSB0YWJsZSBkZXMgZmljaGllcnMgbuKAmWF2YWl0IHBhcyBlbmNvcmUgOiBsYSAqKmRhdGUgZGUgZMOpcMO0dCoqLCBjZWxsZSBxdeKAmWFmZmljaGUgbGUgZmluZGVyIGV0IHF1ZSBzdWl0IGxlIHRyaSBwYXIgZGF0ZS4gRWxsZSBu4oCZZXN0IHBhcyBgY3JlYXRlZEF0YCA6IHBvdXIgdW4gZmljaGllciByZXByaXMgZGUgbOKAmWFuY2llbiBmb3Vybmlzc2V1ciwgbGEgbGlnbmUgZXN0IHLDqWNlbnRlLCBtYWlzIGxlIGTDqXDDtHQsIGx1aSwgZGF0ZSBkZSBiaWVuIGF2YW50IDsgbGEgcmVwcmlzZSB5IHJlY29waWUgbGEgZGF0ZSBk4oCZb3JpZ2luZS4KCjxTY2hlbWFNb2RlbCBtb2RlbD0iTWVkaWFBc3NldCIgc2hvd3M9ImlkLGZ1bGxQYXRoLG9yaWdpbmFsRmlsZU5hbWUsdXBsb2FkZXJVc2VySWQsY3JlYXRlZEF0IiAvPgoKPFNjaGVtYU1pZ3JhdGlvbiAvPgoKPENhbGxvdXQgdHlwZT0iY29uY2VwdCI+CkzigJlvcmRyZSBkZXMgc291cmNlcyBlc3QgbGUgbcOqbWUgY8O0dMOpIG5hdmlnYXRldXIgcXVlIGPDtHTDqSBzZXJ2ZXVyIDogbGUgc3RvY2thZ2UgZOKAmWFib3JkLCBwYXJjZSBxdeKAmWlsIGZhaXQgZm9pIGRlIGzigJlleGlzdGVuY2UgOyBsYSBiYXNlIGVuc3VpdGUsIHBhcmNlIHF14oCZZWxsZSBham91dGUgZHUgc2Vucy4gVW4gZmljaGllciBzYW5zIGZpY2hlIHPigJlhZmZpY2hlIDsgdW5lIGZpY2hlIHNhbnMgZmljaGllciwgamFtYWlzLgo=')
sub('apps/web/content/docs/dev/corbeille/jeter-retrouver-effacer.mdx', 'ICAgICAgICBjYWxsOiBwdXJnZUV4cGlyZWRUcmFzaAogICAgICAgIHNlY3Rpb246IENvbWJpZW4gZGUgdGVtcHMgbGEgY29yYmVpbGxlIGdhcmRlCi0tLQoK',
    'ICAgICAgICBjYWxsOiBwdXJnZUV4cGlyZWRUcmFzaAogICAgICAgIHNlY3Rpb246IENvbWJpZW4gZGUgdGVtcHMgbGEgY29yYmVpbGxlIGdhcmRlCnNjaGVtYToKICBtaWdyYXRpb246IHJlZ2xhZ2VzX2R1X3NpdGUKICBhZGRzOgogICAgU2l0ZVNldHRpbmdzOiBbaWQsIHRyYXNoUmV0ZW50aW9uRGF5cywgdXBkYXRlZEF0XQotLS0KCg==')
sub('apps/web/content/docs/dev/corbeille/jeter-retrouver-effacer.mdx', 'PC9DYWxsb3V0PgoKIyMgUsOpY2FwaXR1bGF0aWYKCg==',
    'PC9DYWxsb3V0PgoKCkNldHRlIGR1csOpZSBlc3QgbGUgcHJlbWllciByw6lnbGFnZSBkdSBzaXRlIHF1aSB2aXQgZW4gYmFzZS4gSWwgbHVpIGZhdXQgdW5lIHRhYmxlIDogYFNpdGVTZXR0aW5nc2AsIHVuZSBsaWduZSB1bmlxdWUsIGNvbW1lIGBTaXRlU3R5bGVgLCBxdWUgbOKAmWFkbWluaXN0cmF0aW9uIG1vZGlmaWUgZXQgcXVlIGxlIHNlcnZldXIgcmVsaXQuIEVsbGUgbmHDrnQgaWNpIGF2ZWMgY2Ugc2V1bCByw6lnbGFnZSA7IGxlIGxvZ28sIGxlcyBjb29yZG9ubsOpZXMgZHUgY2x1YiwgbGVzIG1lbnRpb25zIGzDqWdhbGVzIHPigJl5IGFqb3V0ZXJvbnQsIGNoYWN1biBhdSBjaGFwaXRyZSBxdWkgZW4gYSBiZXNvaW4uCgo8U2NoZW1hTW9kZWwgbW9kZWw9IlNpdGVTZXR0aW5ncyIgLz4KCjxTY2hlbWFNaWdyYXRpb24gLz4KCiMjIFLDqWNhcGl0dWxhdGlmCgo=')
sub('apps/web/content/docs/dev/corbeille/les-versions-d-un-fichier.mdx', 'ICAgICAgICBjYWxsOiBmaWxlVmVyc2lvbi5yZXN0b3JlCiAgICAgICAgc2VjdGlvbjogUmVzdGF1cmVyLCBj4oCZZXN0IMOpY2hhbmdlcgotLS0KCg==',
    'ICAgICAgICBjYWxsOiBmaWxlVmVyc2lvbi5yZXN0b3JlCiAgICAgICAgc2VjdGlvbjogUmVzdGF1cmVyLCBj4oCZZXN0IMOpY2hhbmdlcgpzY2hlbWE6CiAgbWlncmF0aW9uOiB2ZXJzaW9uc19kZV9maWNoaWVyCiAgYWRkczoKICAgIEZpbGVWZXJzaW9uOiBbaWQsIG1lZGlhQXNzZXRJZCwgbWVkaWFBc3NldCwgc3RvcmFnZUtleSwgb3JpZ2luYWxGaWxlTmFtZSwgbWltZVR5cGUsIGJ5dGVzLCB3aWR0aCwgaGVpZ2h0LCBkdXJhdGlvbiwgYXV0aG9ySWQsIGF1dGhvciwgdXBsb2FkZWRBdCwgY3JlYXRlZEF0LCBjb25maXJtZWRdCiAgICBNZWRpYUFzc2V0OiBbdmVyc2lvbnNdCiAgICBVc2VyOiBbYXV0aG9yZWRGaWxlVmVyc2lvbnNdCi0tLQoK')
sub('apps/web/content/docs/dev/corbeille/les-versions-d-un-fichier.mdx', 'ClVuZSB2ZXJzaW9uIG7igJllc3QgcGFzIHJhdHRhY2jDqWUgw6AgdW4gKipjaGVtaW4qKiwgbWFpcyDDoCBsYSAqKmxpZ25lKiogYE1lZGlhQXNzZXRgIGR1IGZpY2hpZXIgKGBGaWxlVmVyc2lvbi5tZWRpYUFzc2V0SWRgLCBlZmZhY8OpZSBlbiBjYXNjYWRlKS4gT3IgcmVub21tZXIsIGTDqXBsYWNlciwgamV0ZXIgZXQgcmVzdGF1cmVyIGdhcmRlbnQgbGEgbcOqbWUgbGlnbmUgOiBpbHMgZW4gY2hhbmdlbnQgc2V1bGVtZW50IGxlIGNoZW1pbiAoYHJld3JpdGVBc3NldFBhdGhzYCwgY2hhcGl0cmUgwqsgTW9kaWZpZXIgc2FucyBjYXNzZXIgwrspLiBMZXMgdmVyc2lvbnMgc3VpdmVudCBkb25jIGxldXIgZmljaGllciBwYXJ0b3V0LCBzYW5zIHVuZSBsaWduZSBkZSBjb2RlIGRhbnMgY2VzIG9ww6lyYXRpb25zLiBRdWFuZCBsZSBmaWNoaWVyIGVzdCBlZmZhY8OpIGTDqWZpbml0aXZlbWVudCwgc2VzIHZlcnNpb25zIHBhcnRlbnQgYXZlYyBzYSBsaWduZSA7IGxldXJzIGNvcGllcyBkYW5zIGxlIHN0b2NrYWdlLCBkZXZlbnVlcyBvcnBoZWxpbmVzLCBzb250IGVmZmFjw6llcyBwYXIgbGEgcHVyZ2UgZGUgbGEgbnVpdCwgcXVpIGNvbXBhcmUgbGVzIG9iamV0cyBkZSBgX3ZlcnNpb25zL2AgYXV4IGxpZ25lcyByZXN0YW50ZXMuCgo8Q2FsbG91dCB0eXBlPSJpbnNpZ2h0Ij4K',
    'ClVuZSB2ZXJzaW9uIG7igJllc3QgcGFzIHJhdHRhY2jDqWUgw6AgdW4gKipjaGVtaW4qKiwgbWFpcyDDoCBsYSAqKmxpZ25lKiogYE1lZGlhQXNzZXRgIGR1IGZpY2hpZXIgKGBGaWxlVmVyc2lvbi5tZWRpYUFzc2V0SWRgLCBlZmZhY8OpZSBlbiBjYXNjYWRlKS4gT3IgcmVub21tZXIsIGTDqXBsYWNlciwgamV0ZXIgZXQgcmVzdGF1cmVyIGdhcmRlbnQgbGEgbcOqbWUgbGlnbmUgOiBpbHMgZW4gY2hhbmdlbnQgc2V1bGVtZW50IGxlIGNoZW1pbiAoYHJld3JpdGVBc3NldFBhdGhzYCwgY2hhcGl0cmUgwqsgTW9kaWZpZXIgc2FucyBjYXNzZXIgwrspLiBMZXMgdmVyc2lvbnMgc3VpdmVudCBkb25jIGxldXIgZmljaGllciBwYXJ0b3V0LCBzYW5zIHVuZSBsaWduZSBkZSBjb2RlIGRhbnMgY2VzIG9ww6lyYXRpb25zLiBRdWFuZCBsZSBmaWNoaWVyIGVzdCBlZmZhY8OpIGTDqWZpbml0aXZlbWVudCwgc2VzIHZlcnNpb25zIHBhcnRlbnQgYXZlYyBzYSBsaWduZSA7IGxldXJzIGNvcGllcyBkYW5zIGxlIHN0b2NrYWdlLCBkZXZlbnVlcyBvcnBoZWxpbmVzLCBzb250IGVmZmFjw6llcyBwYXIgbGEgcHVyZ2UgZGUgbGEgbnVpdCwgcXVpIGNvbXBhcmUgbGVzIG9iamV0cyBkZSBgX3ZlcnNpb25zL2AgYXV4IGxpZ25lcyByZXN0YW50ZXMuCgpMYSB0YWJsZSBkZXMgdmVyc2lvbnMgbmHDrnQgaWNpIDoKCjxTY2hlbWFNb2RlbCBtb2RlbD0iRmlsZVZlcnNpb24iIC8+Cgpgc3RvcmFnZUtleWAgZMOpc2lnbmUgbGEgY29waWUgZGUgbOKAmWFuY2llbiBjb250ZW51IGRhbnMgbGUgc3RvY2thZ2UgOyB0YWlsbGUsIGZvcm1hdCBldCBkaW1lbnNpb25zIHNvbnQgY2V1eCBkZSBjZSBjb250ZW51LWzDoCwgcGFzIGR1IGZpY2hpZXIgYWN0dWVsLiBgY29uZmlybWVkYCBlc3QgbGEgc2Vjb25kZSBtb2l0acOpIGRlIMKrIHByw6lwYXJlciwgcHVpcyBjb25maXJtZXIgwrsgOiB1bmUgdmVyc2lvbiByZXN0w6llIG5vbiBjb25maXJtw6llIGVzdCBuZXR0b3nDqWUuIEzigJlhdXRldXIgZXN0IGZhY3VsdGF0aWYgOiBzb24gZMOpcGFydCBuZSBkb2l0IHBhcyBlZmZhY2VyIGzigJloaXN0b2lyZSBkdSBmaWNoaWVyLgoKPFNjaGVtYURpYWdyYW0gLz4KCjxTY2hlbWFNaWdyYXRpb24gLz4KCjxDYWxsb3V0IHR5cGU9Imluc2lnaHQiPgo=')
print("  édits ok (6 substitutions, 0 fichiers créés, 0 remplacés)")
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
Doc — 15.1 : MediaAsset.uploadedAt (date_de_depot) ; 16.1 : SiteSettings naît avec la durée de la corbeille (reglages_du_site) ; 16.2 : FileVersion (versions_de_fichier)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."