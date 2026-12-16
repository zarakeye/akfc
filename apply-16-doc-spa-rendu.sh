#!/usr/bin/env bash
# apply-16-doc-spa-rendu.sh
# Doc : l'application monopage, le rendu de React, et le compromis de l'App Router.
#   - « Le formulaire, du HTML à React » : l'application monopage (SPA), aboutissement d'AJAX ;
#     « Comment React met l'écran à jour » (rendu, comparaison, validation : le DOM est retouché,
#     pas reconstruit), distinguée de la « réconciliation » du deuxième mouvement ;
#   - « La frontière serveur / client » : « Ni site classique, ni application monopage »,
#     et une ligne au récapitulatif.
#
# Prérequis : apply-15 appliqué.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

if grep -q 'Ni site classique, ni application monopage' apps/web/content/docs/dev/front/frontiere-serveur-client.mdx; then echo "✔ déjà appliqué"; exit 0; fi
grep -q 'renderField' apps/web/src/components/ui/FormRow.tsx || { echo "✖ lance d'abord apply-15-renderfield.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/content/docs/dev/formulaires/du-html-a-react.mdx b/apps/web/content/docs/dev/formulaires/du-html-a-react.mdx
index e5ed062..59fa744 100644
--- a/apps/web/content/docs/dev/formulaires/du-html-a-react.mdx
+++ b/apps/web/content/docs/dev/formulaires/du-html-a-react.mdx
@@ -506,6 +506,8 @@ Mais cette interactivité a un prix : le serveur change de rôle.
 
 Le format qui s’impose est le JSON, un texte qui décrit des objets. Le serveur devient une **API** : une liste d’adresses, chacune recevant et renvoyant du JSON.
 
+Poussé jusqu’au bout, ce modèle donne l’**application monopage** (*Single Page Application*, *SPA*). Le navigateur charge une seule fois une page HTML presque vide, accompagnée du JavaScript. Ensuite, plus aucun rechargement : chaque clic, chaque changement d’écran devient un échange de données, et c’est le JavaScript qui met l’affichage à jour. On ne retélécharge plus la page entière à chaque action, ce qui allège aussi les échanges sur une connexion mobile.
+
 Et peu à peu, le site se coupe en deux applications :
 
 - un **front**, qui tourne dans le navigateur et construit l’interface ;
@@ -534,6 +536,24 @@ Face à un serveur lointain, quelqu’un doit orchestrer l’échange : prépare
 
 Des frameworks d’application naissent pour porter cette charge : AngularJS en 2010, puis React en 2013. Ils donnent enfin le contrôle de l’interface que le modèle natif n’offrait pas.
 
+#### Comment React met l’écran à jour
+
+Avant React, on modifiait l’affichage à la main : trouver l’élément, changer son texte, ajouter une classe. Avec React, on ne décrit plus les modifications, on décrit **l’interface attendue pour un état donné**. Quand l’état change, React se charge du reste, en trois temps :
+
+1. **Le rendu** (*render*). React exécute les composants concernés. Ils renvoient une description de l’interface : de simples objets JavaScript, légers, souvent appelés le **DOM virtuel**.
+2. **La comparaison.** React compare cette description avec celle du rendu précédent.
+3. **La validation** (*commit*). React n’applique au vrai DOM, celui que le navigateur affiche, que les différences.
+
+Un rendu a lieu quand l’état, les propriétés ou un contexte lu par un composant changent. Seuls ce composant et ses enfants sont recalculés, pas toute l’application.
+
+Ce détour a deux raisons. Modifier le DOM coûte cher au navigateur, qui doit recalculer la mise en page puis redessiner. Et tout recréer ferait perdre ce que l’utilisateur est en train de faire : le focus, le texte en cours de saisie, la position du curseur ou du défilement.
+
+👉 refaire le rendu d’un composant ne reconstruit pas la page : React la **retouche**
+
+<Callout type="info">
+La documentation de React appelle cette comparaison *reconciliation*. Elle n’a rien à voir avec la réconciliation qui donne son nom au deuxième mouvement de cette partie : là, c’est React qui renoue avec le modèle d’origine du web.
+</Callout>
+
 Mais en comblant la distance, le client prend peu à peu des rôles qui n’étaient pas les siens. Puisqu’il doit de toute façon tout préparer, il commence aussi à vérifier, à décider de ce qui est valide, à reconstruire une partie de la vérité.
 
 👉 React n’a pas causé seul la rupture  
diff --git a/apps/web/content/docs/dev/front/frontiere-serveur-client.mdx b/apps/web/content/docs/dev/front/frontiere-serveur-client.mdx
index a264768..353175e 100644
--- a/apps/web/content/docs/dev/front/frontiere-serveur-client.mdx
+++ b/apps/web/content/docs/dev/front/frontiere-serveur-client.mdx
@@ -181,6 +181,19 @@ Avant de passer un objet à un composant client, ou de le renvoyer d'une procéd
 Un **select** dit à la base quels champs lire ; un **type de projection** décrit la forme exacte de ce qui sort, champ par champ. `SessionClient` est le modèle du genre : la partie sur l’authentification le lit en détail.
 </Promesse>
 
+## Ni site classique, ni application monopage
+
+Un site **classique** renvoie, à chaque clic, une nouvelle page HTML complète : le navigateur la recharge entièrement. Une **application monopage** (*SPA*) fait l'inverse : elle charge une seule fois une page presque vide et du JavaScript, puis tout se passe dans le navigateur <Cf vers="dev/formulaires/du-html-a-react" section="🌐 Puis le serveur s’éloigne" />. Chacune a son défaut : le site classique recharge tout à chaque action, l'application monopage n'affiche rien tant que son JavaScript n'est pas chargé, et un moteur de recherche n'y trouve qu'une page vide.
+
+L'App Router prend le meilleur des deux :
+
+- **Le premier accès** à une adresse renvoie une page HTML complète, rendue par le serveur. Elle s'affiche aussitôt, avant même que le JavaScript soit chargé, et les moteurs de recherche y lisent tout le contenu.
+- **Ensuite**, un clic sur un lien (`<Link>`) ne recharge plus la page. Next.js demande au serveur le seul résultat des composants serveur de la nouvelle page, et React l'intègre à l'écran en ne retouchant que ce qui change. Les layouts communs à l'ancienne et à la nouvelle page restent en place, avec l'état de leurs composants clients : le header ne se recharge pas.
+
+<DocsTable columnsJson='["","Site classique","Application monopage","App Router (le projet)"]' rowsJson='[["Premier affichage","HTML complet","page vide, puis le JavaScript","HTML complet"],["Navigation","rechargement complet","dans le navigateur, sans rechargement","dans le navigateur, sans rechargement"],["Moteurs de recherche","lisent tout","ne voient qu’une page vide","lisent tout"],["Ce qu’il faut gérer","rien de particulier","l’orchestration côté client","la frontière entre serveur et client"]]' />
+
+Ce compromis a un prix : deux mondes à faire cohabiter dans la même application. C'est l'objet de ce chapitre, avec « use client », ce qui traverse la frontière et, pour finir, le moment où le navigateur reprend le HTML du serveur.
+
 ## L'hydratation : le même rendu des deux côtés
 
 Un composant client est rendu deux fois : sur le serveur, pour le premier HTML, puis dans le navigateur, où React reprend ce HTML et y attache les événements. C'est l'**hydratation** (*hydration*). Le premier rendu, fait sur le serveur, est le **rendu serveur** (*server-side rendering*, *SSR*). Pour qu'elle réussisse, les deux rendus doivent produire le même résultat. Sinon React signale une erreur et refait le rendu côté client, avec un clignement visible.
@@ -206,7 +219,7 @@ Le thème illustre le dernier cas. Le layout racine lit la préférence du membr
 
 ## Récapitulatif
 
-<DocsTable columnsJson='["Question","Réponse du projet"]' rowsJson='[["Que déclare « use client » ?","Une frontière de module : le fichier et ses imports deviennent du code client."],["Que peut-on passer à un composant client ?","Des valeurs sérialisables (y compris Date, Map, JSX, server actions), pas de fonction ordinaire."],["Comment mettre du serveur dans du client ?","En le passant comme children ou comme propriété, jamais par import."],["Qu’est-ce qui protège les secrets ?","Seules les variables NEXT_PUBLIC_ vont au navigateur ; aucun secret ne porte ce préfixe."],["Et si un composant client importe un module serveur ?","Le module commence par import \"server-only\" : le build échoue."],["Un composant serveur peut-il appeler une fonction d’un fichier « use client » ?","Non : il n’en reçoit qu’une référence ; les fonctions pures vivent dans un fichier sans directive."],["Qu’est-ce qui protège les données ?","Un select explicite et un type de projection pour tout ce qui sort ; pas d’e-mail dans les données publiques."],["Comment éviter les erreurs d’hydratation ?","Le serveur fournit les valeurs que le client ne connaît pas encore (contexte, cookie)."]]' />
+<DocsTable columnsJson='["Question","Réponse du projet"]' rowsJson='[["Que déclare « use client » ?","Une frontière de module : le fichier et ses imports deviennent du code client."],["Que peut-on passer à un composant client ?","Des valeurs sérialisables (y compris Date, Map, JSX, server actions), pas de fonction ordinaire."],["Comment mettre du serveur dans du client ?","En le passant comme children ou comme propriété, jamais par import."],["Qu’est-ce qui protège les secrets ?","Seules les variables NEXT_PUBLIC_ vont au navigateur ; aucun secret ne porte ce préfixe."],["Et si un composant client importe un module serveur ?","Le module commence par import \"server-only\" : le build échoue."],["Un composant serveur peut-il appeler une fonction d’un fichier « use client » ?","Non : il n’en reçoit qu’une référence ; les fonctions pures vivent dans un fichier sans directive."],["Qu’est-ce qui protège les données ?","Un select explicite et un type de projection pour tout ce qui sort ; pas d’e-mail dans les données publiques."],["Comment éviter les erreurs d’hydratation ?","Le serveur fournit les valeurs que le client ne connaît pas encore (contexte, cookie)."],["Le site est-il une application monopage ?","Non : le premier accès renvoie un HTML complet, rendu par le serveur ; la navigation se fait ensuite dans le navigateur, sans rechargement."]]' />
 
 ## À suivre
 
__PATCH_END__

if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-16.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-16.err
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
Doc : l'application monopage, le rendu de React, le compromis de l'App Router

- Du HTML à React : l'application monopage, aboutissement d'AJAX ; comment React met
  l'écran à jour (rendu, comparaison, validation : le DOM est retouché, pas reconstruit).
- Frontière serveur / client : ni site classique, ni application monopage.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
MSG
echo "✔ commit : $(git log --oneline -1)"