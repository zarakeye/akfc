#!/usr/bin/env bash
# Anglais — les trois usages de hash
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"apps/web/content/docs/dev/auth/pourquoi-une-chaine.mdx" 2>/dev/null | grep -qF "Le même mot sert pour trois usages"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "un **routeur** (*router*) regroupe" "apps/web/content/docs/dev/domaine/comprendre-le-domaine.mdx" 2>/dev/null || { echo "lancez d'abord apply-anglais-4-lot-2.sh"; exit 1; }
MODIFIED=("apps/web/content/docs/dev/auth/pourquoi-une-chaine.mdx" "apps/web/content/docs/dev/demarrer/les-outils.mdx" "apps/web/content/docs/dev/stockage/un-stockage-objet.mdx" "apps/web/src/features/docs/glossary/glossary.dev.json")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; rmdir -p "apps/web/content/docs/dev/actualites" 2>/dev/null || true; echo "  ↩ fichiers restaurés"; }
if grep -qF "Le même mot sert pour trois usages" "apps/web/content/docs/dev/auth/pourquoi-une-chaine.mdx" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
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
sub('apps/web/content/docs/dev/auth/pourquoi-une-chaine.mdx', 'CiMjIyBFeHBpcmVyLCByw6l2b3F1ZXIK',
    'CkxlIG3Dqm1lIG1vdCBzZXJ0IHBvdXIgdHJvaXMgdXNhZ2VzLCBxdWkgbmUgZGVtYW5kZW50IHBhcyBsZSBtw6ptZSBjYWxjdWwuIFBvdXIgbOKAmSoqaW50w6lncml0w6kqKiAowqsgY2UgZmljaGllciBhLXQtaWwgY2hhbmfDqSA/IMK7KSwgaWwgZmF1dCB1biBoYXNoIHJhcGlkZSA6IGPigJllc3QgbGUgY2FzIGR1IHZlcnJvdSBkZSBwbnBtLCBkZXMgbWlncmF0aW9ucyBQcmlzbWEsIGRlIGxhIHNvbW1lIGRlIGNvbnRyw7RsZSBkdSBzdG9ja2FnZS4gUG91ciB1biAqKnNlY3JldCBxdeKAmW9uIG5lIGdhcmRlIHBhcyoqLCB0b3V0IGTDqXBlbmQgZGUgY2UgcXXigJl1biBhdHRhcXVhbnQgcGV1dCBlc3NheWVyLiBVbiBtb3QgZGUgcGFzc2UgaHVtYWluIHNlIGRldmluZSA6IGlsIGZhdXQgdW4gaGFzaCAqKmxlbnQgZXQgc2Fsw6kqKiwgYmNyeXB0LiBVbiBqZXRvbiBkZSAzMiBvY3RldHMgYWzDqWF0b2lyZXMgbmUgc2UgZGV2aW5lIHBhcyA6IFNIQS0yNTYsIHJhcGlkZSwgc3VmZml0IChj4oCZZXN0IGxlIGNhcyBkZXMgbGllbnMgwqsgbW90IGRlIHBhc3NlIG91Ymxpw6kgwrsgZXQgZGUgY29uc2VudGVtZW50KS4gRW5maW4sIHVuZSAqKnNpZ25hdHVyZSoqIGVzdCB1biBoYXNoIGNhbGN1bMOpIGF2ZWMgdW5lIGNsw6kgc2VjcsOodGUsIHVuICoqSE1BQyoqICgqSGFzaC1iYXNlZCBNZXNzYWdlIEF1dGhlbnRpY2F0aW9uIENvZGUqKSA6IHNldWwgcXVpIGNvbm5hw650IGxhIGNsw6kgcGV1dCBsYSBwcm9kdWlyZS4gTGUgSldUIGRlIHNlc3Npb24gKGBIUzI1NmApIGV0IGxlcyBVUkwgcHLDqXNpZ27DqWVzIGVuIHNvbnQuCgojIyMgRXhwaXJlciwgcsOpdm9xdWVyCg==')
sub('apps/web/content/docs/dev/demarrer/les-outils.mdx', 'CkwnaW1hZ2UgZGUgcHJvZHVjdGlvbiBwcm9jw6hkZSBkZSBsYSBtw6ptZSBmYcOnb24sIGF1IHRvdXQgZMOpYnV0IGRlIHNhIGNvbnN0cnVjdGlvbiA6Cg==',
    'CkNlIHN1ZmZpeGUgZXN0IHVuICoqaGFzaCoqIChlbiBmcmFuw6dhaXMsIHVuZSAqZW1wcmVpbnRlKikgOiB1bmUgY291cnRlIHZhbGV1ciBjYWxjdWzDqWUgw6AgcGFydGlyIGQndW4gY29udGVudSwgaWNpIGxlIHByb2dyYW1tZSBwbnBtIHTDqWzDqWNoYXJnw6kuIExlIG3Dqm1lIGNvbnRlbnUgZG9ubmUgdG91am91cnMgbGUgbcOqbWUgaGFzaCwgbGEgbW9pbmRyZSBkaWZmw6lyZW5jZSBlbiBkb25uZSB1biBhdXRyZSwgZXQgb24gbmUgcGV1dCBwYXMgcmVtb250ZXIgZHUgaGFzaCBhdSBjb250ZW51LiBDb3JlcGFjayByZWNhbGN1bGUgbGUgaGFzaCBkZSBjZSBxdSdpbCBhIHTDqWzDqWNoYXJnw6kgZXQgbGUgY29tcGFyZSDDoCBjZWx1aS1jaSA6IHMnaWxzIGRpZmbDqHJlbnQsIGxlIGZpY2hpZXIgYSDDqXTDqSBhYsOubcOpIG91IHJlbXBsYWPDqS4gTGUgbW90IHJldmllbmRyYSBzb3V2ZW50LCBwb3VyIGQnYXV0cmVzIHVzYWdlcyA8Q2YgdmVycz0iZGV2L2F1dGgvcG91cnF1b2ktdW5lLWNoYWluZSIgc2VjdGlvbj0iVW4gaGFzaCBu4oCZZXN0IHBhcyB1biBjaGlmZnJlbWVudCIgLz4uCgpMJ2ltYWdlIGRlIHByb2R1Y3Rpb24gcHJvY8OoZGUgZGUgbGEgbcOqbWUgZmHDp29uLCBhdSB0b3V0IGTDqWJ1dCBkZSBzYSBjb25zdHJ1Y3Rpb24gOgo=')
sub('apps/web/content/docs/dev/stockage/un-stockage-objet.mdx', 'RGFucyBsYSBzYW5kYm94LCBsZSBzZXJ2ZXVyIGpvaW50IGxlIHN0b2NrYWdlIHBhciBzb24gbm9tIGRlIHNlcnZpY2UgRG9ja2VyIChgc3RvcmFnZTo4MzMzYCksIHF1ZSBsZSBuYXZpZ2F0ZXVyIG5lIGNvbm5hw650IHBhcyA6IGxlcyBVUkwgcXVpIGx1aSBzb250IGRlc3RpbsOpZXMgZG9pdmVudCB2aXNlciB1bmUgYXV0cmUgYWRyZXNzZSAoYFIyX1BVQkxJQ19FTkRQT0lOVGApLiBMZSBzZWNvbmQgcsOpZ2xhZ2UgY29uY2VybmUgbGEgKipzb21tZSBkZSBjb250csO0bGUqKiA6IHVuIGhhc2ggZHUgY29udGVudSwgcXVlIGxlIHN0b2NrYWdlIHJlY2FsY3VsZSDDoCBsYSByw6ljZXB0aW9uIHBvdXIgdsOpcmlmaWVyIHF1ZSByaWVuIG7igJlhIMOpdMOpIGFiw65tw6kgZW4gcm91dGUuIFBhciBkw6lmYXV0LCBsZSBTREsgbGEgY2FsY3VsZSBldCBsYSBzY2VsbGUgZGFucyBsYSByZXF1w6p0ZS4gTWFpcyB1bmUgVVJMIHByw6lzaWduw6llIGVzdCBmYWJyaXF1w6llICoqYXZhbnQqKiBs4oCZZW52b2ksIHF1YW5kIGxlIHNlcnZldXIgbuKAmWEgcGFzIGxlIGZpY2hpZXIgOiBsZSBTREsgY2FsY3VsZXJhaXQgbGUgaGFzaCBk4oCZdW4gY29ycHMgdmlkZS4gTGUgc3RvY2thZ2UsIFIyIGNvbW1lIFNlYXdlZWRGUywgY29tcGFyZXJhaXQgZW5zdWl0ZSBjZSBoYXNoIMOgIGNlbHVpIGR1IHZyYWkgZmljaGllciBlbnZvecOpIHBhciBsZSBuYXZpZ2F0ZXVyLCBldCBsZSByZWZ1c2VyYWl0LiBgcmVxdWVzdENoZWNrc3VtQ2FsY3VsYXRpb246ICJXSEVOX1JFUVVJUkVEImAgcsOpc2VydmUgZG9uYyBsZSBjYWxjdWwgYXV4IG9ww6lyYXRpb25zIHF1aSBs4oCZZXhpZ2VudC4K',
    'RGFucyBsYSBzYW5kYm94LCBsZSBzZXJ2ZXVyIGpvaW50IGxlIHN0b2NrYWdlIHBhciBzb24gbm9tIGRlIHNlcnZpY2UgRG9ja2VyIChgc3RvcmFnZTo4MzMzYCksIHF1ZSBsZSBuYXZpZ2F0ZXVyIG5lIGNvbm5hw650IHBhcyA6IGxlcyBVUkwgcXVpIGx1aSBzb250IGRlc3RpbsOpZXMgZG9pdmVudCB2aXNlciB1bmUgYXV0cmUgYWRyZXNzZSAoYFIyX1BVQkxJQ19FTkRQT0lOVGApLiBMZSBzZWNvbmQgcsOpZ2xhZ2UgY29uY2VybmUgbGEgKipzb21tZSBkZSBjb250csO0bGUqKiAoKmNoZWNrc3VtKikgOiB1biBoYXNoIGR1IGNvbnRlbnUsIHF1ZSBsZSBzdG9ja2FnZSByZWNhbGN1bGUgw6AgbGEgcsOpY2VwdGlvbiBwb3VyIHbDqXJpZmllciBxdWUgcmllbiBu4oCZYSDDqXTDqSBhYsOubcOpIGVuIHJvdXRlLiBQYXIgZMOpZmF1dCwgbGUgU0RLIGxhIGNhbGN1bGUgZXQgbGEgc2NlbGxlIGRhbnMgbGEgcmVxdcOqdGUuIE1haXMgdW5lIFVSTCBwcsOpc2lnbsOpZSBlc3QgZmFicmlxdcOpZSAqKmF2YW50KiogbOKAmWVudm9pLCBxdWFuZCBsZSBzZXJ2ZXVyIG7igJlhIHBhcyBsZSBmaWNoaWVyIDogbGUgU0RLIGNhbGN1bGVyYWl0IGxlIGhhc2ggZOKAmXVuIGNvcnBzIHZpZGUuIExlIHN0b2NrYWdlLCBSMiBjb21tZSBTZWF3ZWVkRlMsIGNvbXBhcmVyYWl0IGVuc3VpdGUgY2UgaGFzaCDDoCBjZWx1aSBkdSB2cmFpIGZpY2hpZXIgZW52b3nDqSBwYXIgbGUgbmF2aWdhdGV1ciwgZXQgbGUgcmVmdXNlcmFpdC4gYHJlcXVlc3RDaGVja3N1bUNhbGN1bGF0aW9uOiAiV0hFTl9SRVFVSVJFRCJgIHLDqXNlcnZlIGRvbmMgbGUgY2FsY3VsIGF1eCBvcMOpcmF0aW9ucyBxdWkgbOKAmWV4aWdlbnQuCg==')
sub('apps/web/content/docs/dev/stockage/un-stockage-objet.mdx', 'TGUgc2VydmV1ciBwcmVuZCB1bmUgb3DDqXJhdGlvbiBwcsOpY2lzZSDigJQgYFBVVGAgZGUgbOKAmW9iamV0IGBBS0ZDL2NvdXJzZXMvdGNob3ktbGVlLWZ1dC9zYWx1dC1maW5hbC5qcGdgLCBkZSB0eXBlIGBpbWFnZS9qcGVnYCwgdmFsYWJsZSBjaW5xIG1pbnV0ZXMg4oCULCBldCBsYSAqKnNpZ25lKiogYXZlYyBzb24gc2VjcmV0IChwcm90b2NvbGUgQVdTIFNpZ25hdHVyZSBWNCkuIExhIHNpZ25hdHVyZSBlc3QgdW4gaGFzaCA6IGVsbGUgZXN0IHByb2R1aXRlIHBhciBsZSBzZWNyZXQsIG1haXMgbmUgbGUgY29udGllbnQgcGFzLiBFbGxlIGVzdCBham91dMOpZSDDoCBs4oCZVVJMLCBhdmVjIGxlcyBwYXJhbcOodHJlcyBxdeKAmWVsbGUgY291dnJlLgo=',
    'TGUgc2VydmV1ciBwcmVuZCB1bmUgb3DDqXJhdGlvbiBwcsOpY2lzZSDigJQgYFBVVGAgZGUgbOKAmW9iamV0IGBBS0ZDL2NvdXJzZXMvdGNob3ktbGVlLWZ1dC9zYWx1dC1maW5hbC5qcGdgLCBkZSB0eXBlIGBpbWFnZS9qcGVnYCwgdmFsYWJsZSBjaW5xIG1pbnV0ZXMg4oCULCBldCBsYSAqKnNpZ25lKiogYXZlYyBzb24gc2VjcmV0IChwcm90b2NvbGUgQVdTIFNpZ25hdHVyZSBWNCkuIExhIHNpZ25hdHVyZSBlc3QgdW4gaGFzaCBjYWxjdWzDqSAqKmF2ZWMqKiBsZSBzZWNyZXQgKHVuIEhNQUMpIDogc2V1bCBsZSBzZXJ2ZXVyIHBldXQgbGEgcHJvZHVpcmUsIGV0IGVsbGUgbmUgY29udGllbnQgcGFzIGxlIHNlY3JldC4gRWxsZSBlc3QgYWpvdXTDqWUgw6AgbOKAmVVSTCwgYXZlYyBsZXMgcGFyYW3DqHRyZXMgcXXigJllbGxlIGNvdXZyZS4K')
sub('apps/web/src/features/docs/glossary/glossary.dev.json', 'ICAiZGVmaW5pdGlvbiI6ICJMZSByw6lzdWx0YXQgZOKAmXVuIGNhbGN1bCDDoCBzZW5zIHVuaXF1ZSBzdXIgdW5lIGRvbm7DqWUgKHVuIG1vdCBkZSBwYXNzZSkgOiBvbiBwZXV0IHbDqXJpZmllciBxdeKAmXVuZSBzYWlzaWUgcmVkb25uZSBsZSBtw6ptZSBoYXNoLCBqYW1haXMgcmV0cm91dmVyIGxhIGRvbm7DqWUuIiwK',
    'ICAiZGVmaW5pdGlvbiI6ICJVbmUgY291cnRlIHZhbGV1ciBjYWxjdWzDqWUgw6AgcGFydGlyIGTigJl1biBjb250ZW51LCDDoCBzZW5zIHVuaXF1ZSA6IGxlIG3Dqm1lIGNvbnRlbnUgZG9ubmUgbGUgbcOqbWUgaGFzaCwgbGUgbW9pbmRyZSBjaGFuZ2VtZW50IGVuIGRvbm5lIHVuIGF1dHJlLiBTZXJ0IMOgIHbDqXJpZmllciBxdeKAmXVuIGNvbnRlbnUgbuKAmWEgcGFzIGNoYW5nw6ksIMOgIGdhcmRlciB1biBtb3QgZGUgcGFzc2Ugc2FucyBsZSBzdG9ja2VyLCBldCAoYXZlYyB1bmUgY2zDqSkgw6Agc2lnbmVyLiIsCg==')
sub('apps/web/src/features/docs/glossary/glossary.dev.json', 'ICB9LAogICJkZWZpbmlFbiI6IHsKICAgInZlcnMiOiAiZGV2L2F1dGgvcG91cnF1b2ktdW5lLWNoYWluZSIsCiAgICJzZWN0aW9uIjogIlVuIGhhc2ggbuKAmWVzdCBwYXMgdW4gY2hpZmZyZW1lbnQiCg==',
    'ICB9LAogICJkZWZpbmlFbiI6IHsKICAgInZlcnMiOiAiZGV2L2RlbWFycmVyL2xlcy1vdXRpbHMiLAogICAic2VjdGlvbiI6ICJwbnBtLCBwYXIgY29yZXBhY2siCiAgfSwKICAiYXBwcm9mb25kaUVuIjogewogICAidmVycyI6ICJkZXYvYXV0aC9wb3VycXVvaS11bmUtY2hhaW5lIiwKICAgInNlY3Rpb24iOiAiVW4gaGFzaCBu4oCZZXN0IHBhcyB1biBjaGlmZnJlbWVudCIK')
sub('apps/web/src/features/docs/glossary/glossary.dev.json', 'ICB9CiB9Cg==',
    'ICB9CiB9LAogewogICJpZCI6ICJobWFjIiwKICAidGVybWUiOiAiSE1BQyIsCiAgInZhcmlhbnRlcyI6IFsKICAgIkhNQUMiCiAgXSwKICAiZGVmaW5pdGlvbiI6ICJVbmUgc2lnbmF0dXJlIDogdW4gaGFzaCBjYWxjdWzDqSBhdmVjIHVuZSBjbMOpIHNlY3LDqHRlLiBTZXVsIHF1aSBjb25uYcOudCBsYSBjbMOpIHBldXQgbGEgcHJvZHVpcmUgOyBpY2ksIGxlIEpXVCBkZSBzZXNzaW9uIChgSFMyNTZgKSBldCBsZXMgVVJMIHByw6lzaWduw6llcy4iLAogICJhbmdsYWlzIjogewogICAiZm9ybWUiOiAiSGFzaC1iYXNlZCBNZXNzYWdlIEF1dGhlbnRpY2F0aW9uIENvZGUiLAogICAic29ydGUiOiAic2lnbGUiCiAgfSwKICAiZGVmaW5pRW4iOiB7CiAgICJ2ZXJzIjogImRldi9hdXRoL3BvdXJxdW9pLXVuZS1jaGFpbmUiLAogICAic2VjdGlvbiI6ICJVbiBoYXNoIG7igJllc3QgcGFzIHVuIGNoaWZmcmVtZW50IgogIH0KIH0sCiB7CiAgImlkIjogInNvbW1lLWRlLWNvbnRyb2xlIiwKICAidGVybWUiOiAic29tbWUgZGUgY29udHLDtGxlIiwKICAidmFyaWFudGVzIjogWwogICAic29tbWUgZGUgY29udHLDtGxlIiwKICAgInNvbW1lcyBkZSBjb250csO0bGUiLAogICAiY2hlY2tzdW0iLAogICAiY2hlY2tzdW1zIgogIF0sCiAgImRlZmluaXRpb24iOiAiVW4gaGFzaCBkdSBjb250ZW51IGTigJl1biBmaWNoaWVyLCByZWNhbGN1bMOpIMOgIGzigJlhcnJpdsOpZSBwb3VyIHbDqXJpZmllciBxdWUgcmllbiBu4oCZYSDDqXTDqSBhYsOubcOpIGVuIHJvdXRlLiIsCiAgImFuZ2xhaXMiOiB7CiAgICJmb3JtZSI6ICJjaGVja3N1bSIsCiAgICJzb3J0ZSI6ICJ0cmFkdWl0IgogIH0sCiAgImRlZmluaUVuIjogewogICAidmVycyI6ICJkZXYvc3RvY2thZ2UvdW4tc3RvY2thZ2Utb2JqZXQiLAogICAic2VjdGlvbiI6ICJMZSBjbGllbnQgZGVzIFVSTCBzaWduw6llcyIKICB9CiB9Cg==')
print("  édits ok (7 substitutions, 0 fichiers créés, 0 remplacés)")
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
Doc : « hash » défini dès 1.2 (vérification de la version de pnpm), approfondi en 12.1 par ses trois usages (intégrité, secret non gardé — bcrypt lent et salé pour un mot de passe, SHA-256 pour un jeton aléatoire —, signature HMAC : JWT HS256 et URL présignées) ; phrase inexacte de 14.1 corrigée (la signature est un hash calculé avec le secret) ; glossaire : HMAC et somme de contrôle (checksum)

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."