#!/usr/bin/env bash
# Démo 3d1 — réponses par e-mail et récapitulatif, côté serveur
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"packages/backend/src/modules/tickets/demoMail.service.ts" 2>/dev/null | grep -qF "La démo seulement (DEMO_MODE=1"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "Le registre des traitements (RGPD)" "apps/web/src/features/demo/demoTours.ts" 2>/dev/null || { echo "lancez d'abord apply-demo-5b-rssi-cto-capot.sh"; exit 1; }
MODIFIED=("packages/backend/src/modules/tickets/router.ts" "packages/backend/src/modules/tickets/imapIntake.service.ts")
CREATED=("packages/backend/src/modules/tickets/demoMail.service.ts")
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; echo "  ↩ fichiers restaurés"; }
if grep -qF "La démo seulement (DEMO_MODE=1" "packages/backend/src/modules/tickets/demoMail.service.ts" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
if ! git diff --quiet HEAD -- "${MODIFIED[@]}" 2>/dev/null; then echo "❌ modifications non commitées dans des fichiers que ce script modifie (rien n'a été touché) :"; git diff --name-only HEAD -- "${MODIFIED[@]}" | head -5; exit 1; fi
trap 'restore' ERR

mkdir -p "packages/backend/src/modules/tickets"
base64 -d > "packages/backend/src/modules/tickets/demoMail.service.ts" <<'B64'
aW1wb3J0IHsgcmFuZG9tVVVJRCB9IGZyb20gIm5vZGU6Y3J5cHRvIjsKCmltcG9ydCB0eXBlIHsg
UHJpc21hQ2xpZW50IH0gZnJvbSAiQHByaXNtYS9jbGllbnQiOwoKaW1wb3J0IHsgcHJvY2Vzc0lu
Ym91bmRFbWFpbCwgdHlwZSBJbmJvdW5kT3V0Y29tZSB9IGZyb20gIi4vaW5ib3VuZEVtYWlsIjsK
aW1wb3J0IHsgbm90aWZ5Q2x1YiB9IGZyb20gIi4vaW1hcEludGFrZS5zZXJ2aWNlIjsKaW1wb3J0
IHsgc2VuZFRpY2tldFJlY2FwcyB9IGZyb20gIi4vcmVjYXAuc2VydmljZSI7CmltcG9ydCB7IGdl
dFRpY2tldERldGFpbCwgdGlja2V0QWNjZXNzIH0gZnJvbSAiLi90aWNrZXRRdWVyaWVzLnNlcnZp
Y2UiOwppbXBvcnQgeyB0aWNrZXRTdWJqZWN0IH0gZnJvbSAiLi90aWNrZXRSZWYiOwoKLyoKICog
TGEgZMOpbW8gc2V1bGVtZW50IChERU1PX01PREU9MSwgcG9zw6kgcGFyIGxlIGNvbXBvc2UgZGUg
bGEgc2FuZGJveCkgOiBjZSBxdWUgbGEgYm/DrnRlIG5vcmVwbHlACiAqIGFwcG9ydGVyYWl0LCBz
YW5zIGJvw650ZS4gTGEgc2FuZGJveCBuJ2EgcGFzIGRlIHNlcnZldXIgSU1BUCAoTWFpbHBpdCBy
ZcOnb2l0IGxlcyBlbnZvaXMsIGlsIG4nZW4KICogcmVsw6h2ZSBhdWN1bikgbmkgZCdob3Jsb2dl
IMOgIGF0dGVuZHJlIDogbGUgdmlzaXRldXIgZMOpY2xlbmNoZSBsdWktbcOqbWUgbGEgcsOpcG9u
c2UgZHUgZGVtYW5kZXVyCiAqIGV0IGxlIHLDqWNhcGl0dWxhdGlmLgogKgogKiBMYSByw6lwb25z
ZSBzaW11bMOpZSBwYXNzZSBwYXIgbGUgVlJBSSB0cmFpdGVtZW50IGRlcyBlLW1haWxzIHJlw6d1
cyAocHJvY2Vzc0luYm91bmRFbWFpbCkgOiBtw6ptZXMKICogcsOoZ2xlcyBkZSByYXR0YWNoZW1l
bnQsIG3Dqm1lIHJldHJhaXQgZGUgbGEgcGFydGllIGNpdMOpZSwgbcOqbWUgcmVmdXMgZCd1biBh
dXRyZSBleHDDqWRpdGV1ci4KICogSG9ycyBkZSBsYSBkw6ltbywgbGVzIHByb2PDqWR1cmVzIHF1
aSBsJ2FwcGVsbGVudCByw6lwb25kZW50IMKrIGludHJvdXZhYmxlIMK7LgogKi8KZXhwb3J0IGZ1
bmN0aW9uIGlzRGVtb01haWwoKTogYm9vbGVhbiB7CiAgcmV0dXJuIHByb2Nlc3MuZW52LkRFTU9f
TU9ERSA9PT0gIjEiOwp9CgovKiogVW5lIGFkcmVzc2UgcXVpIG4nZXN0IGNlbGxlIGQnYXVjdW4g
ZGVtYW5kZXVyIDogbGEgZMOpbW9uc3RyYXRpb24gZHUgcmVmdXMuICovCmNvbnN0IE9USEVSX1NF
TkRFUiA9IHsgZW1haWw6ICJxdWVscXV1bkBhaWxsZXVycy5leGFtcGxlIiwgbmFtZTogIlF1ZWxx
dSd1biBkJ2F1dHJlIiB9OwoKZXhwb3J0IHR5cGUgRGVtb1JlcGx5UmVzdWx0ID0KICB8IHsga2lu
ZDogImFkZGVkIjsgcmVvcGVuZWQ6IGJvb2xlYW4gfQogIHwgeyBraW5kOiAic2V0LWFzaWRlIjsg
cmVhc29uOiBFeHRyYWN0PEluYm91bmRPdXRjb21lLCB7IGtpbmQ6ICJyZXZpZXciIH0+WyJyZWFz
b24iXSB9CiAgfCB7IGtpbmQ6ICJpZ25vcmVkIiB9OwoKLyoqCiAqIExlIGRlbWFuZGV1ciAob3Us
IGBmcm9tT3RoZXJgLCBxdWVscXUndW4gZCdhdXRyZSkgcsOpcG9uZCBwYXIgZS1tYWlsIMOgIGxh
IGRlcm5pw6hyZSByw6lwb25zZSBkdQogKiBjbHViIDogdW4gbWVzc2FnZSBjb25zdHJ1aXQgY29t
bWUgY2VsdWkgZCd1bmUgbWVzc2FnZXJpZSAowqsgUmU6IFtBS0ZDLTAwNDJdIOKApiDCuywgZW4t
dMOqdGVzIGRlCiAqIHLDqXBvbnNlLCBtZXNzYWdlIGNpdMOpIGVuIGRlc3NvdXMpLCB0cmFpdMOp
IGNvbW1lIMOgIGxhIHJlbMOodmUuCiAqLwpleHBvcnQgYXN5bmMgZnVuY3Rpb24gc2ltdWxhdGVS
ZXF1ZXN0ZXJSZXBseSgKICBkYjogUHJpc21hQ2xpZW50LAogIHRpY2tldElkOiBzdHJpbmcsCiAg
dXNlcklkOiBzdHJpbmcsCiAgZnJvbU90aGVyOiBib29sZWFuLAopOiBQcm9taXNlPERlbW9SZXBs
eVJlc3VsdD4gewogIC8vIExlIGRyb2l0IGRlIHZvaXIgbGEgZGVtYW5kZSA6IGNlbHVpIGRlIGxh
IHRyYWl0ZXIuCiAgYXdhaXQgZ2V0VGlja2V0RGV0YWlsKGRiLCB0aWNrZXRJZCwgdXNlcklkKTsK
ICBjb25zdCB0ID0gYXdhaXQgZGIudGlja2V0LmZpbmRVbmlxdWVPclRocm93KHsKICAgIHdoZXJl
OiB7IGlkOiB0aWNrZXRJZCB9LAogICAgc2VsZWN0OiB7CiAgICAgIG51bWJlcjogdHJ1ZSwKICAg
ICAgc3ViamVjdDogdHJ1ZSwKICAgICAgcmVxdWVzdGVyRW1haWw6IHRydWUsCiAgICAgIHJlcXVl
c3Rlck5hbWU6IHRydWUsCiAgICAgIG1lc3NhZ2VzOiB7CiAgICAgICAgd2hlcmU6IHsgZGlyZWN0
aW9uOiAiT1VUIiB9LAogICAgICAgIG9yZGVyQnk6IHsgY3JlYXRlZEF0OiAiZGVzYyIgfSwKICAg
ICAgICB0YWtlOiAxLAogICAgICAgIHNlbGVjdDogeyBlbWFpbE1lc3NhZ2VJZDogdHJ1ZSwgYm9k
eTogdHJ1ZSwgY3JlYXRlZEF0OiB0cnVlIH0sCiAgICAgIH0sCiAgICB9LAogIH0pOwogIGNvbnN0
IGxhc3QgPSB0Lm1lc3NhZ2VzWzBdOwogIGNvbnN0IHF1b3RlZCA9IGxhc3QKICAgID8gYFxuXG5M
ZSAke2xhc3QuY3JlYXRlZEF0LnRvTG9jYWxlRGF0ZVN0cmluZygiZnItRlIiKX0sIGxlIGNsdWIg
YSDDqWNyaXQgOlxuJHtsYXN0LmJvZHkKICAgICAgICAuc3BsaXQoIlxuIikKICAgICAgICAubWFw
KChsKSA9PiBgPiAke2x9YCkKICAgICAgICAuam9pbigiXG4iKX1gCiAgICA6ICIiOwogIGNvbnN0
IHNlbmRlciA9IGZyb21PdGhlciA/IE9USEVSX1NFTkRFUiA6IHsgZW1haWw6IHQucmVxdWVzdGVy
RW1haWwsIG5hbWU6IHQucmVxdWVzdGVyTmFtZSB9OwogIGNvbnN0IG1haWwgPSB7CiAgICBtZXNz
YWdlSWQ6IGA8ZGVtby0ke3JhbmRvbVVVSUQoKX1Ac2FuZGJveC5sb2NhbD5gLAogICAgcmVmZXJl
bmNlczogbGFzdD8uZW1haWxNZXNzYWdlSWQgPyBbbGFzdC5lbWFpbE1lc3NhZ2VJZF0gOiBbXSwK
ICAgIHN1YmplY3Q6IGBSZTogJHt0aWNrZXRTdWJqZWN0KHQubnVtYmVyLCB0LnN1YmplY3QpfWAs
CiAgICBmcm9tRW1haWw6IHNlbmRlci5lbWFpbCwKICAgIGZyb21OYW1lOiBzZW5kZXIubmFtZSwK
ICAgIHRleHQ6IGBNZXJjaSBwb3VyIHZvdHJlIHLDqXBvbnNlLCBjJ2VzdCBub3TDqS4gQm9ubmUg
am91cm7DqWUgISR7cXVvdGVkfWAsCiAgICBhdHRhY2htZW50TmFtZXM6IFtdLAogICAgYXV0b1Jl
cGx5OiBmYWxzZSwKICB9OwogIGNvbnN0IG91dGNvbWUgPSBhd2FpdCBwcm9jZXNzSW5ib3VuZEVt
YWlsKGRiLCBtYWlsKTsKICBpZiAob3V0Y29tZS5raW5kID09PSAiYWRkZWQiKSB7CiAgICAvLyBM
ZSByZXNwb25zYWJsZSBlc3QgcHLDqXZlbnUsIGNvbW1lIMOgIGxhIHJlbMOodmUgOiBsJ2F2aXMg
YXJyaXZlIGRhbnMgTWFpbHBpdC4KICAgIGF3YWl0IG5vdGlmeUNsdWIoZGIsIG91dGNvbWUsIG1h
aWwpLmNhdGNoKChlcnIpID0+CiAgICAgIGNvbnNvbGUuZXJyb3IoIlt0aWNrZXRzL2RlbW9dIGF2
aXMgYXUgY2x1YiBub24gZW52b3nDqSA6IiwgZXJyIGluc3RhbmNlb2YgRXJyb3IgPyBlcnIubWVz
c2FnZSA6IGVyciksCiAgICApOwogICAgcmV0dXJuIHsga2luZDogImFkZGVkIiwgcmVvcGVuZWQ6
IG91dGNvbWUucmVvcGVuZWQgfTsKICB9CiAgaWYgKG91dGNvbWUua2luZCA9PT0gInJldmlldyIp
IHJldHVybiB7IGtpbmQ6ICJzZXQtYXNpZGUiLCByZWFzb246IG91dGNvbWUucmVhc29uIH07CiAg
cmV0dXJuIHsga2luZDogImlnbm9yZWQiIH07Cn0KCi8qKiBMZSByw6ljYXBpdHVsYXRpZiBkdSBt
YXRpbiwgdG91dCBkZSBzdWl0ZSA6IMOgIGNoYWN1biwgbGVzIGRlbWFuZGVzIG91dmVydGVzIGRl
IHNlcyBncm91cGVzLiAqLwpleHBvcnQgYXN5bmMgZnVuY3Rpb24gc2VuZERlbW9SZWNhcChkYjog
UHJpc21hQ2xpZW50LCB1c2VySWQ6IHN0cmluZyk6IFByb21pc2U8eyBzZW50OiBudW1iZXIgfT4g
ewogIGNvbnN0IGFjY2VzcyA9IGF3YWl0IHRpY2tldEFjY2VzcyhkYiwgdXNlcklkKTsKICBpZiAo
IWFjY2Vzcy5jYW5IYW5kbGUpIHJldHVybiB7IHNlbnQ6IDAgfTsKICByZXR1cm4geyBzZW50OiBh
d2FpdCBzZW5kVGlja2V0UmVjYXBzKGRiKSB9Owp9Cg==
B64

python3 - <<'PY'
import base64
spec_skip_done = False
def sub(path, old, new):
    old, new = base64.b64decode(old).decode(), base64.b64decode(new).decode()
    s = open(path, encoding="utf-8").read()
    if s.count(old) == 0 and s.count(new) == 1 and spec_skip_done: return  # déjà fait par un script précédent
    assert s.count(old) == 1, (path, old[:80], s.count(old))
    open(path, "w", encoding="utf-8").write(s.replace(old, new))
sub('packages/backend/src/modules/tickets/router.ts', 'aW1wb3J0IHsgeiB9IGZyb20gInpvZCI7Cgo=',
    'aW1wb3J0IHsgVFJQQ0Vycm9yIH0gZnJvbSAiQHRycGMvc2VydmVyIjsKaW1wb3J0IHsgeiB9IGZyb20gInpvZCI7Cgo=')
sub('packages/backend/src/modules/tickets/router.ts', 'aW1wb3J0IHsgZ2V0VGlja2V0RGV0YWlsLCBsaXN0SGFuZGxlcnMsIGxpc3RJbmJveCwgdGlja2V0QWNjZXNzIH0gZnJvbSAiI21vZHVsZXMvdGlja2V0cy90aWNrZXRRdWVyaWVzLnNlcnZpY2UudHMiOwppbXBvcnQgeyBzdWJtaXRUaWNrZXQgfSBmcm9tICIjbW9kdWxlcy90aWNrZXRzL3N1Ym1pdFRpY2tldC5zZXJ2aWNlLnRzIjsKCi8qKgo=',
    'aW1wb3J0IHsgZ2V0VGlja2V0RGV0YWlsLCBsaXN0SGFuZGxlcnMsIGxpc3RJbmJveCwgdGlja2V0QWNjZXNzIH0gZnJvbSAiI21vZHVsZXMvdGlja2V0cy90aWNrZXRRdWVyaWVzLnNlcnZpY2UudHMiOwppbXBvcnQgeyBzdWJtaXRUaWNrZXQgfSBmcm9tICIjbW9kdWxlcy90aWNrZXRzL3N1Ym1pdFRpY2tldC5zZXJ2aWNlLnRzIjsKaW1wb3J0IHsgaXNEZW1vTWFpbCwgc2VuZERlbW9SZWNhcCwgc2ltdWxhdGVSZXF1ZXN0ZXJSZXBseSB9IGZyb20gIiNtb2R1bGVzL3RpY2tldHMvZGVtb01haWwuc2VydmljZS50cyI7CgovKioK')
sub('packages/backend/src/modules/tickets/router.ts', 'ICAgIC5pbnB1dCh6Lm9iamVjdCh7IGlkOiB6LnN0cmluZygpLm1pbigxKSB9KSkKICAgIC5tdXRhdGlvbigoeyBjdHgsIGlucHV0IH0pID0+IHJlb3BlblRpY2tldChjdHgucHJpc21hLCBpbnB1dC5pZCwgY3R4LnNlc3Npb25DbGllbnQudXNlci5pZCkpLAp9KTsK',
    'ICAgIC5pbnB1dCh6Lm9iamVjdCh7IGlkOiB6LnN0cmluZygpLm1pbigxKSB9KSkKICAgIC5tdXRhdGlvbigoeyBjdHgsIGlucHV0IH0pID0+IHJlb3BlblRpY2tldChjdHgucHJpc21hLCBpbnB1dC5pZCwgY3R4LnNlc3Npb25DbGllbnQudXNlci5pZCkpLAoKICAvKiDilIDilIAgTGEgZMOpbW8gc2V1bGVtZW50IChERU1PX01PREU9MSkgOiBsYSBib8OudGUgbm9yZXBseUAgZXQgbCdob3Jsb2dlLCDDoCBsYSBkZW1hbmRlIOKUgOKUgCAqLwoKICAvKiogTGUgZGVtYW5kZXVyIHLDqXBvbmQgcGFyIGUtbWFpbCAob3UgcXVlbHF1J3VuIGQnYXV0cmUsIGBmcm9tT3RoZXJgKSA6IHZvaXIgZGVtb01haWwuc2VydmljZS4gKi8KICBkZW1vUmVwbHk6IHByb3RlY3RlZFByb2NlZHVyZQogICAgLmlucHV0KHoub2JqZWN0KHsgaWQ6IHouc3RyaW5nKCkubWluKDEpLCBmcm9tT3RoZXI6IHouYm9vbGVhbigpLmRlZmF1bHQoZmFsc2UpIH0pKQogICAgLm11dGF0aW9uKCh7IGN0eCwgaW5wdXQgfSkgPT4gewogICAgICBpZiAoIWlzRGVtb01haWwoKSkgdGhyb3cgbmV3IFRSUENFcnJvcih7IGNvZGU6ICJOT1RfRk9VTkQiIH0pOwogICAgICByZXR1cm4gc2ltdWxhdGVSZXF1ZXN0ZXJSZXBseShjdHgucHJpc21hLCBpbnB1dC5pZCwgY3R4LnNlc3Npb25DbGllbnQudXNlci5pZCwgaW5wdXQuZnJvbU90aGVyKTsKICAgIH0pLAoKICAvKiogTGUgcsOpY2FwaXR1bGF0aWYgZHUgbWF0aW4sIG1haW50ZW5hbnQuICovCiAgZGVtb1JlY2FwOiBwcm90ZWN0ZWRQcm9jZWR1cmUubXV0YXRpb24oKHsgY3R4IH0pID0+IHsKICAgIGlmICghaXNEZW1vTWFpbCgpKSB0aHJvdyBuZXcgVFJQQ0Vycm9yKHsgY29kZTogIk5PVF9GT1VORCIgfSk7CiAgICByZXR1cm4gc2VuZERlbW9SZWNhcChjdHgucHJpc21hLCBjdHguc2Vzc2lvbkNsaWVudC51c2VyLmlkKTsKICB9KSwKfSk7Cg==')
sub('packages/backend/src/modules/tickets/imapIntake.service.ts', 'fQoKYXN5bmMgZnVuY3Rpb24gbm90aWZ5Q2x1YigKICBkYjogUHJpc21hQ2xpZW50LAogIG86IEV4dHJhY3Q8SW5ib3VuZE91dGNvbWUsIHsga2luZDogImFkZGVkIiB9PiwK',
    'fQoKLyoqIExlIHJlc3BvbnNhYmxlIChvdSBsZXMgdHJhaXRhbnRzKSBlc3QgcHLDqXZlbnUgZCd1bmUgcsOpcG9uc2UgcmF0dGFjaMOpZS4gUmVwcmlzIHBhciBsYSBkw6ltby4gKi8KZXhwb3J0IGFzeW5jIGZ1bmN0aW9uIG5vdGlmeUNsdWIoCiAgZGI6IFByaXNtYUNsaWVudCwKICBvOiBFeHRyYWN0PEluYm91bmRPdXRjb21lLCB7IGtpbmQ6ICJhZGRlZCIgfT4sCg==')
print("  édits ok (4 substitutions, 1 fichiers créés, 0 remplacés)")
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
Démo 3d1 — côté serveur : la réponse d'un demandeur par e-mail et le récapitulatif, déclenchés à la demande dans la démo seulement (DEMO_MODE=1), par le vrai traitement des e-mails reçus

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."