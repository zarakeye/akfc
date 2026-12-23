#!/usr/bin/env bash
# apply-22-doc-formulaires-riches.sh
# Doc : les cinq formulaires riches sur FormRow, et le seul contexte qui reste.
#   - « Un formulaire riche, pièce par pièce » : « Les quatre autres formulaires riches »
#     (labelAction, groupes nommés par leur légende, valeur qui n'est pas celle du champ, deux
#     boutons d'envoi) et « Le seul contexte : la présentation synthétique » (FormProvider,
#     useFormContext, pourquoi cette exception) ; récapitulatif et description complétés ;
#   - « Choisir son modèle » : les quatre formulaires suivent le modèle du cours ; renvoi vers
#     l'explication du contexte.
#
# Prérequis : apply-21 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q 'Le seul contexte : la présentation synthétique' apps/web/content/docs/dev/formulaires/un-formulaire-riche-piece-par-piece.mdx; then echo "✔ déjà appliqué"; exit 0; fi
! grep -q 'Form.tsx' apps/web/src/features/admin/disciplines/forms/DisciplineForm.tsx || { echo "✖ lance d'abord apply-21-formrow-discipline.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx b/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
index e97fb89..3f39d20 100644
--- a/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
+++ b/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
@@ -227,7 +227,7 @@ Une procédure existante n’est donc pas une raison de garder un formulaire en
 
 #### Technique 2 : React Hook Form et mutation tRPC
 
-Le formulaire d'un cours contient un constructeur de pages, des sélecteurs de discipline et d'instructeur, deux heures et une liste de prérequis. Ses valeurs ne sont pas toutes des champs texte : le contenu est un document de blocs, un objet qu'un `FormData` ne sait pas transporter. La server action est donc exclue. React Hook Form, lui, ne l'est pas : il tient les valeurs, valide avec le schéma partagé, et laisse le composant envoyer l'objet à une procédure tRPC.
+Le formulaire d'un cours contient un constructeur de pages, des sélecteurs de discipline et d'instructeur, deux heures et une liste de prérequis. Ses valeurs ne sont pas toutes des champs texte : le contenu est un document de blocs, un objet qu'un `FormData` ne sait pas transporter. La server action est donc exclue. React Hook Form, lui, ne l'est pas : il tient les valeurs, valide avec le schéma partagé, et laisse le composant envoyer l'objet à une procédure tRPC. Les formulaires d'une actualité, d'un évènement, d'un stage et d'une discipline suivent le même modèle ; nous lisons ici celui du cours.
 
 **Les règles, écrites une fois.** Le schéma vit dans `packages/contracts`, lu par le navigateur et par le serveur. Le formulaire et l'entrée de la procédure partagent les mêmes champs et la même règle « le créneau se termine avant minuit » ; ils ne diffèrent que par les prérequis, saisis en texte (une ligne par prérequis) et reçus en tableau.
 
@@ -292,7 +292,7 @@ Le router du serveur importe `courseInputSchema` au lieu d'écrire le sien : la
 
 `touched` (« l'administrateur a-t-il pris la main ? ») n'est pas une donnée du formulaire, mais un état de l'interface : il garde son `useState`, à côté de React Hook Form. `Path<T>` est le type des noms de champs de `T` : `useAutoSlug(form, "label", "slug", …)` est vérifié par TypeScript.
 
-Deux autres morceaux sont partagés de la même façon. La présentation synthétique (le résumé de la carte d'agenda et son image) est branchée sur le formulaire par un seul composant, `SummaryFormFields`, qui retrouve le formulaire par `useFormContext` ; sa limite de longueur, un réglage du site, est vérifiée à l'envoi par `useSummaryLimitCheck`. Et une liste saisie ligne par ligne (les prérequis d'un cours ou d'un stage) passe du texte au tableau par une seule fonction, `linesFromText`.
+Deux autres morceaux sont partagés de la même façon. La présentation synthétique (le résumé de la carte d'agenda et son image) est branchée sur le formulaire par un seul composant, `SummaryFormFields`, qui retrouve le formulaire par `useFormContext`, sous le `FormProvider` de React Hook Form : c'est le seul contexte des formulaires du projet, et le chapitre suivant dit pourquoi <Cf vers="dev/formulaires/un-formulaire-riche-piece-par-piece" section="Le seul contexte : la présentation synthétique" /> ; sa limite de longueur, un réglage du site, est vérifiée à l'envoi par `useSummaryLimitCheck`. Et une liste saisie ligne par ligne (les prérequis d'un cours ou d'un stage) passe du texte au tableau par une seule fonction, `linesFromText`.
 
 #### Avant : un état par champ
 
diff --git a/apps/web/content/docs/dev/formulaires/un-formulaire-riche-piece-par-piece.mdx b/apps/web/content/docs/dev/formulaires/un-formulaire-riche-piece-par-piece.mdx
index 801fdc6..959a73b 100644
--- a/apps/web/content/docs/dev/formulaires/un-formulaire-riche-piece-par-piece.mdx
+++ b/apps/web/content/docs/dev/formulaires/un-formulaire-riche-piece-par-piece.mdx
@@ -1,6 +1,6 @@
 ---
 title: "Un formulaire riche, pièce par pièce"
-description: "Le formulaire d’un cours lu de haut en bas : ses props, les trois formes que prennent les valeurs (du magasin de React Hook Form à l’entrée du serveur), les abonnements qui décident de ses rendus, l’envoi par un vrai <form>, les lignes FormRow et leurs types génériques, et le constructeur de pages branché par un Controller."
+description: "Le formulaire d’un cours lu de haut en bas : ses props, les trois formes que prennent les valeurs (du magasin de React Hook Form à l’entrée du serveur), les abonnements qui décident de ses rendus, l’envoi par un vrai <form>, les lignes FormRow et leurs types génériques, le constructeur de pages branché par un Controller ; puis ce qui varie dans les quatre autres formulaires riches, et le seul contexte qui reste, celui de la présentation synthétique."
 section: "Formulaires"
 order: 8
 prerequis:
@@ -233,9 +233,55 @@ Un `Controller` suffit, avec son propre `render` :
 
 Si l’enregistrement a échoué, `errors.root.server` s’affiche au-dessus du bouton. Le bouton est `type="submit"` ; pendant l’envoi, il est désactivé pour éviter un double envoi, et affiche « Enregistrement… ». `errors` et `isSubmitting` sont les deux propriétés de `formState` lues en tête du composant : ce sont elles qui relancent son rendu.
 
+## Les quatre autres formulaires riches
+
+Les formulaires d’une actualité, d’un évènement, d’un stage et d’une discipline suivent le même modèle, pièce pour pièce : mêmes props, même trajet des valeurs (avec leur propre fonction de traduction), mêmes abonnements, même envoi, mêmes lignes `FormRow`. Ils n’en diffèrent que par ce que leurs champs demandent.
+
+**Un bouton à côté du libellé.** Le slug se régénère depuis le titre par un bouton placé à droite du libellé. `FormRow` le reçoit par sa prop `labelAction`, qui le dessine **hors** du `<label>` : un bouton dans un libellé serait annoncé avec lui par le lecteur d’écran, et capterait ses clics.
+
+<CodeExample
+  language="tsx"
+  filepath="apps/web/src/features/admin/events/forms/EventForm.tsx"
+  filename="EventForm.tsx"
+  snippetStart='            name="slug"'
+  snippetEnd="          />"
+  snippetLead="2"
+  snippetTitle="Le slug et son bouton « régénérer »"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+**Des groupes, nommés par leur légende.** Les disciplines à cocher d’un évènement, les co-animateurs d’un stage, la publication d’un stage (deux boutons radio et une date) ne sont pas un élément de saisie unique, pas plus que le contenu. Ils sont branchés par un `Controller` seul, et nommés par la légende de leur `<fieldset>`, comme le contenu.
+
+**Une valeur qui n’est pas celle du champ.** Les disciplines extérieures d’un évènement sont une liste ; on y ajoute un libellé tapé dans un champ, qui n’est qu’un état de l’interface (`labelDraft`). La ligne reste un `FormRow` : sa valeur est la liste, et c’est le champ de saisie qui reçoit le libellé et les attributs `a11y`.
+
+**Deux boutons d’envoi.** La discipline s’enregistre en brouillon ou se publie, par deux boutons `type="submit"` d’un même formulaire <Cf vers="dev/formulaires/choisir-son-modele" section="8.6 — Les deux techniques du projet" />.
+
+### Le seul contexte : la présentation synthétique
+
+L’évènement, le stage et la discipline ont une **présentation synthétique** : quelques lignes et une image, affichées en carte sur l’agenda ou sur l’accueil. Ce bloc est écrit une fois, dans `SummaryFormFields`, et partagé par les trois formulaires. Il ne passe pas ses données en props : il retrouve le formulaire **par un contexte**, le seul des formulaires du projet.
+
+<CodeExample
+  language="tsx"
+  filepath="apps/web/src/features/admin/common/SummaryFormFields.tsx"
+  filename="SummaryFormFields.tsx"
+  snippetStart="export function SummaryFormFields({ legend, help }: { legend: string; help: ReactNode }) {"
+  snippetEnd="  const error = form.formState.errors.summary?.message;"
+  snippetTitle="Un bloc partagé, qui retrouve le formulaire"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+Le mécanisme est celui de React. `FormProvider`, fourni par React Hook Form, est un *Provider* : il pose l’objet `form` dans un contexte, autour du `<form>`. `useFormContext`, dans `SummaryFormFields`, le lit, sans que les composants intermédiaires aient à le transmettre. Les formulaires concernés s’enveloppent donc dans `<FormProvider {...form}>`.
+
+Pourquoi une exception, quand `FormRow` a justement été écrit pour se passer de contexte ? Parce que ce bloc n’est pas une ligne.
+
+- **Une ligne est liée à un seul champ, nommé à l’usage.** TypeScript déduit ses types de `control` et de `name` : passer ces props ne coûte rien et rend tout visible.
+- **Ce bloc lit et écrit deux champs** (`summary` et `summaryMediaId`) **dans trois formulaires différents.** Lui passer `control` obligerait à le rendre générique sur trois types de valeurs. Et il faudrait affirmer à TypeScript, par des conversions forcées, que chacun de ces types contient bien les deux champs. Le code serait plus long et moins sûr, pour un composant qui ne fait qu’afficher et écrire deux valeurs.
+
+Le contexte garde le bloc simple. Il a un coût, qu’on accepte en connaissance de cause : la dépendance ne se voit pas dans les props. La JSDoc de `SummaryFormFields` dit donc ce qu’il attend : deux champs, `summary` et `summaryMediaId`, et un `FormProvider` autour du formulaire. Le composant lit aussi `formState` (l’erreur du résumé) : il commence par `"use no memo"`, pour la même raison que les formulaires.
+
 ## Récapitulatif
 
-<DocsTable columnsJson='["Question","Réponse"]' rowsJson='[["Le formulaire sait-il s’il crée ou modifie ?","Non : la page fournit onSubmit, qui appelle create ou update."],["Quelles formes prennent les valeurs ?","Avant validation (le magasin), après validation (CourseFormValues), puis l’entrée du serveur (CourseInput), par toCourseInput."],["Qu’est-ce qui relance le rendu du composant ?","errors et isSubmitting (lus dans formState), le début et la durée (useWatch)."],["Pourquoi « use no memo » ?","Le composant lit formState, un objet modifié en place dont la lecture abonne : compilé, il afficherait d’anciennes valeurs."],["Pourquoi noValidate ?","Pour que la validation du navigateur ne passe pas avant celle du schéma, qui reste la seule source de règles."],["Que fait submitValid ?","Rien de la validation : appelée avec des valeurs valides, elle les traduit et les passe à onSubmit, puis range un éventuel refus du serveur dans errors.root.server."],["D’où vient le type de field.value ?","Il est lu dans le formulaire : PathValue<TFieldValues, TName>."],["Pourquoi le contenu n’est-il pas une ligne FormRow ?","Ce n’est pas un élément de saisie unique, et ses erreurs portent sur un bloc : un fieldset et un Controller suffisent."]]' />
+<DocsTable columnsJson='["Question","Réponse"]' rowsJson='[["Le formulaire sait-il s’il crée ou modifie ?","Non : la page fournit onSubmit, qui appelle create ou update."],["Quelles formes prennent les valeurs ?","Avant validation (le magasin), après validation (CourseFormValues), puis l’entrée du serveur (CourseInput), par toCourseInput."],["Qu’est-ce qui relance le rendu du composant ?","errors et isSubmitting (lus dans formState), le début et la durée (useWatch)."],["Pourquoi « use no memo » ?","Le composant lit formState, un objet modifié en place dont la lecture abonne : compilé, il afficherait d’anciennes valeurs."],["Pourquoi noValidate ?","Pour que la validation du navigateur ne passe pas avant celle du schéma, qui reste la seule source de règles."],["Que fait submitValid ?","Rien de la validation : appelée avec des valeurs valides, elle les traduit et les passe à onSubmit, puis range un éventuel refus du serveur dans errors.root.server."],["D’où vient le type de field.value ?","Il est lu dans le formulaire : PathValue<TFieldValues, TName>."],["Pourquoi le contenu n’est-il pas une ligne FormRow ?","Ce n’est pas un élément de saisie unique, et ses erreurs portent sur un bloc : un fieldset et un Controller suffisent."],["Les autres formulaires riches suivent-ils ce modèle ?","Oui, pièce pour pièce : actualité, évènement, stage et discipline. Le bouton du slug passe par labelAction, hors du libellé."],["Pourquoi la présentation synthétique passe-t-elle par un contexte ?","Bloc partagé par trois formulaires, qui lit et écrit deux champs : des props l’obligeraient à des types génériques et des conversions forcées. FormProvider pose le formulaire, useFormContext le retrouve."]]' />
 
 ## À suivre
 
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-22.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-22.err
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
Doc : les formulaires riches sur FormRow, le seul contexte restant

- Un formulaire riche : les quatre autres formulaires, et pourquoi la présentation
  synthétique retrouve le formulaire par FormProvider / useFormContext.
- Choisir son modèle : renvois.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"