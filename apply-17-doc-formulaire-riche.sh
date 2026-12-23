#!/usr/bin/env bash
# apply-17-doc-formulaire-riche.sh
# Doc et JSDoc : le formulaire d'un cours expliqué pièce par pièce.
#   - nouvelle page « Un formulaire riche, pièce par pièce » (Formulaires, ordre 8) : props, trois
#     formes des valeurs (magasin → CourseFormValues → CourseInput), abonnements, envoi, FormRow et
#     ses génériques, le constructeur de pages par un Controller ;
#   - « React Hook Form » : « Comment React Hook Form évite les rendus » (magasin, control, la
#     sonnette, formState espion, useWatch, rendu local, React Compiler et "use no memo",
#     valeurs avant et après validation) ;
#   - « Du HTML à React » : « Comment React met l'écran à jour » passe au niveau ### ;
#   - « Choisir son modèle », plan de la partie, next.config : renvois vers ces sections ;
#   - JSDoc : CourseForm, FormRow (TFieldValues avant validation, TTransformedValues après),
#     course.schema.ts (CourseFormValues après validation).
#
# Prérequis : apply-16 appliqué. Tient compte de tes commentaires dans CourseForm.tsx et FormRow.tsx.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if [ -f apps/web/content/docs/dev/formulaires/un-formulaire-riche-piece-par-piece.mdx ]; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'Ni site classique, ni application monopage' apps/web/content/docs/dev/front/frontiere-serveur-client.mdx || { echo "✖ lance d'abord apply-16-doc-spa-rendu.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/content/docs/dev/configuration/next-config.mdx b/apps/web/content/docs/dev/configuration/next-config.mdx
index a0f52c4..7345139 100644
--- a/apps/web/content/docs/dev/configuration/next-config.mdx
+++ b/apps/web/content/docs/dev/configuration/next-config.mdx
@@ -90,7 +90,7 @@ Au build, il analyse chaque composant et chaque hook, puis les réécrit pour qu
 Au moment de l'activation, sur la même machine, la compilation de `next build` est passée de 61 à 83 secondes, et 33 des fichiers JavaScript envoyés au navigateur contenaient le code de mémorisation ajouté par le Compiler. Une vingtaine de secondes de build en plus, contre des rendus évités à chaque interaction.
 
 <Callout type="warning">
-**Le Compiler et react-hook-form ne s'entendent pas.** react-hook-form signale les changements d'un formulaire (modifié ? erreurs ? envoi en cours ?) par un objet espion, `formState`, que le Compiler ne sait pas suivre : le rendu mémorisé ne se relance plus quand on tape. Le formulaire du profil en a fait les frais : son bouton « Enregistrer », activé seulement quand un champ change, restait grisé. Les composants du projet qui lisent `formState` eux-mêmes commencent donc par la directive `"use no memo";`, qui les laisse hors du Compiler. Ceux qui ne passent que par `FormMessage` n’en ont pas besoin : ce composant s’abonne lui-même aux erreurs de son champ. Le test `profil-edition.spec.ts` vérifie que le bouton s'active à la frappe.
+**Le Compiler et react-hook-form ne s'entendent pas.** react-hook-form signale les changements d'un formulaire (modifié ? erreurs ? envoi en cours ?) par un objet espion, `formState`, que le Compiler ne sait pas suivre : le rendu mémorisé ne se relance plus quand on tape. Le formulaire du profil en a fait les frais : son bouton « Enregistrer », activé seulement quand un champ change, restait grisé. Les composants du projet qui lisent `formState` eux-mêmes commencent donc par la directive `"use no memo";`, qui les laisse hors du Compiler. Ceux qui ne passent que par `FormMessage` n’en ont pas besoin : ce composant s’abonne lui-même aux erreurs de son champ. Le test `profil-edition.spec.ts` vérifie que le bouton s'active à la frappe. Le chapitre sur React Hook Form détaille le mécanisme <Cf vers="dev/formulaires/react-hook-form" section="🔔 Comment React Hook Form évite les rendus" />.
 </Callout>
 
 ## Les redirections
diff --git a/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx b/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
index 4fdca86..e97fb89 100644
--- a/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
+++ b/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
@@ -272,7 +272,7 @@ Le router du serveur importe `courseInputSchema` au lieu d'écrire le sien : la
 
 `name` n'est pas une chaîne quelconque : c'est l'une des clés du type des valeurs, et TypeScript refuse un nom de champ qui n'existe pas. `field.value` a le type de ce champ précis (un nombre au format HHMM pour une heure). TypeScript déduit ces types de `control` et de `name` : aucun générique n'est écrit à l'usage. Les composants de saisie du projet (`TimeInput`, `DisciplineSelect`, `InstructorSelect`) acceptent les attributs de `a11y` et les posent sur leur élément.
 
-**Trois détails qui comptent.**
+**Trois détails qui comptent.** Le chapitre suivant reprend le formulaire pièce par pièce <Cf vers="dev/formulaires/un-formulaire-riche-piece-par-piece" />.
 
 - **`"use no memo"`.** Le composant lit `form.formState` (les erreurs, l'envoi en cours), un objet espion que le React Compiler ne sait pas suivre : mémorisé, le rendu ne suivrait plus les erreurs. La directive, en tête du composant, le laisse hors du Compiler (partie « Configuration », chapitre sur `next.config`).
 - **Un vrai `<form>`, des boutons qui disent leur rôle.** `<form onSubmit={form.handleSubmit(submitValid)} noValidate>` : chaque outil garde son rôle. Le navigateur s'occupe de l'envoi, par le bouton `type="submit"` ou par la touche Entrée dans un champ, et annonce un formulaire aux lecteurs d'écran ; React Hook Form valide et transmet les valeurs. `noValidate` coupe les bulles du navigateur : la validation est celle du schéma, affichée sous chaque champ. Le constructeur de pages contient ses propres boutons (ajouter un bloc, choisir une image) ; dans un `<form>`, un bouton sans type est un bouton d'envoi. Chacun déclare donc `type="button"`, et une règle du lint le vérifie partout <Cf vers="dev/qualite/typecheck-et-lint" section="Un bouton dit son rôle" />.
@@ -887,8 +887,8 @@ Nous savons maintenant :
 
 ## À suivre
 
-Les formulaires ont redonné l’autorité au serveur pour une mutation. Une application lit, compose, synchronise et invalide bien davantage qu’elle ne soumet : il lui faut un contrat pour **tous** ses échanges.
+Le critère est posé, et les deux techniques du projet ont montré leur code. Avant de quitter les formulaires, nous lisons le plus riche d’entre eux de haut en bas : ce que fait chaque pièce, et pourquoi.
 
 <Callout type="tip">
-**Partie suivante : l’API avec tRPC.** Un routeur par domaine, des procédures typées de bout en bout, la validation par Zod, et ce que le navigateur reçoit vraiment.
+**Chapitre suivant : Un formulaire riche, pièce par pièce.** Les trois formes que prennent les valeurs, les abonnements qui décident des rendus, l’envoi par un vrai `<form>`, les lignes `FormRow` et leurs types génériques, et le constructeur de pages branché par un `Controller`.
 </Callout>
diff --git a/apps/web/content/docs/dev/formulaires/du-html-a-react.mdx b/apps/web/content/docs/dev/formulaires/du-html-a-react.mdx
index 59fa744..174ce45 100644
--- a/apps/web/content/docs/dev/formulaires/du-html-a-react.mdx
+++ b/apps/web/content/docs/dev/formulaires/du-html-a-react.mdx
@@ -536,7 +536,7 @@ Face à un serveur lointain, quelqu’un doit orchestrer l’échange : prépare
 
 Des frameworks d’application naissent pour porter cette charge : AngularJS en 2010, puis React en 2013. Ils donnent enfin le contrôle de l’interface que le modèle natif n’offrait pas.
 
-#### Comment React met l’écran à jour
+### 🔁 Comment React met l’écran à jour
 
 Avant React, on modifiait l’affichage à la main : trouver l’élément, changer son texte, ajouter une classe. Avec React, on ne décrit plus les modifications, on décrit **l’interface attendue pour un état donné**. Quand l’état change, React se charge du reste, en trois temps :
 
diff --git a/apps/web/content/docs/dev/formulaires/plan.mdx b/apps/web/content/docs/dev/formulaires/plan.mdx
index 8ce135a..a0e5625 100644
--- a/apps/web/content/docs/dev/formulaires/plan.mdx
+++ b/apps/web/content/docs/dev/formulaires/plan.mdx
@@ -18,4 +18,6 @@ Nous aurions pu présenter directement la solution du projet. Nous avons préfé
 
 **Les limites.** Un modèle qu’on applique partout finit par être appliqué là où il ne convient pas. <Chapitre vers="dev/formulaires/les-pieges-du-modele-hybride" /> recense les pièges qui ne font aucun bruit : la validation client prise pour une barrière, l’interface qui ment après un enregistrement. <Chapitre vers="dev/formulaires/choisir-son-modele" /> en tire le critère de choix, le centre de gravité de l’écran.
 
-Les sections de ces sept chapitres sont numérotées d’une seule traite, de 1 à 9 : c’est un seul raisonnement. La dernière ouvre la suite. Tout ce qui n’est pas un formulaire, comme une liste qui se rafraîchit ou une donnée qui change de nature, appelle un autre modèle : c’est la partie « API » <Cf vers="dev/api/pourquoi-trpc" />.
+Les sections de ces sept chapitres sont numérotées d’une seule traite, de 1 à 9 : c’est un seul raisonnement. La dernière ouvre la suite.
+
+**L’atelier.** <Chapitre vers="dev/formulaires/un-formulaire-riche-piece-par-piece" /> lit le formulaire d’un cours de haut en bas, hors de cette numérotation : les formes que prennent ses valeurs, ses abonnements, son envoi, ses lignes et leurs types génériques. Tout ce qui n’est pas un formulaire, comme une liste qui se rafraîchit ou une donnée qui change de nature, appelle un autre modèle : c’est la partie « API » <Cf vers="dev/api/pourquoi-trpc" />.
diff --git a/apps/web/content/docs/dev/formulaires/react-hook-form.mdx b/apps/web/content/docs/dev/formulaires/react-hook-form.mdx
index 1fc37b7..4709986 100644
--- a/apps/web/content/docs/dev/formulaires/react-hook-form.mdx
+++ b/apps/web/content/docs/dev/formulaires/react-hook-form.mdx
@@ -106,6 +106,61 @@ Ce dernier réglage a une histoire. Le formulaire vérifiait d'abord un champ qu
 
 C'est React Hook Form utilisé à son meilleur. Et pourtant, tout ce que la suite de cette section décrit s'applique ici aussi : ce résolveur ne protège rien. Il filtre ce que l'utilisateur honnête tape dans un navigateur ordinaire. Il ne voit pas le reste.
 
+### 🔔 Comment React Hook Form évite les rendus
+
+« Les valeurs sont suivies sans re-render excessif » : la promesse vaut d’être démontée, parce qu’elle explique trois choses que l’on croise dans les formulaires du projet : `control`, `useWatch` et la directive `"use no memo"`.
+
+#### Un magasin hors de l’état React
+
+Avec un `useState` par champ, chaque touche modifie l’état, et React refait le rendu du formulaire entier. React Hook Form garde les valeurs **hors de l’état React**, dans son propre magasin, qu’il modifie directement. Taper dans un champ ne relance aucun rendu.
+
+`form.control` est la **porte d’accès** à ce magasin et à son système d’abonnement. C’est lui que l’on passe aux composants et aux hooks qui doivent lire le formulaire (`Controller`, `useWatch`…) : c’est ce qui les relie à *ce* formulaire.
+
+#### S’abonner : la sonnette
+
+Certaines choses doivent pourtant provoquer un rendu : une erreur qui apparaît, un bouton qui passe à « Enregistrement… ». Un **abonnement**, c’est une sonnette : quand elle sonne, React Hook Form fait refaire le rendu du composant abonné. Il en existe deux sortes.
+
+- **Par `formState`, en lisant.** `formState` contient tout l’état du formulaire : `errors`, `isSubmitting`, `isDirty`, `touchedFields`, `isValid`… Relancer un rendu au moindre changement de l’une de ces propriétés ruinerait le parti pris. React Hook Form fait donc de `formState` un **objet espion** : un *Proxy*, un mécanisme natif de JavaScript qui intercepte la lecture de ses propriétés. Quand un composant écrit `const { errors, isSubmitting } = form.formState`, il croit lire deux valeurs ; le Proxy note au passage qu’il suit `errors` et `isSubmitting`, et seuls leurs changements relanceront son rendu. **Lire, c’est s’abonner.** D’où la consigne : lire `formState` pendant le rendu, en tête du composant, et pas seulement dans un gestionnaire d’événement.
+- **Par `useWatch`, en déclarant.** `useWatch({ control, name: [...] })` abonne le composant à des **valeurs de champs**, dont il déclare les noms. Chaque changement de l’une d’elles relance son rendu.
+
+<CodeSnippet
+  language="js"
+  title="Le principe d’un objet espion"
+  filename="proxy.js"
+  kind="educational"
+  codeJson='"const lus = new Set();\nconst espion = new Proxy(etatInterne, {\n  get(cible, propriete) {\n    lus.add(propriete);      // « ce composant lit cette propriété »\n    return cible[propriete]; // et la valeur, comme si de rien n’était\n  },\n});"'
+/>
+
+Une valeur lue **sans** abonnement, par `form.getValues("…")`, est juste au moment d’un rendu. Mais rien ne demande ce rendu : pendant la saisie, l’affichage qui en dépend resterait figé.
+
+#### Ce que coûte un rendu
+
+Refaire le rendu ne reconstruit pas la page. Le rendu est **local** : seuls le composant abonné et ses enfants sont recalculés, pas la page qui le contient. Et le DOM est **retouché**, pas reconstruit : React compare avec l’affichage précédent et n’applique que les différences, si bien que les champs, le focus et la saisie en cours ne bougent pas <Cf vers="dev/formulaires/du-html-a-react" section="🔁 Comment React met l’écran à jour" />.
+
+#### Le React Compiler et `"use no memo"`
+
+Le projet active le React Compiler, qui réécrit chaque composant au build pour éviter du travail inutile <Cf vers="dev/configuration/next-config" section="Le React Compiler" />. Il met en cache les calculs et le JSX, et ne les refait que si leurs entrées ont changé, en comparant des **références**. Ce raisonnement repose sur deux règles de React, que l’abonnement par `formState` enfreint toutes les deux :
+
+<DocsTable columnsJson='["Ce que suppose le compilateur","Ce que fait React Hook Form","La conséquence, si le composant était compilé"]' rowsJson='[["Un changement crée un nouvel objet, dont la référence diffère de celle qu’il a en cache.","Il modifie toujours le même objet : la référence ne change pas.","Pendant le nouveau rendu, le compilateur resservirait ce qu’il avait en cache."],["Une lecture ne fait rien : on peut la sauter si la valeur est déjà en cache.","La lecture abonne le composant aux changements de la propriété lue.","Une lecture sautée, c’est un abonnement qui peut manquer."]]' />
+
+Le compilateur ressemble alors à quelqu’un qui, à chaque coup de sonnette, ressert le journal d’hier au lieu de lire celui du jour : le rendu a bien lieu, mais il montre d’anciennes valeurs. Rien ne plante, aucune erreur ne s’affiche dans la console : l’écran est simplement faux.
+
+La directive `"use no memo"`, en tête du corps du composant, le renvoie pour ce composant, **mais ne débranche pas la sonnette** : les abonnements continuent de fonctionner, chaque rendu relit `formState`, et les valeurs sont fraîches. Elle est lue au build et vaut pour tout le composant, quelle que soit sa position par rapport aux hooks. On n’y perd que l’optimisation automatique de ce seul composant ; ses enfants restent compilés. `useWatch`, lui, est un hook, une forme que le compilateur sait respecter : il ne demande rien de tel.
+
+#### Deux types de valeurs : avant et après validation
+
+Avec un résolveur Zod, `useForm` déduit ses types du schéma. Or un schéma peut **compléter** les valeurs en les validant, par exemple avec une valeur par défaut :
+
+```ts
+layout: imageGalleryLayoutSchema.default("grid"),
+```
+
+Avant validation, une galerie peut ne pas avoir de `layout` : le schéma l’accepte, puisqu’il saura en mettre un. Après validation, il y en a toujours un. Le formulaire a donc deux types de valeurs, que React Hook Form nomme ainsi :
+
+<DocsTable columnsJson='["Type","Ce qu’il décrit","Où on le rencontre"]' rowsJson='[["TFieldValues","Les valeurs avant validation, la face d’entrée du schéma (z.input) : layout y est facultatif.","Le magasin, defaultValues, field.value."],["TTransformedValues","Les valeurs après validation, la face de sortie (z.output) : layout y est obligatoire.","La fonction que handleSubmit appelle quand tout est valide."]]' />
+
+Quand le schéma ne complète ni ne transforme rien, les deux types sont identiques. Le formulaire d’un cours, détaillé pièce par pièce à la fin de cette partie, montre ces mécanismes à l’œuvre <Cf vers="dev/formulaires/un-formulaire-riche-piece-par-piece" />.
+
 ---
 
 ### ⚠️ Mais le problème fondamental reste entier
diff --git a/apps/web/content/docs/dev/formulaires/un-formulaire-riche-piece-par-piece.mdx b/apps/web/content/docs/dev/formulaires/un-formulaire-riche-piece-par-piece.mdx
new file mode 100644
index 0000000..801fdc6
--- /dev/null
+++ b/apps/web/content/docs/dev/formulaires/un-formulaire-riche-piece-par-piece.mdx
@@ -0,0 +1,246 @@
+---
+title: "Un formulaire riche, pièce par pièce"
+description: "Le formulaire d’un cours lu de haut en bas : ses props, les trois formes que prennent les valeurs (du magasin de React Hook Form à l’entrée du serveur), les abonnements qui décident de ses rendus, l’envoi par un vrai <form>, les lignes FormRow et leurs types génériques, et le constructeur de pages branché par un Controller."
+section: "Formulaires"
+order: 8
+prerequis:
+  - dev/formulaires/choisir-son-modele
+---
+
+import { Callout } from "#features/docs/ui/Callout.tsx"
+import DocsTable from "#features/docs/ui/DocsTable.tsx"
+
+> **Précédemment.** Le formulaire d’un cours suit la seconde technique du projet : React Hook Form pour la saisie, une mutation tRPC pour l’envoi. Le chapitre précédent en a donné les grandes lignes. Celui-ci le lit de haut en bas, pour comprendre ce que fait chaque pièce, et pourquoi.
+
+Le fichier est `apps/web/src/features/admin/courses/forms/CourseForm.tsx`. Il sert à la création comme à l’édition d’un cours, et il ne sait pas lequel des deux il fait : il délègue l’enregistrement à la page qui l’utilise.
+
+## Les props : ce que la page fournit
+
+<CodeExample
+  language="tsx"
+  filepath="apps/web/src/features/admin/courses/forms/CourseForm.tsx"
+  filename="CourseForm.tsx"
+  snippetStart="export interface CourseFormProps {"
+  snippetEnd="}"
+  snippetTitle="Les props du formulaire"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+- **`initial`**, facultatif : un cours. Son absence signifie une création ; sa présence, une édition, et ses valeurs deviennent les valeurs de départ des champs.
+- **`onSubmit`** : une fonction qui reçoit un `CourseInput` et renvoie une promesse. La page de création y appelle la mutation tRPC `create` ; celle d’édition appelle `update`, en ajoutant l’`id` du cours, que le formulaire ignore. C’est ce qui permet au même formulaire de servir aux deux cas.
+- **`submitLabel`**, facultatif : le texte du bouton d’envoi.
+
+## Trois formes pour les mêmes valeurs
+
+Le formulaire et le serveur n’ont pas besoin de la même forme de données. Les types viennent du contrat, dans `packages/contracts`, que le navigateur et le serveur importent tous les deux : les règles y sont écrites une seule fois.
+
+- **`CourseInput`** est l’**entrée du serveur** : ce que reçoivent les procédures `course.create` et `course.update`, et ce que contrôle leur `.input(courseInputSchema)`. Le serveur ne connaît pas le formulaire : il définit ce qu’il accepte, et n’importe quel client (ce formulaire, demain l’application mobile) doit le lui fournir. Les prérequis y sont un tableau, comme en base.
+- **`CourseFormValues`** est la forme des valeurs du formulaire **après validation**. Le champ des prérequis est un `<textarea>`, qui ne connaît qu’une chaîne : les prérequis y sont un texte, `requisitesText`, un par ligne.
+
+S’y ajoute une troisième forme, celle des valeurs **avant validation**, dans le magasin de React Hook Form <Cf vers="dev/formulaires/react-hook-form" section="🔔 Comment React Hook Form évite les rendus" />. Le constructeur de pages en est la raison : certains champs de ses blocs ont une valeur par défaut dans le schéma (le `layout` d’une galerie). Facultatifs avant validation, ils sont toujours présents après.
+
+Le trajet complet des valeurs, de la saisie au serveur :
+
+```
+magasin de React Hook Form   →  validation   →  CourseFormValues      →  toCourseInput  →  CourseInput
+(avant validation)              par le schéma    (reçu par submitValid)                      (envoyé au serveur)
+```
+
+Deux fonctions assurent les passages entre le cours et le formulaire :
+
+<CodeExample
+  language="tsx"
+  filepath="apps/web/src/features/admin/courses/forms/CourseForm.tsx"
+  filename="CourseForm.tsx"
+  snippetStart="function defaultValuesFor(initial?: Course): CourseFormValues {"
+  snippetEnd="}"
+  snippetTitle="À l’ouverture : les valeurs de départ"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+<CodeExample
+  language="tsx"
+  filepath="apps/web/src/features/admin/courses/forms/CourseForm.tsx"
+  filename="CourseForm.tsx"
+  snippetStart="function toCourseInput({"
+  snippetEnd="}"
+  snippetTitle="À l’envoi : la traduction pour le serveur"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+`defaultValuesFor` reprend les valeurs du cours en édition (le tableau des prérequis devient un texte), et fournit sinon une valeur à chaque champ. `toCourseInput` fait le chemin inverse, à la frontière : elle met `requisitesText` de côté, garde tous les autres champs tels quels, et ajoute `requisites`, le texte découpé en lignes. C’est le seul endroit du code qui connaît la différence entre ce qui sert à saisir et ce qui sert à enregistrer.
+
+Les valeurs sont validées deux fois. Dans le navigateur, pour le **confort** : chaque erreur s’affiche sous son champ, sans aller-retour. Sur le serveur, pour la **sécurité** : n’importe qui peut appeler l’API sans passer par le formulaire. À l’exécution, ce sont les **schémas** qui vérifient les données ; les types n’existent que pendant l’écriture du code.
+
+<Callout type="info">
+Un autre choix aurait supprimé la traduction : un champ par prérequis, avec `useFieldArray` de React Hook Form. Le formulaire tiendrait directement un tableau, au prix d’une interface plus lourde (ajouter, supprimer une ligne). Un `<textarea>` et une fonction de trois lignes ont été préférés.
+</Callout>
+
+## `useForm` et les abonnements
+
+<CodeExample
+  language="tsx"
+  filepath="apps/web/src/features/admin/courses/forms/CourseForm.tsx"
+  filename="CourseForm.tsx"
+  snippetStart="  const form = useForm({"
+  snippetEnd="  const { errors, isSubmitting } = form.formState;"
+  snippetTitle="Le formulaire confié à React Hook Form"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+`useForm` reçoit le schéma par `zodResolver`, les valeurs de départ, et deux réglages : la première validation a lieu à l’envoi (`mode: "onSubmit"`), puis chaque frappe revalide (`reValidateMode: "onChange"`), si bien que les erreurs s’effacent pendant la correction. Ses types ne sont pas écrits : ils sont déduits du résolveur, avant et après validation.
+
+Le composant ne refait son rendu que pour ce à quoi il est abonné, les sonnettes du chapitre sur React Hook Form <Cf vers="dev/formulaires/react-hook-form" section="🔔 Comment React Hook Form évite les rendus" /> :
+
+- **`errors` et `isSubmitting`**, lus dans `formState` : parmi tout ce que contient l’objet espion, seuls ces deux-là le relancent ;
+- **le début et la durée du créneau**, déclarés à `useWatch`, pour afficher l’heure de fin :
+
+<CodeExample
+  language="tsx"
+  filepath="apps/web/src/features/admin/courses/forms/CourseForm.tsx"
+  filename="CourseForm.tsx"
+  snippetStart='  const [beginTime, durationMinutes] = useWatch({ control: form.control, name: ["beginTime", "durationMinutes"] });'
+  snippetLines="3"
+  snippetLead="3"
+  snippetTitle="L’heure de fin suit la saisie"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+Sans `useWatch`, l’heure de fin resterait figée : React Hook Form met à jour son magasin à chaque touche sans demander de rendu. Avec lui, chaque modification du début ou de la durée refait le rendu de tout `CourseForm` et de ses enfants. React ne retouche ensuite que le texte de l’heure de fin. On pourrait limiter ce rendu en plaçant `useWatch` dans un petit composant qui n’affiche que l’heure de fin : le gain serait réel, mais négligeable pour un formulaire de cette taille.
+
+Le composant commence par `"use no memo"`, parce qu’il lit `formState` : compilé, il resservirait d’anciennes valeurs <Cf vers="dev/formulaires/react-hook-form" section="🔔 Comment React Hook Form évite les rendus" />.
+
+## L’envoi
+
+<CodeExample
+  language="tsx"
+  filepath="apps/web/src/features/admin/courses/forms/CourseForm.tsx"
+  filename="CourseForm.tsx"
+  snippetStart="  const submitValid = async (values: CourseFormValues): Promise<void> => {"
+  snippetEnd="  };"
+  snippetLead="2"
+  snippetTitle="Appelée avec des valeurs valides"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+Le formulaire est un vrai `<form onSubmit={form.handleSubmit(submitValid)} noValidate>`. L’attribut `noValidate` désactive la validation native du navigateur. Par défaut, celle-ci passe en premier : elle bloquerait l’envoi avant même l’événement `submit`, avec ses propres bulles. Or `mode: "onSubmit"` place notre première validation à l’envoi, dans `handleSubmit` : elle n’aurait donc jamais lieu. Le schéma reste ainsi la seule source de règles, et les erreurs ont une seule présentation, sous chaque champ.
+
+À l’envoi, le navigateur enchaîne sa validation native (coupée), l’événement `submit`, puis son action par défaut, un envoi classique qui rechargerait la page. `handleSubmit` appelle `preventDefault` pour l’empêcher, puis valide les valeurs avec `courseFormSchema` :
+
+- **si elles sont invalides**, React Hook Form range les erreurs dans `formState.errors`, champ par champ ; elles s’affichent sous chaque champ, et rien ne part ;
+- **si elles sont valides**, il appelle `submitValid`. Cette fonction ne teste rien : elle n’est appelée qu’avec des valeurs déjà validées, d’où son nom. Elle les traduit avec `toCourseInput`, puis les passe à `onSubmit`.
+
+Si l’enregistrement échoue (le serveur refuse, le réseau est coupé), la promesse de `onSubmit` est rejetée. Le `catch` range le message dans `errors.root.server`, une erreur qui ne concerne aucun champ en particulier.
+
+## Les lignes : `FormRow`
+
+La plupart des champs sont des lignes `FormRow`, un composant du projet : un libellé, le champ, une aide facultative et l’erreur du champ.
+
+<CodeExample
+  language="tsx"
+  filepath="apps/web/src/features/admin/courses/forms/CourseForm.tsx"
+  filename="CourseForm.tsx"
+  snippetStart='          name="durationMinutes"'
+  snippetEnd="        />"
+  snippetLead="2"
+  snippetTitle="La ligne de la durée"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+### Ses types génériques
+
+Les types de `FormRow` ne sont jamais écrits : à chaque appel, TypeScript les déduit des props `control` et `name`.
+
+<DocsTable columnsJson='["Paramètre","Ce qu’il représente","Dans la ligne de la durée"]' rowsJson='[["TFieldValues","Le type des valeurs du formulaire avant validation, déduit de control.","La face d’entrée de courseFormSchema."],["TName","Le nom du champ, l’un des noms de l’union FieldPath<TFieldValues> ; une faute de frappe est refusée.","\"durationMinutes\""],["TTransformedValues","Le type des valeurs après validation. FormRow le garde parce que control le porte ; par défaut, il vaut TFieldValues.","CourseFormValues"]]' />
+
+`FieldValues`, sans `T`, est une borne fournie par React Hook Form : « un objet à clés texte ». `TFieldValues extends FieldValues` se lit « n’importe quel objet de formulaire ». De même, `FieldPath<…>` est l’union de tous les noms possibles, et `TName` le nom choisi parmi eux.
+
+Le type de la valeur n’est pas défini à part : il est **lu dans le formulaire**. `PathValue<TFieldValues, TName>` donne ce qui se trouve à la position `TName` dans `TFieldValues`, comme on lirait `valeurs["durationMinutes"]`. C’est le type de `field.value` : ici un `number`, que TypeScript accepte de passer à `DurationInput`. Si le schéma changeait, ce type suivrait sans rien réécrire.
+
+### Ses props
+
+`FormRowProps` reprend les props d’un `Controller` de React Hook Form (`control`, `name`, `rules`…), qu’il lui transmet telles quelles, **sauf son `render`**. À la place, il ajoute `label`, `description`, `className`, et `renderField` :
+
+<CodeExample
+  language="tsx"
+  filepath="apps/web/src/components/ui/FormRow.tsx"
+  filename="FormRow.tsx"
+  snippetStart="export type FormRowProps<"
+  snippetEnd="};"
+  snippetTitle="Les props : celles d’un Controller, sauf render"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+`Omit<…, "render">` retire le `render` du `Controller` ; `& { … }` ajoute les props de `FormRow`. Sans le `Omit`, les deux définitions coexisteraient, et aucune fonction ne pourrait satisfaire les deux à la fois. `renderField` porte un autre nom parce que ce n’est pas la même fonction : elle reçoit deux arguments, `field` et `a11y`, et ne dessine que le champ, quand le `render` du `Controller` reçoit un objet `{ field, fieldState, formState }` et dessine tout.
+
+### Ce qu’il fait
+
+<CodeExample
+  language="tsx"
+  filepath="apps/web/src/components/ui/FormRow.tsx"
+  filename="FormRow.tsx"
+  snippetStart="      render={({ field, fieldState }) => {"
+  snippetEnd="      }}"
+  snippetTitle="Le render du Controller : la ligne entière"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+`FormRow` crée un id unique et stable avec `useId`, le même côté serveur et côté navigateur, puis rend un `Controller`. Le `render` de ce `Controller` est un adaptateur :
+
+1. React Hook Form l’appelle avec `{ field, fieldState }`. Le `Controller` est abonné à son propre champ : seule sa ligne refait son rendu quand ce champ change ou que son erreur apparaît.
+2. Il lit le message d’erreur dans `fieldState`.
+3. Il calcule les attributs d’accessibilité : `id`, que le libellé désigne par `htmlFor` ; `aria-invalid` ; `aria-describedby`, qui ne désigne que ce qui est affiché (l’aide, l’erreur).
+4. Il dessine le libellé, appelle `renderField(field, a11y)` pour le champ, puis l’aide et l’erreur.
+
+`a11y` n’existe pas en HTML : c’est un objet du projet, typé `A11yProps`, qui transporte trois attributs natifs. Étalé sur l’élément de saisie (`{...a11y}`), il ne laisse dans le HTML que `id`, `aria-invalid` et `aria-describedby`, que le navigateur et les lecteurs d’écran comprennent. Les composants de saisie du projet (`TimeInput`, `DurationInput`, `DisciplineSelect`…) acceptent ces attributs, par `Partial<A11yProps>`, et les posent sur leur élément.
+
+## Le contenu : un `Controller` pour le constructeur de pages
+
+Le contenu de la page du cours est aussi un champ, `content`. Il n’a pas la forme d’une ligne `FormRow` :
+
+- **Ce n’est pas un élément de saisie unique.** Le constructeur rassemble des blocs, chacun avec ses champs ; un libellé relié à un seul élément n’aurait pas de sens. Le groupe est donc un `<fieldset>`, nommé par sa légende, « Contenu de la page » : c’est la manière native de nommer un groupe de champs.
+- **Ses erreurs ne portent pas sur le champ entier**, mais sur un bloc précis (`content.blocks.2…`). Un seul message, sous le groupe, signale qu’un bloc est invalide.
+- **Il n’a ni aide ni attributs `a11y` à recevoir.**
+
+Un `Controller` suffit, avec son propre `render` :
+
+<CodeExample
+  language="tsx"
+  filepath="apps/web/src/features/admin/courses/forms/CourseForm.tsx"
+  filename="CourseForm.tsx"
+  snippetStart="        <Controller"
+  snippetEnd="        />"
+  snippetTitle="Le constructeur de pages, branché par un Controller"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+- **Un composant contrôlé.** `PageBuilder` ne garde pas le contenu dans un état à lui : il reçoit `value` et signale chaque modification (ajout, édition, suppression, déplacement d’un bloc) en appelant `onChange` avec le contenu entier. Le `Controller` fait le pont avec le magasin. Le contenu est validé et envoyé avec le reste, comme n’importe quel champ.
+- **Le `as PageContentV1`.** `field.value` est typé avant validation, où le `layout` d’une galerie peut manquer ; `PageBuilder` attend un contenu complet. Le `as` affirme à TypeScript que la valeur, venue du constructeur, est complète. TypeScript ne le vérifie pas : le commentaire du code dit pourquoi l’affirmation tient.
+- **`adapter` et `appRoot`.** Le constructeur ouvre le sélecteur de médias, mais ne sait pas où les fichiers sont stockés : on lui injecte un adaptateur et la racine des médias. Il reste ainsi indépendant du stockage.
+- **Ses boutons déclarent `type="button"`** (ajouter un bloc, choisir une image) : dans le `<form>`, un bouton sans type l’enverrait <Cf vers="dev/qualite/typecheck-et-lint" section="Un bouton dit son rôle" />.
+
+## L’erreur du serveur et le bouton d’envoi
+
+<CodeExample
+  language="tsx"
+  filepath="apps/web/src/features/admin/courses/forms/CourseForm.tsx"
+  filename="CourseForm.tsx"
+  snippetStart="      {errors.root?.server && ("
+  snippetEnd="      </div>"
+  snippetTitle="Le message du serveur et le bouton"
+  fullFileTitle="Voir le fichier complet"
+/>
+
+Si l’enregistrement a échoué, `errors.root.server` s’affiche au-dessus du bouton. Le bouton est `type="submit"` ; pendant l’envoi, il est désactivé pour éviter un double envoi, et affiche « Enregistrement… ». `errors` et `isSubmitting` sont les deux propriétés de `formState` lues en tête du composant : ce sont elles qui relancent son rendu.
+
+## Récapitulatif
+
+<DocsTable columnsJson='["Question","Réponse"]' rowsJson='[["Le formulaire sait-il s’il crée ou modifie ?","Non : la page fournit onSubmit, qui appelle create ou update."],["Quelles formes prennent les valeurs ?","Avant validation (le magasin), après validation (CourseFormValues), puis l’entrée du serveur (CourseInput), par toCourseInput."],["Qu’est-ce qui relance le rendu du composant ?","errors et isSubmitting (lus dans formState), le début et la durée (useWatch)."],["Pourquoi « use no memo » ?","Le composant lit formState, un objet modifié en place dont la lecture abonne : compilé, il afficherait d’anciennes valeurs."],["Pourquoi noValidate ?","Pour que la validation du navigateur ne passe pas avant celle du schéma, qui reste la seule source de règles."],["Que fait submitValid ?","Rien de la validation : appelée avec des valeurs valides, elle les traduit et les passe à onSubmit, puis range un éventuel refus du serveur dans errors.root.server."],["D’où vient le type de field.value ?","Il est lu dans le formulaire : PathValue<TFieldValues, TName>."],["Pourquoi le contenu n’est-il pas une ligne FormRow ?","Ce n’est pas un élément de saisie unique, et ses erreurs portent sur un bloc : un fieldset et un Controller suffisent."]]' />
+
+## À suivre
+
+Les formulaires ont redonné l’autorité au serveur pour une mutation. Une application lit, compose, synchronise et invalide bien davantage qu’elle ne soumet : il lui faut un contrat pour **tous** ses échanges.
+
+<Callout type="tip">
+**Partie suivante : l’API avec tRPC.** Un routeur par domaine, des procédures typées de bout en bout, la validation par Zod, et ce que le navigateur reçoit vraiment.
+</Callout>
diff --git a/apps/web/src/components/ui/FormRow.tsx b/apps/web/src/components/ui/FormRow.tsx
index c3a10c2..0fc45f2 100644
--- a/apps/web/src/components/ui/FormRow.tsx
+++ b/apps/web/src/components/ui/FormRow.tsx
@@ -41,11 +41,13 @@ export interface A11yProps {
 /**
  * Les props de `FormRow`.
  *
- * - `TFieldValues` : le type des valeurs du formulaire (ici `CourseFormValues`), lu sur `control`.
+ * - `TFieldValues` : le type des valeurs du formulaire avant validation (celles du magasin de React
+ *   Hook Form), lu sur `control`. Dans `CourseForm`, c'est la face d'entrée de `courseFormSchema`.
  * - `TName` : le nom exact du champ, l'un des noms de `FieldPath<TFieldValues>` ; TypeScript refuse
  *   un nom qui n'existe pas. Le retenir permet de donner à `field.value` le type de CE champ.
- * - `TTransformedValues` : le type des valeurs après le schéma (Zod peut les transformer), lu lui
- *   aussi sur `control`. Le `=` donne une valeur par défaut : sans transformation, c'est le même type.
+ * - `TTransformedValues` : le type des valeurs après validation (Zod peut les compléter ou les
+ *   transformer), lu lui aussi sur `control`. Dans `CourseForm`, c'est `CourseFormValues`. Le `=`
+ *   donne une valeur par défaut : quand le schéma ne change rien, c'est le même type.
  *
  * On reprend toutes les props d'un `Controller` (`control`, `name`…) sauf son `render`, que
  * `FormRow` fournit lui-même. À sa place, `renderField` : une autre fonction, d'une autre forme
diff --git a/apps/web/src/features/admin/courses/forms/CourseForm.tsx b/apps/web/src/features/admin/courses/forms/CourseForm.tsx
index d361980..63668de 100644
--- a/apps/web/src/features/admin/courses/forms/CourseForm.tsx
+++ b/apps/web/src/features/admin/courses/forms/CourseForm.tsx
@@ -38,9 +38,12 @@ import { endTimeOf, endsBeforeMidnight } from "@akfc/contracts/time/timeSlot.ts"
 export interface CourseFormProps {
   /** Pré-remplissage en mode édition. Absent en création. */
   initial?: Course;
-  /** Appelée à la soumission avec un payload conforme au contrat course.create/update. */
+  /**
+   * Fournie par la page : reçoit l'entrée du serveur (`CourseInput`) et appelle la mutation tRPC,
+   * `create` en création, `update` en édition. Le formulaire ne sait pas lequel des deux.
+   */
   onSubmit: (input: CourseInput) => Promise<void>;
-  /** Libellé du bouton de soumission. Default "Enregistrer". */
+  /** Libellé du bouton d'envoi. Par défaut : « Enregistrer ». */
   submitLabel?: string;
 }
 
@@ -69,9 +72,14 @@ function defaultValuesFor(initial?: Course): CourseFormValues {
   };
 }
 
-/** 
+/**
  * Les valeurs du formulaire deviennent l'entrée du serveur :
  * les prérequis passent du texte au tableau.
+ *
+ * Le trajet des valeurs :
+ *   le magasin de React Hook Form (avant validation)
+ *     → validation par `courseFormSchema` → `CourseFormValues` (reçu par `submitValid`)
+ *     → `toCourseInput` → `CourseInput` (envoyé au serveur par `onSubmit`)
  */
 function toCourseInput({
   requisitesText,
@@ -90,7 +98,9 @@ function toCourseInput({
 /**
  * Formulaire d'un cours : React Hook Form + mutation tRPC.
  *
- * - **Les valeurs** sont tenues par React Hook Form (`useForm`), pas par un `useState` par champ.
+ * - **Les valeurs** sont gardées par React Hook Form (`useForm`) dans son magasin, hors de l'état
+ *   React : taper ne relance pas de rendu. Le composant ne refait son rendu que pour ce à quoi il
+ *   est abonné : `errors` et `isSubmitting` (lus dans `formState`), le début et la durée (`useWatch`).
  * - **Les règles** viennent du schéma partagé `courseFormSchema` (packages/contracts) : les mêmes
  *   que le serveur applique à l'entrée de `course.create`. `zodResolver` les branche sur le
  *   formulaire ; chaque erreur s'affiche sous son champ (`FormRow`).
@@ -111,11 +121,15 @@ export function CourseForm({
   onSubmit,
   submitLabel = "Enregistrer",
 }: CourseFormProps) {
-  // Hors du React Compiler : ce composant lit `form.formState` (erreurs, envoi en cours), un objet
-  // espion que le compilateur ne sait pas suivre ; mémorisé, le rendu ne suivrait plus les erreurs.
+  // Hors du React Compiler. Ce composant lit `form.formState` (erreurs, envoi en cours), un objet
+  // espion : React Hook Form le modifie en place, et le lire y abonne le composant. Le compilateur
+  // suppose l'inverse (un changement crée un nouvel objet, une lecture ne fait rien) : mémorisé, le
+  // rendu resservirait d'anciennes valeurs. Les abonnements, eux, continuent de fonctionner.
   "use no memo";
 
   // React Hook Form : valeurs, erreurs, envoi en cours, validation par le schéma partagé.
+  // Ses types sont déduits du résolveur : les valeurs avant validation (le magasin, `field.value`)
+  // et après validation (`CourseFormValues`, reçu par `submitValid`).
   const form = useForm({
     resolver: zodResolver(courseFormSchema), // `resolver` : le schéma partagé valide les valeurs et produit les erreurs.
     defaultValues: defaultValuesFor(initial), // `defaultValues` : les valeurs du cours en édition, sinon des valeurs par défaut.
@@ -123,10 +137,13 @@ export function CourseForm({
     mode: "onSubmit",
     reValidateMode: "onChange",
   });
+  // Lire ces deux propriétés y abonne le composant : parmi tout `formState`, seuls leurs changements
+  // relancent son rendu.
   const { errors, isSubmitting } = form.formState;
 
   // La fin se déduit du créneau : elle s'affiche sous la durée, tant que le créneau finit avant minuit
-  // (sinon, c'est l'erreur de la durée qui s'affiche).
+  // (sinon, c'est l'erreur de la durée qui s'affiche). `useWatch` abonne le composant au début et à
+  // la durée : sans lui, React Hook Form ne relancerait aucun rendu et l'heure de fin resterait figée.
   const [beginTime, durationMinutes] = useWatch({ control: form.control, name: ["beginTime", "durationMinutes"] });
   const slot = { beginTime, durationMinutes };
   const endHint = endsBeforeMidnight(slot) ? `Fin à ${formatHHMM(endTimeOf(slot))}` : undefined;
@@ -257,8 +274,9 @@ export function CourseForm({
           name="content"
           render={({ field }) => (
             <PageBuilder
-              // Le schéma décrit le contenu « en entrée » (des champs à valeur par défaut encore
-              // facultatifs) ; ici la valeur vient toujours du constructeur, donc complète.
+              // `field.value` est typé avant validation : des champs à valeur par défaut (le `layout`
+              // d'une galerie) y sont encore facultatifs. Ici, la valeur vient toujours du
+              // constructeur, donc complète.
               value={field.value as PageContentV1}
               onChange={field.onChange}
               adapter={finderStorageAdapter}
diff --git a/packages/contracts/src/courses/course.schema.ts b/packages/contracts/src/courses/course.schema.ts
index bebe4da..b342f15 100644
--- a/packages/contracts/src/courses/course.schema.ts
+++ b/packages/contracts/src/courses/course.schema.ts
@@ -42,7 +42,10 @@ export const courseInputSchema = z
 
 export type CourseInput = z.infer<typeof courseInputSchema>;
 
-/** Valeurs du formulaire : les mêmes champs, les prérequis en texte. */
+/**
+ * Valeurs du formulaire après validation, celles que reçoit `submitValid` : les mêmes champs, les
+ * prérequis en texte. `toCourseInput` les traduit ensuite en `CourseInput`.
+ */
 export const courseFormSchema = z
   .object({
     ...courseFields,
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-17.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-17.err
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
Doc : un formulaire riche, pièce par pièce

- Nouvelle page : le formulaire d'un cours lu de haut en bas (trois formes des valeurs,
  abonnements, envoi, FormRow et ses génériques, constructeur de pages).
- React Hook Form : comment il évite les rendus (magasin, control, formState espion,
  useWatch, React Compiler et "use no memo", valeurs avant et après validation).
- Renvois depuis « Choisir son modèle », le plan de la partie et next.config.
- JSDoc de CourseForm, FormRow et course.schema.ts alignées.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"