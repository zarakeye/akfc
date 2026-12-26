#!/usr/bin/env bash
# apply-40-react-ts-tab-lib-1-10.sh
# AKFC passe à react-ts-tab-lib 1.10.2 (au lieu de 1.9.7).
#
# Ce que la nouvelle version change pour AKFC :
# - Elle n'injecte plus de feuille de style globale. La 1.9.7 imposait au survol, en
#   « !important », un fond gris clair et un texte noir, identiques en mode clair et sombre.
#   Le survol vient maintenant de TABLE_STYLES : toute la ligne prend `bg-muted` (rôle du thème,
#   suit le mode sombre). Sans ces deux classes, la bibliothèque appliquerait ses gris par défaut,
#   que Tailwind ne génère d'ailleurs pas ici (il ne lit pas node_modules).
# - Le sélecteur « Show N entries » n'apparaît plus quand toutes les lignes tiennent dans la plus
#   petite page (tableaux courts : disciplines, origines…).
# - Le paquet ne contient plus que la bibliothèque (~25 Ko).
#
# Prérequis : apply-39 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q '"react-ts-tab-lib": "^1.10' apps/web/package.json; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'posts.form.title"\] input' e2e/tutoriel.spec.ts || { echo "✖ lance d'abord apply-39-e2e-tuto-post.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/package.json b/apps/web/package.json
index a2984e91..0c0ae524 100644
--- a/apps/web/package.json
+++ b/apps/web/package.json
@@ -66,7 +66,7 @@
     "react-markdown": "^10.1.0",
     "react-pdf": "^10.4.1",
     "react-resizable-panels": "^4.11.1",
-    "react-ts-tab-lib": "^1.9.7",
+    "react-ts-tab-lib": "^1.10.2",
     "remark-mdx": "^3.1.1",
     "remark-parse": "^11.0.0",
     "shiki": "^4.0.2",
diff --git a/apps/web/src/components/ui/tableStyles.ts b/apps/web/src/components/ui/tableStyles.ts
index 0c0247b3..5a2b693c 100644
--- a/apps/web/src/components/ui/tableStyles.ts
+++ b/apps/web/src/components/ui/tableStyles.ts
@@ -12,6 +12,9 @@ type StyleClassNames = NonNullable<TableProps<Record<string, unknown>>["styleCla
  * passées ici viennent de notre code : elles sont générées, et basculent avec le mode sombre.
  * Les icônes (tri, navigation) sont des SVG dont la couleur est un attribut `fill` :
  * `currentColor` leur fait suivre la couleur du texte.
+ *
+ * Survol : depuis la 1.10, toute la ligne réagit (chaque `<tr>` est un `group` Tailwind), d'où
+ * les classes `group-hover:` ; sans elles, la bibliothèque mettrait ses gris par défaut.
  */
 export const TABLE_STYLES: StyleClassNames = {
   tableBorders: "border border-border",
@@ -26,6 +29,8 @@ export const TABLE_STYLES: StyleClassNames = {
     oddRowBackgroundColor: "bg-card",
     evenRowBackgroundColor: "bg-muted/40",
     textColor: "text-foreground",
+    hoverBackgroundColor: "group-hover:bg-muted",
+    hoverTextColor: "group-hover:text-foreground",
   },
   rangeLengthOptions: {
     buttonBackgroundColor: "bg-card hover:bg-muted",
diff --git a/pnpm-lock.yaml b/pnpm-lock.yaml
index e0d68bb7..f49f4084 100644
--- a/pnpm-lock.yaml
+++ b/pnpm-lock.yaml
@@ -225,8 +225,8 @@ importers:
         specifier: ^4.11.1
         version: 4.11.2(react-dom@19.2.8(react@19.2.8))(react@19.2.8)
       react-ts-tab-lib:
-        specifier: ^1.9.7
-        version: 1.9.7(@heroui/system@2.4.28(@heroui/theme@2.4.26(tailwindcss@4.3.0))(@react-spectrum/provider@3.11.1(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(framer-motion@12.40.0(@emotion/is-prop-valid@1.4.0)(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(@heroui/theme@2.4.26(tailwindcss@4.3.0))(@react-spectrum/provider@3.11.1(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(@types/react@19.2.15)(framer-motion@12.40.0(@emotion/is-prop-valid@1.4.0)(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(react-dom@19.2.8(react@19.2.8))(react@19.2.8)(tailwindcss@4.3.0)
+        specifier: ^1.10.2
+        version: 1.10.2(@heroui/system@2.4.28(@heroui/theme@2.4.26(tailwindcss@4.3.0))(@react-spectrum/provider@3.11.1(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(framer-motion@12.40.0(@emotion/is-prop-valid@1.4.0)(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(@heroui/theme@2.4.26(tailwindcss@4.3.0))(@react-spectrum/provider@3.11.1(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(@types/react@19.2.15)(framer-motion@12.40.0(@emotion/is-prop-valid@1.4.0)(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(react-dom@19.2.8(react@19.2.8))(react@19.2.8)(tailwindcss@4.3.0)
       remark-mdx:
         specifier: ^3.1.1
         version: 3.1.1
@@ -6052,8 +6052,8 @@ packages:
       react: '>=16.6.0'
       react-dom: '>=16.6.0'
 
-  react-ts-tab-lib@1.9.7:
-    resolution: {integrity: sha512-ygN52bsqdIClMdUp4Y3fd/C7K7kvaIbJo594J/WPtHqctqaozNOz/clye5PVXpodNqU5usvAnk1UaKy1lBJdrw==}
+  react-ts-tab-lib@1.10.2:
+    resolution: {integrity: sha512-6lPCnEjVYdEn99k0MNzV0J7L9caqFYrx3+p7f9x6xBiLipHEKC6jF65yaSd4NUKCoJ8x+ninVKNqwGqWpyzVeA==}
     peerDependencies:
       react: ^19.0.0
       react-dom: ^19.0.0
@@ -6468,6 +6468,7 @@ packages:
 
   tw-animate-css@1.4.0:
     resolution: {integrity: sha512-7bziOlRqH0hJx80h/3mbicLW7o8qLsH5+RaLR2t+OHM3D0JlWGODQKQ4cxbK7WlvmUxpcj6Kgu6EKqjrGFe3QQ==}
+    deprecated: Versions prior to 1.5.0 are no longer maintained. Please update to version 1.5.0+
 
   type-check@0.4.0:
     resolution: {integrity: sha512-XleUoc9uwGXqjWwXaUTZAmzMcFZ5858QA2vvx1Ur5xIcixXIP+8LnFDgRplU30us6teqdlskFfu+ae4K79Ooew==}
@@ -12174,7 +12175,7 @@ snapshots:
       '@next/eslint-plugin-next': 16.4.6(eslint@9.39.4(jiti@2.7.0))
       eslint: 9.39.4(jiti@2.7.0)
       eslint-import-resolver-node: 0.3.10
-      eslint-import-resolver-typescript: 3.10.1(eslint-plugin-import@2.32.0(@typescript-eslint/parser@8.60.0(eslint@9.39.4(jiti@2.7.0))(typescript@5.9.3))(eslint@9.39.4(jiti@2.7.0)))(eslint@9.39.4(jiti@2.7.0))
+      eslint-import-resolver-typescript: 3.10.1(eslint-plugin-import@2.32.0)(eslint@9.39.4(jiti@2.7.0))
       eslint-plugin-import: 2.32.0(@typescript-eslint/parser@8.60.0(eslint@9.39.4(jiti@2.7.0))(typescript@5.9.3))(eslint-import-resolver-typescript@3.10.1)(eslint@9.39.4(jiti@2.7.0))
       eslint-plugin-jsx-a11y: 6.10.2(eslint@9.39.4(jiti@2.7.0))
       eslint-plugin-react: 7.37.5(eslint@9.39.4(jiti@2.7.0))
@@ -12197,7 +12198,7 @@ snapshots:
     transitivePeerDependencies:
       - supports-color
 
-  eslint-import-resolver-typescript@3.10.1(eslint-plugin-import@2.32.0(@typescript-eslint/parser@8.60.0(eslint@9.39.4(jiti@2.7.0))(typescript@5.9.3))(eslint@9.39.4(jiti@2.7.0)))(eslint@9.39.4(jiti@2.7.0)):
+  eslint-import-resolver-typescript@3.10.1(eslint-plugin-import@2.32.0)(eslint@9.39.4(jiti@2.7.0)):
     dependencies:
       '@nolyfill/is-core-module': 1.0.39
       debug: 4.4.3
@@ -12212,14 +12213,14 @@ snapshots:
     transitivePeerDependencies:
       - supports-color
 
-  eslint-module-utils@2.13.0(@typescript-eslint/parser@8.60.0(eslint@9.39.4(jiti@2.7.0))(typescript@5.9.3))(eslint-import-resolver-node@0.3.10)(eslint-import-resolver-typescript@3.10.1(eslint-plugin-import@2.32.0(@typescript-eslint/parser@8.60.0(eslint@9.39.4(jiti@2.7.0))(typescript@5.9.3))(eslint@9.39.4(jiti@2.7.0)))(eslint@9.39.4(jiti@2.7.0)))(eslint@9.39.4(jiti@2.7.0)):
+  eslint-module-utils@2.13.0(@typescript-eslint/parser@8.60.0(eslint@9.39.4(jiti@2.7.0))(typescript@5.9.3))(eslint-import-resolver-node@0.3.10)(eslint-import-resolver-typescript@3.10.1)(eslint@9.39.4(jiti@2.7.0)):
     dependencies:
       debug: 3.2.7
     optionalDependencies:
       '@typescript-eslint/parser': 8.60.0(eslint@9.39.4(jiti@2.7.0))(typescript@5.9.3)
       eslint: 9.39.4(jiti@2.7.0)
       eslint-import-resolver-node: 0.3.10
-      eslint-import-resolver-typescript: 3.10.1(eslint-plugin-import@2.32.0(@typescript-eslint/parser@8.60.0(eslint@9.39.4(jiti@2.7.0))(typescript@5.9.3))(eslint@9.39.4(jiti@2.7.0)))(eslint@9.39.4(jiti@2.7.0))
+      eslint-import-resolver-typescript: 3.10.1(eslint-plugin-import@2.32.0)(eslint@9.39.4(jiti@2.7.0))
     transitivePeerDependencies:
       - supports-color
 
@@ -12234,7 +12235,7 @@ snapshots:
       doctrine: 2.1.0
       eslint: 9.39.4(jiti@2.7.0)
       eslint-import-resolver-node: 0.3.10
-      eslint-module-utils: 2.13.0(@typescript-eslint/parser@8.60.0(eslint@9.39.4(jiti@2.7.0))(typescript@5.9.3))(eslint-import-resolver-node@0.3.10)(eslint-import-resolver-typescript@3.10.1(eslint-plugin-import@2.32.0(@typescript-eslint/parser@8.60.0(eslint@9.39.4(jiti@2.7.0))(typescript@5.9.3))(eslint@9.39.4(jiti@2.7.0)))(eslint@9.39.4(jiti@2.7.0)))(eslint@9.39.4(jiti@2.7.0))
+      eslint-module-utils: 2.13.0(@typescript-eslint/parser@8.60.0(eslint@9.39.4(jiti@2.7.0))(typescript@5.9.3))(eslint-import-resolver-node@0.3.10)(eslint-import-resolver-typescript@3.10.1)(eslint@9.39.4(jiti@2.7.0))
       hasown: 2.0.4
       is-core-module: 2.16.2
       is-glob: 4.0.3
@@ -14046,7 +14047,7 @@ snapshots:
       react: 19.2.8
       react-dom: 19.2.8(react@19.2.8)
 
-  react-ts-tab-lib@1.9.7(@heroui/system@2.4.28(@heroui/theme@2.4.26(tailwindcss@4.3.0))(@react-spectrum/provider@3.11.1(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(framer-motion@12.40.0(@emotion/is-prop-valid@1.4.0)(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(@heroui/theme@2.4.26(tailwindcss@4.3.0))(@react-spectrum/provider@3.11.1(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(@types/react@19.2.15)(framer-motion@12.40.0(@emotion/is-prop-valid@1.4.0)(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(react-dom@19.2.8(react@19.2.8))(react@19.2.8)(tailwindcss@4.3.0):
+  react-ts-tab-lib@1.10.2(@heroui/system@2.4.28(@heroui/theme@2.4.26(tailwindcss@4.3.0))(@react-spectrum/provider@3.11.1(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(framer-motion@12.40.0(@emotion/is-prop-valid@1.4.0)(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(@heroui/theme@2.4.26(tailwindcss@4.3.0))(@react-spectrum/provider@3.11.1(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(@types/react@19.2.15)(framer-motion@12.40.0(@emotion/is-prop-valid@1.4.0)(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(react-dom@19.2.8(react@19.2.8))(react@19.2.8)(tailwindcss@4.3.0):
     dependencies:
       '@heroicons/react': 2.2.0(react@19.2.8)
       '@heroui/button': 2.2.32(@heroui/system@2.4.28(@heroui/theme@2.4.26(tailwindcss@4.3.0))(@react-spectrum/provider@3.11.1(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(framer-motion@12.40.0(@emotion/is-prop-valid@1.4.0)(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(@heroui/theme@2.4.26(tailwindcss@4.3.0))(@react-spectrum/provider@3.11.1(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(framer-motion@12.40.0(@emotion/is-prop-valid@1.4.0)(react-dom@19.2.8(react@19.2.8))(react@19.2.8))(react-dom@19.2.8(react@19.2.8))(react@19.2.8)
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-40.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-40.err
  exit 1
fi

restore() {
  git apply -R "$PATCH" || true
  pnpm install --frozen-lockfile >/dev/null 2>&1 || true
  echo "↩ modifications du script retirées (le reste de ton travail est intact)"
}

git apply "$PATCH"
echo "✔ $(git apply --numstat "$PATCH" | wc -l | tr -d ' ') fichiers modifiés"

if [ -n "${AKFC_APPLY_ONLY:-}" ]; then echo "AKFC_APPLY_ONLY : pas d'installation, de vérification ni de commit"; exit 0; fi

trap 'restore' ERR
pnpm install --frozen-lockfile
pnpm check
trap - ERR

git add -A
git commit -q -F - <<'MSG'
react-ts-tab-lib 1.10.2 : survol de ligne sur les rôles du thème

La 1.9.7 injectait un survol gris clair / texte noir en !important, identique en mode sombre.
TABLE_STYLES définit désormais le survol de la ligne entière (group-hover:bg-muted).
Le sélecteur du nombre de lignes disparaît quand tout tient dans la plus petite page.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"