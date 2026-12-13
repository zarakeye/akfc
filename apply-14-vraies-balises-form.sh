#!/usr/bin/env bash
# apply-14-vraies-balises-form.sh
# Le bon outil pour le bon rôle : les formulaires riches redeviennent de vrais <form>.
#
#   - cours, actualité, évènement, stage, discipline : <form onSubmit noValidate>, bouton
#     type="submit" (Entrée envoie, les lecteurs d'écran annoncent un formulaire) ;
#     discipline : deux boutons d'envoi, « Publier » reconnu par le submitter ;
#   - lint : règle react/button-has-type ; les 20 boutons sans type reçoivent type="button" ;
#     le Button de shadcn/ui a type="button" par défaut (hors asChild) ;
#     useDisclosure ne fournit plus de type (le JSX l'écrit, là où le lint le voit) ;
#   - doc : chapitre « Choisir son modèle » (formulaire, deux boutons d'envoi) et chapitre
#     du lint (« Un bouton dit son rôle »).
#
# Prérequis : apply-13 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q 'react/button-has-type' apps/web/eslint.config.mjs; then echo "✔ déjà appliqué"; exit 0; fi
[ -d prisma/migrations/20261224000000_creneau_debut_duree ] || { echo "✖ lance d'abord apply-13-creneau-bascule.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx b/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
index 066aa89..8b62163 100644
--- a/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
+++ b/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
@@ -275,7 +275,7 @@ Le router du serveur importe `courseInputSchema` au lieu d'écrire le sien : la
 **Trois détails qui comptent.**
 
 - **`"use no memo"`.** Le composant lit `form.formState` (les erreurs, l'envoi en cours), un objet espion que le React Compiler ne sait pas suivre : mémorisé, le rendu ne suivrait plus les erreurs. La directive, en tête du composant, le laisse hors du Compiler (partie « Configuration », chapitre sur `next.config`).
-- **Pas de balise `<form>`.** Le constructeur de pages contient ses propres boutons (ajouter un bloc, choisir une image). Dans un `<form>`, un bouton sans `type="button"` envoie le formulaire. Le bouton d'enregistrement appelle donc directement `form.handleSubmit(submitValid)`.
+- **Un vrai `<form>`, des boutons qui disent leur rôle.** `<form onSubmit={form.handleSubmit(submitValid)} noValidate>` : chaque outil garde son rôle. Le navigateur s'occupe de l'envoi, par le bouton `type="submit"` ou par la touche Entrée dans un champ, et annonce un formulaire aux lecteurs d'écran ; React Hook Form valide et transmet les valeurs. `noValidate` coupe les bulles du navigateur : la validation est celle du schéma, affichée sous chaque champ. Le constructeur de pages contient ses propres boutons (ajouter un bloc, choisir une image) ; dans un `<form>`, un bouton sans type est un bouton d'envoi. Chacun déclare donc `type="button"`, et une règle du lint le vérifie partout <Cf vers="dev/qualite/typecheck-et-lint" section="Un bouton dit son rôle" />.
 - **Le type d'entrée et le type de sortie.** Un schéma Zod a deux types : ce qu'il accepte (*input*) et ce qu'il rend (*output*). Le schéma du contenu donne des valeurs par défaut à certains champs : facultatifs en entrée, toujours présents en sortie. React Hook Form tient les valeurs « en entrée » ; le constructeur de pages attend un contenu complet, d'où une conversion de type, commentée dans le code.
 
 **Un comportement partagé : le slug qui suit le titre.** Dans les formulaires d'événement, de stage et de discipline, taper le titre remplit le slug, jusqu'à ce que l'administrateur le modifie lui-même ; il devient alors indépendant, ce qui garde l'adresse stable au renommage. Ce comportement était recopié dans chaque formulaire. Il est devenu un hook du projet, générique sur les valeurs du formulaire :
@@ -363,18 +363,32 @@ Les vérifications du composant sont du confort, au sens du chapitre <Chapitre v
 
 #### Deux boutons, un formulaire
 
-Le formulaire d'une discipline a **deux** boutons d'envoi pour une même saisie : « Enregistrer en brouillon » et « Publier ». Avec React Hook Form, chacun appelle `handleSubmit` avec sa propre fonction ; la validation est la même, seule la décision sur la date de publication change :
+Le formulaire d'une discipline a **deux** boutons d'envoi pour une même saisie : « Enregistrer en brouillon » et « Publier ». Tous deux sont `type="submit"` ; seul « Publier » porte une valeur :
 
 <CodeExample
   language="tsx"
   filepath="apps/web/src/features/admin/disciplines/forms/DisciplineForm.tsx"
   filename="DisciplineForm.tsx"
-  snippetStart="            onClick={form.handleSubmit((values) => submitValid(values, false))}"
-  snippetEnd='            {isSubmitting ? "Enregistrement…" : "Publier"}'
-  snippetTitle="Deux boutons, une validation"
+  snippetStart='        <div className="flex justify-end gap-2" data-tour="disciplines.form.submit">'
+  snippetEnd="        </div>"
+  snippetTitle="Deux boutons d'envoi"
   fullFileTitle="Voir le fichier complet"
 />
 
+Le formulaire n'a qu'un gestionnaire d'envoi. Le navigateur lui dit quel bouton a servi : c'est le `submitter` de l'événement d'envoi, que React Hook Form transmet à la fonction appelée après validation. La validation est la même ; seule la décision sur la date de publication change :
+
+<CodeExample
+  language="tsx"
+  filepath="apps/web/src/features/admin/disciplines/forms/DisciplineForm.tsx"
+  filename="DisciplineForm.tsx"
+  snippetStart="  // Le bouton qui a envoyé le formulaire décide de la publication."
+  snippetEnd="  });"
+  snippetTitle="Un envoi, le bouton qui décide"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+La touche Entrée dans un champ envoie le formulaire par son **premier** bouton d'envoi, ici le brouillon : on ne publie jamais par mégarde.
+
 « Publier » pose la date de publication (ou garde celle qui existait), « Enregistrer en brouillon » la retire. C'est cette date que filtrent ensuite toutes les lectures publiques de l'API.
 
 Le formulaire ne contient pas la logique d'enregistrement : il reçoit une fonction `onSubmit`. La page de création y appelle `discipline.create`, la page d'édition `discipline.update`, puis invalide les lectures concernées :
diff --git a/apps/web/content/docs/dev/qualite/typecheck-et-lint.mdx b/apps/web/content/docs/dev/qualite/typecheck-et-lint.mdx
index bcc3757..916b279 100644
--- a/apps/web/content/docs/dev/qualite/typecheck-et-lint.mdx
+++ b/apps/web/content/docs/dev/qualite/typecheck-et-lint.mdx
@@ -177,6 +177,24 @@ Les formulaires de galerie lisaient leurs champs avec `form.watch()` de react-ho
 Les six motifs disent la même chose : **un état ne doit pas être la copie d'une autre donnée**. Ce qui se calcule à partir des props (les valeurs qu'un composant reçoit de son parent), d'un résultat de requête ou d'une source extérieure se calcule au rendu. Un état garde seulement ce que rien d'autre ne sait : ce que l'utilisateur a tapé, ce qu'une requête a renvoyé.
 </Callout>
 
+## Un bouton dit son rôle
+
+Toutes les règles du lint ne viennent pas de React. Celle-ci vient du HTML : dans un `<form>`, un `<button>` **sans type** est un bouton d'envoi. Le constructeur de pages a ses propres boutons (ajouter un bloc, choisir une image) ; placé dans le formulaire d'un cours, chacun de ces boutons l'enverrait. Le projet active donc la règle `react/button-has-type`, fournie par la configuration de Next.js mais désactivée par défaut :
+
+<CodeExample
+  language="js"
+  filepath="apps/web/eslint.config.mjs"
+  filename="eslint.config.mjs"
+  snippetStart="    // Dans un <form>, un <button> sans type est un bouton d'envoi"
+  snippetEnd='    rules: { "react/button-has-type": "error" },'
+  snippetTitle="Chaque bouton déclare son type"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+Elle exige un type écrit sur chaque `<button>` : `type="button"` pour une action, `type="submit"` pour l'envoi. À son activation, elle a signalé vingt boutons sans type, répartis dans onze fichiers ; aucun ne se trouvait dans un formulaire, mais le premier déplacement l'aurait rendu fautif. Deux cas demandent une attention particulière :
+
+<DocsTable columnsJson='["Cas", "Ce que voit la règle", "Réponse du projet"]' rowsJson='[["Un type apporté par un objet étalé ({...buttonProps})", "Rien : elle ne lit pas à travers un spread, et signale le bouton.", "Le hook des menus ne fournit plus de type ; le JSX l’écrit, une seule fois, là où la règle le voit."], ["Le composant Button de shadcn/ui", "Un <Comp> qui peut être un bouton ou, avec asChild, l’élément de son enfant (un lien).", "Un type par défaut, button, posé seulement quand le composant rend un vrai bouton. Le bouton d’envoi l’écrit : type=\"submit\"."]]' />
+
 ## Lire une erreur du lint
 
 Une erreur du lint donne le fichier, la ligne, et le nom de la règle (`react-hooks/set-state-in-effect`). Le nom suffit pour retrouver la page de documentation de la règle, qui explique le motif attendu ; les règles du Compiler renvoient en plus à la page « You Might Not Need an Effect » de la documentation de React, la lecture la plus utile sur le sujet.
@@ -185,7 +203,7 @@ Désactiver une règle sur une ligne (`// eslint-disable-next-line`) reste possi
 
 ## Récapitulatif
 
-<DocsTable columnsJson='["Question", "Réponse du projet"]' rowsJson='[["Où s’exécute le lint ?", "Sur apps/web, puis sur le backend, les contrats et le moteur du Finder, avec la même configuration."], ["Combien d’avertissements le lint tolère-t-il ?", "Aucun (--max-warnings 0) ; une règle inadaptée se désactive avec un commentaire."], ["Pourquoi ne pas recopier une donnée dans un état depuis un effet ?", "L’écran s’affiche d’abord faux, puis React refait un rendu ; le Compiler renonce à optimiser le composant."], ["Comment remplir un formulaire à l’arrivée des données ?", "Pendant le rendu, une seule fois, protégé par un drapeau."], ["Comment représenter « en cours » ?", "Le déduire : un résultat étiqueté par sa clé, et pas encore de résultat pour la clé actuelle."], ["Comment lire le localStorage sans écart d’hydratation ?", "useSyncExternalStore, avec null comme valeur serveur."]]' />
+<DocsTable columnsJson='["Question", "Réponse du projet"]' rowsJson='[["Où s’exécute le lint ?", "Sur apps/web, puis sur le backend, les contrats et le moteur du Finder, avec la même configuration."], ["Combien d’avertissements le lint tolère-t-il ?", "Aucun (--max-warnings 0) ; une règle inadaptée se désactive avec un commentaire."], ["Pourquoi ne pas recopier une donnée dans un état depuis un effet ?", "L’écran s’affiche d’abord faux, puis React refait un rendu ; le Compiler renonce à optimiser le composant."], ["Comment remplir un formulaire à l’arrivée des données ?", "Pendant le rendu, une seule fois, protégé par un drapeau."], ["Comment représenter « en cours » ?", "Le déduire : un résultat étiqueté par sa clé, et pas encore de résultat pour la clé actuelle."], ["Comment lire le localStorage sans écart d’hydratation ?", "useSyncExternalStore, avec null comme valeur serveur."], ["Pourquoi chaque bouton déclare-t-il son type ?", "Dans un <form>, un bouton sans type l’envoie ; react/button-has-type l’exige partout."]]' />
 
 ## À suivre
 
diff --git a/apps/web/eslint.config.mjs b/apps/web/eslint.config.mjs
index 81f369a..46fd6fc 100644
--- a/apps/web/eslint.config.mjs
+++ b/apps/web/eslint.config.mjs
@@ -16,6 +16,12 @@ const eslintConfig = [
       "public/**",
     ],
   },
+  {
+    // Dans un <form>, un <button> sans type est un bouton d'envoi : cliquer « ajouter un bloc » dans le
+    // constructeur de pages enverrait le formulaire entier. Chaque bouton déclare donc son rôle :
+    // type="button" pour une action, type="submit" pour l'envoi.
+    rules: { "react/button-has-type": "error" },
+  },
   {
     // Les boîtes natives du navigateur (confirm, alert, prompt) bloquent la page, n'ont ni titre ni bouton nommé et ignorent
     // le thème : le site a sa propre fenêtre de confirmation (useConfirm, ConfirmDialog).
diff --git a/apps/web/src/app/(admin)/dashboard/tickets/[id]/page.tsx b/apps/web/src/app/(admin)/dashboard/tickets/[id]/page.tsx
index 209eb4c..b4e5158 100644
--- a/apps/web/src/app/(admin)/dashboard/tickets/[id]/page.tsx
+++ b/apps/web/src/app/(admin)/dashboard/tickets/[id]/page.tsx
@@ -78,6 +78,7 @@ export default function TicketPage({ params }: { params: Promise<{ id: string }>
         <div className="mt-4 flex flex-wrap gap-2" data-tour="tickets.actions">
           {!closed && t.assignee?.id !== me && (
             <button
+              type="button"
               data-tour="tickets.take"
               onClick={() => take.mutate({ id })}
               disabled={take.isPending}
@@ -89,6 +90,7 @@ export default function TicketPage({ params }: { params: Promise<{ id: string }>
           {!closed && <TransferTicketButton ticketId={id} onDone={refresh} />}
           {closed ? (
             <button
+              type="button"
               onClick={() => reopen.mutate({ id })}
               disabled={reopen.isPending}
               className="rounded-md border border-border px-3 py-1.5 text-sm hover:bg-muted disabled:opacity-50"
@@ -97,6 +99,7 @@ export default function TicketPage({ params }: { params: Promise<{ id: string }>
             </button>
           ) : (
             <button
+              type="button"
               onClick={() => close.mutate({ id })}
               disabled={close.isPending}
               className="rounded-md border border-border px-3 py-1.5 text-sm hover:bg-muted disabled:opacity-50"
diff --git a/apps/web/src/app/(admin)/dashboard/tickets/page.tsx b/apps/web/src/app/(admin)/dashboard/tickets/page.tsx
index 570a790..8951bfc 100644
--- a/apps/web/src/app/(admin)/dashboard/tickets/page.tsx
+++ b/apps/web/src/app/(admin)/dashboard/tickets/page.tsx
@@ -49,6 +49,7 @@ export default function TicketsPage(): JSX.Element {
       <div className="mb-4 flex flex-wrap gap-2" role="tablist" data-tour="tickets.tabs">
         {TABS.map((tab) => (
           <button
+            type="button"
             key={tab.key}
             role="tab"
             aria-selected={scope === tab.key}
diff --git a/apps/web/src/app/test-picker/page.tsx b/apps/web/src/app/test-picker/page.tsx
index 35f35f5..e7946bb 100644
--- a/apps/web/src/app/test-picker/page.tsx
+++ b/apps/web/src/app/test-picker/page.tsx
@@ -10,6 +10,7 @@ export default function TestPickerPage() {
   return (
     <div className="p-6">
       <button
+        type="button"
         onClick={() => setOpen(true)}
         className="px-4 py-2 bg-primary text-primary-foreground rounded"
       >
diff --git a/apps/web/src/components/ui/Button.tsx b/apps/web/src/components/ui/Button.tsx
index 3864f91..a55837c 100644
--- a/apps/web/src/components/ui/Button.tsx
+++ b/apps/web/src/components/ui/Button.tsx
@@ -41,6 +41,9 @@ function Button({
   variant,
   size,
   asChild = false,
+  // Par défaut, un bouton ne fait qu'une action : dans un <form>, il ne l'envoie pas. Le bouton
+  // d'envoi le déclare (type="submit"). Avec asChild, l'élément rendu (un lien…) n'a pas de type.
+  type = "button",
   ...props
 }: React.ComponentProps<"button"> &
   VariantProps<typeof buttonVariants> & {
@@ -52,6 +55,7 @@ function Button({
     <Comp
       data-slot="button"
       className={cn(buttonVariants({ variant, size, className }))}
+      type={asChild ? undefined : type}
       {...props}
     />
   )
diff --git a/apps/web/src/features/admin/courses/forms/CourseForm.tsx b/apps/web/src/features/admin/courses/forms/CourseForm.tsx
index ec0627c..77c5e4f 100644
--- a/apps/web/src/features/admin/courses/forms/CourseForm.tsx
+++ b/apps/web/src/features/admin/courses/forms/CourseForm.tsx
@@ -89,9 +89,11 @@ function toCourseInput({ requisitesText, ...rest }: CourseFormValues): CourseInp
  * - **L'envoi** passe par la page, qui appelle la mutation tRPC (`onSubmit`). Pas de server
  *   action ici : le contenu du constructeur de pages est un objet, qu'un `FormData` ne sait pas
  *   transporter.
- * - Pas de balise `<form>` : le constructeur de pages contient ses propres boutons, qu'un
- *   `<form>` englobant transformerait en boutons d'envoi. Le bouton appelle directement
- *   `form.handleSubmit(...)`.
+ * - **Un vrai `<form>`.** Il s'envoie par son bouton `type="submit"` ou par la touche Entrée dans un
+ *   champ, et les lecteurs d'écran le reconnaissent comme formulaire. Les boutons du constructeur de
+ *   pages déclarent `type="button"` : ils ne l'envoient pas (règle ESLint `react/button-has-type`).
+ *   `noValidate` : la validation est celle du schéma, affichée sous chaque champ ; le navigateur
+ *   n'y ajoute pas ses propres bulles.
  */
 export function CourseForm({
   initial,
@@ -129,7 +131,7 @@ export function CourseForm({
   };
 
   return (
-    <div className="flex flex-col gap-6">
+    <form onSubmit={form.handleSubmit(submitValid)} noValidate className="flex flex-col gap-6">
       {/* ── Métier ───────────────────────────────────────────────────── */}
       <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2 lg:grid-cols-3" data-tour="courses.form.slot">
         <legend className="px-2 text-sm font-medium">Métier</legend>
@@ -266,14 +268,13 @@ export function CourseForm({
 
       <div className="flex justify-end" data-tour="courses.form.submit">
         <button
-          type="button"
-          onClick={form.handleSubmit(submitValid)}
+          type="submit"
           disabled={isSubmitting}
           className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50"
         >
           {isSubmitting ? "Enregistrement…" : submitLabel}
         </button>
       </div>
-    </div>
+    </form>
   );
 }
diff --git a/apps/web/src/features/admin/disciplines/forms/DisciplineForm.tsx b/apps/web/src/features/admin/disciplines/forms/DisciplineForm.tsx
index 97e3cd0..7066d53 100644
--- a/apps/web/src/features/admin/disciplines/forms/DisciplineForm.tsx
+++ b/apps/web/src/features/admin/disciplines/forms/DisciplineForm.tsx
@@ -167,8 +167,11 @@ const inputClass = "rounded border border-input bg-background px-2 py-1 text-sm"
  * Le slug suit le nom tant que l'administrateur n'y a pas touché (`useAutoSlug`). La catégorie ne
  * se modifie plus après la création : en édition, elle est affichée, pas proposée.
  *
- * **Deux boutons, un formulaire** : chacun appelle `handleSubmit` avec sa propre décision sur la
- * date de publication. La validation est la même ; seul ce qui part au serveur change.
+ * **Deux boutons d'envoi, un formulaire** : « Enregistrer en brouillon » et « Publier » sont tous
+ * deux `type="submit"`. Le navigateur dit lequel a servi (`submitter`) ; « Publier » porte
+ * `value="publish"`. La validation est la même ; seule la décision sur la date de publication
+ * change. Entrée dans un champ envoie par le premier bouton d'envoi, le brouillon : sans risque de
+ * publier par mégarde.
  */
 export function DisciplineForm({
   initial,
@@ -207,9 +210,15 @@ export function DisciplineForm({
     }
   };
 
+  // Le bouton qui a envoyé le formulaire décide de la publication.
+  const submit = form.handleSubmit((values, event) => {
+    const submitter = (event?.nativeEvent as SubmitEvent | undefined)?.submitter;
+    return submitValid(values, submitter instanceof HTMLButtonElement && submitter.value === "publish");
+  });
+
   return (
     <Form {...form}>
-      <div className="flex flex-col gap-6">
+      <form onSubmit={submit} noValidate className="flex flex-col gap-6">
         {/* ── Identité ─────────────────────────────────────────────────── */}
         <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="disciplines.form.identity">
           <legend className="px-2 text-sm font-medium">Identité</legend>
@@ -457,23 +466,22 @@ export function DisciplineForm({
 
         <div className="flex justify-end gap-2" data-tour="disciplines.form.submit">
           <button
-            type="button"
-            onClick={form.handleSubmit((values) => submitValid(values, false))}
+            type="submit"
             disabled={isSubmitting}
             className="rounded-md bg-secondary px-4 py-2 text-sm font-medium text-foreground transition-colors hover:bg-secondary/80 disabled:opacity-50"
           >
             {isSubmitting ? "Enregistrement…" : "Enregistrer en brouillon"}
           </button>
           <button
-            type="button"
-            onClick={form.handleSubmit((values) => submitValid(values, true))}
+            type="submit"
+            value="publish"
             disabled={isSubmitting}
             className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50"
           >
             {isSubmitting ? "Enregistrement…" : "Publier"}
           </button>
         </div>
-      </div>
+      </form>
     </Form>
   );
 }
diff --git a/apps/web/src/features/admin/events/forms/EventForm.tsx b/apps/web/src/features/admin/events/forms/EventForm.tsx
index 86b134b..52dcaeb 100644
--- a/apps/web/src/features/admin/events/forms/EventForm.tsx
+++ b/apps/web/src/features/admin/events/forms/EventForm.tsx
@@ -1,6 +1,6 @@
 "use client";
 
-import { useState } from "react";
+import { useState, type FormEvent } from "react";
 import { useForm } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 import type { Event } from "@prisma/client";
@@ -162,16 +162,16 @@ export function EventForm({
     }
   };
 
-  const submit = () => {
+  const submit = (event: FormEvent<HTMLFormElement>) => {
     // Un libellé encore dans le champ de saisie (pas « Ajouté ») compte quand même : ne pas perdre
     // silencieusement ce qui est tapé. Il rejoint la liste AVANT la validation.
     addDraftLabel();
-    void form.handleSubmit(submitValid)();
+    void form.handleSubmit(submitValid)(event);
   };
 
   return (
     <Form {...form}>
-      <div className="flex flex-col gap-6">
+      <form onSubmit={submit} noValidate className="flex flex-col gap-6">
         {/* ── Identité et publication ─────────────────────────────────── */}
         <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-2" data-tour="events.form.identity">
           <legend className="px-2 text-sm font-medium">
@@ -467,15 +467,14 @@ export function EventForm({
 
         <div className="flex justify-end" data-tour="events.form.submit">
           <button
-            type="button"
-            onClick={submit}
+            type="submit"
             disabled={isSubmitting}
             className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50"
           >
             {isSubmitting ? "Enregistrement…" : submitLabel}
           </button>
         </div>
-      </div>
+      </form>
     </Form>
   );
 }
diff --git a/apps/web/src/features/admin/posts/forms/PostForm.tsx b/apps/web/src/features/admin/posts/forms/PostForm.tsx
index 136769b..9e04997 100644
--- a/apps/web/src/features/admin/posts/forms/PostForm.tsx
+++ b/apps/web/src/features/admin/posts/forms/PostForm.tsx
@@ -70,8 +70,9 @@ function toPostInput({ publicationDateValue, ...rest }: PostFormValues): PostInp
  * Les règles viennent du schéma partagé `postFormSchema` (packages/contracts), le même que le
  * serveur applique. L'auteur n'apparaît pas : le serveur le fixe à l'utilisateur courant.
  *
- * Pas de balise `<form>` : le constructeur de pages a ses propres boutons. Le bouton appelle
- * `form.handleSubmit(...)`.
+ * Un vrai `<form>`, envoyé par son bouton `type="submit"` ou par Entrée ; les boutons du
+ * constructeur de pages déclarent `type="button"` et ne l'envoient pas. `noValidate` : la
+ * validation est celle du schéma, affichée sous chaque champ.
  */
 export function PostForm({
   initial,
@@ -104,7 +105,7 @@ export function PostForm({
 
   return (
     <Form {...form}>
-      <div className="flex flex-col gap-6">
+      <form onSubmit={form.handleSubmit(submitValid)} noValidate className="flex flex-col gap-6">
         {/* ── Titre et publication ────────────────────────────────────── */}
         <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4">
           <legend className="px-2 text-sm font-medium">
@@ -191,8 +192,7 @@ export function PostForm({
 
         <div className="flex justify-end">
           <button
-            type="button"
-            onClick={form.handleSubmit(submitValid)}
+            type="submit"
             disabled={isSubmitting}
             data-tour="posts.form.submit"
             className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50"
@@ -200,7 +200,7 @@ export function PostForm({
             {isSubmitting ? "Enregistrement…" : submitLabel}
           </button>
         </div>
-      </div>
+      </form>
     </Form>
   );
 }
diff --git a/apps/web/src/features/admin/seminars/forms/SeminarForm.tsx b/apps/web/src/features/admin/seminars/forms/SeminarForm.tsx
index a83f7fd..65e5296 100644
--- a/apps/web/src/features/admin/seminars/forms/SeminarForm.tsx
+++ b/apps/web/src/features/admin/seminars/forms/SeminarForm.tsx
@@ -161,7 +161,7 @@ export function SeminarForm({
 
   return (
     <Form {...form}>
-      <div className="flex flex-col gap-6">
+      <form onSubmit={form.handleSubmit(submitValid)} noValidate className="flex flex-col gap-6">
         {/* ── Identité ─────────────────────────────────────────────────── */}
         <fieldset className="grid grid-cols-1 gap-4 rounded-lg border border-border p-4 sm:grid-cols-3" data-tour="seminars.form.identity">
           <legend className="px-2 text-sm font-medium">Identité</legend>
@@ -496,15 +496,14 @@ export function SeminarForm({
 
         <div className="flex justify-end" data-tour="seminars.form.submit">
           <button
-            type="button"
-            onClick={form.handleSubmit(submitValid)}
+            type="submit"
             disabled={isSubmitting}
             className="rounded-md bg-primary px-4 py-2 text-sm font-medium text-primary-foreground transition-colors hover:bg-primary/90 disabled:opacity-50"
           >
             {isSubmitting ? "Enregistrement…" : submitLabel}
           </button>
         </div>
-      </div>
+      </form>
     </Form>
   );
 }
diff --git a/apps/web/src/features/app-shell/ControlPanelSidebar.tsx b/apps/web/src/features/app-shell/ControlPanelSidebar.tsx
index fa6e57f..7f8edf6 100644
--- a/apps/web/src/features/app-shell/ControlPanelSidebar.tsx
+++ b/apps/web/src/features/app-shell/ControlPanelSidebar.tsx
@@ -163,6 +163,7 @@ export default function ControlPanelSidebar(): JSX.Element {
           return (
             <div key={section.title}>
               <button
+                type="button"
                 onClick={() => toggle(section.title)}
                 className="mb-1 flex w-full items-center justify-between text-[11px] font-semibold uppercase tracking-wide text-gray-400 hover:text-gray-200"
               >
@@ -196,6 +197,7 @@ export default function ControlPanelSidebar(): JSX.Element {
                           }`}
                         >
                           <button
+                            type="button"
                             className={`w-full py-1 pl-2 text-left cursor-pointer ${GLOW}`}
                             onClick={() => router.push(item.href)}
                           >
@@ -208,6 +210,7 @@ export default function ControlPanelSidebar(): JSX.Element {
                           </button>
                           {item.createHref ? (
                             <button
+                              type="button"
                               className={`flex w-9 shrink-0 cursor-pointer items-center justify-center ${GLOW}`}
                               onClick={() => {
                                 if (item.createHref) router.push(item.createHref);
@@ -233,6 +236,7 @@ export default function ControlPanelSidebar(): JSX.Element {
         })}
 
         <button
+          type="button"
           className="w-full text-center mt-2 cursor-pointer"
           onClick={() => router.push("/profil")}
         >
diff --git a/apps/web/src/features/app-shell/Header.tsx b/apps/web/src/features/app-shell/Header.tsx
index a8a239e..f9b0edd 100644
--- a/apps/web/src/features/app-shell/Header.tsx
+++ b/apps/web/src/features/app-shell/Header.tsx
@@ -322,6 +322,7 @@ function BarMenu({
   return (
     <div {...rootProps} className={`relative flex items-center whitespace-nowrap 2xl:text-[20px] ${NAV_GLOW}`}>
       <button
+        type="button"
         {...buttonProps}
         data-tour-row=""
         className="flex items-center rounded focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring"
diff --git a/apps/web/src/features/app-shell/OurActivitiesMenu.tsx b/apps/web/src/features/app-shell/OurActivitiesMenu.tsx
index b17d2b4..dcf2406 100644
--- a/apps/web/src/features/app-shell/OurActivitiesMenu.tsx
+++ b/apps/web/src/features/app-shell/OurActivitiesMenu.tsx
@@ -134,6 +134,7 @@ export default function OurActivitiesMenu({
       className="relative flex text-white items-center transition duration-700 hover:[text-shadow:0_0_15px_#34d399,0_0_30px_#10b981,0_0_60px_#059669]"
     >
       <button
+        type="button"
         {...bar.buttonProps}
         data-tour-row=""
         className="flex items-center rounded focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring"
diff --git a/apps/web/src/features/app-shell/UserMenu.tsx b/apps/web/src/features/app-shell/UserMenu.tsx
index 3711378..6cb1c59 100755
--- a/apps/web/src/features/app-shell/UserMenu.tsx
+++ b/apps/web/src/features/app-shell/UserMenu.tsx
@@ -47,6 +47,7 @@ export default function UserMenu({ variant = "bar" }: { variant?: "bar" | "panel
       className="relative inline-block xl:pb-4 xl:pr-10 cursor-pointer"
     >
       <button
+        type="button"
         {...menu.buttonProps}
         data-tour="header.user-menu"
         className="flex items-center gap-2 cursor-pointer rounded focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-ring"
@@ -131,6 +132,7 @@ export default function UserMenu({ variant = "bar" }: { variant?: "bar" | "panel
             Où j&apos;apparais
           </Link>
           <button
+            type="button"
             data-tour="header.logout"
             className="block w-full px-4 py-2 text-left text-sm text-destructive hover:bg-muted"
             onClick={handleLogout}
diff --git a/apps/web/src/features/app-shell/useDisclosure.ts b/apps/web/src/features/app-shell/useDisclosure.ts
index 9d99e31..0f7de68 100644
--- a/apps/web/src/features/app-shell/useDisclosure.ts
+++ b/apps/web/src/features/app-shell/useDisclosure.ts
@@ -66,10 +66,9 @@ export function useDisclosure({ hover = true }: { hover?: boolean } = {}) {
         if (!rootRef.current?.contains(e.relatedTarget as Node | null)) setOpen(false);
       },
     },
-    /** À poser sur le `<button>` titre du menu. */
+    /** À poser sur le `<button type="button">` titre du menu (le type s'écrit dans le JSX, où le lint le voit). */
     buttonProps: {
       ref: buttonRef,
-      type: "button" as const,
       "aria-expanded": open,
       "aria-controls": menuId,
       onClick: (e: MouseEvent): void => {
diff --git a/apps/web/src/features/docs/components/DocsRightAsideDrawer.tsx b/apps/web/src/features/docs/components/DocsRightAsideDrawer.tsx
index ee46b39..cf736f8 100644
--- a/apps/web/src/features/docs/components/DocsRightAsideDrawer.tsx
+++ b/apps/web/src/features/docs/components/DocsRightAsideDrawer.tsx
@@ -42,6 +42,7 @@ export function DocsRightAsideDrawer({ items }: { items: TocItem[] }) {
           une pastille ronde. */}
       <DocsAction>
         <button
+          type="button"
           onClick={() => setOpen(true)}
           className={`order-2 ${PILL}`}
         >
@@ -61,6 +62,7 @@ export function DocsRightAsideDrawer({ items }: { items: TocItem[] }) {
             <div className="text-sm font-semibold">Sur cette page</div>
 
             <button
+              type="button"
               onClick={() => setOpen(false)}
               className="text-muted-foreground hover:text-foreground"
             >
diff --git a/apps/web/src/features/editor-tiptap/ui-primitive/button/button.tsx b/apps/web/src/features/editor-tiptap/ui-primitive/button/button.tsx
index ccf761a..319eb57 100644
--- a/apps/web/src/features/editor-tiptap/ui-primitive/button/button.tsx
+++ b/apps/web/src/features/editor-tiptap/ui-primitive/button/button.tsx
@@ -59,6 +59,7 @@ export const Button = forwardRef<HTMLButtonElement, ButtonProps>(
     if (!tooltip || !showTooltip) {
       return (
         <button
+          type="button"
           className={cn("tiptap-button", className)}
           ref={ref}
           aria-label={ariaLabel}
@@ -86,6 +87,7 @@ export const Button = forwardRef<HTMLButtonElement, ButtonProps>(
           <TooltipTrigger asChild>
             <span className="inline-flex" tabIndex={0}>
               <button
+                type="button"
                 className={cn("tiptap-button", className)}
                 ref={ref}
                 aria-label={ariaLabel}
diff --git a/apps/web/src/features/finder-core/components/MediaPicker.tsx b/apps/web/src/features/finder-core/components/MediaPicker.tsx
index a8c4de6..8dfa1e6 100644
--- a/apps/web/src/features/finder-core/components/MediaPicker.tsx
+++ b/apps/web/src/features/finder-core/components/MediaPicker.tsx
@@ -179,11 +179,12 @@ export function MediaPicker({
         </span>
 
         <div className="flex gap-2">
-          <button onClick={handleClose} className="px-3 py-1 border rounded">
+          <button type="button" onClick={handleClose} className="px-3 py-1 border rounded">
             Annuler
           </button>
 
           <button
+            type="button"
             onClick={() => void handleSubmit()}
             disabled={cartCount === 0 || submitting}
             data-tour="picker.submit"
diff --git a/apps/web/src/features/tickets/transfer/TransferTicketForm.tsx b/apps/web/src/features/tickets/transfer/TransferTicketForm.tsx
index 2eff227..b2232dc 100644
--- a/apps/web/src/features/tickets/transfer/TransferTicketForm.tsx
+++ b/apps/web/src/features/tickets/transfer/TransferTicketForm.tsx
@@ -20,7 +20,7 @@ export function TransferTicketButton({ ticketId, onDone }: { ticketId: string; o
   const [open, setOpen] = useState(false);
   if (!open) {
     return (
-      <button onClick={() => setOpen(true)} className="rounded-md border border-border px-3 py-1.5 text-sm hover:bg-muted">
+      <button type="button" onClick={() => setOpen(true)} className="rounded-md border border-border px-3 py-1.5 text-sm hover:bg-muted">
         Transférer…
       </button>
     );
__PATCH_END__

# Le patch ne s'applique que s'il correspond exactement aux fichiers actuels : sinon, rien ne change.
if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-14.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-14.err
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
Formulaires : de vrais <form>, des boutons qui disent leur rôle

- Cours, actualité, évènement, stage, discipline : <form onSubmit noValidate> et bouton
  type="submit" ; la discipline reconnaît « Publier » par le submitter, Entrée enregistre
  en brouillon.
- Lint : react/button-has-type ; type="button" sur les 20 boutons qui n'en avaient pas ;
  Button (shadcn) a type="button" par défaut hors asChild ; useDisclosure ne fournit plus
  de type.
- Doc : « Choisir son modèle » et « Le typecheck et le lint » (Un bouton dit son rôle).

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"