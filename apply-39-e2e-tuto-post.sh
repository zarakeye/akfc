#!/usr/bin/env bash
# apply-39-e2e-tuto-post.sh
# Le test e2e « le tuto Créer un post se suit jusqu'au bout » visait encore le champ du titre par
# son data-tour. Depuis apply-30, data-tour="posts.form.title" est sur la ligne FormRow entière
# (un <div>), comme pour les autres formulaires : le test vise désormais son input, comme le
# font déjà les autres tests ([data-tour="…"] input). Le code de l'application ne change pas.
#
# Prérequis : apply-38 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q 'posts.form.title"\] input' e2e/tutoriel.spec.ts; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'FormRow' apps/web/src/features/admin/library/forms/DragNDropForm.tsx || { echo "✖ lance d'abord apply-38-formrow-depot-bibliotheque.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/e2e/tutoriel.spec.ts b/e2e/tutoriel.spec.ts
index 6df68c4..61d9cc1 100644
--- a/e2e/tutoriel.spec.ts
+++ b/e2e/tutoriel.spec.ts
@@ -19,9 +19,10 @@ test("le tuto « Créer un post » se suit jusqu'au bout", async ({ page }) => {
   await expect(bubble(1)).toBeVisible();
   await page.locator('[data-tour="posts.list.create"]').click();
 
-  // 2. Une saisie, sur une autre page : le curseur est déjà dans le champ.
+  // 2. Une saisie, sur une autre page : le curseur est déjà dans le champ. La cible est la ligne
+  // entière (libellé, champ, erreur) ; le tuto met le curseur dans son champ.
   await expect(bubble(2)).toBeVisible();
-  const title = page.locator('[data-tour="posts.form.title"]');
+  const title = page.locator('[data-tour="posts.form.title"] input');
   await expect(title).toBeFocused();
   const next = page.getByRole("button", { name: "Suivant" });
   await expect(next).toBeDisabled();
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-39.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-39.err
  exit 1
fi

restore() {
  git apply -R "$PATCH" || true
  echo "↩ modifications du script retirées (le reste de ton travail est intact)"
}

git apply "$PATCH"
echo "✔ $(git apply --numstat "$PATCH" | wc -l | tr -d ' ') fichiers modifiés"

if [ -n "${AKFC_APPLY_ONLY:-}" ]; then echo "AKFC_APPLY_ONLY : pas de vérification ni de commit"; exit 0; fi

trap 'restore' ERR
pnpm check
trap - ERR

git add -A
git commit -q -F - <<'MSG'
e2e : le tuto « Créer un post » vise l'input de la ligne du titre

data-tour est sur la ligne FormRow depuis apply-30 ; le test visait la ligne elle-même.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"