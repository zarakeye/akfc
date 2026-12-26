#!/usr/bin/env bash
# apply-41-tableaux-cellules.sh
# AKFC passe à react-ts-tab-lib 1.11.0 : les couleurs des lignes peignent la cellule entière.
#
# - Bibliothèque 1.11.0 : fond, texte et survol sur la cellule (<td>), et non plus sur un bloc
#   autour du texte ; les lignes se touchent. Dans la doc, une cellule sur plusieurs lignes est
#   donc colorée en entier.
# - TABLE_STYLES : alternance rendue visible. Les lignes paires passent de `bg-muted/40`
#   (presque blanc sur blanc en mode clair) à `bg-muted` ; le survol, de `bg-muted` (identique
#   aux lignes paires) à une teinte de la couleur du club, `bg-brand/15`, en clair comme en sombre.
# - DocsTable : `pr-4` retiré des cellules ; la marge intérieure vient désormais de la
#   bibliothèque (rows.paddingX), les deux se seraient contredites.
#
# À lancer dans le repo AKFC sur le Mac, APRÈS la publication de react-ts-tab-lib 1.11.0 sur npm.
# Prérequis : apply-40 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

STYLES=apps/web/src/components/ui/tableStyles.ts
DOCS=apps/web/src/features/docs/ui/DocsTable.tsx

if grep -q '"react-ts-tab-lib": "^1.11' apps/web/package.json; then echo "✔ déjà appliqué"; exit 0; fi
grep -q '"react-ts-tab-lib": "^1.10.2"' apps/web/package.json || { echo "✖ lance d'abord apply-40-react-ts-tab-lib-1-10.sh"; exit 1; }
if [ -z "${AKFC_APPLY_ONLY:-}" ]; then
  [ -n "$(npm view react-ts-tab-lib@1.11.0 version 2>/dev/null)" ] \
    || { echo "✖ react-ts-tab-lib 1.11.0 n'est pas encore sur npm : publie-la d'abord"; exit 1; }
fi

python3 - "$STYLES" "$DOCS" <<'PY'
import sys
styles, docs = sys.argv[1:3]

def sub(path, old, new):
    s = open(path).read()
    assert s.count(old) == 1, f"{path} : ancre introuvable ({old[:50]!r})"
    open(path, "w").write(s.replace(old, new))

sub(styles, '''    evenRowBackgroundColor: "bg-muted/40",
    textColor: "text-foreground",
    hoverBackgroundColor: "group-hover:bg-muted",''', '''    evenRowBackgroundColor: "bg-muted",
    textColor: "text-foreground",
    hoverBackgroundColor: "group-hover:bg-brand/15",''')
sub(styles, ''' * Survol : depuis la 1.10, toute la ligne réagit (chaque `<tr>` est un `group` Tailwind), d'où
 * les classes `group-hover:` ; sans elles, la bibliothèque mettrait ses gris par défaut.
 */''', ''' * Survol : depuis la 1.10, toute la ligne réagit (chaque `<tr>` est un `group` Tailwind), d'où
 * les classes `group-hover:` ; sans elles, la bibliothèque mettrait ses gris par défaut. Il prend
 * une teinte de la couleur du club, pour se distinguer des lignes paires (`bg-muted`).
 * Depuis la 1.11, ces couleurs peignent la cellule entière, et non plus un bloc autour du texte.
 */''')
sub(docs, '''  // Couleurs du thème (et non `text-white`, illisible sur le fond clair de la doc) ; cellules
  // à la ligne (`whitespace-normal`) pour les phrases longues.''', '''  // Couleurs du thème (et non `text-white`, illisible sur le fond clair de la doc) ; cellules
  // à la ligne (`whitespace-normal`) pour les phrases longues. La marge intérieure des cellules
  // vient de la bibliothèque (rows.paddingX).''')
sub(docs, '''cells: "whitespace-normal align-top pr-4" }}''', '''cells: "whitespace-normal align-top" }}''')
PY
echo "✔ TABLE_STYLES et DocsTable modifiés"

if [ -n "${AKFC_APPLY_ONLY:-}" ]; then echo "AKFC_APPLY_ONLY : pas d'installation, de vérification ni de commit"; exit 0; fi

restore() {
  git checkout -q -- "$STYLES" "$DOCS" apps/web/package.json pnpm-lock.yaml
  pnpm install --frozen-lockfile >/dev/null 2>&1 || true
  echo "↩ modifications du script retirées"
}
trap 'restore' ERR
pnpm --filter web add react-ts-tab-lib@^1.11.0
pnpm check
trap - ERR

git add -A
git commit -q -F - <<'MSG'
react-ts-tab-lib 1.11.0 : couleurs sur la cellule entière, alternance visible

La bibliothèque peint désormais la cellule (<td>) et non un bloc autour du texte.
TABLE_STYLES : lignes paires en bg-muted (au lieu de bg-muted/40, invisible en clair),
survol en bg-brand/15. DocsTable : pr-4 retiré (marge intérieure fournie par la bibliothèque).

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"