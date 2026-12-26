#!/usr/bin/env bash
# apply-43-tableaux-entete-et-espacements.sh
# Les tableaux d'AKFC retrouvent l'en-tête et les espacements de react-ts-tab-lib.
#
# La cause : Tailwind ne lit pas node_modules. Les classes que la bibliothèque écrit elle-même
# (arrondis de l'en-tête `rounded-tl-[20px]`…, espace entre la recherche et le tableau
# `gap-y-3.5`…) n'étaient générées que si AKFC les employait aussi par hasard. D'où un en-tête
# sans sa forme et une recherche collée au tableau.
# - globals.css : `@source` vers la bibliothèque (ligne documentée dans son README) : toutes ses
#   classes par défaut sont désormais générées.
# - TABLE_STYLES : l'en-tête n'est plus surchargé ; il prend l'apparence par défaut de la
#   bibliothèque (bandeau gris foncé arrondi, texte et flèche de tri blancs), lisible en clair
#   comme en sombre. Le commentaire est mis à jour.
#
# À lancer dans le repo AKFC sur le Mac. Prérequis : apply-41 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

CSS=apps/web/src/app/globals.css
STYLES=apps/web/src/components/ui/tableStyles.ts
SOURCE='@source "../../node_modules/react-ts-tab-lib/dist";'

if grep -qF "$SOURCE" "$CSS"; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'group-hover:bg-brand/15' "$STYLES" || { echo "✖ lance d'abord apply-41-tableaux-cellules.sh"; exit 1; }

python3 - "$CSS" "$STYLES" "$SOURCE" <<'PY'
import sys
css, styles, source = sys.argv[1:4]

def sub(path, old, new):
    s = open(path).read()
    assert s.count(old) == 1, f"{path} : ancre introuvable ({old[:50]!r})"
    open(path, "w").write(s.replace(old, new))

sub(css, '@import "tailwindcss";\n', '''@import "tailwindcss";
/* react-ts-tab-lib écrit ses styles par défaut en classes Tailwind ; Tailwind ne lisant pas
   node_modules, on lui indique la bibliothèque pour qu'il les génère. */
''' + source + "\n")

sub(styles, ''' * Habillage commun des tableaux `react-ts-tab-lib`, sur les rôles du thème.
 *
 * Sans lui, la bibliothèque applique ses couleurs par défaut (en-tête gris foncé, champ de
 * recherche blanc, texte blanc) : écrites pour un fond sombre fixe, elles ne suivent pas le
 * thème, et Tailwind ne les génère même pas toutes (il ne lit pas `node_modules`). Les classes
 * passées ici viennent de notre code : elles sont générées, et basculent avec le mode sombre.
 * Les icônes (tri, navigation) sont des SVG dont la couleur est un attribut `fill` :
 * `currentColor` leur fait suivre la couleur du texte.''', ''' * Habillage commun des tableaux `react-ts-tab-lib`, sur les rôles du thème.
 *
 * Les classes par défaut de la bibliothèque sont générées grâce au `@source` de globals.css.
 * On garde son en-tête (bandeau gris foncé arrondi, texte blanc), lisible en clair comme en
 * sombre ; on remplace ce qui est écrit pour un fond sombre fixe (lignes en texte blanc, champ de
 * recherche blanc, menus et pagination gris foncé) par les rôles du thème.
 * Les icônes de navigation sont des SVG dont la couleur est un attribut `fill` :
 * `currentColor` leur fait suivre la couleur du texte.''')

sub(styles, '''  tableHeaders: {
    backgroundColor: "bg-muted",
    textColor: "text-foreground",
    borderColor: "border-border",
  },
  sortIndicatorColor: "currentColor",
''', '')
PY
echo "✔ globals.css et TABLE_STYLES modifiés"

if [ -n "${AKFC_APPLY_ONLY:-}" ]; then echo "AKFC_APPLY_ONLY : pas de vérification ni de commit"; exit 0; fi

trap 'git checkout -q -- "$CSS" "$STYLES"; echo "↩ modifications du script retirées"' ERR
pnpm check
trap - ERR

git add -A
git commit -q -F - <<'MSG'
Tableaux : en-tête et espacements par défaut de react-ts-tab-lib

Tailwind ne lisait pas la bibliothèque : ses classes par défaut (arrondis de l'en-tête,
espace entre la recherche et le tableau) n'étaient pas générées. globals.css : @source vers
react-ts-tab-lib. TABLE_STYLES : l'en-tête garde l'apparence par défaut de la bibliothèque.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"