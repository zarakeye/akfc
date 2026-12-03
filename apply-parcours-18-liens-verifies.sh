#!/usr/bin/env bash
# Doc — les liens vers la doc vérifiés
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"scripts/check-doc-components.mjs" 2>/dev/null | grep -qF "lien(s)"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "Ce qui appartient aux membres" "apps/web/content/docs/dev/legal/plan-membres.mdx" 2>/dev/null || { echo "lancez d'abord apply-parcours-17-parties-29-31.sh"; exit 1; }
MODIFIED=("scripts/check-doc-components.mjs" "apps/web/content/docs/admin/creer-un-utilisateur.mdx" "apps/web/content/docs/admin/droit-a-l-image-des-photos.mdx")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; rmdir -p "apps/web/content/docs/dev/actualites" 2>/dev/null || true; echo "  ↩ fichiers restaurés"; }
if grep -qF "lien(s)" "scripts/check-doc-components.mjs" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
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
sub('scripts/check-doc-components.mjs', 'ICogLSBEZSBtw6ptZSBwb3VyIGNoYXF1ZSA8Q2YgdmVycz0i4oCmIiBzZWN0aW9uPSLigKYiPiAodW4gcmVudm9pIMKrIGNmLiDCuykgZXQgY2hhcXVlIDxDaGFwaXRyZSB2ZXJzPSLigKYiPgogKiAgICh1biBjaGFwaXRyZSBjaXTDqSBkYW5zIHVuIHBsYW4gZGUgcGFydGllKS4KICogLSBDaGFxdWUgPENhbGxvdXQgdHlwZT0i4oCmIj4gdXRpbGlzZSB1biB0eXBlIGNvbm51IGR1IGNvbXBvc2FudCAoc2lub24gaWwgcydhZmZpY2hlIHNhbnMgY291bGV1cikuCiAqIC0gQ2hhcXVlIHRlcm1lIGQndW4gZ2xvc3NhaXJlIChnbG9zc2FyeS48ZXNwYWNlPi5qc29uIDogZGV2LCBndWlkZSwgYWRtaW4pIGEgdW5lIGTDqWZpbml0aW9uIGNvdXJ0ZSwK',
    'ICogLSBEZSBtw6ptZSBwb3VyIGNoYXF1ZSA8Q2YgdmVycz0i4oCmIiBzZWN0aW9uPSLigKYiPiAodW4gcmVudm9pIMKrIGNmLiDCuykgZXQgY2hhcXVlIDxDaGFwaXRyZSB2ZXJzPSLigKYiPgogKiAgICh1biBjaGFwaXRyZSBjaXTDqSBkYW5zIHVuIHBsYW4gZGUgcGFydGllKS4KICogLSBDaGFxdWUgbGllbiBNYXJrZG93biB2ZXJzIGxhIGRvYywgYFt0ZXh0ZV0oL2RvY3MvZXNwYWNlL3BhZ2UjYW5jcmUpYCwgdmlzZSB1bmUgcGFnZSBxdWkgZXhpc3RlCiAqICAgKHBhZ2UubWR4IG91IHBhZ2UvaW5kZXgubWR4KSBldCwgc+KAmWlsIGEgdW5lIGFuY3JlLCB1biB0aXRyZSBkZSBjZXR0ZSBwYWdlIGRvbnQgY+KAmWVzdCBsZSBzbHVnLgogKiAgIFVuIGxpZW4gbuKAmWEgcGFzIGRlIG51bcOpcm8gcXVpIHNlIHDDqXJpbWUsIG1haXMgdW5lIHBhZ2UgcmVub21tw6llIGxlIGNhc3NlIHNhbnMgYnJ1aXQuCiAqIC0gQ2hhcXVlIDxDYWxsb3V0IHR5cGU9IuKApiI+IHV0aWxpc2UgdW4gdHlwZSBjb25udSBkdSBjb21wb3NhbnQgKHNpbm9uIGlsIHMnYWZmaWNoZSBzYW5zIGNvdWxldXIpLgogKiAtIENoYXF1ZSB0ZXJtZSBkJ3VuIGdsb3NzYWlyZSAoZ2xvc3NhcnkuPGVzcGFjZT4uanNvbiA6IGRldiwgZ3VpZGUsIGFkbWluKSBhIHVuZSBkw6lmaW5pdGlvbiBjb3VydGUsCg==')
sub('scripts/check-doc-components.mjs', 'bGV0IGNhbGxvdXRzID0gMDsKbGV0IHJlZnMgPSAwOwpmb3IgKGNvbnN0IGZpbGUgb2Ygd2FsayhET0NTKSkgewogIGNvbnN0IHNyYyA9IGZzLnJlYWRGaWxlU3luYyhmaWxlLCAidXRmOCIpOwo=',
    'bGV0IGNhbGxvdXRzID0gMDsKbGV0IHJlZnMgPSAwOwpsZXQgbGlua3MgPSAwOwovLyBNw6ptZSBjYWxjdWwgcXVlIHNsdWdpZnlIZWFkaW5nLnRzIChsZXMgYW5jcmVzIGRlcyB0aXRyZXMpLgpjb25zdCBzbHVnaWZ5ID0gKHRleHQpID0+CiAgdGV4dC50b0xvd2VyQ2FzZSgpLm5vcm1hbGl6ZSgiTkZEIikucmVwbGFjZSgvW1x1MDMwMC1cdTAzNmZdL2csICIiKS5yZXBsYWNlKC9gKFteYF0rKWAvZywgIiQxIikKICAgIC5yZXBsYWNlKC9cWyhbXlxdXSspXF1cKFteKV0rXCkvZywgIiQxIikucmVwbGFjZSgvXC8vZywgIi0iKS5yZXBsYWNlKC9bXlx3XHMtXS9nLCAiIikudHJpbSgpCiAgICAucmVwbGFjZSgvXHMrL2csICItIikucmVwbGFjZSgvLSsvZywgIi0iKTsKZm9yIChjb25zdCBmaWxlIG9mIHdhbGsoRE9DUykpIHsKICBjb25zdCBzcmMgPSBmcy5yZWFkRmlsZVN5bmMoZmlsZSwgInV0ZjgiKTsK')
sub('scripts/check-doc-components.mjs', 'ICAvLyBIb3JzIGNvZGUgOiB1biBleGVtcGxlIMOpY3JpdCBlbnRyZSBhY2NlbnRzIGdyYXZlcyBuJ2VzdCBwYXMgdW4gcmVudm9pLgogIGNvbnN0IHByb3NlID0gc3JjLnJlcGxhY2UoL2BgYFtcc1xTXSo/YGBgL2csICIiKS5yZXBsYWNlKC9gW15gXG5dKmAvZywgIiIpOwogIGZvciAoY29uc3QgbSBvZiBwcm9zZS5tYXRjaEFsbCgvPChDZnxDaGFwaXRyZSlcYihbXj5dKik+L2cpKSB7CiAgICByZWZzICs9IDE7Cg==',
    'ICAvLyBIb3JzIGNvZGUgOiB1biBleGVtcGxlIMOpY3JpdCBlbnRyZSBhY2NlbnRzIGdyYXZlcyBuJ2VzdCBwYXMgdW4gcmVudm9pLgogIGNvbnN0IHByb3NlID0gc3JjLnJlcGxhY2UoL2BgYFtcc1xTXSo/YGBgL2csICIiKS5yZXBsYWNlKC9gW15gXG5dKmAvZywgIiIpOwogIGZvciAoY29uc3QgbSBvZiBwcm9zZS5tYXRjaEFsbCgvXF1cKFwvZG9jc1wvKFteKSNcc10rKSg/OiMoW14pXHNdKykpP1wpL2cpKSB7CiAgICBsaW5rcyArPSAxOwogICAgY29uc3QgWywgdGFyZ2V0LCBhbmNob3JdID0gbTsKICAgIGNvbnN0IGZpbGUgPSBbcGF0aC5qb2luKERPQ1MsIGAke3RhcmdldH0ubWR4YCksIHBhdGguam9pbihET0NTLCB0YXJnZXQsICJpbmRleC5tZHgiKV0uZmluZCgoZikgPT4gZnMuZXhpc3RzU3luYyhmKSk7CiAgICBpZiAoIWZpbGUpIHsgZXJyb3JzLnB1c2goYCR7cmVsfSA6IGxpZW4gdmVycyDCqyAvZG9jcy8ke3RhcmdldH0gwrssIHBhZ2UgaW50cm91dmFibGVgKTsgY29udGludWU7IH0KICAgIGlmIChhbmNob3IgJiYgIVsuLi5oZWFkaW5ncyhmcy5yZWFkRmlsZVN5bmMoZmlsZSwgInV0ZjgiKSldLnNvbWUoKGgpID0+IHNsdWdpZnkoaCkgPT09IGFuY2hvcikpIHsKICAgICAgZXJyb3JzLnB1c2goYCR7cmVsfSA6IGxpZW4gdmVycyDCqyAvZG9jcy8ke3RhcmdldH0jJHthbmNob3J9IMK7LCBzZWN0aW9uIGludHJvdXZhYmxlYCk7CiAgICB9CiAgfQogIGZvciAoY29uc3QgbSBvZiBwcm9zZS5tYXRjaEFsbCgvPChDZnxDaGFwaXRyZSlcYihbXj5dKik+L2cpKSB7CiAgICByZWZzICs9IDE7Cg==')
sub('scripts/check-doc-components.mjs', 'ICBwcm9jZXNzLmV4aXQoMSk7Cn0KY29uc29sZS5sb2coYOKckyBjb21wb3NhbnRzIGRlIGxhIGRvYyA6ICR7cHJvbWlzZXN9IHByb21lc3NlKHMpLCAke3JlZnN9IHJlbnZvaShzKSwgJHtjYWxsb3V0c30gZW5jYWRyw6kocyksICR7dGVybXN9IHRlcm1lKHMpIGRhbnMgbGVzIGdsb3NzYWlyZXMsIHRvdXQgZXhpc3RlYCk7Cg==',
    'ICBwcm9jZXNzLmV4aXQoMSk7Cn0KY29uc29sZS5sb2coYOKckyBjb21wb3NhbnRzIGRlIGxhIGRvYyA6ICR7cHJvbWlzZXN9IHByb21lc3NlKHMpLCAke3JlZnN9IHJlbnZvaShzKSwgJHtsaW5rc30gbGllbihzKSwgJHtjYWxsb3V0c30gZW5jYWRyw6kocyksICR7dGVybXN9IHRlcm1lKHMpIGRhbnMgbGVzIGdsb3NzYWlyZXMsIHRvdXQgZXhpc3RlYCk7Cg==')
sub('apps/web/content/docs/admin/creer-un-utilisateur.mdx', 'MS4gQ2xpcXVleiBzdXIgKipDcsOpZXIgdW4gdXRpbGlzYXRldXIqKi4KMi4gU29uICoqYWRyZXNzZSBlLW1haWwqKiA6IGVsbGUgc2VydCDDoCBzZSBjb25uZWN0ZXIuIFVuZSBhZHJlc3NlIGTDqWrDoCB1dGlsaXPDqWUgcGFyIHVuIG1lbWJyZSBlc3QgcmVmdXPDqWUuCjMuIFNvbiAqKnN0YXR1dCoqIDogKipBZG1pbmlzdHJhdGV1cioqLCAqKkluc3RydWN0ZXVyKiosICoqQnVyZWF1KiosIG91IHJpZW4gZGUgY29jaMOpIHBvdXIgdW4gc2ltcGxlIG1lbWJyZS4gQ2Ugc29udCBsZXMgZ3JvdXBlcyBzeXN0w6htZSAodm9pciDCqyBHw6lyZXIgdW4gZ3JvdXBlIMK7KSA6IHVuIGFkbWluaXN0cmF0ZXVyLCB1biBpbnN0cnVjdGV1ciBvdSB1biBtZW1icmUgZHUgYnVyZWF1IGVzdCAqKm1hamV1ciBkJ29mZmljZSoqLCBldCBsJ8OpdGFwZSBkZSBsYSBtYWpvcml0w6kgZGlzcGFyYcOudC4KNC4gU2VzICoqYXV0cmVzIGdyb3VwZXMqKiwgZmFjdWx0YXRpZnMgOiBpbHMgZMOpY2lkZW50IGRlIGNlIHF1J2lsIHZvaXQgKGRvY3VtZW50cyBkZSBncm91cGUsIGVzcGFjZXMgY29sbGFib3JhdGlmcykuCjUuIFNlcyAqKmNvdXJzKiosIGZhY3VsdGF0aWZzLiBBdmVjIGxlIHN0YXR1dCAqKkluc3RydWN0ZXVyKiosIGQnYWJvcmQgbGVzICoqY291cnMgZG9ubsOpcyoqIChpbCBlbiBkZXZpZW50IGwnaW5zdHJ1Y3RldXIgYXR0aXRyw6ksIMOgIGxhIHBsYWNlIGRlIGNlbHVpIGluZGlxdcOpIHN1ciBsYSBsaWduZSksIHB1aXMgbGVzIGF1dHJlcyBjb3VycyBxdSdpbCBzdWl0LCBncmF0dWl0ZW1lbnQsIHNhbnMgw6p0cmUgw6lsw6h2ZS4gUG91ciB1biBzaW1wbGUgbWVtYnJlLCBjb2NoZXIgdW4gY291cnMgcG91ciBlbmZhbnRzIG91IGFkb2xlc2NlbnRzIChwYXN0aWxsZSAqKm1pbmV1cnMqKiksIGNvbW1lIGxlIFRjaG95IExlZSBGdXQgZHUgamV1ZGkgcG91ciBsZXMgMTItMTYgYW5zLCBncmlzZSBsZXMgYXV0cmVzIGNvdXJzLCBzYXVmIGNldXggKipUb3VzIHB1YmxpY3MqKiwgZXQgcHLDqS1jb2NoZSAqKk1pbmV1cioqLgo=',
    'MS4gQ2xpcXVleiBzdXIgKipDcsOpZXIgdW4gdXRpbGlzYXRldXIqKi4KMi4gU29uICoqYWRyZXNzZSBlLW1haWwqKiA6IGVsbGUgc2VydCDDoCBzZSBjb25uZWN0ZXIuIFVuZSBhZHJlc3NlIGTDqWrDoCB1dGlsaXPDqWUgcGFyIHVuIG1lbWJyZSBlc3QgcmVmdXPDqWUuCjMuIFNvbiAqKnN0YXR1dCoqIDogKipBZG1pbmlzdHJhdGV1cioqLCAqKkluc3RydWN0ZXVyKiosICoqQnVyZWF1KiosIG91IHJpZW4gZGUgY29jaMOpIHBvdXIgdW4gc2ltcGxlIG1lbWJyZS4gQ2Ugc29udCBsZXMgZ3JvdXBlcyBzeXN0w6htZSAodm9pciBbR8OpcmVyIHVuIGdyb3VwZV0oL2RvY3MvYWRtaW4vZ2VyZXItdW4tZ3JvdXBlKSkgOiB1biBhZG1pbmlzdHJhdGV1ciwgdW4gaW5zdHJ1Y3RldXIgb3UgdW4gbWVtYnJlIGR1IGJ1cmVhdSBlc3QgKiptYWpldXIgZCdvZmZpY2UqKiwgZXQgbCfDqXRhcGUgZGUgbGEgbWFqb3JpdMOpIGRpc3BhcmHDrnQuCjQuIFNlcyAqKmF1dHJlcyBncm91cGVzKiosIGZhY3VsdGF0aWZzIDogaWxzIGTDqWNpZGVudCBkZSBjZSBxdSdpbCB2b2l0IChkb2N1bWVudHMgZGUgZ3JvdXBlLCBlc3BhY2VzIGNvbGxhYm9yYXRpZnMpLgo1LiBTZXMgKipjb3VycyoqLCBmYWN1bHRhdGlmcy4gQXZlYyBsZSBzdGF0dXQgKipJbnN0cnVjdGV1cioqLCBkJ2Fib3JkIGxlcyAqKmNvdXJzIGRvbm7DqXMqKiAoaWwgZW4gZGV2aWVudCBsJ2luc3RydWN0ZXVyIGF0dGl0csOpLCDDoCBsYSBwbGFjZSBkZSBjZWx1aSBpbmRpcXXDqSBzdXIgbGEgbGlnbmUpLCBwdWlzIGxlcyBhdXRyZXMgY291cnMgcXUnaWwgc3VpdCwgZ3JhdHVpdGVtZW50LCBzYW5zIMOqdHJlIMOpbMOodmUuIFBvdXIgdW4gc2ltcGxlIG1lbWJyZSwgY29jaGVyIHVuIGNvdXJzIHBvdXIgZW5mYW50cyBvdSBhZG9sZXNjZW50cyAocGFzdGlsbGUgKiptaW5ldXJzKiopLCBjb21tZSBsZSBUY2hveSBMZWUgRnV0IGR1IGpldWRpIHBvdXIgbGVzIDEyLTE2IGFucywgZ3Jpc2UgbGVzIGF1dHJlcyBjb3Vycywgc2F1ZiBjZXV4ICoqVG91cyBwdWJsaWNzKiosIGV0IHByw6ktY29jaGUgKipNaW5ldXIqKi4K')
sub('apps/web/content/docs/admin/droit-a-l-image-des-photos.mdx', 'LSBVbiByZWZ1cyBwb3VyIGwnZXNwYWNlIG1lbWJyZXMgOiBhdmVydGlzc2VtZW50IHNldWxlbWVudC4KClVuIG1lbWJyZSBwZXV0IGF1c3NpIHJlZnVzZXIgKip1bmUqKiBwaG90byBwcsOpY2lzZSBkZXB1aXMgc2EgcGFnZSDCqyBPw7kgaidhcHBhcmFpcyDCuyA6IGVsbGUgcGFzc2UgYXUgcm91Z2UsIGxlcyBhdXRyZXMgcmVzdGVudCBjb21tZSBzb24gYXV0b3Jpc2F0aW9uIGxlIGRpdC4gRGFucyBsYSBmZW7DqnRyZSBkZXMgdGFncywgaWwgcG9ydGUgYWxvcnMgbGEgbWVudGlvbiDCqyBhIHJlZnVzw6kgY2V0dGUgcGhvdG8gwrsuCgojIyBMZSByYXBwb3J0IMKrIERyb2l0IMOgIGwnaW1hZ2UgwrsK',
    'LSBVbiByZWZ1cyBwb3VyIGwnZXNwYWNlIG1lbWJyZXMgOiBhdmVydGlzc2VtZW50IHNldWxlbWVudC4KClVuIG1lbWJyZSBwZXV0IGF1c3NpIHJlZnVzZXIgKip1bmUqKiBwaG90byBwcsOpY2lzZSBkZXB1aXMgc2EgcGFnZSBbwqsgT8O5IGonYXBwYXJhaXMgwrtdKC9kb2NzL2d1aWRlL291LWotYXBwYXJhaXMpIDogZWxsZSBwYXNzZSBhdSByb3VnZSwgbGVzIGF1dHJlcyByZXN0ZW50IGNvbW1lIHNvbiBhdXRvcmlzYXRpb24gbGUgZGl0LiBEYW5zIGxhIGZlbsOqdHJlIGRlcyB0YWdzLCBpbCBwb3J0ZSBhbG9ycyBsYSBtZW50aW9uIMKrIGEgcmVmdXPDqSBjZXR0ZSBwaG90byDCuy4KCiMjIExlIHJhcHBvcnQgwqsgRHJvaXQgw6AgbCdpbWFnZSDCuwo=')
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
Doc : check-doc-components vérifie aussi les liens Markdown [texte](/docs/…#ancre) des trois espaces (page et section existantes) ; deux renvois en texte brut de la doc admin deviennent des liens

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."