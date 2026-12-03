#!/usr/bin/env bash
# Connexion — se souvenir de mon adresse
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"apps/web/src/features/auth/login/LoginForm.tsx" 2>/dev/null | grep -qF "rememberEmail"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "demoGaleriesCreer" "apps/web/src/features/tours/tour.registry.ts" 2>/dev/null || { echo "lancez d'abord apply-demo-9-galerie.sh"; exit 1; }
MODIFIED=("apps/web/src/features/auth/login/LoginForm.tsx" "apps/web/content/docs/dev/auth/le-navigateur-et-le-proxy.mdx" "apps/web/content/docs/guide/decouvrir-le-site.mdx" "apps/web/src/app/(public)/infos/confidentialite/page.tsx")
CREATED=("apps/web/src/features/auth/login/rememberedEmail.ts")
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; rmdir -p "apps/web/content/docs/dev/actualites" 2>/dev/null || true; echo "  ↩ fichiers restaurés"; }
if grep -qF "rememberEmail" "apps/web/src/features/auth/login/LoginForm.tsx" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
if [ ${#MODIFIED[@]} -gt 0 ] && ! git diff --quiet HEAD -- "${MODIFIED[@]}" 2>/dev/null; then echo "❌ modifications non commitées dans des fichiers que ce script modifie (rien n'a été touché) :"; git diff --name-only HEAD -- "${MODIFIED[@]}" | head -5; exit 1; fi
trap 'restore' ERR

mkdir -p "apps/web/src/features/auth/login"
base64 -d > "apps/web/src/features/auth/login/rememberedEmail.ts" <<'B64'
LyoqCiAqIMKrIFNlIHNvdXZlbmlyIGRlIG1vbiBhZHJlc3NlIMK7IDogbCdhZHJlc3NlIGRlIGNv
bm5leGlvbiBnYXJkw6llIGRhbnMgbGUgbmF2aWdhdGV1ciwgcG91ciByZW1wbGlyCiAqIGxlIGNo
YW1wIMOgIGxhIHZpc2l0ZSBzdWl2YW50ZS4gU2V1bGVtZW50IGwnYWRyZXNzZSwgamFtYWlzIGxl
IG1vdCBkZSBwYXNzZSAobGUgZ2VzdGlvbm5haXJlIGRlCiAqIG1vdHMgZGUgcGFzc2UgZHUgbmF2
aWdhdGV1ciBzJ2VuIGNoYXJnZSwgcydpbCBsZSB2ZXV0KSwgZXQgc2V1bGVtZW50IMOgIGxhIGRl
bWFuZGUgZHUgbWVtYnJlIDoKICogbGEgY2FzZSBlc3QgZMOpY29jaMOpZSBwYXIgZMOpZmF1dCwg
Y2FyIHVuIG9yZGluYXRldXIgcGV1dCDDqnRyZSBwYXJ0YWfDqS4KICoKICogYGxvY2FsU3RvcmFn
ZWAgcGx1dMO0dCBxdSd1biBjb29raWUgOiByaWVuIMOgIGVudm95ZXIgYXUgc2VydmV1ciDDoCBj
aGFxdWUgcmVxdcOqdGUsIGxhIHZhbGV1ciBuZQogKiBzZXJ0IHF1J2F1IGZvcm11bGFpcmUuIEls
IHBldXQgw6p0cmUgaW5kaXNwb25pYmxlIChuYXZpZ2F0aW9uIHByaXbDqWUgZGUgY2VydGFpbnMg
bmF2aWdhdGV1cnMsCiAqIHN0b2NrYWdlIHBsZWluLCByw6lnbGFnZXMpIDogY2hhcXVlIGFjY8Oo
cyBlc3QgcHJvdMOpZ8OpLCBldCBsJ8OpY2hlYyBzZSBjb250ZW50ZSBkJ291YmxpZXIuCiAqLwpj
b25zdCBLRVkgPSAiYWtmYy5sb2dpbi5lbWFpbCI7CgovKiogUG91ciB1c2VTeW5jRXh0ZXJuYWxT
dG9yZSA6IHVuIGF1dHJlIG9uZ2xldCBxdWkgcmV0aWVudCBvdSBvdWJsaWUgbCdhZHJlc3NlLiAq
LwpleHBvcnQgZnVuY3Rpb24gc3Vic2NyaWJlUmVtZW1iZXJlZEVtYWlsKG9uQ2hhbmdlOiAoKSA9
PiB2b2lkKTogKCkgPT4gdm9pZCB7CiAgd2luZG93LmFkZEV2ZW50TGlzdGVuZXIoInN0b3JhZ2Ui
LCBvbkNoYW5nZSk7CiAgcmV0dXJuICgpID0+IHdpbmRvdy5yZW1vdmVFdmVudExpc3RlbmVyKCJz
dG9yYWdlIiwgb25DaGFuZ2UpOwp9CgpleHBvcnQgZnVuY3Rpb24gcmVhZFJlbWVtYmVyZWRFbWFp
bCgpOiBzdHJpbmcgfCBudWxsIHsKICB0cnkgewogICAgcmV0dXJuIHdpbmRvdy5sb2NhbFN0b3Jh
Z2UuZ2V0SXRlbShLRVkpOwogIH0gY2F0Y2ggewogICAgcmV0dXJuIG51bGw7CiAgfQp9CgpleHBv
cnQgZnVuY3Rpb24gcmVtZW1iZXJFbWFpbChlbWFpbDogc3RyaW5nKTogdm9pZCB7CiAgdHJ5IHsK
ICAgIHdpbmRvdy5sb2NhbFN0b3JhZ2Uuc2V0SXRlbShLRVksIGVtYWlsKTsKICB9IGNhdGNoIHsK
ICAgIC8vIFN0b2NrYWdlIGluZGlzcG9uaWJsZSA6IG9uIG5lIHMnZW4gc291dmllbmRyYSBwYXMs
IGxhIGNvbm5leGlvbiBuJ2VuIHNvdWZmcmUgcGFzLgogIH0KfQoKZXhwb3J0IGZ1bmN0aW9uIGZv
cmdldEVtYWlsKCk6IHZvaWQgewogIHRyeSB7CiAgICB3aW5kb3cubG9jYWxTdG9yYWdlLnJlbW92
ZUl0ZW0oS0VZKTsKICB9IGNhdGNoIHsKICAgIC8vIFJpZW4gw6AgZWZmYWNlci4KICB9Cn0K
B64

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
sub('apps/web/src/features/auth/login/LoginForm.tsx', 'aW1wb3J0IHsgSlNYLCBzdGFydFRyYW5zaXRpb24sIHVzZUFjdGlvblN0YXRlLCB1c2VFZmZlY3QsIHVzZVN0YXRlIH0gZnJvbSAicmVhY3QiOwo=',
    'aW1wb3J0IHsgSlNYLCBzdGFydFRyYW5zaXRpb24sIHVzZUFjdGlvblN0YXRlLCB1c2VFZmZlY3QsIHVzZVN0YXRlLCB1c2VTeW5jRXh0ZXJuYWxTdG9yZSB9IGZyb20gInJlYWN0IjsK')
sub('apps/web/src/features/auth/login/LoginForm.tsx', 'fSBmcm9tICIjZmVhdHVyZXMvYXV0aC9sb2dpbi9sb2dpbkZvcm0udHlwZXMudHMiOwoK',
    'fSBmcm9tICIjZmVhdHVyZXMvYXV0aC9sb2dpbi9sb2dpbkZvcm0udHlwZXMudHMiOwppbXBvcnQgewogIGZvcmdldEVtYWlsLAogIHJlYWRSZW1lbWJlcmVkRW1haWwsCiAgcmVtZW1iZXJFbWFpbCwKICBzdWJzY3JpYmVSZW1lbWJlcmVkRW1haWwsCn0gZnJvbSAiI2ZlYXR1cmVzL2F1dGgvbG9naW4vcmVtZW1iZXJlZEVtYWlsLnRzIjsKCg==')
sub('apps/web/src/features/auth/login/LoginForm.tsx', 'ICogICAtIHVuZSBmb2lzIGNvbm5lY3TDqSwgbGUgZm9ybXVsYWlyZSByZWxpdCBsYSBzZXNzaW9uIChnZXRTZXNzaW9uKSBldCBsYSByYW5nZSBkYW5zIGxlIHN0b3JlLgo=',
    'ICogICAtIHVuZSBmb2lzIGNvbm5lY3TDqSwgbGUgZm9ybXVsYWlyZSByZWxpdCBsYSBzZXNzaW9uIChnZXRTZXNzaW9uKSBldCBsYSByYW5nZSBkYW5zIGxlIHN0b3JlIDsKICogICAtIMKrIFNlIHNvdXZlbmlyIGRlIG1vbiBhZHJlc3NlIMK7IGdhcmRlIGwnYWRyZXNzZSBkYW5zIGxlIG5hdmlnYXRldXIgKHJlbWVtYmVyZWRFbWFpbC50cykgZXQgbGEKICogICAgIHByb3Bvc2Ugw6AgbGEgdmlzaXRlIHN1aXZhbnRlIDsgZMOpY29jaGVyIGxhIGNhc2UgbCdvdWJsaWUgYXVzc2l0w7R0Lgo=')
sub('apps/web/src/features/auth/login/LoginForm.tsx', 'ICBjb25zdCBbc2Vzc2lvbkVycm9yLCBzZXRTZXNzaW9uRXJyb3JdID0gdXNlU3RhdGU8c3RyaW5nIHwgbnVsbD4obnVsbCk7CiAgY29uc3QgbG9naW5TdWNjZXNzID0gdXNlU2Vzc2lvblN0b3JlKChzdGF0ZSkgPT4gc3RhdGUubG9naW5TdWNjZXNzKTsK',
    'ICBjb25zdCBbc2Vzc2lvbkVycm9yLCBzZXRTZXNzaW9uRXJyb3JdID0gdXNlU3RhdGU8c3RyaW5nIHwgbnVsbD4obnVsbCk7CiAgLy8gTCdhZHJlc3NlIHJldGVudWUgbG9ycyBkJ3VuZSBjb25uZXhpb24gcHLDqWPDqWRlbnRlLiBMZSBzZXJ2ZXVyIG4nYSBwYXMgYWNjw6hzIGF1IG5hdmlnYXRldXIgOiBpbAogIC8vIHJlbmQgwqsgcmllbiDCuywgZXQgbGUgY2xpZW50IHJlbGl0IGFwcsOocyBsJ2h5ZHJhdGF0aW9uICh1c2VTeW5jRXh0ZXJuYWxTdG9yZSksIHNhbnMgw6ljYXJ0IGVudHJlCiAgLy8gbGVzIGRldXggSFRNTC4gTGEgY2FzZSBzdWl0IGNldHRlIGFkcmVzc2UgdGFudCBxdWUgbGUgbWVtYnJlIG4neSBhIHBhcyB0b3VjaMOpLgogIGNvbnN0IHNhdmVkRW1haWwgPSB1c2VTeW5jRXh0ZXJuYWxTdG9yZShzdWJzY3JpYmVSZW1lbWJlcmVkRW1haWwsIHJlYWRSZW1lbWJlcmVkRW1haWwsICgpID0+IG51bGwpOwogIGNvbnN0IFtyZW1lbWJlckNob2ljZSwgc2V0UmVtZW1iZXJDaG9pY2VdID0gdXNlU3RhdGU8Ym9vbGVhbiB8IG51bGw+KG51bGwpOwogIGNvbnN0IHJlbWVtYmVyID0gcmVtZW1iZXJDaG9pY2UgPz8gc2F2ZWRFbWFpbCAhPT0gbnVsbDsKICBjb25zdCBsb2dpblN1Y2Nlc3MgPSB1c2VTZXNzaW9uU3RvcmUoKHN0YXRlKSA9PiBzdGF0ZS5sb2dpblN1Y2Nlc3MpOwo=')
sub('apps/web/src/features/auth/login/LoginForm.tsx', 'CiAgLy8gVW5lIHNldWxlIGxpZ25lIGRlIG1lc3NhZ2UsIHNvdXMgbGVzIGRldXggY2hhbXBzIGPDtHRlIMOgIGPDtHRlIDogbGEgcHJlbWnDqHJlIGVycmV1ci4K',
    'CiAgLy8gTGUgY2hhbXAgcmXDp29pdCBsJ2FkcmVzc2UgcmV0ZW51ZSwgcydpbCBlc3QgZW5jb3JlIHZpZGUgKG9uIG5lIHJlbXBsYWNlIHBhcyB1bmUgZnJhcHBlKS4KICB1c2VFZmZlY3QoKCkgPT4gewogICAgaWYgKHNhdmVkRW1haWwgJiYgIWZvcm0uZ2V0VmFsdWVzKCJlbWFpbCIpKSBmb3JtLnNldFZhbHVlKCJlbWFpbCIsIHNhdmVkRW1haWwpOwogIH0sIFtzYXZlZEVtYWlsLCBmb3JtXSk7CgogIC8vIFJldGVudWUgc2V1bGVtZW50IGFwcsOocyB1bmUgY29ubmV4aW9uIHLDqXVzc2llIDogdW5lIGFkcmVzc2UgbWFsIHRhcMOpZSBuJ2VzdCBqYW1haXMgcHJvcG9zw6llLgogIHVzZUVmZmVjdCgoKSA9PiB7CiAgICBpZiAoc3RhdGUuc3RhdHVzICE9PSAic3VjY2VzcyIpIHJldHVybjsKICAgIGlmIChyZW1lbWJlcikgcmVtZW1iZXJFbWFpbChmb3JtLmdldFZhbHVlcygiZW1haWwiKS50cmltKCkudG9Mb3dlckNhc2UoKSk7CiAgICBlbHNlIGZvcmdldEVtYWlsKCk7CiAgfSwgW3N0YXRlLnN0YXR1cywgcmVtZW1iZXIsIGZvcm1dKTsKCiAgLy8gVW5lIHNldWxlIGxpZ25lIGRlIG1lc3NhZ2UsIHNvdXMgbGVzIGRldXggY2hhbXBzIGPDtHRlIMOgIGPDtHRlIDogbGEgcHJlbWnDqHJlIGVycmV1ci4K')
sub('apps/web/src/features/auth/login/LoginForm.tsx', 'CiAgICAgIDxidXR0b24K',
    'CiAgICAgIDxsYWJlbCBjbGFzc05hbWU9ImZsZXggaXRlbXMtY2VudGVyIGdhcC0yIHRleHQtc20gdGV4dC1tdXRlZC1mb3JlZ3JvdW5kIiBkYXRhLXRvdXI9ImF1dGgubG9naW4ucmVtZW1iZXIiPgogICAgICAgIDxpbnB1dAogICAgICAgICAgdHlwZT0iY2hlY2tib3giCiAgICAgICAgICBjaGVja2VkPXtyZW1lbWJlcn0KICAgICAgICAgIG9uQ2hhbmdlPXsoZSkgPT4gewogICAgICAgICAgICBzZXRSZW1lbWJlckNob2ljZShlLnRhcmdldC5jaGVja2VkKTsKICAgICAgICAgICAgaWYgKCFlLnRhcmdldC5jaGVja2VkKSBmb3JnZXRFbWFpbCgpOwogICAgICAgICAgfX0KICAgICAgICAgIGNsYXNzTmFtZT0iaC00IHctNCIKICAgICAgICAvPgogICAgICAgIDxzcGFuIHRpdGxlPSJTdXIgY2V0IGFwcGFyZWlsIHNldWxlbWVudC4gTGUgbW90IGRlIHBhc3NlIG4nZXN0IGphbWFpcyBnYXJkw6kuIj5TZSBzb3V2ZW5pciBkZSBtb24gYWRyZXNzZTwvc3Bhbj4KICAgICAgPC9sYWJlbD4KCiAgICAgIDxidXR0b24K')
sub('apps/web/content/docs/dev/auth/le-navigateur-et-le-proxy.mdx', 'ICBzbmlwcGV0U3RhcnQ9IiAgdXNlRWZmZWN0KCgpID0+IHsiCiAgc25pcHBldExpbmVzPSIyMSIKICB0aXRsZT0iRHUgY29va2llIGF1IHBhbm5lYXUgZGUgY29udHLDtGxlIgogIHN0ZXBzSnNvbj0nW3sidGl0bGUiOiAiUmVsaXJlIGxhIHNlc3Npb24iLCAiYm9keSI6ICJMZSBjb29raWUgZXN0IHBvc8OpLCBtYWlzIGxhIGNvbm5leGlvbiBuZSByZW52b2llIHBhcyBsYSBzZXNzaW9uIDogbGUgZm9ybXVsYWlyZSBsYSBkZW1hbmRlIMOgIGdldFNlc3Npb24sIHZvaXIgbOKAmWVuY2FydCBjaS1kZXNzb3VzLiIsICJzY29wZSI6ICIxLTIxIiwgImZvY3VzIjogIjItMTAifSwgeyJ0aXRsZSI6ICJSZW1wbGlyIGxlIHN0b3JlLCBwdWlzIHBhcnRpciIsICJib2R5IjogImxvZ2luU3VjY2VzcyByYW5nZSBsYSBzZXNzaW9uIGRhbnMgbGUgc3RvcmUsIHB1aXMgbGUgcm91dGV1ciBtw6huZSDDoCBs4oCZYWNjdWVpbC4iLCAic2NvcGUiOiAiMS0yMSIsICJmb2N1cyI6ICIxMS0xMiJ9LCB7InRpdGxlIjogIkxlcyByZWZ1cyBkdSBzZXJ2ZXVyLCBzb3VzIGxlcyBjaGFtcHMiLCAiYm9keSI6ICJVbmUgZXJyZXVyIGRlIGNoYW1wIHJlbnZvecOpZSBwYXIgbOKAmWFjdGlvbiByZWpvaW50IFJlYWN0IEhvb2sgRm9ybSwgY29tbWUgY2VsbGVzIHF14oCZaWwgYSB0cm91dsOpZXMgbHVpLW3Dqm1lLiIsICJzY29wZSI6ICIxLTIxIiwgImZvY3VzIjogIjE3LTIwIn1dJwovPgo=',
    'ICBzbmlwcGV0U3RhcnQ9JyAgICBpZiAoc3RhdGUuc3RhdHVzID09PSAic3VjY2VzcyIpIHsnCiAgc25pcHBldExlYWQ9IjEiCiAgc25pcHBldExpbmVzPSIyMSIKICB0aXRsZT0iRHUgY29va2llIGF1IHBhbm5lYXUgZGUgY29udHLDtGxlIgogIHN0ZXBzSnNvbj0nW3sidGl0bGUiOiAiUmVsaXJlIGxhIHNlc3Npb24iLCAiYm9keSI6ICJMZSBjb29raWUgZXN0IHBvc8OpLCBtYWlzIGxhIGNvbm5leGlvbiBuZSByZW52b2llIHBhcyBsYSBzZXNzaW9uIDogbGUgZm9ybXVsYWlyZSBsYSBkZW1hbmRlIMOgIGdldFNlc3Npb24sIHZvaXIgbOKAmWVuY2FydCBjaS1kZXNzb3VzLiIsICJzY29wZSI6ICIxLTIxIiwgImZvY3VzIjogIjItMTAifSwgeyJ0aXRsZSI6ICJSZW1wbGlyIGxlIHN0b3JlLCBwdWlzIHBhcnRpciIsICJib2R5IjogImxvZ2luU3VjY2VzcyByYW5nZSBsYSBzZXNzaW9uIGRhbnMgbGUgc3RvcmUsIHB1aXMgbGUgcm91dGV1ciBtw6huZSDDoCBs4oCZYWNjdWVpbC4iLCAic2NvcGUiOiAiMS0yMSIsICJmb2N1cyI6ICIxMS0xMiJ9LCB7InRpdGxlIjogIkxlcyByZWZ1cyBkdSBzZXJ2ZXVyLCBzb3VzIGxlcyBjaGFtcHMiLCAiYm9keSI6ICJVbmUgZXJyZXVyIGRlIGNoYW1wIHJlbnZvecOpZSBwYXIgbOKAmWFjdGlvbiByZWpvaW50IFJlYWN0IEhvb2sgRm9ybSwgY29tbWUgY2VsbGVzIHF14oCZaWwgYSB0cm91dsOpZXMgbHVpLW3Dqm1lLiIsICJzY29wZSI6ICIxLTIxIiwgImZvY3VzIjogIjE3LTIwIn1dJwovPgoKIyMgU2Ugc291dmVuaXIgZGUgbOKAmWFkcmVzc2UKClNvdXMgbGVzIGRldXggY2hhbXBzLCB1bmUgY2FzZSA6IMKrIFNlIHNvdXZlbmlyIGRlIG1vbiBhZHJlc3NlIMK7LiBDb2Now6llIGF1IG1vbWVudCBk4oCZdW5lIGNvbm5leGlvbiByw6l1c3NpZSwgZWxsZSBnYXJkZSBs4oCZYWRyZXNzZSBkYW5zIGxlIG5hdmlnYXRldXIsIGV0IGxlIGNoYW1wIGxhIHByb3Bvc2Ugw6AgbGEgdmlzaXRlIHN1aXZhbnRlLiBRdWF0cmUgY2hvaXggbGEgZ2FyZGVudCBzw7tyZSA6CgotICoqbOKAmWFkcmVzc2Ugc2V1bGVtZW50KiosIGphbWFpcyBsZSBtb3QgZGUgcGFzc2UgOiByZXRlbmlyIHVuIG1vdCBkZSBwYXNzZSBlc3QgbGUgdHJhdmFpbCBkdSBnZXN0aW9ubmFpcmUgZGUgbW90cyBkZSBwYXNzZSBkdSBuYXZpZ2F0ZXVyLCBxdWkgbGUgY2hpZmZyZSA7Ci0gKipkw6ljb2Now6llIHBhciBkw6lmYXV0KiogOiB1biBvcmRpbmF0ZXVyIHBldXQgw6p0cmUgcGFydGFnw6kgKGNlbHVpIGTigJl1bmUgTUpDLCBk4oCZdW5lIGZhbWlsbGUpLCBldCBj4oCZZXN0IGF1IG1lbWJyZSBkZSBkw6ljaWRlciA7Ci0gKipyZXRlbnVlIGFwcsOocyB1bmUgY29ubmV4aW9uIHLDqXVzc2llKiosIGphbWFpcyBhdSBtb21lbnQgZGUgbGEgZnJhcHBlIDogdW5lIGFkcmVzc2UgbWFsIHRhcMOpZSBu4oCZZXN0IHBhcyBwcm9wb3PDqWUgbGEgZm9pcyBzdWl2YW50ZSA7Ci0gKipkw6ljb2NoZXIgb3VibGllIGF1c3NpdMO0dCoqIDogbGEgY2FzZSBlc3QgYXVzc2kgbGUgbW95ZW4gZOKAmWVmZmFjZXIuCgpM4oCZYWRyZXNzZSB2aXQgZGFucyBsZSAqbG9jYWxTdG9yYWdlKiwgZXQgbm9uIGRhbnMgdW4gY29va2llIDogZWxsZSBuZSBzZXJ0IHF14oCZYXUgZm9ybXVsYWlyZSwgZXQgdW4gY29va2llIHBhcnRpcmFpdCB2ZXJzIGxlIHNlcnZldXIgYXZlYyBjaGFxdWUgcmVxdcOqdGUuIExlICpsb2NhbFN0b3JhZ2UqIHBldXQgbWFucXVlciAobmF2aWdhdGlvbiBwcml2w6llLCBzdG9ja2FnZSBwbGVpbikgOyBjaGFxdWUgYWNjw6hzIGVzdCBkb25jIHByb3TDqWfDqSwgZXQgdW4gw6ljaGVjIHJldmllbnQgc2ltcGxlbWVudCDDoCBuZSBwYXMgc+KAmWVuIHNvdXZlbmlyIDoKCjxDb2RlRXhhbXBsZQogIGxhbmd1YWdlPSJ0cyIKICBmaWxlcGF0aD0iYXBwcy93ZWIvc3JjL2ZlYXR1cmVzL2F1dGgvbG9naW4vcmVtZW1iZXJlZEVtYWlsLnRzIgogIGZpbGVuYW1lPSJyZW1lbWJlcmVkRW1haWwudHMiCiAgc25pcHBldFN0YXJ0PSJleHBvcnQgZnVuY3Rpb24gcmVhZFJlbWVtYmVyZWRFbWFpbCgpOiBzdHJpbmcgfCBudWxsIHsiCiAgc25pcHBldEVuZD0iKGZpbiBkdSBibG9jKSIKICBzbmlwcGV0VGl0bGU9IkxpcmUgbOKAmWFkcmVzc2UgcmV0ZW51ZSwgc2FucyBqYW1haXMgw6ljaG91ZXIiCiAgZnVsbEZpbGVUaXRsZT0iVm9pciBsZSBmaWNoaWVyIGNvbXBsZXQiCi8+CgpMZSBmb3JtdWxhaXJlIGVzdCByZW5kdSBk4oCZYWJvcmQgc3VyIGxlIHNlcnZldXIsIHF1aSBu4oCZYSBwYXMgYWNjw6hzIGF1IG5hdmlnYXRldXIuIFPigJlpbCBsaXNhaXQgbGUgKmxvY2FsU3RvcmFnZSogcGVuZGFudCBzb24gcHJlbWllciByZW5kdSwgbGUgSFRNTCBkdSBjbGllbnQgZGlmZsOpcmVyYWl0IGRlIGNlbHVpIGR1IHNlcnZldXIsIGV0IGzigJloeWRyYXRhdGlvbiDDqWNob3VlcmFpdCA8Q2YgdmVycz0iZGV2L2Zyb250L2Zyb250aWVyZS1zZXJ2ZXVyLWNsaWVudCIgc2VjdGlvbj0iTCdoeWRyYXRhdGlvbiA6IGxlIG3Dqm1lIHJlbmR1IGRlcyBkZXV4IGPDtHTDqXMiIC8+LiBJbCBwYXNzZSBkb25jIHBhciBgdXNlU3luY0V4dGVybmFsU3RvcmVgIDogbGUgc2VydmV1ciByZW5kIMKrIGF1Y3VuZSBhZHJlc3NlIMK7LCBsZSBjbGllbnQgcmVsaXQganVzdGUgYXByw6hzLiBMYSBjYXNlIHN1aXQgbOKAmWFkcmVzc2UgcmV0ZW51ZSB0YW50IHF1ZSBsZSBtZW1icmUgbuKAmXkgYSBwYXMgdG91Y2jDqSA7IGVuc3VpdGUsIGPigJllc3Qgc29uIGNob2l4IHF1aSBjb21wdGUuCgpMYSBwb2xpdGlxdWUgZGUgY29uZmlkZW50aWFsaXTDqSBsZSBkaXQgYXVzc2ksIGRhbnMgc2EgcnVicmlxdWUgwqsgQ29va2llcyDCuyA6IGNlIHN0b2NrYWdlIG7igJlleGlzdGUgcXXigJnDoCBsYSBkZW1hbmRlIGR1IG1lbWJyZSwgc3VyIHNvbiBhcHBhcmVpbC4K')
sub('apps/web/content/docs/guide/decouvrir-le-site.mdx', 'w4AgZHJvaXRlIGRlIGwnZW4tdMOqdGUsIGxlIGZvcm11bGFpcmUgZGUgY29ubmV4aW9uIChlLW1haWwgZXQgbW90IGRlIHBhc3NlKSBldCBsZSBsaWVuICoqTW90IGRlIHBhc3NlIG91Ymxpw6kgPyoqLiBVbmUgZm9pcyBjb25uZWN0w6ksIGlsIGxhaXNzZSBwbGFjZSBhdXggY2xvY2hlcyBxdWkgc2lnbmFsZW50IGxlcyBub3V2ZWF1dMOpcyBldCDDoCB2b3RyZSBtZW51IDogY2xpcXVleiBzdXIgdm90cmUgcHLDqW5vbSBwb3VyIG91dnJpciAqKk1vbiBwcm9maWwqKiwgKipNZXMgZG9jdW1lbnRzKiosICoqT8O5IGonYXBwYXJhaXMqKiwgKipEw6lwb3NlciB1biBvdSBwbHVzaWV1cnMgZmljaGllcnMqKiBvdSAqKkTDqWNvbm5leGlvbioqIChldCwgcG91ciB1biBhZG1pbmlzdHJhdGV1ciwgKipQYW5uZWF1IGRlIGNvbnRyw7RsZSoqIMOgIGxhIHBsYWNlIGR1IGTDqXDDtHQpLiBMYSBjbG9jaGUgZGUgdm9zIGVzcGFjZXMgY29sbGFib3JhdGlmcyBtw6huZSDDoCAqKk1lcyBlc3BhY2VzKiouIExlIGJvdXRvbiBzb2xlaWwvbHVuZSBjaG9pc2l0IGxlIHRow6htZSBjbGFpciBvdSBzb21icmUuCg==',
    'w4AgZHJvaXRlIGRlIGwnZW4tdMOqdGUsIGxlIGZvcm11bGFpcmUgZGUgY29ubmV4aW9uIChlLW1haWwgZXQgbW90IGRlIHBhc3NlKSBldCBsZSBsaWVuICoqTW90IGRlIHBhc3NlIG91Ymxpw6kgPyoqLiBDb2NoZXogKipTZSBzb3V2ZW5pciBkZSBtb24gYWRyZXNzZSoqIHBvdXIgbGEgcmV0cm91dmVyIGTDqWrDoCByZW1wbGllIGxhIHByb2NoYWluZSBmb2lzLCBzdXIgY2V0IGFwcGFyZWlsIDsgbGUgbW90IGRlIHBhc3NlLCBsdWksIG4nZXN0IGphbWFpcyBnYXJkw6kuIETDqWNvY2hlei1sYSBwb3VyIGwnb3VibGllciwgc3VyIHVuIG9yZGluYXRldXIgcGFydGFnw6kgcGFyIGV4ZW1wbGUuIFVuZSBmb2lzIGNvbm5lY3TDqSwgaWwgbGFpc3NlIHBsYWNlIGF1eCBjbG9jaGVzIHF1aSBzaWduYWxlbnQgbGVzIG5vdXZlYXV0w6lzIGV0IMOgIHZvdHJlIG1lbnUgOiBjbGlxdWV6IHN1ciB2b3RyZSBwcsOpbm9tIHBvdXIgb3V2cmlyICoqTW9uIHByb2ZpbCoqLCAqKk1lcyBkb2N1bWVudHMqKiwgKipPw7kgaidhcHBhcmFpcyoqLCAqKkTDqXBvc2VyIHVuIG91IHBsdXNpZXVycyBmaWNoaWVycyoqIG91ICoqRMOpY29ubmV4aW9uKiogKGV0LCBwb3VyIHVuIGFkbWluaXN0cmF0ZXVyLCAqKlBhbm5lYXUgZGUgY29udHLDtGxlKiogw6AgbGEgcGxhY2UgZHUgZMOpcMO0dCkuIExhIGNsb2NoZSBkZSB2b3MgZXNwYWNlcyBjb2xsYWJvcmF0aWZzIG3DqG5lIMOgICoqTWVzIGVzcGFjZXMqKi4gTGUgYm91dG9uIHNvbGVpbC9sdW5lIGNob2lzaXQgbGUgdGjDqG1lIGNsYWlyIG91IHNvbWJyZS4K')
sub('apps/web/src/app/(public)/infos/confidentialite/page.tsx', 'ICAgICAgICAgICAgQ2VzIHRyYWNldXJzIHNvbnQgc3RyaWN0ZW1lbnQgbsOpY2Vzc2FpcmVzIGF1IGZvbmN0aW9ubmVtZW50IGR1IHNpdGUgZXQgbmUgZGVtYW5kZW50IGRvbmMgcGFzIHZvdHJlCiAgICAgICAgICAgIGNvbnNlbnRlbWVudC4gTGUgc2l0ZSBuJmFwb3M7dXRpbGlzZSBuaSBwdWJsaWNpdMOpLCBuaSBtZXN1cmUgZCZhcG9zO2F1ZGllbmNlLCBuaSByw6lzZWF1IHNvY2lhbCBpbnTDqWdyw6kuCg==',
    'ICAgICAgICAgICAgU2kgdm91cyBjb2NoZXogwqsgU2Ugc291dmVuaXIgZGUgbW9uIGFkcmVzc2UgwrsgZW4gdm91cyBjb25uZWN0YW50LCB2b3RyZSBhZHJlc3NlIGUtbWFpbCBlc3QgZ2FyZMOpZSBkYW5zIHZvdHJlCiAgICAgICAgICAgIG5hdmlnYXRldXIsIHN1ciBjZXQgYXBwYXJlaWwgc2V1bGVtZW50LCBwb3VyIHJlbXBsaXIgbGUgY2hhbXAgbGEgZm9pcyBzdWl2YW50ZS4gVm90cmUgbW90IGRlIHBhc3NlIG5lCiAgICAgICAgICAgIGwmYXBvcztlc3QgamFtYWlzLiBEw6ljb2NoZXIgbGEgY2FzZSBsJmFwb3M7ZWZmYWNlLgogICAgICAgICAgPC9wPgogICAgICAgICAgPHA+CiAgICAgICAgICAgIExlIGNvb2tpZSBkZSBzZXNzaW9uIGV0IGxlcyBwcsOpZsOpcmVuY2VzIGQmYXBvczthZmZpY2hhZ2Ugc29udCBzdHJpY3RlbWVudCBuw6ljZXNzYWlyZXMgYXUgZm9uY3Rpb25uZW1lbnQgZHUKICAgICAgICAgICAgc2l0ZSBldCBuZSBkZW1hbmRlbnQgZG9uYyBwYXMgdm90cmUgY29uc2VudGVtZW50IDsgbCZhcG9zO2FkcmVzc2UgbiZhcG9zO2VzdCBnYXJkw6llIHF1JmFwb3M7w6Agdm90cmUgZGVtYW5kZS4KICAgICAgICAgICAgTGUgc2l0ZSBuJmFwb3M7dXRpbGlzZSBuaSBwdWJsaWNpdMOpLCBuaSBtZXN1cmUgZCZhcG9zO2F1ZGllbmNlLCBuaSByw6lzZWF1IHNvY2lhbCBpbnTDqWdyw6kuCg==')
print("  édits ok (9 substitutions, 1 fichiers créés, 0 remplacés)")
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
Connexion : case « Se souvenir de mon adresse » (décochée par défaut) ; l’adresse seule, jamais le mot de passe, gardée dans le localStorage après une connexion réussie et proposée à la visite suivante (useSyncExternalStore, sans écart d’hydratation) ; décocher l’oublie aussitôt ; politique de confidentialité, fiche du Guide et chapitre « Le navigateur et le proxy » à jour

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."