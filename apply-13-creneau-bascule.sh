#!/usr/bin/env bash
# apply-13-creneau-bascule.sh
# Étape 2 du passage « début + durée » : la bascule.
#
# Cours, séances de stage et séances d'évènement stockent désormais leur heure de début (HHMM) et
# leur durée en minutes ; l'heure de fin n'est plus stockée, elle se calcule (endTimeOf).
#   - base : migration qui convertit les lignes existantes (durée = fin - début), puis supprime
#     endTime ; elle s'arrête AVANT toute modification si une ligne a une fin qui ne suit pas son
#     début ;
#   - contrats : les schémas étalent timeSlotFields, une seule règle (« finit avant minuit ») ;
#     endAfterBegin et END_AFTER_BEGIN_MESSAGE disparaissent ;
#   - routeurs : création et modification envoient le créneau entier, plus de relecture en base ;
#   - formulaires : champ « Durée » (DurationInput) ; le formulaire d'un cours affiche la fin calculée ;
#   - pages, pied de page, export agenda, sélecteur de créneaux : la fin passe par endTimeOf ;
#   - doc (domaine, formulaires, tutos admin) et DOMAIN.md.
#
# Prérequis : apply-11 et apply-12 appliqués.
# Après le script : `pnpm prisma migrate deploy` sur ta base locale.
set -euo pipefail
cd "$(git rev-parse --show-toplevel)"

MIG=prisma/migrations/20261224000000_creneau_debut_duree
if [ -d "$MIG" ]; then echo "✔ déjà appliqué"; exit 0; fi
[ -f packages/contracts/src/time/timeSlot.ts ] || { echo "✖ lance d'abord apply-12-creneau-fonctions.sh"; exit 1; }

PATCH="$(mktemp)"
cat > "$PATCH" <<'__PATCH_END__'
diff --git a/apps/web/content/docs/admin/ajouter-des-seances.mdx b/apps/web/content/docs/admin/ajouter-des-seances.mdx
index 23321de..5ab0050 100644
--- a/apps/web/content/docs/admin/ajouter-des-seances.mdx
+++ b/apps/web/content/docs/admin/ajouter-des-seances.mdx
@@ -15,7 +15,7 @@ import { Callout } from "#features/docs/ui/Callout.tsx"
 
 1. Ouvrez sa fiche depuis la liste des stages (ou des évènements), puis cliquez sur **Éditer**.
 2. Sous le formulaire, la section **Séances** : cliquez sur **Ajouter une séance**.
-3. La date (obligatoire), l'heure de début et de fin (la fin après le début), le lieu et les notes.
+3. La date (obligatoire), l'heure de début et la durée (la séance doit se terminer avant minuit), le lieu et les notes.
 4. **Enregistrer la séance**.
 
 Chaque séance s'enregistre dès sa validation, sans le bouton **Enregistrer** du formulaire. Le crayon d'une séance la modifie, la corbeille la supprime. Deux séances ne peuvent pas commencer au même jour à la même heure.
diff --git a/apps/web/content/docs/admin/creer-un-cours.mdx b/apps/web/content/docs/admin/creer-un-cours.mdx
index edc776e..9285395 100644
--- a/apps/web/content/docs/admin/creer-un-cours.mdx
+++ b/apps/web/content/docs/admin/creer-un-cours.mdx
@@ -14,7 +14,7 @@ import { Callout } from "#features/docs/ui/Callout.tsx"
 ## Les étapes
 
 1. Cliquez sur **Créer un cours**.
-2. **Le créneau** : la discipline (obligatoire), le public, le jour, l'heure de début et de fin (la fin après le début), l'instructeur, et les prérequis, un par ligne.
+2. **Le créneau** : la discipline (obligatoire), le public, le jour, l'heure de début et la durée (l'heure de fin s'affiche sous la durée), l'instructeur, et les prérequis, un par ligne.
 3. **Le contenu de la page** du cours, composé avec le constructeur.
 4. Cliquez sur **Créer**.
 
diff --git a/apps/web/content/docs/dev/domaine/ce-que-voit-le-visiteur.mdx b/apps/web/content/docs/dev/domaine/ce-que-voit-le-visiteur.mdx
index 147bc8d..52969c5 100644
--- a/apps/web/content/docs/dev/domaine/ce-que-voit-le-visiteur.mdx
+++ b/apps/web/content/docs/dev/domaine/ce-que-voit-le-visiteur.mdx
@@ -8,11 +8,11 @@ prerequis:
   - dev/front/frontiere-serveur-client
 entities:
   Discipline: [slug, publicationDate, instructorId]
-  Course: [disciplineId, day, beginTime, endTime, instructorId]
+  Course: [disciplineId, day, beginTime, durationMinutes, instructorId]
   Seminar: [slug, publicationDate, disciplineId, primaryAnimatorId]
-  SeminarSession: [date, beginTime, endTime, location]
+  SeminarSession: [date, beginTime, durationMinutes, location]
   Event: [slug, publicationDate, organizerId]
-  EventSession: [date, beginTime, endTime]
+  EventSession: [date, beginTime, durationMinutes]
   EventDiscipline: [eventId, disciplineId]
 stories:
   - title: Un visiteur prépare sa venue à un stage
@@ -206,7 +206,7 @@ La mise en forme est une fonction pure, `buildFooterSchedule` : disciplines par
 
 Trois chapitres ont parcouru le domaine du club : ce qu’il modélise, les conventions qui relient ses entités, et ce qu’en voit le visiteur. Un quatrième, l’évolution qui a ouvert le modèle aux intervenants extérieurs, viendra quand nous saurons écrire et migrer : c’est la partie « Le domaine du club (2) » <Cf vers="dev/domaine/un-modele-qui-s-ouvre" />. La relecture du code pour écrire ces chapitres a relevé plusieurs défauts, corrigés en même temps ; le tableau les réunit tous, y compris celui que raconte la seconde partie.
 
-<DocsTable columnsJson='["Piège", "Ce qui se passait", "La correction", "Chapitre"]' rowsJson='[["Valider une règle multi-champs sur la seule requête", "Modifier seulement l’heure de début pouvait enregistrer un créneau de 19h à 18h", "La règle est vérifiée sur la combinaison finale, relue en base", "2"], ["Comparer une date pure à un instant", "Les séances du jour disparaissaient de l’agenda dès 13h ou 14h", "Comparaison au début du jour, dans le fuseau du club ; date normalisée à midi UTC par le serveur", "2"], ["Oublier les dépendants d’un brouillon", "Créneaux, séances, disciplines liées et nom de discipline d’un brouillon sortaient publiquement", "Filtre par le parent dans l’API et dans les fiches", "2, 3"], ["Appliquer une hiérarchie à moitié", "Un cours sans instructeur attitré s’affichait sans animateur", "Les pages lisent les deux instructeurs ; « — Celui de la discipline — » dans le formulaire", "2"], ["Un vivier incomplet", "Un organisateur ni admin ni instructeur disparaissait du sélecteur", "Les organisateurs font partie du vivier", "1"], ["Un nom affiché comme identité de stockage", "Renommer une discipline ou la catégorie « Cours » changeait de dossier, perdait la protection, bloquait les créneaux", "storageSegment figé à la création ; FolderLabel pour l’affichage", "Domaine (2)"], ["Un repli qui publie l’e-mail", "Un membre sans nom ni pseudo voyait son adresse sur les fiches publiques", "Plus d’e-mail lu ni affiché ; pas de nom plutôt qu’une adresse", "3"], ["Un catch muet", "Une panne de base aurait vidé les horaires sans laisser de trace", "Journalisation avant le repli (pied de page, catégories)", "3"], ["Recopier une règle", "Le schéma HHMM en trois exemplaires, l’affichage des heures et des jours en cinq", "Un schéma dans contracts ; lib/time et lib/format", "2"]]' />
+<DocsTable columnsJson='["Piège", "Ce qui se passait", "La correction", "Chapitre"]' rowsJson='[["Valider une règle multi-champs sur la seule requête", "Modifier seulement l’heure de début pouvait enregistrer un créneau de 19h à 18h", "Le créneau devient un début et une durée : la fin ne peut plus précéder le début", "2"], ["Comparer une date pure à un instant", "Les séances du jour disparaissaient de l’agenda dès 13h ou 14h", "Comparaison au début du jour, dans le fuseau du club ; date normalisée à midi UTC par le serveur", "2"], ["Oublier les dépendants d’un brouillon", "Créneaux, séances, disciplines liées et nom de discipline d’un brouillon sortaient publiquement", "Filtre par le parent dans l’API et dans les fiches", "2, 3"], ["Appliquer une hiérarchie à moitié", "Un cours sans instructeur attitré s’affichait sans animateur", "Les pages lisent les deux instructeurs ; « — Celui de la discipline — » dans le formulaire", "2"], ["Un vivier incomplet", "Un organisateur ni admin ni instructeur disparaissait du sélecteur", "Les organisateurs font partie du vivier", "1"], ["Un nom affiché comme identité de stockage", "Renommer une discipline ou la catégorie « Cours » changeait de dossier, perdait la protection, bloquait les créneaux", "storageSegment figé à la création ; FolderLabel pour l’affichage", "Domaine (2)"], ["Un repli qui publie l’e-mail", "Un membre sans nom ni pseudo voyait son adresse sur les fiches publiques", "Plus d’e-mail lu ni affiché ; pas de nom plutôt qu’une adresse", "3"], ["Un catch muet", "Une panne de base aurait vidé les horaires sans laisser de trace", "Journalisation avant le repli (pied de page, catégories)", "3"], ["Recopier une règle", "Le schéma HHMM en trois exemplaires, l’affichage des heures et des jours en cinq", "Un schéma dans contracts ; lib/time et lib/format", "2"]]' />
 
 ### Ce qui reste à faire
 
diff --git a/apps/web/content/docs/dev/domaine/comprendre-le-domaine.mdx b/apps/web/content/docs/dev/domaine/comprendre-le-domaine.mdx
index 9c17813..ba11b0a 100644
--- a/apps/web/content/docs/dev/domaine/comprendre-le-domaine.mdx
+++ b/apps/web/content/docs/dev/domaine/comprendre-le-domaine.mdx
@@ -11,11 +11,11 @@ entities:
   Discipline: [name, type, slug, publicationDate, familyId, originId, description, summary, summaryMediaId, categoryId, instructorId]
   DisciplineFamily: [name, slug]
   Origin: [name, slug]
-  Course: [disciplineId, audience, day, beginTime, endTime, instructorId]
+  Course: [disciplineId, audience, day, beginTime, durationMinutes, instructorId]
   Seminar: [label, disciplineId, externalDisciplineLabel, publicationDate, primaryAnimatorId]
-  SeminarSession: [seminarId, date, beginTime, endTime, location]
+  SeminarSession: [seminarId, date, beginTime, durationMinutes, location]
   Event: [label, externalDisciplineLabels, publicationDate, organizerId]
-  EventSession: [eventId, date, beginTime, endTime]
+  EventSession: [eventId, date, beginTime, durationMinutes]
   EventDiscipline: [eventId, disciplineId]
   Post: [title, publicationDate, authorId]
 stories:
@@ -56,11 +56,11 @@ schema:
     DisciplineFamily: [id, name, slug, createdAt, updatedAt, disciplines]
     Origin: [id, name, slug, description, createdAt, updatedAt, disciplines]
     Discipline: [id, name, type, slug, publicationDate, familyId, family, school, classification, originId, origin, categoryId, category, instructorId, instructor, createdAt, updatedAt, courses, seminars, eventLinks]
-    Course: [id, disciplineId, discipline, audience, day, beginTime, endTime, instructorId, instructor, requisites, createdAt, updatedAt]
+    Course: [id, disciplineId, discipline, audience, day, beginTime, durationMinutes, instructorId, instructor, requisites, createdAt, updatedAt]
     Seminar: [id, disciplineId, discipline, externalDisciplineLabel, label, audience, preRegistered, primaryAnimatorId, primaryAnimator, animators, publicationDate, createdAt, updatedAt, sessions]
-    SeminarSession: [id, seminarId, seminar, date, beginTime, endTime, location, notes, createdAt, updatedAt]
+    SeminarSession: [id, seminarId, seminar, date, beginTime, durationMinutes, location, notes, createdAt, updatedAt]
     Event: [id, label, audience, externalDisciplineLabels, organizerId, organizer, publicationDate, createdAt, updatedAt, sessions, disciplineLinks]
-    EventSession: [id, eventId, event, date, beginTime, endTime, location, notes, createdAt, updatedAt]
+    EventSession: [id, eventId, event, date, beginTime, durationMinutes, location, notes, createdAt, updatedAt]
     EventDiscipline: [eventId, disciplineId, event, discipline]
     Post: [id, title, authorId, author, publicationDate, createdAt, updatedAt]
     User: [disciplinesAsInstructor, coursesAsInstructor, seminarsAsPrimaryAnimator, seminarsAsAnimator, eventsAsOrganizer, posts]
@@ -101,7 +101,7 @@ Dans le code, un **stage** s’appelle `Seminar`. Le modèle s’appelait `Stage
 **Trois mots que cette partie emprunte à la suite du parcours.** Le domaine se lit dans le schéma, mais ses règles sont appliquées par des pièces que nous n’avons pas encore construites. Il suffit pour l’instant d’en connaître le rôle :
 
 - une **procédure** (`discipline.update`, `course.create`) est une fonction du serveur que le panneau de contrôle appelle par son nom, pour lire ou pour écrire ; un **routeur** (*router*) regroupe les procédures d’une même entité ;
-- un **schéma de validation** (écrit avec la bibliothèque Zod) décrit la forme qu’une donnée doit avoir, et la refuse si elle ne l’a pas ; un `refine` lui ajoute une règle libre, comme « la fin après le début » ;
+- un **schéma de validation** (écrit avec la bibliothèque Zod) décrit la forme qu’une donnée doit avoir, et la refuse si elle ne l’a pas ; un `refine` lui ajoute une règle libre, comme « le créneau se termine avant minuit » ;
 - le **constructeur de pages** (*page builder*) est l’éditeur du panneau de contrôle qui assemble un contenu à partir de blocs : un texte, une galerie, une liste de documents.
 </Callout>
 
@@ -155,7 +155,7 @@ La discipline est l’**art** au sens conceptuel ; le cours est le **créneau**
 
 Un cours n’a pas de date : c’est « le mardi à 18h30, pour les adultes ». Les vacances et les annulations ponctuelles ne font pas partie du modèle, et c’est voulu : elles relèvent d’une actualité ou du bandeau d’annonces, sans toucher à la grille hebdomadaire. Le jour va du lundi au **dimanche** (l’énumération `Day` a sept valeurs, et la colonne « Horaires » du pied de page les trie dans cet ordre).
 
-Les horaires sont des entiers au format HHMM (`1830` pour 18h30), et non des `DateTime`. Une heure de cours n’a ni jour ni fuseau ; un `DateTime` aurait obligé à inventer une date arbitraire et à gérer le changement d’heure. Le chapitre suivant détaille cette convention, ses validations, et ce qu’elle permet <Cf vers="dev/domaine/les-conventions" section="Les heures : le format HHMM" />.
+Un créneau, c’est une heure de début et une durée : l’heure est un entier au format HHMM (`1830` pour 18h30), la durée un nombre de minutes, et l’heure de fin se calcule. Ni l’une ni l’autre n’est un `DateTime`. Une heure de cours n’a ni jour ni fuseau ; un `DateTime` aurait obligé à inventer une date arbitraire et à gérer le changement d’heure. Le chapitre suivant détaille cette convention, ses validations, et ce qu’elle permet <Cf vers="dev/domaine/les-conventions" section="Les heures : le format HHMM" />.
 
 **La contrainte d’unicité** empêche de saisir deux fois le même créneau pour le même public : « Tchoy Lee Fut, adultes, mercredi 18h » et « Tchoy Lee Fut, ados, mercredi 18h » sont deux cours légitimes ; deux fois le premier, non. Elle ne porte que sur l’heure de *début* : deux créneaux qui se chevauchent sans commencer à la même heure restent possibles, et c’est à l’administrateur d’y veiller.
 
diff --git a/apps/web/content/docs/dev/domaine/gerer-le-domaine-depuis-le-panneau-de-controle.mdx b/apps/web/content/docs/dev/domaine/gerer-le-domaine-depuis-le-panneau-de-controle.mdx
index 65e0ed8..5d071ed 100644
--- a/apps/web/content/docs/dev/domaine/gerer-le-domaine-depuis-le-panneau-de-controle.mdx
+++ b/apps/web/content/docs/dev/domaine/gerer-le-domaine-depuis-le-panneau-de-controle.mdx
@@ -52,9 +52,9 @@ La catégorie a servi d’exemple tout au long de la partie « Formulaires » <C
 
 Un stage a une discipline, une origine, un animateur principal. Le formulaire ne demande jamais de taper un identifiant : chaque relation a son **sélecteur partagé** (`DisciplineSelect`, `OriginSelect`, `FamilySelect`, `CategorySelect`, `InstructorSelect`, `AnimatorsMultiSelect`), qui interroge la base et affiche des noms.
 
-Ils vivent dans `features/admin/common/components`, à côté de `TimeInput` (une heure saisie, enregistrée au format HHMM <Cf vers="dev/domaine/les-conventions" section="Les heures : le format HHMM" />).
+Ils vivent dans `features/admin/common/components`, à côté de `TimeInput` (une heure saisie, enregistrée au format HHMM <Cf vers="dev/domaine/les-conventions" section="Les heures : le format HHMM" />) et de `DurationInput` (une durée saisie de la même façon, enregistrée en minutes).
 
-Le formulaire d’un cours, par exemple, ne vérifie lui-même que deux choses : une discipline choisie, et une heure de fin après l’heure de début. Le reste est l’affaire du serveur.
+Le formulaire d’un cours, par exemple, ne vérifie lui-même que deux choses : une discipline choisie, et un créneau qui se termine avant minuit. Le reste est l’affaire du serveur.
 
 ## Un animateur principal, des co-animateurs
 
diff --git a/apps/web/content/docs/dev/domaine/les-conventions.mdx b/apps/web/content/docs/dev/domaine/les-conventions.mdx
index 452d564..1b7ac4e 100644
--- a/apps/web/content/docs/dev/domaine/les-conventions.mdx
+++ b/apps/web/content/docs/dev/domaine/les-conventions.mdx
@@ -1,14 +1,14 @@
 ---
 title: "Les conventions du domaine"
-description: "Ce qui relie les entités entre elles : les listes fermées écrites une seule fois, les heures au format HHMM et la règle « fin après début », la date pure d’une séance, le composite de contenu et ses références de médias, le statut d’un fichier, les deux instructeurs d’un créneau, et la date de publication — avec tout ce qui en dépend."
+description: "Ce qui relie les entités entre elles : les listes fermées écrites une seule fois, les heures au format HHMM et le créneau « début + durée », la date pure d’une séance, le composite de contenu et ses références de médias, le statut d’un fichier, les deux instructeurs d’un créneau, et la date de publication — avec tout ce qui en dépend."
 section: "Le domaine du club (1) : ce que le site montre"
 order: 2
 prerequis:
   - dev/domaine/comprendre-le-domaine
 entities:
-  Course: [beginTime, endTime, instructorId, disciplineId]
-  SeminarSession: [date, beginTime, endTime]
-  EventSession: [date, beginTime, endTime]
+  Course: [beginTime, durationMinutes, instructorId, disciplineId]
+  SeminarSession: [date, beginTime, durationMinutes]
+  EventSession: [date, beginTime, durationMinutes]
   Discipline: [description, summary, summaryMediaId, instructorId, publicationDate]
   Seminar: [description, program, summary, summaryMediaId, publicationDate]
   Event: [content, summary, summaryMediaId, publicationDate]
@@ -52,19 +52,19 @@ Le format HHMM range l’heure dans un entier qui se **lit directement** : les d
   codeJson='"SELECT id, \"beginTime\" FROM \"Course\";\n-- id | beginTime\n-- 1  | 1830      ← 18h30\n-- 2  | 1900      ← 19h00\n-- 3  | 905       ← 9h05"'
 />
 
-L’entier se compare et se trie directement (`905 < 1830`), sans conversion, et c’est ce qui rend la règle « la fin après le début » triviale : une comparaison. Il n’a pas de fuseau : c’est l’heure locale du club, et le chapitre <Chapitre vers="dev/domaine/ce-que-voit-le-visiteur" /> montre comment l’agenda personnel des visiteurs la reçoit quand même dans le bon fuseau.
+L’entier se compare et se trie directement (`905 < 1830`), sans conversion. Il n’a pas de fuseau : c’est l’heure locale du club, et le chapitre <Chapitre vers="dev/domaine/ce-que-voit-le-visiteur" /> montre comment l’agenda personnel des visiteurs la reçoit quand même dans le bon fuseau.
 
 ### Un seul schéma, trois modèles
 
-La validation ne peut pas se contenter de `min(0).max(2359)` : la valeur `1860` (« 18h60 ») passerait. Un `refine` vérifie donc les minutes. Ce schéma était recopié dans trois routeurs (créneaux, séances de stage, séances d’événement) ; il vit désormais une seule fois, dans `packages/contracts`, avec le message de la règle « fin après début » :
+La validation ne peut pas se contenter de `min(0).max(2359)` : la valeur `1860` (« 18h60 ») passerait. Un `refine` vérifie donc les minutes. Ce schéma était recopié dans trois routeurs (créneaux, séances de stage, séances d’événement) ; il vit désormais une seule fois, dans `packages/contracts` :
 
 <CodeExample
   language="ts"
   filepath="packages/contracts/src/time/hhmm.schema.ts"
   filename="hhmm.schema.ts"
   snippetStart="import { z } from"
-  snippetEnd="export const END_AFTER_BEGIN_MESSAGE ="
-  snippetHighlight="17,22"
+  snippetEnd="  });"
+  snippetHighlight="18"
   snippetTitle="Le schéma HHMM, partagé"
   fullFileTitle="Voir le fichier complet"
 />
@@ -84,30 +84,32 @@ Côté formulaire, le composant `TimeInput` présente deux champs, heures et min
 
 La projection inverse, pour l’affichage, est `formatHHMM` (`1830` → « 18h30 »). Elle aussi existait en plusieurs exemplaires — une fonction locale dans la page publique d’un cours, une autre dans sa page d’administration, une troisième dans la table des cours, une quatrième dans `lib/format` — avec les libellés des jours et des publics recopiés à côté (et « Tous âges » dans un fichier, « Tous publics » dans les autres). Tout passe désormais par `lib/time/formatHHMM.ts` et `lib/format`, que `formatTime` réexporte.
 
-### « La fin après le début » porte sur le résultat
+### Un créneau : un début et une durée
 
-À la création, toutes les valeurs sont dans la requête : un `refine` sur l’objet suffit. À la modification, c’est plus subtil. Une requête qui ne change **que** l’heure de début n’envoie pas l’heure de fin : le schéma, qui ne voit que la requête, ne peut pas savoir que la fin enregistrée est à 18h et que le nouveau début est à 19h. Le `refine` de la modification ne vérifiait la règle que si les deux heures étaient fournies, et laissait donc passer un créneau de 19h à 18h.
+Un cours ou une séance n’enregistre pas son heure de fin. Il enregistre son heure de début, au format HHMM, et sa **durée**, en minutes (`durationMinutes` : 90 pour 1h30). La fin se déduit des deux, par une seule fonction, `endTimeOf`, qu’appellent toutes les pages, le pied de page et l’export vers les agendas.
 
-La règle porte sur ce qui sera **enregistré**. Quand une seule des deux heures change, le routeur relit l’autre, et vérifie la combinaison :
+Ce choix a fait disparaître une règle. Tant que l’heure de fin était stockée, il fallait vérifier « la fin après le début », et la vérifier sur le résultat : une modification qui ne changeait que le début devait relire la fin en base. Avec une durée, une fin qui précède le début n’existe plus. Il reste une seule règle, qui porte sur un créneau toujours envoyé en entier : il se termine avant minuit, pour que sa fin reste une heure HHMM valide.
+
+Deux unités cohabitent, chacune à sa place : l’heure de la journée en HHMM, parce qu’elle se lit telle quelle en base ; la durée en minutes, parce qu’on l’additionne. `hhmmToMinutes` et `minutesToHhmm` passent de l’une à l’autre :
 
 <CodeExample
   language="ts"
-  filepath="packages/backend/src/modules/courses/router.ts"
-  filename="router.ts"
-  snippetStart="// ─── Horaires : la règle « fin après début » porte sur le résultat ──"
-  snippetEnd="(fin du bloc)"
-  snippetTitle="course.update : la règle vérifiée sur la combinaison finale"
+  filepath="packages/contracts/src/time/timeSlot.ts"
+  filename="timeSlot.ts"
+  snippetStart="/** Minutes dans une journée. */"
+  snippetEnd="export const ENDS_BEFORE_MIDNIGHT_ISSUE = {"
+  snippetTitle="Un créneau : un début, une durée, une fin calculée"
   fullFileTitle="Voir le fichier complet"
 />
 
-Les routeurs des séances font la même chose. Une règle qui porte sur plusieurs champs se vérifie sur l’état fusionné, pas sur la seule requête.
+Les trois schémas (cours, séances de stage, séances d’événement) étalent les mêmes champs, `timeSlotFields`, et appliquent la même règle, `endsBeforeMidnight`. Côté formulaire, `DurationInput` réutilise `TimeInput` : une durée se saisit comme une heure, en heures et en minutes, et le composant la convertit en minutes. Le formulaire d’un cours affiche sous la durée l’heure de fin qui en résulte.
 
 <Promesse vers="dev/domaine/un-modele-qui-s-ouvre" section="« Au moins un des trois »">
-La règle « au moins un rattachement » des stages suit exactement le même raisonnement, avec trois champs au lieu de deux.
+Une règle qui porte sur plusieurs champs se vérifie sur l’état qui sera enregistré, pas sur la seule requête. La règle « au moins un rattachement » des stages en est l’exemple, avec trois champs.
 </Promesse>
 
 <Callout type="info">
-Le format HHMM est la **convention unique** pour toutes les heures de la journée : `Course.beginTime`, `SeminarSession.beginTime`, `EventSession.beginTime` et leurs `endTime`. Compact, lisible en base sans calcul, triable, validé strictement par un seul schéma. Pas de fuseau : heure locale du club.
+Le format HHMM est la **convention unique** pour toutes les heures de la journée : `Course.beginTime`, `SeminarSession.beginTime`, `EventSession.beginTime`, et les heures de fin que `endTimeOf` calcule. Compact, lisible en base sans calcul, triable, validé strictement par un seul schéma. Pas de fuseau : heure locale du club. Les durées, elles, sont en minutes.
 </Callout>
 
 ## Les jours : une date pure, à midi UTC
@@ -409,7 +411,7 @@ Le type importé de Prisma (`import type { Day } from "@prisma/client"`) et ces
 
 ## Récapitulatif
 
-<DocsTable columnsJson='["Convention", "La règle", "Où elle est garantie"]' rowsJson='[["Listes fermées (public, jour, type, visibilité)", "Valeurs, schéma et libellés écrits une fois, libellés typés par les valeurs", "packages/contracts/src/shared ; optionsOf pour les listes déroulantes"], ["Heures HHMM", "Un entier, minutes < 60, fin après début sur le résultat final", "hhmmSchema (contracts) ; relecture dans les routeurs à la modification"], ["Date d’une séance", "Midi UTC du jour, lue en getUTC* ; « à venir » se compte en jours", "sessionDateSchema ; startOfClubDay"], ["Contenu riche", "PageContentV1, médias par mediaId", "pageContentSchemaV1 ; syncPageMediaReferences dans la transaction"], ["Statut d’un fichier", "Seul un fichier publié est référençable ; un fichier référencé reste publié", "syncPageMediaReferences ; garde de changement de statut ; onDelete Restrict"], ["Instructeurs", "null sur le créneau = celui de la discipline", "Pages du cours (publique et admin) ; libellé du sélecteur"], ["Publication", "null brouillon, futur programmé, passé en ligne ; les dépendants suivent leur parent", "visibleTo dans chaque routeur ; filtres des pages publiques"]]' />
+<DocsTable columnsJson='["Convention", "La règle", "Où elle est garantie"]' rowsJson='[["Listes fermées (public, jour, type, visibilité)", "Valeurs, schéma et libellés écrits une fois, libellés typés par les valeurs", "packages/contracts/src/shared ; optionsOf pour les listes déroulantes"], ["Heures HHMM et créneaux", "Un entier, minutes < 60 ; un créneau = un début et une durée, la fin calculée, avant minuit", "hhmmSchema et timeSlot.ts (contracts) ; endTimeOf partout où la fin s’affiche"], ["Date d’une séance", "Midi UTC du jour, lue en getUTC* ; « à venir » se compte en jours", "sessionDateSchema ; startOfClubDay"], ["Contenu riche", "PageContentV1, médias par mediaId", "pageContentSchemaV1 ; syncPageMediaReferences dans la transaction"], ["Statut d’un fichier", "Seul un fichier publié est référençable ; un fichier référencé reste publié", "syncPageMediaReferences ; garde de changement de statut ; onDelete Restrict"], ["Instructeurs", "null sur le créneau = celui de la discipline", "Pages du cours (publique et admin) ; libellé du sélecteur"], ["Publication", "null brouillon, futur programmé, passé en ligne ; les dépendants suivent leur parent", "visibleTo dans chaque routeur ; filtres des pages publiques"]]' />
 
 ## À suivre
 
diff --git a/apps/web/content/docs/dev/domaine/un-modele-qui-s-ouvre.mdx b/apps/web/content/docs/dev/domaine/un-modele-qui-s-ouvre.mdx
index 02e03bc..017dc43 100644
--- a/apps/web/content/docs/dev/domaine/un-modele-qui-s-ouvre.mdx
+++ b/apps/web/content/docs/dev/domaine/un-modele-qui-s-ouvre.mdx
@@ -156,7 +156,7 @@ L’événement applique la même règle à ses listes : au moins une discipline
   fullFileTitle="Voir le fichier complet"
 />
 
-Ce n’est pas une particularité des stages : c’est la règle générale de toute validation qui porte sur **plusieurs champs**, et la partie « Le domaine du club (1) » l’a appliquée aux horaires <Cf vers="dev/domaine/les-conventions" section="Les heures : le format HHMM" /> (« la fin après le début »). Une règle sur plusieurs champs se vérifie sur l’état qui sera enregistré, pas sur la requête seule.
+Ce n’est pas une particularité des stages : c’est la règle générale de toute validation qui porte sur **plusieurs champs** : elle se vérifie sur l’état qui sera enregistré, pas sur la requête seule. Les horaires ont longtemps posé le même problème (« la fin après le début ») ; il a disparu quand l’heure de fin a laissé place à une durée <Cf vers="dev/domaine/les-conventions" section="Les heures : le format HHMM" />.
 
 <Callout type="tip">
 « Au moins un des trois » est la **règle de cohérence** des rendez-vous qui ne sont plus obligatoirement rattachés à une discipline du club. Elle se vérifie dans le schéma à la création — pour l’événement, un schéma partagé (`hasAttachment`, dans `packages/contracts`) que son formulaire applique aussi avant d’envoyer —, et dans le routeur, après fusion avec l’état en base, à la modification.
diff --git a/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx b/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
index 0fae316..066aa89 100644
--- a/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
+++ b/apps/web/content/docs/dev/formulaires/choisir-son-modele.mdx
@@ -229,7 +229,7 @@ Une procédure existante n’est donc pas une raison de garder un formulaire en
 
 Le formulaire d'un cours contient un constructeur de pages, des sélecteurs de discipline et d'instructeur, deux heures et une liste de prérequis. Ses valeurs ne sont pas toutes des champs texte : le contenu est un document de blocs, un objet qu'un `FormData` ne sait pas transporter. La server action est donc exclue. React Hook Form, lui, ne l'est pas : il tient les valeurs, valide avec le schéma partagé, et laisse le composant envoyer l'objet à une procédure tRPC.
 
-**Les règles, écrites une fois.** Le schéma vit dans `packages/contracts`, lu par le navigateur et par le serveur. Le formulaire et l'entrée de la procédure partagent les mêmes champs et la même règle « la fin suit le début » ; ils ne diffèrent que par les prérequis, saisis en texte (une ligne par prérequis) et reçus en tableau.
+**Les règles, écrites une fois.** Le schéma vit dans `packages/contracts`, lu par le navigateur et par le serveur. Le formulaire et l'entrée de la procédure partagent les mêmes champs et la même règle « le créneau se termine avant minuit » ; ils ne diffèrent que par les prérequis, saisis en texte (une ligne par prérequis) et reçus en tableau.
 
 <CodeExample
   language="ts"
diff --git a/apps/web/src/app/(admin)/dashboard/courses/[id]/page.tsx b/apps/web/src/app/(admin)/dashboard/courses/[id]/page.tsx
index 9e88653..b0dc5d4 100644
--- a/apps/web/src/app/(admin)/dashboard/courses/[id]/page.tsx
+++ b/apps/web/src/app/(admin)/dashboard/courses/[id]/page.tsx
@@ -4,6 +4,7 @@ import type { JSX } from "react";
 import { prisma } from "@akfc/backend/prisma.ts";
 import { PageRenderer } from "#features/page-builder/PageRenderer.tsx";
 import { parsePageContentV1 } from "@akfc/contracts/page/index.ts";
+import { endTimeOf } from "@akfc/contracts/time/timeSlot.ts";
 import { PresentationShell } from "#features/admin/common/components/PresentationShell.tsx";
 import { AUDIENCE_LABELS, DAY_LABELS, formatTime, formatUserName } from "#lib/format/index.ts";
 
@@ -45,7 +46,7 @@ export default async function CoursePresentationPage({
     >
       <p className="mb-4 text-sm text-muted-foreground">
         {DAY_LABELS[course.day] ?? course.day} • {formatTime(course.beginTime)}–
-        {formatTime(course.endTime)} •{" "}
+        {formatTime(endTimeOf(course))} •{" "}
         {AUDIENCE_LABELS[course.audience] ?? course.audience}
         {instructorName && <> • Animé par {instructorName}</>}
       </p>
diff --git a/apps/web/src/app/(admin)/dashboard/courses/page.tsx b/apps/web/src/app/(admin)/dashboard/courses/page.tsx
index ad561a6..398721d 100644
--- a/apps/web/src/app/(admin)/dashboard/courses/page.tsx
+++ b/apps/web/src/app/(admin)/dashboard/courses/page.tsx
@@ -5,7 +5,8 @@ import Link from "next/link";
 import { Plus } from "lucide-react";
 
 import { trpc } from "#core/trpc/trpcClient.ts";
-import { formatHHMM } from "#lib/time/formatHHMM.ts";
+import { formatDuration, formatHHMM } from "#lib/time/formatHHMM.ts";
+import { endTimeOf } from "@akfc/contracts/time/timeSlot.ts";
 import { AUDIENCE_LABELS, DAY_LABELS } from "#lib/format/index.ts";
 import { DeleteRowButton } from "#features/admin/common/delete/index.ts";
 
@@ -60,7 +61,7 @@ export default function CoursesListPage(): JSX.Element {
                 </span>
                 <span className="text-sm text-muted-foreground">
                   {DAY_LABELS[course.day] ?? course.day} •{" "}
-                  {formatHHMM(course.beginTime)}–{formatHHMM(course.endTime)} •{" "}
+                  {formatHHMM(course.beginTime)}–{formatHHMM(endTimeOf(course))} ({formatDuration(course.durationMinutes)}) •{" "}
                   {AUDIENCE_LABELS[course.audience] ?? course.audience}
                 </span>
               </Link>
diff --git a/apps/web/src/app/(public)/course/[id]/page.tsx b/apps/web/src/app/(public)/course/[id]/page.tsx
index 7a801fd..844d716 100644
--- a/apps/web/src/app/(public)/course/[id]/page.tsx
+++ b/apps/web/src/app/(public)/course/[id]/page.tsx
@@ -5,6 +5,7 @@ import { prisma } from "@akfc/backend/prisma.ts";
 import { audienceFor, DraftBanner, draftAccess, isLive } from "#features/editorial/editorialGate.tsx";
 import { PageRenderer } from "#features/page-builder/PageRenderer.tsx";
 import { parsePageContentV1 } from "@akfc/contracts/page/index.ts";
+import { endTimeOf } from "@akfc/contracts/time/timeSlot.ts";
 import { DAY_LABELS, formatTime, formatUserName } from "#lib/format/index.ts";
 
 /* ─────────────────────────────────────────────────────────────────────── */
@@ -66,7 +67,7 @@ export default async function PublicCoursePage({
         <h1 className="text-3xl font-bold">{course.discipline.name}</h1>
         <p className="mt-2 text-sm text-muted-foreground">
           {DAY_LABELS[course.day] ?? course.day} •{" "}
-          {formatTime(course.beginTime)}–{formatTime(course.endTime)}
+          {formatTime(course.beginTime)}–{formatTime(endTimeOf(course))}
           {instructorName && <> • Animé par {instructorName}</>}
         </p>
       </header>
diff --git a/apps/web/src/app/(public)/events/[slug]/page.tsx b/apps/web/src/app/(public)/events/[slug]/page.tsx
index 30a323d..906dea8 100644
--- a/apps/web/src/app/(public)/events/[slug]/page.tsx
+++ b/apps/web/src/app/(public)/events/[slug]/page.tsx
@@ -5,6 +5,7 @@ import { prisma } from "@akfc/backend/prisma.ts";
 import { audienceFor, DraftBanner, draftAccess, isLive } from "#features/editorial/editorialGate.tsx";
 import { PageRenderer } from "#features/page-builder/PageRenderer.tsx";
 import { parsePageContentV1 } from "@akfc/contracts/page/index.ts";
+import { endTimeOf } from "@akfc/contracts/time/timeSlot.ts";
 import {
   formatUserName,
   formatTime,
@@ -148,7 +149,7 @@ export default async function PublicEventPage({
                   <span className="font-medium capitalize">
                     {formatSessionDate(s.date)}
                   </span>{" "}
-                  — {formatTime(s.beginTime)}–{formatTime(s.endTime)}
+                  — {formatTime(s.beginTime)}–{formatTime(endTimeOf(s))}
                   {s.location && (
                     <span className="text-muted-foreground">
                       {" "}
diff --git a/apps/web/src/app/(public)/seminars/[slug]/page.tsx b/apps/web/src/app/(public)/seminars/[slug]/page.tsx
index 2fd2c20..9aa827a 100644
--- a/apps/web/src/app/(public)/seminars/[slug]/page.tsx
+++ b/apps/web/src/app/(public)/seminars/[slug]/page.tsx
@@ -5,6 +5,7 @@ import { prisma } from "@akfc/backend/prisma.ts";
 import { audienceFor, DraftBanner, draftAccess, isLive } from "#features/editorial/editorialGate.tsx";
 import { PageRenderer } from "#features/page-builder/PageRenderer.tsx";
 import { parsePageContentV1 } from "@akfc/contracts/page/index.ts";
+import { endTimeOf } from "@akfc/contracts/time/timeSlot.ts";
 import { formatHHMM } from "#lib/time/formatHHMM.ts";
 import { AddToCalendarLinks } from "#features/calendar/AddToCalendarLinks.tsx";
 import {
@@ -239,7 +240,7 @@ export default async function PublicStagePage({
                   </p>
                   <p className="text-sm text-muted-foreground">
                     {formatHHMM(session.beginTime)}–
-                    {formatHHMM(session.endTime)}
+                    {formatHHMM(endTimeOf(session))}
                     {session.location && ` • ${session.location}`}
                   </p>
                   {session.notes && (
@@ -252,7 +253,7 @@ export default async function PublicStagePage({
                       title: stage.label,
                       date: session.date,
                       beginTime: session.beginTime,
-                      endTime: session.endTime,
+                      durationMinutes: session.durationMinutes,
                       location: session.location,
                       description: session.notes,
                     }}
diff --git a/apps/web/src/app/api/calendar/events/[id]/route.ts b/apps/web/src/app/api/calendar/events/[id]/route.ts
index 2a177c2..0318de6 100644
--- a/apps/web/src/app/api/calendar/events/[id]/route.ts
+++ b/apps/web/src/app/api/calendar/events/[id]/route.ts
@@ -39,7 +39,7 @@ export async function GET(
     uid: `akfc-event-${event.id}-session-${s.id}@akfc`,
     date: s.date,
     beginTime: s.beginTime,
-    endTime: s.endTime,
+    durationMinutes: s.durationMinutes,
     summary: event.label,
     location: s.location,
     description: s.notes,
diff --git a/apps/web/src/app/api/calendar/seminars/[id]/route.ts b/apps/web/src/app/api/calendar/seminars/[id]/route.ts
index 76453f8..c50abdc 100644
--- a/apps/web/src/app/api/calendar/seminars/[id]/route.ts
+++ b/apps/web/src/app/api/calendar/seminars/[id]/route.ts
@@ -39,7 +39,7 @@ export async function GET(
     uid: `akfc-stage-${stage.id}-session-${s.id}@akfc`,
     date: s.date,
     beginTime: s.beginTime,
-    endTime: s.endTime,
+    durationMinutes: s.durationMinutes,
     summary: stage.label,
     location: s.location,
     description: s.notes,
diff --git a/apps/web/src/features/admin/common/components/SessionsManager.tsx b/apps/web/src/features/admin/common/components/SessionsManager.tsx
index a4845c6..59c1725 100644
--- a/apps/web/src/features/admin/common/components/SessionsManager.tsx
+++ b/apps/web/src/features/admin/common/components/SessionsManager.tsx
@@ -2,30 +2,34 @@
 
 import { useState } from "react";
 import { Calendar, Pencil, Plus, Trash2, X } from "lucide-react";
+import { z } from "zod";
 
 import {
-  TimeInput,
-} from "#features/admin/common/components/TimeInput.tsx";
-import { formatHHMM } from "#lib/time/formatHHMM.ts";
+  ENDS_BEFORE_MIDNIGHT_ISSUE,
+  endTimeOf,
+  endsBeforeMidnight,
+  timeSlotFields,
+  type TimeSlot,
+} from "@akfc/contracts/time/timeSlot.ts";
+import { DurationInput } from "#features/admin/common/components/DurationInput.tsx";
+import { TimeInput } from "#features/admin/common/components/TimeInput.tsx";
+import { formatDuration, formatHHMM } from "#lib/time/formatHHMM.ts";
 import { useConfirm } from "#components/ui/useConfirm.tsx";
 
 /* ─────────────────────────────────────────────────────────────────────── */
 /*  Types                                                                  */
 /* ─────────────────────────────────────────────────────────────────────── */
 
-export interface SessionItem {
+/** Une séance : son jour et son créneau (`TimeSlot` : début HHMM et durée en minutes). */
+export interface SessionItem extends TimeSlot {
   id: number;
   date: Date;
-  beginTime: number;
-  endTime: number;
   location: string | null;
   notes: string | null;
 }
 
-export interface SessionDraft {
+export interface SessionDraft extends TimeSlot {
   date: Date;
-  beginTime: number;
-  endTime: number;
   location: string | null;
   notes: string | null;
 }
@@ -181,7 +185,7 @@ export function SessionsManager({
                   </p>
                   <p className="text-sm text-muted-foreground">
                     {formatHHMM(session.beginTime)}–
-                    {formatHHMM(session.endTime)}
+                    {formatHHMM(endTimeOf(session))} ({formatDuration(session.durationMinutes)})
                     {session.location && ` • ${session.location}`}
                   </p>
                   {session.notes && (
@@ -221,6 +225,9 @@ export function SessionsManager({
 /*  Sous-composant : form d'une session (create / edit)                    */
 /* ─────────────────────────────────────────────────────────────────────── */
 
+/** Le créneau d'une séance, validé comme le fera le serveur. */
+const timeSlotSchema = z.object(timeSlotFields).refine(endsBeforeMidnight, ENDS_BEFORE_MIDNIGHT_ISSUE);
+
 interface SessionFormProps {
   initial?: SessionItem;
   onSave: (draft: SessionDraft) => Promise<void>;
@@ -234,7 +241,7 @@ function SessionForm({ initial, onSave, onCancel }: SessionFormProps) {
   const [beginTime, setBeginTime] = useState<number>(
     initial?.beginTime ?? 1000,
   );
-  const [endTime, setEndTime] = useState<number>(initial?.endTime ?? 1200);
+  const [durationMinutes, setDurationMinutes] = useState<number>(initial?.durationMinutes ?? 120);
   const [location, setLocation] = useState<string>(initial?.location ?? "");
   const [notes, setNotes] = useState<string>(initial?.notes ?? "");
   const [isSaving, setIsSaving] = useState(false);
@@ -247,8 +254,11 @@ function SessionForm({ initial, onSave, onCancel }: SessionFormProps) {
       setError("La date est obligatoire.");
       return;
     }
-    if (endTime <= beginTime) {
-      setError("L'heure de fin doit être strictement après l'heure de début.");
+    // Les mêmes règles que le serveur (`timeSlot.ts`) : une durée d'au moins une minute, un
+    // créneau qui se termine avant minuit.
+    const slot = timeSlotSchema.safeParse({ beginTime, durationMinutes });
+    if (!slot.success) {
+      setError(slot.error.issues[0].message);
       return;
     }
 
@@ -264,7 +274,7 @@ function SessionForm({ initial, onSave, onCancel }: SessionFormProps) {
       await onSave({
         date,
         beginTime,
-        endTime,
+        durationMinutes,
         location: location.trim() === "" ? null : location.trim(),
         notes: notes.trim() === "" ? null : notes.trim(),
       });
@@ -294,8 +304,8 @@ function SessionForm({ initial, onSave, onCancel }: SessionFormProps) {
         </label>
 
         <label className="flex flex-col gap-1 text-sm">
-          <span className="font-medium">Fin *</span>
-          <TimeInput value={endTime} onChange={setEndTime} />
+          <span className="font-medium">Durée *</span>
+          <DurationInput value={durationMinutes} onChange={setDurationMinutes} />
         </label>
       </div>
 
diff --git a/apps/web/src/features/admin/courses/forms/CourseForm.tsx b/apps/web/src/features/admin/courses/forms/CourseForm.tsx
index c73a03b..ec0627c 100644
--- a/apps/web/src/features/admin/courses/forms/CourseForm.tsx
+++ b/apps/web/src/features/admin/courses/forms/CourseForm.tsx
@@ -1,6 +1,6 @@
 "use client";
 
-import { Controller, useForm } from "react-hook-form";
+import { Controller, useForm, useWatch } from "react-hook-form";
 import { zodResolver } from "@hookform/resolvers/zod";
 import type { Course } from "@prisma/client";
 
@@ -11,8 +11,10 @@ import { APP_ROOT } from "@akfc/config/app.ts";
 import { DisciplineSelect } from "#features/admin/common/components/DisciplineSelect.tsx";
 import { InstructorSelect } from "#features/admin/common/components/InstructorSelect.tsx";
 import { TimeInput } from "#features/admin/common/components/TimeInput.tsx";
+import { DurationInput } from "#features/admin/common/components/DurationInput.tsx";
 import { FormRow } from "#components/ui/FormRow.tsx";
 import { AUDIENCE_LABELS, DAY_LABELS, optionsOf } from "#lib/format/index.ts";
+import { formatHHMM } from "#lib/time/formatHHMM.ts";
 
 import {
   emptyPageContentV1,
@@ -27,6 +29,7 @@ import {
 import { linesFromText, textFromLines } from "@akfc/contracts/shared/lines.ts";
 import { AUDIENCE_VALUES, type AudienceValue } from "@akfc/contracts/shared/audience.ts";
 import { DAY_VALUES, type DayValue } from "@akfc/contracts/shared/weekday.ts";
+import { endTimeOf, endsBeforeMidnight } from "@akfc/contracts/time/timeSlot.ts";
 
 /* ─────────────────────────────────────────────────────────────────────── */
 /*  Types                                                                  */
@@ -56,7 +59,7 @@ function defaultValuesFor(initial?: Course): CourseFormValues {
     audience: initial?.audience ?? "ADULTS",
     day: initial?.day ?? "MONDAY",
     beginTime: initial?.beginTime ?? 1800,
-    endTime: initial?.endTime ?? 1930,
+    durationMinutes: initial?.durationMinutes ?? 90,
     instructorId: initial?.instructorId ?? null,
     requisitesText: textFromLines(initial?.requisites ?? []),
     // Un contenu invalide ou ancien en base devient un contenu vide plutôt que de casser le formulaire.
@@ -107,6 +110,12 @@ export function CourseForm({
   });
   const { errors, isSubmitting } = form.formState;
 
+  // La fin se déduit du créneau : elle s'affiche sous la durée, tant que le créneau finit avant minuit
+  // (sinon, c'est l'erreur de la durée qui s'affiche).
+  const [beginTime, durationMinutes] = useWatch({ control: form.control, name: ["beginTime", "durationMinutes"] });
+  const slot = { beginTime, durationMinutes };
+  const endHint = endsBeforeMidnight(slot) ? `Fin à ${formatHHMM(endTimeOf(slot))}` : undefined;
+
   // N'est appelée que si le schéma est respecté. Une erreur du serveur (doublon, droits…)
   // est rangée dans `errors.root.server` et affichée sous le formulaire.
   const submitValid = async (values: CourseFormValues) => {
@@ -187,10 +196,11 @@ export function CourseForm({
 
         <FormRow
           control={form.control}
-          name="endTime"
-          label="Fin"
+          name="durationMinutes"
+          label="Durée"
+          description={endHint}
           render={(field, a11y) => (
-            <TimeInput {...a11y} value={field.value} onChange={field.onChange} />
+            <DurationInput {...a11y} value={field.value} onChange={field.onChange} />
           )}
         />
 
diff --git a/apps/web/src/features/admin/users/courses/CoursesPicker.tsx b/apps/web/src/features/admin/users/courses/CoursesPicker.tsx
index 4e7e6c2..bc8daa9 100644
--- a/apps/web/src/features/admin/users/courses/CoursesPicker.tsx
+++ b/apps/web/src/features/admin/users/courses/CoursesPicker.tsx
@@ -5,10 +5,11 @@ import type { JSX } from "react";
 import { trpc } from "#core/trpc/trpcClient.ts";
 import { AUDIENCE_LABELS, DAY_LABELS, formatTime } from "#lib/format/index.ts";
 import { isMinorAudience, type EnrollableCourse } from "@akfc/contracts/courses/enrollment.ts";
+import { endTimeOf } from "@akfc/contracts/time/timeSlot.ts";
 
 /** « Tchoy Lee Fut — Jeudi 18h00–19h30 · Ados ». */
 export function courseLabel(c: EnrollableCourse): string {
-  return `${c.disciplineName} — ${DAY_LABELS[c.day]} ${formatTime(c.beginTime)}–${formatTime(c.endTime)} · ${AUDIENCE_LABELS[c.audience]}`;
+  return `${c.disciplineName} — ${DAY_LABELS[c.day]} ${formatTime(c.beginTime)}–${formatTime(endTimeOf(c))} · ${AUDIENCE_LABELS[c.audience]}`;
 }
 
 /**
diff --git a/apps/web/src/features/app-shell/Footer.tsx b/apps/web/src/features/app-shell/Footer.tsx
index 8f234b7..769636e 100644
--- a/apps/web/src/features/app-shell/Footer.tsx
+++ b/apps/web/src/features/app-shell/Footer.tsx
@@ -43,7 +43,7 @@ export default async function Footer(): Promise<JSX.Element> {
         select: {
           day: true,
           beginTime: true,
-          endTime: true,
+          durationMinutes: true,
           audience: true,
           discipline: { select: { id: true, name: true, slug: true } },
         },
diff --git a/apps/web/src/features/app-shell/buildFooterSchedule.ts b/apps/web/src/features/app-shell/buildFooterSchedule.ts
index e159466..6e8bafc 100644
--- a/apps/web/src/features/app-shell/buildFooterSchedule.ts
+++ b/apps/web/src/features/app-shell/buildFooterSchedule.ts
@@ -2,6 +2,7 @@ import { formatHHMMCompact } from "#lib/time/formatHHMM.ts";
 import { AUDIENCE_LABELS, DAY_LABELS } from "#lib/format/index.ts";
 import type { AudienceValue } from "@akfc/contracts/shared/audience.ts";
 import { DAY_VALUES, type DayValue } from "@akfc/contracts/shared/weekday.ts";
+import { endTimeOf, type TimeSlot } from "@akfc/contracts/time/timeSlot.ts";
 
 /**
  * Met en forme les créneaux de cours pour la colonne « Horaires » du footer.
@@ -12,10 +13,8 @@ import { DAY_VALUES, type DayValue } from "@akfc/contracts/shared/weekday.ts";
  * - public visé ajouté SEULEMENT si la discipline a des créneaux pour des publics
  *   différents (sinon des lignes identiques seraient indiscernables).
  */
-export type FooterScheduleRow = {
+export type FooterScheduleRow = TimeSlot & {
   day: DayValue;
-  beginTime: number;
-  endTime: number;
   audience: AudienceValue;
   discipline: { id: number; name: string; slug: string | null };
 };
@@ -46,7 +45,7 @@ export function buildFooterSchedule(rows: FooterScheduleRow[]): FooterScheduleGr
     const days: FooterScheduleGroup["days"] = [];
     for (const r of sorted) {
       const slot =
-        `${formatHHMMCompact(r.beginTime)} – ${formatHHMMCompact(r.endTime)}` +
+        `${formatHHMMCompact(r.beginTime)} – ${formatHHMMCompact(endTimeOf(r))}` +
         (showAudience ? ` (${AUDIENCE_LABELS[r.audience]})` : "");
       const last = days[days.length - 1];
       if (last && last.day === r.day) last.slots += `, ${slot}`;
diff --git a/apps/web/src/lib/calendar/calendar-links.ts b/apps/web/src/lib/calendar/calendar-links.ts
index a7a5570..fba041e 100644
--- a/apps/web/src/lib/calendar/calendar-links.ts
+++ b/apps/web/src/lib/calendar/calendar-links.ts
@@ -1,3 +1,5 @@
+import { endTimeOf, type TimeSlot } from "@akfc/contracts/time/timeSlot.ts";
+
 import { formatLocalICalStamp } from "#lib/calendar/ical.ts";
 
 /**
@@ -24,14 +26,11 @@ import { formatLocalICalStamp } from "#lib/calendar/ical.ts";
 
 const CLUB_TZID = "Europe/Paris";
 
-export interface CalendarEventDetail {
+/** Une séance : son jour, son créneau (`TimeSlot` : début HHMM et durée), sa fiche. */
+export interface CalendarEventDetail extends TimeSlot {
   title: string;
   /** Jour de la session (stocké à midi UTC). */
   date: Date;
-  /** Heure de début au format HHMM. */
-  beginTime: number;
-  /** Heure de fin au format HHMM. */
-  endTime: number;
   location?: string | null;
   description?: string | null;
 }
@@ -43,7 +42,7 @@ export interface CalendarEventDetail {
  */
 export function googleCalendarUrl(event: CalendarEventDetail): string {
   const start = formatLocalICalStamp(event.date, event.beginTime);
-  const end = formatLocalICalStamp(event.date, event.endTime);
+  const end = formatLocalICalStamp(event.date, endTimeOf(event));
 
   const params = new URLSearchParams({
     action: "TEMPLATE",
@@ -68,7 +67,7 @@ export function googleCalendarUrl(event: CalendarEventDetail): string {
  */
 export function outlookCalendarUrl(event: CalendarEventDetail): string {
   const startUtc = parisWallTimeToUTC(event.date, event.beginTime).toISOString();
-  const endUtc = parisWallTimeToUTC(event.date, event.endTime).toISOString();
+  const endUtc = parisWallTimeToUTC(event.date, endTimeOf(event)).toISOString();
 
   const params = new URLSearchParams({
     path: "/calendar/action/compose",
diff --git a/apps/web/src/lib/calendar/ical.ts b/apps/web/src/lib/calendar/ical.ts
index c2f9f32..f120313 100644
--- a/apps/web/src/lib/calendar/ical.ts
+++ b/apps/web/src/lib/calendar/ical.ts
@@ -6,8 +6,9 @@
  * ─── Modèle temporel ────────────────────────────────────────────────
  *
  * Une session AKFC = une **date** (jour pur, stocké à midi UTC pour
- * neutraliser le fuseau) + deux **heures HHMM** (`beginTime`/`endTime`)
- * en **heure locale du club** (Europe/Paris).
+ * neutraliser le fuseau) + un **créneau** : une heure de début HHMM et une
+ * durée en minutes, en **heure locale du club** (Europe/Paris). L'heure de fin
+ * se déduit du créneau (`endTimeOf`).
  *
  * On extrait le jour en UTC (`getUTC*`, cohérent avec le stockage midi
  * UTC), on y colle l'heure HHMM, et on marque le tout `TZID=Europe/Paris`.
@@ -18,17 +19,16 @@
  * `1830` devient `T183000`, conversion directe sans calcul.
  */
 
+import { endTimeOf, type TimeSlot } from "@akfc/contracts/time/timeSlot.ts";
+
 const CLUB_TZID = "Europe/Paris";
 
-export interface ICalEventInput {
+/** Une séance à exporter : son jour, son créneau (`TimeSlot` : début HHMM et durée), sa fiche. */
+export interface ICalEventInput extends TimeSlot {
   /** Identifiant unique et stable de l'événement (UID iCal). */
   uid: string;
   /** Jour de la session (stocké à midi UTC). */
   date: Date;
-  /** Heure de début au format HHMM (1830 = 18h30). */
-  beginTime: number;
-  /** Heure de fin au format HHMM. */
-  endTime: number;
   /** Titre affiché dans l'agenda. */
   summary: string;
   /** Lieu (optionnel). */
@@ -75,7 +75,7 @@ export function buildICalendar(
     lines.push(
       `DTSTART;TZID=${CLUB_TZID}:${formatLocalICalStamp(ev.date, ev.beginTime)}`,
     );
-    lines.push(`DTEND;TZID=${CLUB_TZID}:${formatLocalICalStamp(ev.date, ev.endTime)}`);
+    lines.push(`DTEND;TZID=${CLUB_TZID}:${formatLocalICalStamp(ev.date, endTimeOf(ev))}`);
     lines.push(`SUMMARY:${escapeICalText(ev.summary)}`);
     if (ev.location) {
       lines.push(`LOCATION:${escapeICalText(ev.location)}`);
diff --git a/e2e/data.mjs b/e2e/data.mjs
index 681d813..56d4dff 100644
--- a/e2e/data.mjs
+++ b/e2e/data.mjs
@@ -107,8 +107,8 @@ export const DISCIPLINES = {
  * des 12-16 ans), un pour adultes. Inscriptions aux cours et majorité pré-cochée.
  */
 export const COURSES = /** @type {const} */ ({
-  ados: { day: "THURSDAY", beginTime: 1800, endTime: 1930, audience: "TEENAGERS" },
-  adultes: { day: "TUESDAY", beginTime: 2000, endTime: 2130, audience: "ADULTS" },
+  ados: { day: "THURSDAY", beginTime: 1800, durationMinutes: 90, audience: "TEENAGERS" },
+  adultes: { day: "TUESDAY", beginTime: 2000, durationMinutes: 90, audience: "ADULTS" },
 });
 
 /** Deux familles, rangées à l'inverse de l'alphabet de leurs disciplines. */
diff --git a/packages/backend/src/modules/courses/router.ts b/packages/backend/src/modules/courses/router.ts
index cfdd7c4..5553790 100644
--- a/packages/backend/src/modules/courses/router.ts
+++ b/packages/backend/src/modules/courses/router.ts
@@ -7,14 +7,10 @@ import { isAdmin } from "#trpc/middleware.ts";
 import { syncPageMediaReferences } from "#modules/media/services/syncPageMediaReferences.service.ts";
 
 import { pageContentSchemaV1 } from "@akfc/contracts/page/index.ts";
-import { hhmmSchema, END_AFTER_BEGIN_MESSAGE } from "@akfc/contracts/time/hhmm.schema.ts";
+import { ENDS_BEFORE_MIDNIGHT_ISSUE, endsBeforeMidnight, timeSlotFields } from "@akfc/contracts/time/timeSlot.ts";
 import { audienceSchema } from "@akfc/contracts/shared/audience.ts";
 import { daySchema } from "@akfc/contracts/shared/weekday.ts";
-import {
-  courseInputSchema,
-  END_AFTER_BEGIN_ISSUE,
-  endAfterBegin,
-} from "@akfc/contracts/courses/course.schema.ts";
+import { courseInputSchema } from "@akfc/contracts/courses/course.schema.ts";
 import type { EnrollableCourse } from "@akfc/contracts/courses/enrollment.ts";
 import { assertOwnAvatars } from "#modules/media/services/assertOwnAvatars.service.ts";
 import { assertPublicContentRights } from "#modules/mediaPeople/publicContentRights.service.ts";
@@ -66,8 +62,6 @@ import { assertPublicContentRights } from "#modules/mediaPeople/publicContentRig
 // du panneau de contrôle les applique avant d'envoyer, le serveur ici à la réception.
 const dayEnum = daySchema;
 const audienceEnum = audienceSchema;
-const beginTimeSchema = hhmmSchema;
-const endTimeSchema = hhmmSchema;
 
 
 const updateInput = z
@@ -75,8 +69,9 @@ const updateInput = z
     id: z.number().int().positive(),
     audience: audienceEnum.optional(),
     day: dayEnum.optional(),
-    beginTime: beginTimeSchema.optional(),
-    endTime: endTimeSchema.optional(),
+    // Le créneau est envoyé entier (début et durée) : la règle « finit avant minuit » se vérifie
+    // ici, sans relire la base.
+    ...timeSlotFields,
     instructorId: z.string().trim().min(1).nullable().optional(),
     requisites: z.array(z.string().trim().min(1)).optional(),
     content: pageContentSchemaV1.optional(),
@@ -84,7 +79,7 @@ const updateInput = z
     // Changer de discipline reviendrait à recréer un cours (et à invalider
     // l'éventuelle unicité composée déjà établie).
   })
-  .refine(endAfterBegin, END_AFTER_BEGIN_ISSUE);
+  .refine(endsBeforeMidnight, ENDS_BEFORE_MIDNIGHT_ISSUE);
 
 /**
  * Créneaux visibles par l'appelant : tous pour un administrateur ; sinon ceux dont la discipline
@@ -131,7 +126,7 @@ export const courseRouter = router({
         id: true,
         day: true,
         beginTime: true,
-        endTime: true,
+        durationMinutes: true,
         audience: true,
         instructor: { select: INSTRUCTOR_NAME_SELECT },
         discipline: { select: { name: true, instructor: { select: INSTRUCTOR_NAME_SELECT } } },
@@ -224,7 +219,7 @@ export const courseRouter = router({
               audience: input.audience,
               day: input.day,
               beginTime: input.beginTime,
-              endTime: input.endTime,
+              durationMinutes: input.durationMinutes,
               instructorId: input.instructorId ?? null,
               requisites: input.requisites,
               content: input.content as Prisma.InputJsonValue,
@@ -262,25 +257,6 @@ export const courseRouter = router({
       await assertPublicContentRights(ctx.prisma, input.content);
       const { id, ...rest } = input;
 
-      // ─── Horaires : la règle « fin après début » porte sur le résultat ──
-      //
-      // Le schéma ne la vérifie que si les deux heures sont fournies. Si une seule change, l'autre
-      // est en base : on relit, et l'on vérifie la combinaison qui sera réellement enregistrée.
-      if ((rest.beginTime === undefined) !== (rest.endTime === undefined)) {
-        const current = await ctx.prisma.course.findUnique({
-          where: { id },
-          select: { beginTime: true, endTime: true },
-        });
-        if (!current) {
-          throw new TRPCError({ code: "NOT_FOUND", message: "Créneau introuvable." });
-        }
-        const begin = rest.beginTime ?? current.beginTime;
-        const end = rest.endTime ?? current.endTime;
-        if (end <= begin) {
-          throw new TRPCError({ code: "BAD_REQUEST", message: END_AFTER_BEGIN_MESSAGE });
-        }
-      }
-
       // ─── Validation pré-transaction (instructeur) ──────────────────────
 
       if (rest.instructorId !== undefined && rest.instructorId !== null) {
@@ -305,7 +281,7 @@ export const courseRouter = router({
             audience: rest.audience,
             day: rest.day,
             beginTime: rest.beginTime,
-            endTime: rest.endTime,
+            durationMinutes: rest.durationMinutes,
             instructorId: rest.instructorId,
             requisites: rest.requisites,
             content:
diff --git a/packages/backend/src/modules/eventSessions/router.ts b/packages/backend/src/modules/eventSessions/router.ts
index 42b0255..ac8805f 100644
--- a/packages/backend/src/modules/eventSessions/router.ts
+++ b/packages/backend/src/modules/eventSessions/router.ts
@@ -4,7 +4,7 @@ import { z } from "zod";
 
 import { router, protectedProcedure, publicProcedure } from "#trpc/core.ts";
 import { isAdmin } from "#trpc/middleware.ts";
-import { hhmmSchema, END_AFTER_BEGIN_MESSAGE } from "@akfc/contracts/time/hhmm.schema.ts";
+import { ENDS_BEFORE_MIDNIGHT_ISSUE, endsBeforeMidnight, timeSlotFields } from "@akfc/contracts/time/timeSlot.ts";
 import { sessionDateSchema } from "@akfc/contracts/time/sessionDate.schema.ts";
 
 /**
@@ -16,7 +16,7 @@ import { sessionDateSchema } from "@akfc/contracts/time/sessionDate.schema.ts";
  *
  * Même structure que `seminarSession` :
  *   - unicité `(eventId, date, beginTime)` ;
- *   - `beginTime`/`endTime` au format HHMM (1830 = 18h30), comme les créneaux ;
+ *   - un créneau `beginTime` (HHMM, 1830 = 18h30) + `durationMinutes`, comme les cours ;
  *   - `onDelete: Cascade` côté schéma : supprimer un Event supprime ses séances.
  *
  * Conventions :
@@ -31,46 +31,33 @@ import { sessionDateSchema } from "@akfc/contracts/time/sessionDate.schema.ts";
 /*                           SHARED VALIDATION SCHEMAS                        */
 /* -------------------------------------------------------------------------- */
 
-// Format HHMM (1830 = 18h30) : schéma partagé avec les créneaux, dans packages/contracts.
-const beginTimeSchema = hhmmSchema;
-const endTimeSchema = hhmmSchema;
+// Le créneau d'une séance (un début au format HHMM et une durée en minutes) suit les mêmes règles
+// que celui d'un cours : `timeSlot.ts`, dans packages/contracts. Il est toujours envoyé entier,
+// à la création comme à la modification, si bien que la règle « finit avant minuit » se vérifie
+// sans relire la base.
 
 const createInput = z
   .object({
     eventId: z.number().int().positive(),
     date: sessionDateSchema, // jour pur, ramené à midi UTC
-    beginTime: beginTimeSchema,
-    endTime: endTimeSchema,
+    ...timeSlotFields,
     location: z.string().trim().min(1).max(255).nullable().optional(),
     notes: z.string().trim().min(1).max(2000).nullable().optional(),
   })
-  .refine((data) => data.endTime > data.beginTime, {
-    message: END_AFTER_BEGIN_MESSAGE,
-    path: ["endTime"],
-  });
+  .refine(endsBeforeMidnight, ENDS_BEFORE_MIDNIGHT_ISSUE);
 
 const updateInput = z
   .object({
     id: z.number().int().positive(),
     date: sessionDateSchema.optional(),
-    beginTime: beginTimeSchema.optional(),
-    endTime: endTimeSchema.optional(),
+    ...timeSlotFields,
     location: z.string().trim().min(1).max(255).nullable().optional(),
     notes: z.string().trim().min(1).max(2000).nullable().optional(),
     // Note : `eventId` volontairement absent — non modifiable.
     // Une session orpheline n'a pas de sens ; pour changer d'event, on
     // supprime et on recrée.
   })
-  .refine(
-    (data) =>
-      data.beginTime === undefined ||
-      data.endTime === undefined ||
-      data.endTime > data.beginTime,
-    {
-      message: END_AFTER_BEGIN_MESSAGE,
-      path: ["endTime"],
-    },
-  );
+  .refine(endsBeforeMidnight, ENDS_BEFORE_MIDNIGHT_ISSUE);
 
 /* -------------------------------------------------------------------------- */
 /*                                  ROUTER                                    */
@@ -121,7 +108,7 @@ export const eventSessionRouter = router({
             eventId: input.eventId,
             date: input.date,
             beginTime: input.beginTime,
-            endTime: input.endTime,
+            durationMinutes: input.durationMinutes,
             location: input.location ?? null,
             notes: input.notes ?? null,
           },
@@ -147,21 +134,6 @@ export const eventSessionRouter = router({
     .mutation(async ({ ctx, input }) => {
       const { id, ...rest } = input;
 
-      // « Fin après début » porte sur le résultat : si une seule des deux heures change, l'autre est
-      // en base, et c'est la combinaison enregistrée qu'il faut vérifier.
-      if ((rest.beginTime === undefined) !== (rest.endTime === undefined)) {
-        const current = await ctx.prisma.eventSession.findUnique({
-          where: { id },
-          select: { beginTime: true, endTime: true },
-        });
-        if (!current) {
-          throw new TRPCError({ code: "NOT_FOUND", message: "Séance introuvable." });
-        }
-        if ((rest.endTime ?? current.endTime) <= (rest.beginTime ?? current.beginTime)) {
-          throw new TRPCError({ code: "BAD_REQUEST", message: END_AFTER_BEGIN_MESSAGE });
-        }
-      }
-
       try {
         return await ctx.prisma.eventSession.update({
           where: { id },
diff --git a/packages/backend/src/modules/seminarSessions/router.ts b/packages/backend/src/modules/seminarSessions/router.ts
index c82a580..0ba7f9a 100644
--- a/packages/backend/src/modules/seminarSessions/router.ts
+++ b/packages/backend/src/modules/seminarSessions/router.ts
@@ -4,7 +4,7 @@ import { z } from "zod";
 
 import { router, protectedProcedure, publicProcedure } from "#trpc/core.ts";
 import { isAdmin } from "#trpc/middleware.ts";
-import { hhmmSchema, END_AFTER_BEGIN_MESSAGE } from "@akfc/contracts/time/hhmm.schema.ts";
+import { ENDS_BEFORE_MIDNIGHT_ISSUE, endsBeforeMidnight, timeSlotFields } from "@akfc/contracts/time/timeSlot.ts";
 import { sessionDateSchema } from "@akfc/contracts/time/sessionDate.schema.ts";
 
 /**
@@ -32,46 +32,33 @@ import { sessionDateSchema } from "@akfc/contracts/time/sessionDate.schema.ts";
 /*                           SHARED VALIDATION SCHEMAS                        */
 /* -------------------------------------------------------------------------- */
 
-// Format HHMM (1830 = 18h30) : schéma partagé avec les créneaux, dans packages/contracts.
-const beginTimeSchema = hhmmSchema;
-const endTimeSchema = hhmmSchema;
+// Le créneau d'une séance (un début au format HHMM et une durée en minutes) suit les mêmes règles
+// que celui d'un cours : `timeSlot.ts`, dans packages/contracts. Il est toujours envoyé entier,
+// à la création comme à la modification, si bien que la règle « finit avant minuit » se vérifie
+// sans relire la base.
 
 const createInput = z
   .object({
     seminarId: z.number().int().positive(),
     date: sessionDateSchema, // jour pur, ramené à midi UTC
-    beginTime: beginTimeSchema,
-    endTime: endTimeSchema,
+    ...timeSlotFields,
     location: z.string().trim().min(1).max(255).nullable().optional(),
     notes: z.string().trim().min(1).max(2000).nullable().optional(),
   })
-  .refine((data) => data.endTime > data.beginTime, {
-    message: END_AFTER_BEGIN_MESSAGE,
-    path: ["endTime"],
-  });
+  .refine(endsBeforeMidnight, ENDS_BEFORE_MIDNIGHT_ISSUE);
 
 const updateInput = z
   .object({
     id: z.number().int().positive(),
     date: sessionDateSchema.optional(),
-    beginTime: beginTimeSchema.optional(),
-    endTime: endTimeSchema.optional(),
+    ...timeSlotFields,
     location: z.string().trim().min(1).max(255).nullable().optional(),
     notes: z.string().trim().min(1).max(2000).nullable().optional(),
     // Note : `seminarId` volontairement absent — non modifiable.
     // Une session orpheline n'a pas de sens ; pour changer de seminar, on
     // supprime et on recrée.
   })
-  .refine(
-    (data) =>
-      data.beginTime === undefined ||
-      data.endTime === undefined ||
-      data.endTime > data.beginTime,
-    {
-      message: END_AFTER_BEGIN_MESSAGE,
-      path: ["endTime"],
-    }
-  );
+  .refine(endsBeforeMidnight, ENDS_BEFORE_MIDNIGHT_ISSUE);
 
 /* -------------------------------------------------------------------------- */
 /*                                  ROUTER                                    */
@@ -122,7 +109,7 @@ export const seminarSessionRouter = router({
             seminarId: input.seminarId,
             date: input.date,
             beginTime: input.beginTime,
-            endTime: input.endTime,
+            durationMinutes: input.durationMinutes,
             location: input.location ?? null,
             notes: input.notes ?? null,
           },
@@ -148,21 +135,6 @@ export const seminarSessionRouter = router({
     .mutation(async ({ ctx, input }) => {
       const { id, ...rest } = input;
 
-      // « Fin après début » porte sur le résultat : si une seule des deux heures change, l'autre est
-      // en base, et c'est la combinaison enregistrée qu'il faut vérifier.
-      if ((rest.beginTime === undefined) !== (rest.endTime === undefined)) {
-        const current = await ctx.prisma.seminarSession.findUnique({
-          where: { id },
-          select: { beginTime: true, endTime: true },
-        });
-        if (!current) {
-          throw new TRPCError({ code: "NOT_FOUND", message: "Séance introuvable." });
-        }
-        if ((rest.endTime ?? current.endTime) <= (rest.beginTime ?? current.beginTime)) {
-          throw new TRPCError({ code: "BAD_REQUEST", message: END_AFTER_BEGIN_MESSAGE });
-        }
-      }
-
       try {
         return await ctx.prisma.seminarSession.update({
           where: { id },
diff --git a/packages/contracts/src/courses/course.schema.test.ts b/packages/contracts/src/courses/course.schema.test.ts
index 83f05ec..d3deea5 100644
--- a/packages/contracts/src/courses/course.schema.test.ts
+++ b/packages/contracts/src/courses/course.schema.test.ts
@@ -1,7 +1,7 @@
 import { describe, expect, it } from "vitest";
 
 import { emptyPageContentV1 } from "#page/index.ts";
-import { END_AFTER_BEGIN_MESSAGE } from "#time/hhmm.schema.ts";
+import { ENDS_BEFORE_MIDNIGHT_MESSAGE } from "#time/timeSlot.ts";
 import { courseFormSchema, courseInputSchema } from "./course.schema.ts";
 
 /**
@@ -13,7 +13,7 @@ const valid = {
   audience: "ADULTS",
   day: "THURSDAY",
   beginTime: 1830,
-  endTime: 2000,
+  durationMinutes: 90,
   instructorId: null,
   content: emptyPageContentV1(),
 } as const;
@@ -33,14 +33,14 @@ describe("courseFormSchema : les valeurs du formulaire", () => {
     expect(r.error!.issues[0].message).toBe("Veuillez sélectionner une discipline.");
   });
 
-  it("refuse une fin avant le début, sous le champ de fin", () => {
-    const r = courseFormSchema.safeParse({ ...valid, beginTime: 2000, endTime: 1830, requisitesText: "" });
-    expect(errorPaths(r)).toEqual(["endTime"]);
-    expect(r.error!.issues[0].message).toBe(END_AFTER_BEGIN_MESSAGE);
+  it("refuse un créneau qui passe minuit, sous le champ de durée", () => {
+    const r = courseFormSchema.safeParse({ ...valid, beginTime: 2300, durationMinutes: 90, requisitesText: "" });
+    expect(errorPaths(r)).toEqual(["durationMinutes"]);
+    expect(r.error!.issues[0].message).toBe(ENDS_BEFORE_MIDNIGHT_MESSAGE);
   });
 
   it("refuse une heure impossible (18h60)", () => {
-    expect(errorPaths(courseFormSchema.safeParse({ ...valid, endTime: 1860, requisitesText: "" }))).toEqual(["endTime"]);
+    expect(errorPaths(courseFormSchema.safeParse({ ...valid, beginTime: 1860, requisitesText: "" }))).toEqual(["beginTime"]);
   });
 });
 
@@ -51,7 +51,7 @@ describe("courseInputSchema : l'entrée du serveur suit les mêmes règles", ()
     expect(r.data!.requisites).toEqual([]);
   });
 
-  it("refuse la même fin avant le début", () => {
-    expect(errorPaths(courseInputSchema.safeParse({ ...valid, beginTime: 2000, endTime: 1830 }))).toEqual(["endTime"]);
+  it("refuse le même créneau qui passe minuit", () => {
+    expect(errorPaths(courseInputSchema.safeParse({ ...valid, beginTime: 2300, durationMinutes: 90 }))).toEqual(["durationMinutes"]);
   });
 });
diff --git a/packages/contracts/src/courses/course.schema.ts b/packages/contracts/src/courses/course.schema.ts
index bca0fd4..bebe4da 100644
--- a/packages/contracts/src/courses/course.schema.ts
+++ b/packages/contracts/src/courses/course.schema.ts
@@ -1,7 +1,7 @@
 import { z } from "zod";
 
 import { pageContentSchemaV1 } from "#page/index.ts";
-import { END_AFTER_BEGIN_MESSAGE, hhmmSchema } from "#time/hhmm.schema.ts";
+import { ENDS_BEFORE_MIDNIGHT_ISSUE, endsBeforeMidnight, timeSlotFields } from "#time/timeSlot.ts";
 import { audienceSchema } from "#shared/audience.ts";
 import { daySchema } from "#shared/weekday.ts";
 
@@ -11,9 +11,10 @@ import { daySchema } from "#shared/weekday.ts";
  *   - le formulaire du panneau de contrôle valide `courseFormSchema` avant d'envoyer, pour
  *     afficher chaque erreur sous son champ.
  *
- * Les deux schémas partagent les mêmes champs (`courseFields`) et la même règle « la fin suit
- * le début ». Ils ne diffèrent que par les prérequis : le formulaire les saisit en texte, une
- * ligne par prérequis (`requisitesText`), le serveur les reçoit en tableau (`requisites`).
+ * Les deux schémas partagent les mêmes champs (`courseFields`) et la même règle : le créneau
+ * (un début et une durée) se termine avant minuit. Ils ne diffèrent que par les prérequis : le
+ * formulaire les saisit en texte, une ligne par prérequis (`requisitesText`), le serveur les reçoit
+ * en tableau (`requisites`).
  * `linesFromText` (`#shared/lines.ts`) fait le passage de l'un à l'autre.
  */
 
@@ -24,36 +25,20 @@ const courseFields = {
   // Les jours et les publics sont partagés avec les stages et les événements (`#shared/…`).
   audience: audienceSchema,
   day: daySchema,
-  beginTime: hhmmSchema,
-  endTime: hhmmSchema,
+  // Un début et une durée : la fin se déduit (`endTimeOf`), elle suit toujours le début.
+  ...timeSlotFields,
   // null = l'instructeur de la discipline.
   instructorId: z.string().trim().min(1).nullable().optional(),
   content: pageContentSchemaV1,
 };
 
-/**
- * Règle « la fin suit le début ».
- *
- * - À la création, les deux heures sont toujours présentes : la fonction les compare.
- * - À la modification, on n'envoie que ce qui change. Si une seule heure est fournie, l'autre est
- *   en base : le schéma ne peut pas comparer. Il renvoie alors `true`, qui veut dire « pas
- *   d'objection », non pas « règle respectée ». La procédure `course.update` prend le relais et relit l'heure manquante
- *   en base et vérifie la combinaison qui sera réellement enregistrée.
- */
-export function endAfterBegin(data: { beginTime?: number; endTime?: number }): boolean {
-  return data.beginTime === undefined || data.endTime === undefined || data.endTime > data.beginTime;
-}
-
-/** L'erreur est rattachée au champ de fin : c'est sous lui que le formulaire l'affiche. */
-export const END_AFTER_BEGIN_ISSUE = { message: END_AFTER_BEGIN_MESSAGE, path: ["endTime"] };
-
 /** Un cours complet, tel que saisi : l'entrée de `course.create`, et ce que la page d'édition envoie à `course.update`. */
 export const courseInputSchema = z
   .object({
     ...courseFields,
     requisites: z.array(z.string().trim().min(1)).default([]),
   })
-  .refine(endAfterBegin, END_AFTER_BEGIN_ISSUE);
+  .refine(endsBeforeMidnight, ENDS_BEFORE_MIDNIGHT_ISSUE);
 
 export type CourseInput = z.infer<typeof courseInputSchema>;
 
@@ -63,6 +48,6 @@ export const courseFormSchema = z
     ...courseFields,
     requisitesText: z.string(),
   })
-  .refine(endAfterBegin, END_AFTER_BEGIN_ISSUE);
+  .refine(endsBeforeMidnight, ENDS_BEFORE_MIDNIGHT_ISSUE);
 
 export type CourseFormValues = z.infer<typeof courseFormSchema>;
diff --git a/packages/contracts/src/courses/enrollment.ts b/packages/contracts/src/courses/enrollment.ts
index 48b8865..8dc38a5 100644
--- a/packages/contracts/src/courses/enrollment.ts
+++ b/packages/contracts/src/courses/enrollment.ts
@@ -1,5 +1,6 @@
 import type { AudienceValue } from "#shared/audience.ts";
 import type { DayValue } from "#shared/weekday.ts";
+import type { TimeSlot } from "#time/timeSlot.ts";
 
 /**
  * Inscription d'un membre à un créneau : ce que le front et le backend partagent.
@@ -15,13 +16,11 @@ export function isMinorAudience(audience: string): boolean {
   return (MINOR_AUDIENCES as readonly string[]).includes(audience);
 }
 
-/** Un créneau tel que le propose la liste d'inscription. */
-export interface EnrollableCourse {
+/** Un créneau tel que le propose la liste d'inscription : son début et sa durée (`TimeSlot`). */
+export interface EnrollableCourse extends TimeSlot {
   id: number;
   disciplineName: string;
   day: DayValue;
-  beginTime: number;
-  endTime: number;
   audience: AudienceValue;
   /** Instructeur effectif : celui du créneau, sinon celui de la discipline. */
   instructorId: string | null;
diff --git a/packages/contracts/src/time/hhmm.schema.ts b/packages/contracts/src/time/hhmm.schema.ts
index fc7afee..1b6141b 100644
--- a/packages/contracts/src/time/hhmm.schema.ts
+++ b/packages/contracts/src/time/hhmm.schema.ts
@@ -7,7 +7,8 @@ import { z } from "zod";
  *
  * `max(2359)` ne suffit pas : 1860 (« 18h60 ») passerait. Le `refine` vérifie les minutes.
  *
- * Utilisé par les créneaux (Course) et les séances (SeminarSession, EventSession).
+ * Utilisé par les créneaux (Course) et les séances (SeminarSession, EventSession), pour l'heure de
+ * début ; la fin se déduit de la durée (`timeSlot.ts`).
  */
 export const hhmmSchema = z
   .number()
@@ -17,6 +18,3 @@ export const hhmmSchema = z
   .refine((v) => v % 100 < 60, {
     message: "Les minutes doivent être comprises entre 00 et 59 (1860 n’est pas une heure valide).",
   });
-
-/** Message commun aux trois routeurs quand la fin ne suit pas le début. */
-export const END_AFTER_BEGIN_MESSAGE = "L’heure de fin doit être postérieure à l’heure de début.";
diff --git a/packages/contracts/src/time/timeSlot.test.ts b/packages/contracts/src/time/timeSlot.test.ts
index 3695d0d..a5a7fee 100644
--- a/packages/contracts/src/time/timeSlot.test.ts
+++ b/packages/contracts/src/time/timeSlot.test.ts
@@ -3,6 +3,7 @@ import { z } from "zod";
 
 import {
   ENDS_BEFORE_MIDNIGHT_ISSUE,
+  ENDS_BEFORE_MIDNIGHT_MESSAGE,
   endTimeOf,
   endsBeforeMidnight,
   hhmmToMinutes,
@@ -58,8 +59,10 @@ describe("timeSlotFields : les champs d'un créneau dans un schéma", () => {
     expect(paths({ beginTime: 1830, durationMinutes: 0 })).toEqual(["durationMinutes"]);
   });
 
-  it("refuse un créneau qui passe minuit, sous la durée", () => {
+  it("refuse un créneau qui passe minuit, sous la durée, avec son message", () => {
     expect(paths({ beginTime: 2300, durationMinutes: 90 })).toEqual(["durationMinutes"]);
+    const r = schema.safeParse({ beginTime: 2300, durationMinutes: 90 });
+    expect(r.error!.issues[0].message).toBe(ENDS_BEFORE_MIDNIGHT_MESSAGE);
   });
 
   it("refuse une heure de début impossible (18h60)", () => {
diff --git a/packages/contracts/src/time/timeSlot.ts b/packages/contracts/src/time/timeSlot.ts
index 6811256..a16e537 100644
--- a/packages/contracts/src/time/timeSlot.ts
+++ b/packages/contracts/src/time/timeSlot.ts
@@ -48,9 +48,16 @@ export function endsBeforeMidnight(slot: TimeSlot): boolean {
   return hhmmToMinutes(slot.beginTime) + slot.durationMinutes < MINUTES_PER_DAY;
 }
 
-/** L'erreur est rattachée à la durée : c'est sous elle que le formulaire l'affiche. */
+export const ENDS_BEFORE_MIDNIGHT_MESSAGE =
+  "Le créneau doit se terminer avant minuit : raccourcissez la durée ou avancez le début.";
+
+/**
+ * L'erreur est rattachée à la durée : c'est sous elle que le formulaire l'affiche.
+ * Le texte passe par `error`, pas par `message` : Zod retire `message` de l'objet qu'on lui donne,
+ * et cet objet est partagé par plusieurs schémas.
+ */
 export const ENDS_BEFORE_MIDNIGHT_ISSUE = {
-  message: "Le créneau doit se terminer avant minuit : raccourcissez la durée ou avancez le début.",
+  error: ENDS_BEFORE_MIDNIGHT_MESSAGE,
   path: ["durationMinutes"],
 };
 
diff --git a/prisma/DOMAIN.md b/prisma/DOMAIN.md
index b336fe2..a83e803 100644
--- a/prisma/DOMAIN.md
+++ b/prisma/DOMAIN.md
@@ -158,7 +158,8 @@ revient chaque semaine.
 * `disciplineId` — la discipline enseignée (NOT NULL)
 * `audience` — le public (`TEENAGERS | ADULTS | ALL_AGES` : ados de 12 à 16 ans, adultes à partir de 17 ans — des mineurs peuvent y être inscrits —, tous publics)
 * `day` — le jour de la semaine (`MONDAY` à `SUNDAY`)
-* `beginTime`, `endTime` — heures au format **HHMM** (cf. conventions
+* `beginTime`, `durationMinutes` — le créneau : heure de début au format
+  **HHMM** et durée en minutes ; l'heure de fin se calcule (cf. conventions
   transverses)
 * `instructorId` (nullable) — instructeur spécifique de ce créneau.
   Voir « Les deux instructeurs » plus bas
@@ -236,7 +237,7 @@ dimanche après-midi.
 
 * `stageId` — rattachement au stage parent (NOT NULL, `onDelete: Cascade`)
 * `date` — la date de la séance
-* `beginTime`, `endTime` — heures au format HHMM
+* `beginTime`, `durationMinutes` — le créneau : début HHMM, durée en minutes
 * `location` (nullable) — adresse libre (« Dojo principal », « Gymnase
   Jean Moulin »)
 * `notes` (nullable) — chaîne libre pour des remarques (par exemple
@@ -322,8 +323,7 @@ Documentés en profondeur ailleurs (sous-chantier 2 pour
 ### Format des heures (HHMM)
 
 Tous les champs « heure de la journée » (`Course.beginTime`,
-`Course.endTime`, `StageSession.beginTime`, `StageSession.endTime`,
-`EventSession.beginTime`, `EventSession.endTime`) sont stockés au format
+`SeminarSession.beginTime`, `EventSession.beginTime`) sont stockés au format
 **HHMM en `Int`** :
 
 * `1830` = 18h30
@@ -351,6 +351,18 @@ l'affichage (« 18h30 »).
 
 Pas de fuseau horaire — toutes les heures sont  **locales au club** .
 
+### Le créneau : un début et une durée
+
+Un cours ou une séance stocke son heure de début (HHMM) et sa **durée en
+minutes** (`durationMinutes`, 90 = 1h30), pas son heure de fin. La fin se
+calcule avec `endTimeOf` (`packages/contracts/src/time/timeSlot.ts`) : une
+seule source, et une fin qui suit toujours le début, par construction.
+
+Seule règle : le créneau se termine avant minuit (`endsBeforeMidnight`), pour
+que sa fin reste une heure HHMM valide. Côté UI, `DurationInput` réutilise
+`TimeInput` (heures et minutes) et convertit en minutes ; `formatDuration`
+affiche une durée (« 1h30 »).
+
 ### Le composite Json (`content`, `description`, `program`)
 
 Six champs Json portent des composites de page éditables au
diff --git a/prisma/migrations/20261224000000_creneau_debut_duree/migration.sql b/prisma/migrations/20261224000000_creneau_debut_duree/migration.sql
new file mode 100644
index 0000000..35c8f42
--- /dev/null
+++ b/prisma/migrations/20261224000000_creneau_debut_duree/migration.sql
@@ -0,0 +1,39 @@
+-- Créneaux : « début + durée » au lieu de « début + fin ».
+--
+-- Pour les cours et les séances (stages, évènements), la durée en minutes remplace l'heure de fin.
+-- Les lignes existantes sont converties : durée = fin - début, en minutes (les heures sont au
+-- format HHMM : 1830 = 18h30). La fin reste donc calculable, rien n'est perdu.
+--
+-- Garde : si une ligne a une fin qui précède ou égale son début, sa durée serait nulle ou négative.
+-- La migration s'arrête alors avant toute modification (elle s'exécute dans une transaction) :
+-- il faut d'abord corriger ces lignes.
+
+DO $$
+BEGIN
+  IF EXISTS (SELECT 1 FROM "Course" WHERE "endTime" <= "beginTime")
+     OR EXISTS (SELECT 1 FROM "SeminarSession" WHERE "endTime" <= "beginTime")
+     OR EXISTS (SELECT 1 FROM "EventSession" WHERE "endTime" <= "beginTime") THEN
+    RAISE EXCEPTION 'Horaires incohérents : au moins un cours ou une séance a une fin qui ne suit pas son début. Corriger ces lignes avant de migrer.';
+  END IF;
+END $$;
+
+-- Cours
+ALTER TABLE "Course" ADD COLUMN "durationMinutes" INTEGER;
+UPDATE "Course"
+  SET "durationMinutes" = ("endTime" / 100 * 60 + "endTime" % 100) - ("beginTime" / 100 * 60 + "beginTime" % 100);
+ALTER TABLE "Course" ALTER COLUMN "durationMinutes" SET NOT NULL;
+ALTER TABLE "Course" DROP COLUMN "endTime";
+
+-- Séances de stage
+ALTER TABLE "SeminarSession" ADD COLUMN "durationMinutes" INTEGER;
+UPDATE "SeminarSession"
+  SET "durationMinutes" = ("endTime" / 100 * 60 + "endTime" % 100) - ("beginTime" / 100 * 60 + "beginTime" % 100);
+ALTER TABLE "SeminarSession" ALTER COLUMN "durationMinutes" SET NOT NULL;
+ALTER TABLE "SeminarSession" DROP COLUMN "endTime";
+
+-- Séances d'évènement
+ALTER TABLE "EventSession" ADD COLUMN "durationMinutes" INTEGER;
+UPDATE "EventSession"
+  SET "durationMinutes" = ("endTime" / 100 * 60 + "endTime" % 100) - ("beginTime" / 100 * 60 + "beginTime" % 100);
+ALTER TABLE "EventSession" ALTER COLUMN "durationMinutes" SET NOT NULL;
+ALTER TABLE "EventSession" DROP COLUMN "endTime";
diff --git a/prisma/schema.prisma b/prisma/schema.prisma
index 06c869f..fd582bb 100755
--- a/prisma/schema.prisma
+++ b/prisma/schema.prisma
@@ -727,9 +727,10 @@ model Course {
   /// du club.
   beginTime Int
 
-  /// Heure de fin au format HHMM, strictement après `beginTime` (vérifié par
-  /// le routeur et le formulaire).
-  endTime Int
+  /// Durée en minutes (90 = 1h30). L'heure de fin n'est pas stockée : elle se
+  /// déduit du début et de la durée (`endTimeOf`, packages/contracts). Le
+  /// créneau se termine le jour même (vérifié par le routeur et le formulaire).
+  durationMinutes Int
 
   /// Instructeur attitré du créneau. null → l'instructeur principal de la
   /// discipline s'applique.
@@ -905,9 +906,10 @@ model SeminarSession {
   /// Heure de début au format HHMM.
   beginTime Int
 
-  /// Heure de fin au format HHMM, strictement après `beginTime` (vérifié par
-  /// le routeur et le formulaire).
-  endTime Int
+  /// Durée en minutes (90 = 1h30). L'heure de fin n'est pas stockée : elle se
+  /// déduit du début et de la durée (`endTimeOf`, packages/contracts). Le
+  /// créneau se termine le jour même (vérifié par le routeur et le formulaire).
+  durationMinutes Int
 
   /// Lieu, en texte libre (ex. « Dojo principal »).
   location String?
@@ -1034,9 +1036,10 @@ model EventSession {
   /// Heure de début au format HHMM.
   beginTime Int
 
-  /// Heure de fin au format HHMM, strictement après `beginTime` (vérifié par
-  /// le routeur et le formulaire).
-  endTime Int
+  /// Durée en minutes (90 = 1h30). L'heure de fin n'est pas stockée : elle se
+  /// déduit du début et de la durée (`endTimeOf`, packages/contracts). Le
+  /// créneau se termine le jour même (vérifié par le routeur et le formulaire).
+  durationMinutes Int
 
   /// Lieu, en texte libre.
   location String?
__PATCH_END__

# Le patch ne s'applique que s'il correspond exactement aux fichiers actuels : sinon, rien ne change.
if ! git apply --check "$PATCH" 2>/tmp/akfc-apply-13.err; then
  echo "✖ le code a changé depuis la préparation du script : rien n'est modifié"
  head -5 /tmp/akfc-apply-13.err
  exit 1
fi

restore() {
  git apply -R "$PATCH" && pnpm docs:procedures >/dev/null || true
  echo "↩ modifications du script retirées (le reste de ton travail est intact)"
}

git apply "$PATCH"
echo "✔ $(git apply --numstat "$PATCH" | wc -l | tr -d ' ') fichiers modifiés"

if [ -n "${AKFC_APPLY_ONLY:-}" ]; then echo "AKFC_APPLY_ONLY : pas de vérification ni de commit"; exit 0; fi

trap 'restore' ERR
pnpm prisma generate >/dev/null
pnpm docs:procedures
pnpm check
trap - ERR

git add -A
git commit -q -F - <<'MSG'
Créneaux : un début et une durée, la fin calculée (cours, séances de stage et d'évènement)

- Base : durationMinutes remplace endTime ; la migration convertit les lignes existantes et
  s'arrête avant toute modification si une fin ne suit pas son début.
- Contrats : timeSlotFields et une seule règle, « le créneau finit avant minuit » ; la règle
  « fin après début » et sa relecture en base disparaissent.
- Formulaires : champ Durée (DurationInput) ; la fin calculée s'affiche sous la durée d'un cours.
- Affichages, pied de page, export agenda : la fin passe par endTimeOf.
- Doc et DOMAIN.md à jour.

Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
Claude-Session: https://claude.ai/code/session_014AwAatLqGUpv9M26hMLAVF
MSG
echo "✔ commit : $(git log --oneline -1)"
echo "→ à faire maintenant : pnpm prisma migrate deploy (base locale)"