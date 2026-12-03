#!/usr/bin/env bash
# Démo 4p — une pastille de rôle par parcours et par étape
set -euo pipefail
cd "$(dirname "$0")"
[ -f pnpm-workspace.yaml ] || { echo "À lancer à la racine du repo."; exit 1; }

if git show HEAD:"apps/web/src/features/demo/demoTours.ts" 2>/dev/null | grep -qF "Le rôle de chaque étape"; then echo "Déjà appliqué (commité)."; exit 0; fi
grep -qF "Premier test de la suite en CI" "e2e/avatar-sans-clignoter.spec.ts" 2>/dev/null || { echo "lancez d'abord apply-e2e-avatar-serveur-froid.sh"; exit 1; }
MODIFIED=("apps/web/src/features/demo/demoTours.ts" "apps/web/src/features/demo/DemoTours.tsx")
CREATED=()
restore(){ git checkout -q -- "${MODIFIED[@]}" 2>/dev/null || true; rm -f "${CREATED[@]}"; echo "  ↩ fichiers restaurés"; }
if grep -qF "Le rôle de chaque étape" "apps/web/src/features/demo/demoTours.ts" 2>/dev/null; then echo "  restes d'un essai précédent non commité → nettoyage"; restore; fi
if ! git diff --quiet HEAD -- "${MODIFIED[@]}" 2>/dev/null; then echo "❌ modifications non commitées dans des fichiers que ce script modifie (rien n'a été touché) :"; git diff --name-only HEAD -- "${MODIFIED[@]}" | head -5; exit 1; fi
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
sub('apps/web/src/features/demo/demoTours.ts', 'LyoqIGB0b3VyYCA6IHVuIHR1dG8gZHUgc2l0ZSAoZmVhdHVyZXMvdG91cnMpLCBsYW5jw6kgZW4gbW9kZSBndWlkw6kgKGxlIGN1cnNldXIgbW9udHJlIGxlIGNoZW1pbikuICovCmV4cG9ydCB0eXBlIERlbW9TdGVwID0geyB0ZXh0OiBzdHJpbmc7IGhyZWY/OiBzdHJpbmc7IGFzPzogRGVtb0FjY291bnRLZXk7IHRvdXI/OiBzdHJpbmcgfTsKZXhwb3J0IHR5cGUgRGVtb1RvdXIgPSB7CiAga2V5OiBzdHJpbmc7CiAgZmFtaWx5OiAiZm9uY3Rpb24iIHwgIm1ldGllciI7CiAgdGl0bGU6IHN0cmluZzsK',
    'LyoqIGB0b3VyYCA6IHVuIHR1dG8gZHUgc2l0ZSAoZmVhdHVyZXMvdG91cnMpLCBsYW5jw6kgZW4gbW9kZSBndWlkw6kgKGxlIGN1cnNldXIgbW9udHJlIGxlIGNoZW1pbikuICovCmV4cG9ydCB0eXBlIERlbW9TdGVwID0geyB0ZXh0OiBzdHJpbmc7IGhyZWY/OiBzdHJpbmc7IGFzPzogRGVtb0FjY291bnRLZXk7IHRvdXI/OiBzdHJpbmcgfTsKLyoqIExlIHLDtGxlIGRhbnMgbGVxdWVsIHNlIGZhaXQgdW5lIMOpdGFwZSA6IHVuIGNvbXB0ZSBkZSBsYSBkw6ltbywgb3UgdW4gdmlzaXRldXIgc2FucyBjb21wdGUuICovCmV4cG9ydCB0eXBlIERlbW9Sb2xlID0gRGVtb0FjY291bnRLZXkgfCAidmlzaXRldXIiOwpleHBvcnQgdHlwZSBEZW1vVG91ciA9IHsKICBrZXk6IHN0cmluZzsKICAvKiogTGUgcsO0bGUgZGUgbGEgcHJlbWnDqHJlIMOpdGFwZSA7IHVuZSDDqXRhcGUgYXZlYyBgYXNgIGNoYW5nZSBkZSByw7RsZSBwb3VyIGxlcyBzdWl2YW50ZXMuICovCiAgc3RhcnQ6IERlbW9Sb2xlOwogIGZhbWlseTogImZvbmN0aW9uIiB8ICJtZXRpZXIiOwogIHRpdGxlOiBzdHJpbmc7Cg==')
sub('apps/web/src/features/demo/demoTours.ts', 'ICB7CiAgICBrZXk6ICJzaXRlLXB1YmxpYyIsCiAgICBmYW1pbHk6ICJmb25jdGlvbiIsCiAgICB0aXRsZTogIkxlIHNpdGUgcHVibGljIiwK',
    'ICB7CiAgICBrZXk6ICJzaXRlLXB1YmxpYyIsCiAgICBzdGFydDogInZpc2l0ZXVyIiwKICAgIGZhbWlseTogImZvbmN0aW9uIiwKICAgIHRpdGxlOiAiTGUgc2l0ZSBwdWJsaWMiLAo=')
sub('apps/web/src/features/demo/demoTours.ts', 'ICB7CiAgICBrZXk6ICJ2aWUtbWVtYnJlIiwKICAgIGZhbWlseTogImZvbmN0aW9uIiwKICAgIHRpdGxlOiAiTGEgdmllIGQndW4gbWVtYnJlIiwK',
    'ICB7CiAgICBrZXk6ICJ2aWUtbWVtYnJlIiwKICAgIHN0YXJ0OiAibWVtYnJlIiwKICAgIGZhbWlseTogImZvbmN0aW9uIiwKICAgIHRpdGxlOiAiTGEgdmllIGQndW4gbWVtYnJlIiwK')
sub('apps/web/src/features/demo/demoTours.ts', 'ICB7CiAgICBrZXk6ICJtaW5ldXItcGFyZW50IiwKICAgIGZhbWlseTogImZvbmN0aW9uIiwKICAgIHRpdGxlOiAiVW4gbWluZXVyIGV0IHNvbiBwYXJlbnQiLAo=',
    'ICB7CiAgICBrZXk6ICJtaW5ldXItcGFyZW50IiwKICAgIHN0YXJ0OiAibWluZXVyIiwKICAgIGZhbWlseTogImZvbmN0aW9uIiwKICAgIHRpdGxlOiAiVW4gbWluZXVyIGV0IHNvbiBwYXJlbnQiLAo=')
sub('apps/web/src/features/demo/demoTours.ts', 'ICB7CiAgICBrZXk6ICJtZWRpYXRoZXF1ZSIsCiAgICBmYW1pbHk6ICJmb25jdGlvbiIsCiAgICB0aXRsZTogIkxhIG3DqWRpYXRow6hxdWUiLAo=',
    'ICB7CiAgICBrZXk6ICJtZWRpYXRoZXF1ZSIsCiAgICBzdGFydDogImFkbWluIiwKICAgIGZhbWlseTogImZvbmN0aW9uIiwKICAgIHRpdGxlOiAiTGEgbcOpZGlhdGjDqHF1ZSIsCg==')
sub('apps/web/src/features/demo/demoTours.ts', 'ICB7CiAgICBrZXk6ICJkcm9pdHMtaW1hZ2UiLAogICAgZmFtaWx5OiAiZm9uY3Rpb24iLAogICAgdGl0bGU6ICJEcm9pdHMgw6AgbCdpbWFnZSBldCB0YWdzIiwK',
    'ICB7CiAgICBrZXk6ICJkcm9pdHMtaW1hZ2UiLAogICAgc3RhcnQ6ICJhZG1pbiIsCiAgICBmYW1pbHk6ICJmb25jdGlvbiIsCiAgICB0aXRsZTogIkRyb2l0cyDDoCBsJ2ltYWdlIGV0IHRhZ3MiLAo=')
sub('apps/web/src/features/demo/demoTours.ts', 'ICB7CiAgICBrZXk6ICJjb25zdHJ1aXJlLXBhZ2UiLAogICAgZmFtaWx5OiAiZm9uY3Rpb24iLAogICAgdGl0bGU6ICJDb25zdHJ1aXJlIHVuZSBwYWdlIiwK',
    'ICB7CiAgICBrZXk6ICJjb25zdHJ1aXJlLXBhZ2UiLAogICAgc3RhcnQ6ICJhZG1pbiIsCiAgICBmYW1pbHk6ICJmb25jdGlvbiIsCiAgICB0aXRsZTogIkNvbnN0cnVpcmUgdW5lIHBhZ2UiLAo=')
sub('apps/web/src/features/demo/demoTours.ts', 'ICB7CiAgICBrZXk6ICJncm91cGVzIiwKICAgIGZhbWlseTogImZvbmN0aW9uIiwKICAgIHRpdGxlOiAiTGVzIGdyb3VwZXMiLAo=',
    'ICB7CiAgICBrZXk6ICJncm91cGVzIiwKICAgIHN0YXJ0OiAiYWRtaW4iLAogICAgZmFtaWx5OiAiZm9uY3Rpb24iLAogICAgdGl0bGU6ICJMZXMgZ3JvdXBlcyIsCg==')
sub('apps/web/src/features/demo/demoTours.ts', 'ICB7CiAgICBrZXk6ICJkZW1hbmRlcyIsCiAgICBmYW1pbHk6ICJmb25jdGlvbiIsCiAgICB0aXRsZTogIlVuZSBkZW1hbmRlIGF1IGNsdWIiLAo=',
    'ICB7CiAgICBrZXk6ICJkZW1hbmRlcyIsCiAgICBzdGFydDogInZpc2l0ZXVyIiwKICAgIGZhbWlseTogImZvbmN0aW9uIiwKICAgIHRpdGxlOiAiVW5lIGRlbWFuZGUgYXUgY2x1YiIsCg==')
sub('apps/web/src/features/demo/demoTours.ts', 'ICB7CiAgICBrZXk6ICJzb3VzLWxlLWNhcG90IiwKICAgIGZhbWlseTogImZvbmN0aW9uIiwKICAgIHRpdGxlOiAiU291cyBsZSBjYXBvdCIsCg==',
    'ICB7CiAgICBrZXk6ICJzb3VzLWxlLWNhcG90IiwKICAgIHN0YXJ0OiAidmlzaXRldXIiLAogICAgZmFtaWx5OiAiZm9uY3Rpb24iLAogICAgdGl0bGU6ICJTb3VzIGxlIGNhcG90IiwK')
sub('apps/web/src/features/demo/demoTours.ts', 'ICB7CiAgICBrZXk6ICJsZWFkLWZyb250IiwKICAgIGZhbWlseTogIm1ldGllciIsCiAgICB0aXRsZTogIkxlYWQgRnJvbnQiLAo=',
    'ICB7CiAgICBrZXk6ICJsZWFkLWZyb250IiwKICAgIHN0YXJ0OiAiYWRtaW4iLAogICAgZmFtaWx5OiAibWV0aWVyIiwKICAgIHRpdGxlOiAiTGVhZCBGcm9udCIsCg==')
sub('apps/web/src/features/demo/demoTours.ts', 'ICB7CiAgICBrZXk6ICJiYWNrZW5kIiwKICAgIGZhbWlseTogIm1ldGllciIsCiAgICB0aXRsZTogIkJhY2tlbmQiLAo=',
    'ICB7CiAgICBrZXk6ICJiYWNrZW5kIiwKICAgIHN0YXJ0OiAidmlzaXRldXIiLAogICAgZmFtaWx5OiAibWV0aWVyIiwKICAgIHRpdGxlOiAiQmFja2VuZCIsCg==')
sub('apps/web/src/features/demo/demoTours.ts', 'ICB7CiAgICBrZXk6ICJjdG8iLAogICAgZmFtaWx5OiAibWV0aWVyIiwKICAgIHRpdGxlOiAiQ1RPIiwK',
    'ICB7CiAgICBrZXk6ICJjdG8iLAogICAgc3RhcnQ6ICJ2aXNpdGV1ciIsCiAgICBmYW1pbHk6ICJtZXRpZXIiLAogICAgdGl0bGU6ICJDVE8iLAo=')
sub('apps/web/src/features/demo/demoTours.ts', 'ICB7CiAgICBrZXk6ICJyc3NpIiwKICAgIGZhbWlseTogIm1ldGllciIsCiAgICB0aXRsZTogIlJTU0kiLAo=',
    'ICB7CiAgICBrZXk6ICJyc3NpIiwKICAgIHN0YXJ0OiAic3VwcG9ydCIsCiAgICBmYW1pbHk6ICJtZXRpZXIiLAogICAgdGl0bGU6ICJSU1NJIiwK')
sub('apps/web/src/features/demo/demoTours.ts', 'ICB9LApdOwo=',
    'ICB9LApdOwoKLyoqIExlIHLDtGxlIGRlIGNoYXF1ZSDDqXRhcGUgOiBjZWx1aSBkZSBkw6lwYXJ0LCBwdWlzIGNlbHVpIGRlIGxhIGRlcm5pw6hyZSDDqXRhcGUgcXVpIGEgY2hhbmfDqSBkZSBjb21wdGUuICovCmV4cG9ydCBmdW5jdGlvbiBzdGVwUm9sZXModG91cjogRGVtb1RvdXIpOiBEZW1vUm9sZVtdIHsKICBsZXQgcm9sZTogRGVtb1JvbGUgPSB0b3VyLnN0YXJ0OwogIHJldHVybiB0b3VyLnN0ZXBzLm1hcCgoc3RlcCkgPT4gewogICAgaWYgKHN0ZXAuYXMpIHJvbGUgPSBzdGVwLmFzOwogICAgcmV0dXJuIHJvbGU7CiAgfSk7Cn0KCi8qKiBMZXMgcsO0bGVzIGQndW4gcGFyY291cnMsIGRhbnMgbCdvcmRyZSBvw7kgb24gbGVzIGVuZG9zc2UsIHNhbnMgZG91Ymxvbi4gKi8KZXhwb3J0IGZ1bmN0aW9uIHRvdXJSb2xlcyh0b3VyOiBEZW1vVG91cik6IERlbW9Sb2xlW10gewogIHJldHVybiBbLi4ubmV3IFNldChzdGVwUm9sZXModG91cikpXTsKfQo=')
sub('apps/web/src/features/demo/DemoTours.tsx', 'CmltcG9ydCB7IERFTU9fQUNDT1VOVFMsIHR5cGUgRGVtb0FjY291bnRLZXkgfSBmcm9tICIjZmVhdHVyZXMvZGVtby9kZW1vQWNjb3VudHMudHMiOwppbXBvcnQgeyBERU1PX1RPVVJTLCB0eXBlIERlbW9Ub3VyIH0gZnJvbSAiI2ZlYXR1cmVzL2RlbW8vZGVtb1RvdXJzLnRzIjsKaW1wb3J0IHsgd3JpdGVPcGVuIH0gZnJvbSAiI2ZlYXR1cmVzL2RlbW8vZGVtb1BhbmVsT3Blbi50cyI7CmltcG9ydCB7IHN3aXRjaERlbW9BY2NvdW50QWN0aW9uIH0gZnJvbSAiI2ZlYXR1cmVzL2RlbW8vc3dpdGNoRGVtb0FjY291bnQuYWN0aW9uLnRzIjsK',
    'CmltcG9ydCB7IERFTU9fQUNDT1VOVFMsIHR5cGUgRGVtb0FjY291bnRLZXkgfSBmcm9tICIjZmVhdHVyZXMvZGVtby9kZW1vQWNjb3VudHMudHMiOwppbXBvcnQgeyBERU1PX1RPVVJTLCBzdGVwUm9sZXMsIHRvdXJSb2xlcywgdHlwZSBEZW1vUm9sZSwgdHlwZSBEZW1vVG91ciB9IGZyb20gIiNmZWF0dXJlcy9kZW1vL2RlbW9Ub3Vycy50cyI7CmltcG9ydCB7IHdyaXRlT3BlbiB9IGZyb20gIiNmZWF0dXJlcy9kZW1vL2RlbW9QYW5lbE9wZW4udHMiOwppbXBvcnQgeyBzd2l0Y2hEZW1vQWNjb3VudEFjdGlvbiB9IGZyb20gIiNmZWF0dXJlcy9kZW1vL3N3aXRjaERlbW9BY2NvdW50LmFjdGlvbi50cyI7Cg==')
sub('apps/web/src/features/demo/DemoTours.tsx', 'ICBsaXN0ZW5lcnMuYWRkKGxpc3RlbmVyKTsKICByZXR1cm4gKCkgPT4gbGlzdGVuZXJzLmRlbGV0ZShsaXN0ZW5lcik7Cn0KCg==',
    'ICBsaXN0ZW5lcnMuYWRkKGxpc3RlbmVyKTsKICByZXR1cm4gKCkgPT4gbGlzdGVuZXJzLmRlbGV0ZShsaXN0ZW5lcik7Cn0KCi8qKgogKiBMYSBwYXN0aWxsZSBkJ3VuIHLDtGxlIDogcXVpIGwnb24gZXN0IHBlbmRhbnQgbCfDqXRhcGUgb3UgbGUgcGFyY291cnMuIFVuZSBjb3VsZXVyIHBhciByw7RsZSwgcG91cgogKiBzYXZvaXIgZCd1biBjb3VwIGQnxZNpbCBkYW5zIHF1ZWxsZSBzZXNzaW9uIG9uIHNlIHRyb3V2ZS4KICovCmNvbnN0IFJPTEVfQkFER0U6IFJlY29yZDxEZW1vUm9sZSwgeyBsYWJlbDogc3RyaW5nOyBjbGFzc05hbWU6IHN0cmluZyB9PiA9IHsKICB2aXNpdGV1cjogeyBsYWJlbDogIlZpc2l0ZXVyIiwgY2xhc3NOYW1lOiAiYmctbXV0ZWQgdGV4dC1tdXRlZC1mb3JlZ3JvdW5kIGJvcmRlciBib3JkZXItYm9yZGVyIiB9LAogIGFkbWluOiB7IGxhYmVsOiAiQWRtaW4iLCBjbGFzc05hbWU6ICJiZy1kZXN0cnVjdGl2ZS1tdXRlZCB0ZXh0LWRlc3RydWN0aXZlIiB9LAogIG1lbWJyZTogeyBsYWJlbDogIk1lbWJyZSIsIGNsYXNzTmFtZTogImJnLXN1Y2Nlc3MtbXV0ZWQgdGV4dC1zdWNjZXNzIiB9LAogIG1pbmV1cjogeyBsYWJlbDogIk1pbmV1ciIsIGNsYXNzTmFtZTogImJnLXdhcm5pbmctbXV0ZWQgdGV4dC13YXJuaW5nIiB9LAogIHN1cHBvcnQ6IHsgbGFiZWw6ICJTYW0gwrcgc3VwcG9ydCIsIGNsYXNzTmFtZTogImJnLWluZm8tbXV0ZWQgdGV4dC1pbmZvIiB9LAp9OwoKZnVuY3Rpb24gUm9sZUJhZGdlKHsgcm9sZSwgdGl0bGUgfTogeyByb2xlOiBEZW1vUm9sZTsgdGl0bGU/OiBzdHJpbmcgfSk6IEpTWC5FbGVtZW50IHsKICBjb25zdCBiID0gUk9MRV9CQURHRVtyb2xlXTsKICByZXR1cm4gKAogICAgPHNwYW4KICAgICAgdGl0bGU9e3RpdGxlID8/IGBFbiB0YW50IHF1ZSA6ICR7Yi5sYWJlbH1gfQogICAgICBjbGFzc05hbWU9e2BpbmxpbmUtZmxleCBzaHJpbmstMCBpdGVtcy1jZW50ZXIgcm91bmRlZC1mdWxsIHB4LTEuNSBweS1weCB0ZXh0LVsxMHB4XSBmb250LXNlbWlib2xkIGxlYWRpbmctNCAke2IuY2xhc3NOYW1lfWB9CiAgICA+CiAgICAgIHtiLmxhYmVsfQogICAgPC9zcGFuPgogICk7Cn0KCg==')
sub('apps/web/src/features/demo/DemoTours.tsx', 'ICAgICAgPG9sIGNsYXNzTmFtZT0iZmxleCBmbGV4LWNvbCBnYXAtMS41Ij4KICAgICAgICB7dG91ci5zdGVwcy5tYXAoKHN0ZXAsIGkpID0+IHsKICAgICAgICAgIGNvbnN0IGlkID0gYCR7dG91ci5rZXl9OiR7aX1gOwogICAgICAgICAgY29uc3QgZG9uZSA9IHN0YXRlLmRvbmUuaW5jbHVkZXMoaWQpOwo=',
    'ICAgICAgPG9sIGNsYXNzTmFtZT0iZmxleCBmbGV4LWNvbCBnYXAtMS41Ij4KICAgICAgICB7dG91ci5zdGVwcy5tYXAoKHN0ZXAsIGkpID0+IHsKICAgICAgICAgIGNvbnN0IHJvbGUgPSBzdGVwUm9sZXModG91cilbaV07CiAgICAgICAgICBjb25zdCBpZCA9IGAke3RvdXIua2V5fToke2l9YDsKICAgICAgICAgIGNvbnN0IGRvbmUgPSBzdGF0ZS5kb25lLmluY2x1ZGVzKGlkKTsK')
sub('apps/web/src/features/demo/DemoTours.tsx', 'ICAgICAgICAgICAgICAgIHtkb25lICYmIDxDaGVjayBjbGFzc05hbWU9ImgtMyB3LTMiIGFyaWEtaGlkZGVuIC8+fQogICAgICAgICAgICAgIDwvYnV0dG9uPgogICAgICAgICAgICAgIDxzcGFuIGNsYXNzTmFtZT17ZG9uZSA/ICJ0ZXh0LW11dGVkLWZvcmVncm91bmQgbGluZS10aHJvdWdoIiA6ICIifT4KICAgICAgICAgICAgICAgIHtzdGVwLmhyZWYgPyAoCg==',
    'ICAgICAgICAgICAgICAgIHtkb25lICYmIDxDaGVjayBjbGFzc05hbWU9ImgtMyB3LTMiIGFyaWEtaGlkZGVuIC8+fQogICAgICAgICAgICAgIDwvYnV0dG9uPgogICAgICAgICAgICAgIDxSb2xlQmFkZ2Ugcm9sZT17cm9sZX0gLz4KICAgICAgICAgICAgICA8c3BhbiBjbGFzc05hbWU9e2RvbmUgPyAidGV4dC1tdXRlZC1mb3JlZ3JvdW5kIGxpbmUtdGhyb3VnaCIgOiAiIn0+CiAgICAgICAgICAgICAgICB7c3RlcC5ocmVmID8gKAo=')
sub('apps/web/src/features/demo/DemoTours.tsx', 'ICByZXR1cm4gKAogICAgPGRpdiBjbGFzc05hbWU9ImZsZXggZmxleC1jb2wgZ2FwLTMiPgogICAgICB7ZmFtaWxpZXMubWFwKCh7IGZhbWlseSwgdGl0bGUgfSkgPT4gKAogICAgICAgIDxkaXYga2V5PXtmYW1pbHl9Pgo=',
    'ICByZXR1cm4gKAogICAgPGRpdiBjbGFzc05hbWU9ImZsZXggZmxleC1jb2wgZ2FwLTMiPgogICAgICA8cCBjbGFzc05hbWU9InRleHQteHMgdGV4dC1tdXRlZC1mb3JlZ3JvdW5kIj4KICAgICAgICBDaGFxdWUgcGFzdGlsbGUgZGl0IGRhbnMgcXVlbCByw7RsZSBzZSBmYWl0IGxlIHBhcmNvdXJzLCBwdWlzIGNoYXF1ZSDDqXRhcGUgOiBtZXR0ZXotdm91cyDDoCBzYSBwbGFjZS4KICAgICAgPC9wPgogICAgICB7ZmFtaWxpZXMubWFwKCh7IGZhbWlseSwgdGl0bGUgfSkgPT4gKAogICAgICAgIDxkaXYga2V5PXtmYW1pbHl9Pgo=')
sub('apps/web/src/features/demo/DemoTours.tsx', 'ICAgICAgICAgICAgICAgICAgICAvPgogICAgICAgICAgICAgICAgICAgIDxzcGFuIGNsYXNzTmFtZT0iZmxleC0xIj57dG91ci50aXRsZX08L3NwYW4+CiAgICAgICAgICAgICAgICAgICAge2RvbmVDb3VudCA+IDAgJiYgKAogICAgICAgICAgICAgICAgICAgICAgPHNwYW4gY2xhc3NOYW1lPSJ0ZXh0LXhzIHRhYnVsYXItbnVtcyB0ZXh0LW11dGVkLWZvcmVncm91bmQiPgo=',
    'ICAgICAgICAgICAgICAgICAgICAvPgogICAgICAgICAgICAgICAgICAgIDxzcGFuIGNsYXNzTmFtZT0iZmxleC0xIj57dG91ci50aXRsZX08L3NwYW4+CiAgICAgICAgICAgICAgICAgICAgPHNwYW4gY2xhc3NOYW1lPSJmbGV4IGZsZXgtd3JhcCBqdXN0aWZ5LWVuZCBnYXAtMC41Ij4KICAgICAgICAgICAgICAgICAgICAgIHt0b3VyUm9sZXModG91cikubWFwKChyb2xlKSA9PiAoCiAgICAgICAgICAgICAgICAgICAgICAgIDxSb2xlQmFkZ2Uga2V5PXtyb2xlfSByb2xlPXtyb2xlfSB0aXRsZT17YENlIHBhcmNvdXJzIHNlIGZhaXQgZW4gOiAke1JPTEVfQkFER0Vbcm9sZV0ubGFiZWx9YH0gLz4KICAgICAgICAgICAgICAgICAgICAgICkpfQogICAgICAgICAgICAgICAgICAgIDwvc3Bhbj4KICAgICAgICAgICAgICAgICAgICB7ZG9uZUNvdW50ID4gMCAmJiAoCiAgICAgICAgICAgICAgICAgICAgICA8c3BhbiBjbGFzc05hbWU9InRleHQteHMgdGFidWxhci1udW1zIHRleHQtbXV0ZWQtZm9yZWdyb3VuZCI+Cg==')
print("  édits ok (21 substitutions, 0 fichiers créés, 0 remplacés)")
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
Démo : pastilles de rôle (Visiteur, Admin, Membre, Mineur, Sam · support) sur chaque parcours et chaque étape

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "Ensuite : git push."