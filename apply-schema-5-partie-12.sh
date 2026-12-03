#!/usr/bin/env bash
# Doc — schéma au fil des chapitres : l'authentification (partie 12)
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"apps/web/content/docs/dev/auth/le-modele-et-le-contrat.mdx" 2>/dev/null | grep -qF "migration: authentification"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "migration: site_style" "apps/web/content/docs/dev/donnees/ecrire-et-faire-evoluer.mdx" 2>/dev/null || { echo "lancez d'abord apply-schema-4-partie-9.sh"; exit 1; }
MODIFIED=("apps/web/content/docs/dev/auth/le-modele-et-le-contrat.mdx" "apps/web/content/docs/dev/auth/les-droits-par-les-groupes.mdx" "apps/web/src/features/docs/entities/SchemaDiagram.tsx")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; echo "  ↩ fichiers restaurés"; }
if grep -qF "migration: authentification" "apps/web/content/docs/dev/auth/le-modele-et-le-contrat.mdx" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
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
sub('apps/web/content/docs/dev/auth/le-modele-et-le-contrat.mdx', 'ICBNZW1iZXJHcm91cE1lbWJlcnNoaXA6IFtncm91cElkLCB1c2VySWQsIGFjY2Vzc10KICBWZXJpZmljYXRpb246IFtpZGVudGlmaWVyLCB2YWx1ZSwgZXhwaXJlc0F0XQotLS0KCg==',
    'ICBNZW1iZXJHcm91cE1lbWJlcnNoaXA6IFtncm91cElkLCB1c2VySWQsIGFjY2Vzc10KICBWZXJpZmljYXRpb246IFtpZGVudGlmaWVyLCB2YWx1ZSwgZXhwaXJlc0F0XQpzY2hlbWE6CiAgbWlncmF0aW9uOiBhdXRoZW50aWZpY2F0aW9uCiAgYWRkczoKICAgIFVzZXI6IFtlbWFpbFZlcmlmaWVkLCBsYXN0TG9naW5BdCwgaW1hZ2UsIHByZWZlcmVuY2VzLCBwYXNzd29yZFJlc2V0VG9rZW5zXQogICAgUGFzc3dvcmRSZXNldFRva2VuOiBbaWQsIGNyZWF0ZWRBdCwgZXhwaXJlc0F0LCB1c2VkQXQsIHRva2VuSGFzaCwgdXNlcklkLCB1c2VyLCByZXF1ZXN0SXAsIHVzZXJBZ2VudF0KICAgIFZlcmlmaWNhdGlvbjogW2lkLCBpZGVudGlmaWVyLCB2YWx1ZSwgZXhwaXJlc0F0LCBjcmVhdGVkQXQsIHVwZGF0ZWRBdF0KICAgIFByZWZlcmVuY2VzOiBbaWQsIGRpc3BsYXlFbWFpbCwgZGlzcGxheVBob25lLCBkYXJrTW9kZSwgdXNlcklkLCBkZXNjcmlwdGlvbiwgdXNlcl0KLS0tCgo=')
sub('apps/web/content/docs/dev/auth/le-modele-et-le-contrat.mdx', 'ClNlc3Npb25zIGV0IGpldG9ucyBzb250IGVmZmFjw6lzIGF2ZWMgbGUgbWVtYnJlIChgQ2FzY2FkZWAsIHBvc8OpIGRlIGzigJlhdXRyZSBjw7R0w6kgZGUgbGEgcmVsYXRpb24pLiBgcHJlZmVyZW5jZXNgIGZhaXQgZXhjZXB0aW9uIDogdW4gbW9kw6hsZSBwcsOpdnUsIGphbWFpcyBicmFuY2jDqSwgZG9udCBsYSByZWxhdGlvbiBibG9xdWVyYWl0IGxhIHN1cHByZXNzaW9uIGTigJl1biBtZW1icmUgc+KAmWlsIGV4aXN0YWl0IHVuZSBsaWduZS4gTm91cyB5IHJldmVub25zIHBsdXMgYmFzLgoKPENhbGxvdXQgdHlwZT0iaW5zaWdodCI+Cg==',
    'ClNlc3Npb25zIGV0IGpldG9ucyBzb250IGVmZmFjw6lzIGF2ZWMgbGUgbWVtYnJlIChgQ2FzY2FkZWAsIHBvc8OpIGRlIGzigJlhdXRyZSBjw7R0w6kgZGUgbGEgcmVsYXRpb24pLiBgcHJlZmVyZW5jZXNgIGZhaXQgZXhjZXB0aW9uIDogdW4gbW9kw6hsZSBwcsOpdnUsIGphbWFpcyBicmFuY2jDqSwgZG9udCBsYSByZWxhdGlvbiBibG9xdWVyYWl0IGxhIHN1cHByZXNzaW9uIGTigJl1biBtZW1icmUgc+KAmWlsIGV4aXN0YWl0IHVuZSBsaWduZS4gTm91cyB5IHJldmVub25zIHBsdXMgYmFzLgoKVm9pY2kgYFVzZXJgIMOgIGxhIGZpbiBkZSBjZSBjaGFwaXRyZSA6IGxlIG5veWF1IHF1aSBzZXJ0IMOgIHNlIGNvbm5lY3RlciwgZXQgY2UgcXVlIGzigJlhdXRoZW50aWZpY2F0aW9uIGx1aSBham91dGUuCgo8U2NoZW1hTW9kZWwgbW9kZWw9IlVzZXIiIHNob3dzPSJpZCxlbWFpbCxwYXNzd29yZCxpc0ZpcnN0TG9naW4iIC8+Cgo8Q2FsbG91dCB0eXBlPSJpbnNpZ2h0Ij4K')
sub('apps/web/content/docs/dev/auth/le-modele-et-le-contrat.mdx', 'U3VwcHJpbWVyIHVuZSB0cmFjZSwgY+KAmWVzdCB1bmUgbWlncmF0aW9uLCBkb25jIHVuZSBkw6ljaXNpb24gOiB2w6lyaWZpZXIgZOKAmWFib3JkIHF14oCZYXVjdW5lIGRvbm7DqWUgZGUgcHJvZHVjdGlvbiBu4oCZeSB2aXQgKHVuZSB0YWJsZSB2aWRlIHNlIHN1cHByaW1lIHNhbnMgcmVncmV0KSwgZXQgc3VwcHJpbWVyIGNoYW1wIGV0IGNvZGUgZGFucyBsZSBtw6ptZSBjb21taXQuIExlIGNvbW1lbnRhaXJlIOKaoCBkdSBzY2jDqW1hIGVzdCBsw6AgcG91ciBxdWUgcGVyc29ubmUgbmUgYsOidGlzc2UgZGVzc3VzIGVuIGF0dGVuZGFudC4KPC9DYWxsb3V0PgoKLS0tCgojIyBMYSBjaGHDrm5lIFNlc3Npb24g4oaSIFVzZXIg4oaSIGdyb3VwZSBBZG1pbmlzdHJhdGV1cnMK',
    'U3VwcHJpbWVyIHVuZSB0cmFjZSwgY+KAmWVzdCB1bmUgbWlncmF0aW9uLCBkb25jIHVuZSBkw6ljaXNpb24gOiB2w6lyaWZpZXIgZOKAmWFib3JkIHF14oCZYXVjdW5lIGRvbm7DqWUgZGUgcHJvZHVjdGlvbiBu4oCZeSB2aXQgKHVuZSB0YWJsZSB2aWRlIHNlIHN1cHByaW1lIHNhbnMgcmVncmV0KSwgZXQgc3VwcHJpbWVyIGNoYW1wIGV0IGNvZGUgZGFucyBsZSBtw6ptZSBjb21taXQuIExlIGNvbW1lbnRhaXJlIOKaoCBkdSBzY2jDqW1hIGVzdCBsw6AgcG91ciBxdWUgcGVyc29ubmUgbmUgYsOidGlzc2UgZGVzc3VzIGVuIGF0dGVuZGFudC4KPC9DYWxsb3V0PgoKIyMgQ2UgcXVlIGNlIGNoYXBpdHJlIGFqb3V0ZSBhdSBzY2jDqW1hCgpDZSBjaGFwaXRyZSBmYWl0IG5hw650cmUgY2UgcXVlIGzigJlhdXRoZW50aWZpY2F0aW9uIGdhcmRlIGVuIHBsdXMgZHUgbm95YXUgOiBsYSBkZXJuacOocmUgY29ubmV4aW9uLCBsZSBqZXRvbiBkZSByw6lpbml0aWFsaXNhdGlvbiwgZXQgbGVzIHRyYWNlcyBkZSBsYSBzZWN0aW9uIHByw6ljw6lkZW50ZS4gQ2VzIHRyYWNlcyBzb250IGFycml2w6llcyBkYW5zIG5vdHJlIGJhc2UgYXZlYyB1bmUgbGlicmFpcmllIGTigJlhdXRoZW50aWZpY2F0aW9uIGFiYW5kb25uw6llIGRlcHVpcyA7IG5vdXMgbGVzIGNyw6lvbnMgaWNpIHBhcmNlIHF14oCZZWxsZXMgeSBzb250LCBldCB1bmUgbWlncmF0aW9uIGRlIG5ldHRveWFnZSBsZXMgcmV0aXJlcmEuIFRhaXJlIHVuZSB0YWJsZSBxdWkgZXhpc3RlIGZlcmFpdCB1biBzY2jDqW1hIGRlIGRvY3VtZW50YXRpb24gcGx1cyBwcm9wcmUgcXVlIGxlIHZyYWkgOiB1biBtYXV2YWlzIGd1aWRlLgoKPFNjaGVtYURpYWdyYW0gLz4KCjxTY2hlbWFNaWdyYXRpb24gLz4KCi0tLQoKIyMgTGEgY2hhw65uZSBTZXNzaW9uIOKGkiBVc2VyIOKGkiBncm91cGUgQWRtaW5pc3RyYXRldXJzCg==')
sub('apps/web/content/docs/dev/auth/les-droits-par-les-groupes.mdx', 'ICBNZW1iZXJHcm91cE1lbWJlcnNoaXA6IFtncm91cElkLCB1c2VySWQsIGFjY2Vzc10KICBQYWdlVmlzaWJpbGl0eTogW2tleSwgcHVibGlzaGVkXQotLS0KCg==',
    'ICBNZW1iZXJHcm91cE1lbWJlcnNoaXA6IFtncm91cElkLCB1c2VySWQsIGFjY2Vzc10KICBQYWdlVmlzaWJpbGl0eTogW2tleSwgcHVibGlzaGVkXQpzY2hlbWE6CiAgbWlncmF0aW9uOiBwYWdlc19lbl9jb25zdHJ1Y3Rpb24KICBhZGRzOgogICAgUGFnZVZpc2liaWxpdHk6IFtrZXksIHB1Ymxpc2hlZCwgdXBkYXRlZEF0XQotLS0KCg==')
sub('apps/web/content/docs/dev/auth/les-droits-par-les-groupes.mdx', 'TGEgbcOqbWUgcsOoZ2xlIOKAlCBhZG1pbmlzdHJhdGV1ciBvdSBub24g4oCUIHNlcnQgaWNpIMOgIGNob2lzaXIgKipxdW9pIGFmZmljaGVyKiosIGV0IG5vbiDDoCByZWZ1c2VyIHVuZSBhY3Rpb24uIEVsbGUgcGFzc2UgcGFyIGxhIG3Dqm1lIHNvdXJjZSA6IGxhIHNlc3Npb24gZXQgc29uIGBpc0FkbWluYC4KCiMjIMOAIHN1aXZyZQoK',
    'TGEgbcOqbWUgcsOoZ2xlIOKAlCBhZG1pbmlzdHJhdGV1ciBvdSBub24g4oCUIHNlcnQgaWNpIMOgIGNob2lzaXIgKipxdW9pIGFmZmljaGVyKiosIGV0IG5vbiDDoCByZWZ1c2VyIHVuZSBhY3Rpb24uIEVsbGUgcGFzc2UgcGFyIGxhIG3Dqm1lIHNvdXJjZSA6IGxhIHNlc3Npb24gZXQgc29uIGBpc0FkbWluYC4KCk/DuSB2aXQgbOKAmcOpdGF0IMKrIHB1Ymxpw6llIMK7IGTigJl1bmUgcGFnZSA/IERhbnMgdW5lIHBldGl0ZSB0YWJsZSwgdW5lIGxpZ25lIHBhciBwYWdlIMOpZGl0b3JpYWxlLCBxdWUgbGEgY2zDqSBkw6lzaWduZSAoYGhvbWVgLCBgYXNzb2NpYXRpb25gLCBgY29udGFjdHNgKSA6Cgo8U2NoZW1hTW9kZWwgbW9kZWw9IlBhZ2VWaXNpYmlsaXR5IiAvPgoKVW5lIHBhZ2Ugc2FucyBsaWduZSBlc3QgdW5lIHBhZ2UgcXVpIG7igJlhIGphbWFpcyDDqXTDqSBwdWJsacOpZSA6IGxlIHNpdGUgbGEgbW9udHJlIMKrIGVuIGNvbnN0cnVjdGlvbiDCuy4gUGFzIGRlIHJlbGF0aW9uLCBwYXMgZOKAmWlkZW50aWZpYW50IHRlY2huaXF1ZSA6IGxhIGNsw6kgc3VmZml0LCBldCBlbGxlIGVzdCBsaXNpYmxlIGRhbnMgbGEgYmFzZS4KCjxTY2hlbWFNaWdyYXRpb24gLz4KCiMjIMOAIHN1aXZyZQoK')
sub('apps/web/src/features/docs/entities/SchemaDiagram.tsx', 'ICAvLyBMZXMgbW9kw6hsZXMgZHUgY2hhcGl0cmUsIHB1aXMgbGV1cnMgdm9pc2lucyBkw6lqw6AgbsOpcy4KICBjb25zdCBmb2N1cyA9IFsuLi5zdGFnZS5hZGRzLmtleXMoKV07CiAgY29uc3QgbGlua3MgPSBtYXAubGlua3MuZmlsdGVyKChsKSA9PiBsaW5rQm9ybihsKSAmJiAoZm9jdXMuaW5jbHVkZXMobC5mcm9tKSB8fCBmb2N1cy5pbmNsdWRlcyhsLnRvKSkpOwogIGNvbnN0IG5hbWVzID0gWy4uLm5ldyBTZXQoWy4uLmZvY3VzLCAuLi5saW5rcy5mbGF0TWFwKChsKSA9PiBbbC5mcm9tLCBsLnRvXSldKV07Cgo=',
    'ICAvLyBMZXMgbW9kw6hsZXMgZHUgY2hhcGl0cmUsIHB1aXMgbGV1cnMgdm9pc2lucyBkw6lqw6AgbsOpcy4KICBjb25zdCBmb2N1cyA9IFsuLi5zdGFnZS5hZGRzLmtleXMoKV07CiAgLy8gVW4gbW9kw6hsZSBxdWkgbmHDrnQgaWNpIG1vbnRyZSB0b3V0ZXMgc2VzIHJlbGF0aW9ucyA7IHVuIG1vZMOobGUgc2V1bGVtZW50IGVucmljaGksIHNlcyByZWxhdGlvbnMKICAvLyBub3V2ZWxsZXMgOiBzaW5vbiBgVXNlcmAsIHF1ZSBwcmVzcXVlIHRvdXQgZMOpc2lnbmUsIHJhbcOobmVyYWl0IHRvdXQgbGUgc2Now6ltYSDDoCBjaGFxdWUgY2hhcGl0cmUuCiAgY29uc3QgYm9ybkhlcmUgPSAobTogc3RyaW5nKSA9PiAhc3RhZ2UuYmVmb3JlLmhhcyhtKSAmJiBzdGFnZS5hZGRzLmhhcyhtKTsKICBjb25zdCBsaW5rcyA9IG1hcC5saW5rcy5maWx0ZXIoKGwpID0+IGxpbmtCb3JuKGwpICYmIChsaW5rTmV3KGwpIHx8IGJvcm5IZXJlKGwuZnJvbSkgfHwgYm9ybkhlcmUobC50bykpKTsKICBjb25zdCBuYW1lcyA9IFsuLi5uZXcgU2V0KFsuLi5mb2N1cywgLi4ubGlua3MuZmxhdE1hcCgobCkgPT4gW2wuZnJvbSwgbC50b10pXSldOwoK')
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
Doc — 12.2 : ce que l'authentification ajoute (authentification), PasswordResetToken et les traces Verification, Preferences, emailVerified, image ; 12.9 : PageVisibility (pages_en_construction) ; le diagramme ne montre d'un modèle enrichi que ses relations nouvelles

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."