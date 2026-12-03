#!/usr/bin/env bash
# Vocabulaire — « mock » plutôt que « doublure »
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"apps/web/content/docs/dev/qualite/tester-avec-la-base.mdx" 2>/dev/null | grep -qF "### Les mocks"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "vi.hoisted" "packages/backend/src/modules/imageConsent/guardianLink.int.test.ts" 2>/dev/null || { echo "lancez d'abord apply-tests-5-lien-du-parent.sh"; exit 1; }
MODIFIED=("apps/web/src/features/docs/glossary/glossary.dev.json" "apps/web/content/docs/dev/qualite/tester-avec-la-base.mdx" "packages/backend/src/modules/imageConsent/guardianLink.int.test.ts")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; rmdir -p "apps/web/content/docs/dev/actualites" 2>/dev/null || true; echo "  ↩ fichiers restaurés"; }
if grep -qF "### Les mocks" "apps/web/content/docs/dev/qualite/tester-avec-la-base.mdx" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
if [ ${#MODIFIED[@]} -gt 0 ] && ! git diff --quiet HEAD -- "${MODIFIED[@]}" 2>/dev/null; then echo "❌ modifications non commitées dans des fichiers que ce script modifie (rien n'a été touché) :"; git diff --name-only HEAD -- "${MODIFIED[@]}" | head -5; exit 1; fi
trap 'restore' ERR


python3 - <<'PY'
import base64
import difflib, re
def _fuzzy(path, s, old, new):
    # Ancre introuvable telle quelle : on applique chaque changement avec le plus petit contexte unique.
    to = lambda t: re.findall(r"\w+|\s+|[^\w\s]", t)
    A, B = to(old), to(new)
    oa = [0]; [oa.append(oa[-1] + len(x)) for x in A]
    ob = [0]; [ob.append(ob[-1] + len(x)) for x in B]
    hunks = []
    for tag, i1, i2, j1, j2 in difflib.SequenceMatcher(None, A, B, autojunk=False).get_opcodes():
        if tag == "equal": continue
        if hunks and i1 - hunks[-1][1] <= 2: hunks[-1] = (hunks[-1][0], i2, hunks[-1][2], j2)
        else: hunks.append((i1, i2, j1, j2))
    for i1, i2, j1, j2 in reversed(hunks):
        c1, c2, d1, d2 = oa[i1], oa[i2], ob[j1], ob[j2]
        for k in range(6, 2000, 6):
            a = old[max(0, c1 - k):c1]; b = new[d2:d2 + k]
            n = s.count(a + old[c1:c2] + b)
            if n == 1:
                s = s.replace(a + old[c1:c2] + b, a + new[d1:d2] + b); break
            if n == 0 or (len(a) < k and d2 + k > len(new)):
                raise AssertionError((path, "changement introuvable", old[c1:c2][:60], new[d1:d2][:60], "après", a[-50:]))
    return s
spec_skip_done = False
def sub(path, old, new):
    old, new = base64.b64decode(old).decode(), base64.b64decode(new).decode()
    s = open(path, encoding="utf-8").read()
    if s.count(old) == 0 and s.count(new) == 1 and spec_skip_done: return  # déjà fait par un script précédent
    s = s.replace(old, new) if s.count(old) == 1 else _fuzzy(path, s, old, new)
    open(path, "w", encoding="utf-8").write(s)
sub('apps/web/src/features/docs/glossary/glossary.dev.json', 'ICAiaWQiOiAiZG91Ymx1cmUiLAogICJ0ZXJtZSI6ICJkb3VibHVyZSIsCiAgInZhcmlhbnRlcyI6IFsKICAgImRvdWJsdXJlIiwKICAgImRvdWJsdXJlcyIKICBdLAogICJkZWZpbml0aW9uIjogIlVuZSBmYXVzc2UgdmVyc2lvbiBk4oCZdW4gbW9kdWxlLCBkw6ljbGFyw6llIGRhbnMgdW4gdGVzdCAoYHZpLm1vY2tgKSA6IG3Dqm1lcyBub21zLCBtw6ptZSBmb3JtZSwgbWFpcyBlbGxlIGZhaXQgY2UgcXVlIGxlIHRlc3QgbHVpIGRlbWFuZGUsIGNvbW1lIGdhcmRlciBsZSBqZXRvbiBk4oCZdW4gZS1tYWlsIGF1IGxpZXUgZGUgbOKAmWVudm95ZXIuIiwKICAiYW5nbGFpcyI6IHsKICAgImZvcm1lIjogIm1vY2siLAogICAic29ydGUiOiAidHJhZHVpdCIKICB9LAogICJkZWZpbmlFbiI6IHsKICAgInZlcnMiOiAiZGV2L3F1YWxpdGUvdGVzdGVyLWF2ZWMtbGEtYmFzZSIsCiAgICJzZWN0aW9uIjogIkxlcyBkb3VibHVyZXMiCg==',
    'ICAiaWQiOiAibW9jayIsCiAgInRlcm1lIjogIm1vY2siLAogICJ2YXJpYW50ZXMiOiBbCiAgICJtb2NrIiwKICAgIm1vY2tzIiwKICAgImRvdWJsdXJlIGRlIHRlc3QiLAogICAiZG91Ymx1cmVzIGRlIHRlc3QiLAogICAiZG91Ymx1cmUiLAogICAiZG91Ymx1cmVzIgogIF0sCiAgImRlZmluaXRpb24iOiAiVW5lIGZhdXNzZSB2ZXJzaW9uIGTigJl1biBtb2R1bGUsIGTDqWNsYXLDqWUgZGFucyB1biB0ZXN0IChgdmkubW9ja2ApIDogbcOqbWVzIG5vbXMsIG3Dqm1lIGZvcm1lLCBtYWlzIGVsbGUgZmFpdCBjZSBxdWUgbGUgdGVzdCBsdWkgZGVtYW5kZSwgY29tbWUgZ2FyZGVyIGxlIGpldG9uIGTigJl1biBlLW1haWwgYXUgbGlldSBkZSBs4oCZZW52b3llci4gUGFyZm9pcyB0cmFkdWl0IMKrIGRvdWJsdXJlIGRlIHRlc3QgwrsuIiwKICAiYW5nbGFpcyI6IHsKICAgImZvcm1lIjogIm1vY2siLAogICAic29ydGUiOiAiaWRlbnRpcXVlIgogIH0sCiAgImRlZmluaUVuIjogewogICAidmVycyI6ICJkZXYvcXVhbGl0ZS90ZXN0ZXItYXZlYy1sYS1iYXNlIiwKICAgInNlY3Rpb24iOiAiTGVzIG1vY2tzIgo=')
sub('apps/web/content/docs/dev/qualite/tester-avec-la-base.mdx', 'IyMjIExlcyBkb3VibHVyZXMKCkNlcyByw6hnbGVzIGVudm9pZW50IGRlcyBlLW1haWxzIGV0IHJhbmdlbnQgdW4gUERGIGRhbnMgbGUgc3RvY2thZ2UgZGVzIGZpY2hpZXJzLiBEw6ltYXJyZXIgTWFpbHBpdCBldCBTZWF3ZWVkRlMgcG91ciBjZXMgdGVzdHMgc2VyYWl0IHBvc3NpYmxlLCBtYWlzIGlsIGZhdWRyYWl0IGVuc3VpdGUgYWxsZXIgbGlyZSBsYSBib8OudGUgZGUgTWFpbHBpdCBwb3VyIHkgcmV0cm91dmVyIGxlIGxpZW4uIExlIHRlc3QgcmVtcGxhY2UgcGx1dMO0dCBjZXMgZGV1eCBtb2R1bGVzIHBhciBkZXMgKipkb3VibHVyZXMqKiAoKm1vY2tzKikgOiBkZSBmYXVzc2VzIHZlcnNpb25zLCBkw6ljbGFyw6llcyBhdmVjIGB2aS5tb2NrYCwgcXVpIG9udCBsZXMgbcOqbWVzIG5vbXMgZXQgbGEgbcOqbWUgZm9ybWUgcXVlIGxlcyB2cmFpZXMsIG1haXMgZm9udCBjZSBxdWUgbGUgdGVzdCBsZXVyIGRlbWFuZGUuCg==',
    'IyMjIExlcyBtb2NrcwoKQ2VzIHLDqGdsZXMgZW52b2llbnQgZGVzIGUtbWFpbHMgZXQgcmFuZ2VudCB1biBQREYgZGFucyBsZSBzdG9ja2FnZSBkZXMgZmljaGllcnMuIETDqW1hcnJlciBNYWlscGl0IGV0IFNlYXdlZWRGUyBwb3VyIGNlcyB0ZXN0cyBzZXJhaXQgcG9zc2libGUsIG1haXMgaWwgZmF1ZHJhaXQgZW5zdWl0ZSBhbGxlciBsaXJlIGxhIGJvw650ZSBkZSBNYWlscGl0IHBvdXIgeSByZXRyb3V2ZXIgbGUgbGllbi4gTGUgdGVzdCByZW1wbGFjZSBwbHV0w7R0IGNlcyBkZXV4IG1vZHVsZXMgcGFyIGRlcyAqKm1vY2tzKiogKCptb2NrKiwgcGFyZm9pcyB0cmFkdWl0IMKrIGRvdWJsdXJlIGRlIHRlc3QgwrspIDogZGUgZmF1c3NlcyB2ZXJzaW9ucywgZMOpY2xhcsOpZXMgYXZlYyBgdmkubW9ja2AsIHF1aSBvbnQgbGVzIG3Dqm1lcyBub21zIGV0IGxhIG3Dqm1lIGZvcm1lIHF1ZSBsZXMgdnJhaWVzLCBtYWlzIGZvbnQgY2UgcXVlIGxlIHRlc3QgbGV1ciBkZW1hbmRlLgo=')
sub('apps/web/content/docs/dev/qualite/tester-avec-la-base.mdx', 'ICBzbmlwcGV0VGl0bGU9IkxhIGRvdWJsdXJlIGRlIGzigJllLW1haWwgZ2FyZGUgbGUgamV0b24sIG91IMOpY2hvdWUgc3VyIGRlbWFuZGUiCiAgZnVsbEZpbGVUaXRsZT0iVm9pciBsZSBmaWNoaWVyIGNvbXBsZXQiCi8+CgpMYSBkb3VibHVyZSBkZSBs4oCZZS1tYWlsIG5vdGUgbGUgamV0b24gcXVlIGxlIHBhcmVudCBhdXJhaXQgcmXDp3UgOiBsZSB0ZXN0IHPigJllbiBzZXJ0IGVuc3VpdGUgY29tbWUgbGUgcGFyZW50LCBlbiB2YWxpZGFudC4gT24gcGV1dCBhdXNzaSBsdWkgZGVtYW5kZXIgZOKAmcOpY2hvdWVyLCBwb3VyIHbDqXJpZmllciBxdWUgbGEgZGVtYW5kZSBlc3QgbmV1dHJhbGlzw6llLgoKPENhbGxvdXQgdHlwZT0id2FybmluZyI+CioqUXVhbmQgcmVtcGxhY2VyIHVuIG1vZHVsZSwgZXQgcXVhbmQgc3VydG91dCBwYXMuKiogT24gcmVtcGxhY2UgY2UgcXVpIGVzdCAqKmF1dG91cioqIGRlIGxhIHLDqGdsZSAobOKAmWVudm9pIGTigJllLW1haWxzLCBsZSBzdG9ja2FnZSksIGphbWFpcyBjZSBxdWkgKiplc3QqKiBsYSByw6hnbGUuIEljaSwgbGEgYmFzZSByZXN0ZSByw6llbGxlIDogY+KAmWVzdCBlbGxlIHF1aSBnYXJhbnRpdCBs4oCZdXNhZ2UgdW5pcXVlLiBTaSBvbiBsYSByZW1wbGHDp2FpdCBhdXNzaSwgbGUgdGVzdCB2w6lyaWZpZXJhaXQgbGEgZG91Ymx1cmUsIHBhcyBsZSBjb2RlLgo=',
    'ICBzbmlwcGV0VGl0bGU9IkxlIG1vY2sgZGUgbOKAmWUtbWFpbCBnYXJkZSBsZSBqZXRvbiwgb3Ugw6ljaG91ZSBzdXIgZGVtYW5kZSIKICBmdWxsRmlsZVRpdGxlPSJWb2lyIGxlIGZpY2hpZXIgY29tcGxldCIKLz4KCkxlIG1vY2sgZGUgbOKAmWUtbWFpbCBub3RlIGxlIGpldG9uIHF1ZSBsZSBwYXJlbnQgYXVyYWl0IHJlw6d1IDogbGUgdGVzdCBz4oCZZW4gc2VydCBlbnN1aXRlIGNvbW1lIGxlIHBhcmVudCwgZW4gdmFsaWRhbnQuIE9uIHBldXQgYXVzc2kgbHVpIGRlbWFuZGVyIGTigJnDqWNob3VlciwgcG91ciB2w6lyaWZpZXIgcXVlIGxhIGRlbWFuZGUgZXN0IG5ldXRyYWxpc8OpZS4KCjxDYWxsb3V0IHR5cGU9Indhcm5pbmciPgoqKlF1YW5kIHJlbXBsYWNlciB1biBtb2R1bGUsIGV0IHF1YW5kIHN1cnRvdXQgcGFzLioqIE9uIHJlbXBsYWNlIGNlIHF1aSBlc3QgKiphdXRvdXIqKiBkZSBsYSByw6hnbGUgKGzigJllbnZvaSBk4oCZZS1tYWlscywgbGUgc3RvY2thZ2UpLCBqYW1haXMgY2UgcXVpICoqZXN0KiogbGEgcsOoZ2xlLiBJY2ksIGxhIGJhc2UgcmVzdGUgcsOpZWxsZSA6IGPigJllc3QgZWxsZSBxdWkgZ2FyYW50aXQgbOKAmXVzYWdlIHVuaXF1ZS4gU2kgb24gbGEgcmVtcGxhw6dhaXQgYXVzc2ksIGxlIHRlc3QgdsOpcmlmaWVyYWl0IGxlIG1vY2ssIHBhcyBsZSBjb2RlLgo=')
sub('apps/web/content/docs/dev/qualite/tester-avec-la-base.mdx', 'LSBDZSBxdeKAmWVzdCB1bmUgZG91Ymx1cmUsIGNlIHF14oCZb24gYSBsZSBkcm9pdCBkZSByZW1wbGFjZXIsIGV0IGNlIHF14oCZb24gbmUgcmVtcGxhY2UgamFtYWlzLgo=',
    'LSBDZSBxdeKAmWVzdCB1biBtb2NrLCBjZSBxdeKAmW9uIGEgbGUgZHJvaXQgZGUgcmVtcGxhY2VyLCBldCBjZSBxdeKAmW9uIG5lIHJlbXBsYWNlIGphbWFpcy4K')
sub('packages/backend/src/modules/imageConsent/guardianLink.int.test.ts', 'ICogTCdlLW1haWwgZXQgbGUgc3RvY2thZ2UgZHUgUERGIHNvbnQgcmVtcGxhY8OpcyBwYXIgZGVzIERPVUJMVVJFUyAoYHZpLm1vY2tgKSA6IGxhIGRvdWJsdXJlIGRlCg==',
    'ICogTCdlLW1haWwgZXQgbGUgc3RvY2thZ2UgZHUgUERGIHNvbnQgcmVtcGxhY8OpcyBwYXIgZGVzIE1PQ0tTIChgdmkubW9ja2ApIDogbGUgbW9jayBkZQo=')
print("  édits ok (5 substitutions, 0 fichiers créés, 0 remplacés)")
PY
trap - ERR

[ "${AKFC_APPLY_ONLY:-0}" = "1" ] && { echo "Appliqué (sans vérification ni commit)."; exit 0; }
node scripts/build-procedure-map.mjs --write >/dev/null 2>&1 || { echo "❌ carte des procédures : échec"; restore; exit 1; }
echo "== pnpm check =="
if pgrep -f "next dev" >/dev/null 2>&1; then
  echo "  (pnpm dev tourne : vérification sans effacer .next)"
  CHECK="node scripts/check-next-conventions.mjs && node scripts/check-tour-targets.mjs && node scripts/check-doc-entities.mjs && node scripts/check-doc-snippets.mjs && node scripts/check-doc-components.mjs && node scripts/check-doc-installs.mjs && pnpm test && pnpm typecheck && pnpm lint"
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
Vocabulaire : « mock » plutôt que « doublure » — le terme usuel en France passe en tête dans le texte (section « Les mocks »), glossaire « mock » (identique en anglais) avec « doublure de test » en variante

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."