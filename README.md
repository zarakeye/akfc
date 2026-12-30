# AKFC

L'application de l'Association Kung Fu Chambéry, le club dont je suis membre : son site public, l'espace de ses membres et son administration. Elle est en production sur [akfc.fr](https://akfc.fr).

Je l'ai conçue et construite seul, bénévolement, de la base de données au déploiement.

[![La page d'accueil du site : un carrousel de photos des entraînements, puis le logo du club.](https://stephanebazze.fr/projets/akfc-accueil.jpg)](https://stephanebazze.fr/projets/akfc/)

## La découvrir

- **La vidéo (1 min 37) et l'étude de cas** : [stephanebazze.fr/projets/akfc](https://stephanebazze.fr/projets/akfc/). Le besoin, les décisions techniques, le rôle de l'IA, et ce que je ferais autrement.
- **La démo, à manipuler** : [l'ouvrir dans GitHub Codespaces](https://codespaces.new/zarakeye/akfc?devcontainer_path=.devcontainer%2Fdemo%2Fdevcontainer.json). Il faut un compte GitHub, et quelques minutes de préparation la première fois. Les données sont fictives, et des parcours guidés montrent les fonctions une à une.

## Ce qu'elle fait

- **Un site que le club tient à jour lui-même** : disciplines, agenda, stages, actualités, galeries. Les pages se composent bloc par bloc, sans développeur.
- **Un espace membre** : documents partagés, commentaires, sondages, et un espace de travail par groupe.
- **Une médiathèque** qui se manipule comme l'explorateur de fichiers d'un ordinateur : dossiers, glisser-déposer, recadrage, corbeille, versions.
- **Le droit à l'image, vérifié par l'application** : chaque membre choisit où il accepte d'apparaître, et le parent répond pour un mineur. Une galerie publique est bloquée si une personne taguée a refusé.
- **Des droits par groupe**, hérités d'un arbre : on accède à son groupe et à ceux qu'il contient, jamais aux groupes voisins.

## Avec quoi

| | |
|---|---|
| Interface | Next.js 16, React 19, TypeScript, Tailwind CSS 4, React Hook Form, Tiptap |
| Serveur | tRPC 11, Zod 4, Prisma 6, PostgreSQL |
| Fichiers | Stockage compatible S3 : Cloudflare R2 en production, SeaweedFS en local |
| Qualité | Vitest, Playwright, ESLint, GitHub Actions |
| Mise en ligne | Docker, sur un serveur que j'administre |

Les tableaux de l'administration utilisent [@zarakeye/react-table](https://github.com/zarakeye/react-table), une librairie que j'ai publiée sur npm.

## Se repérer dans le code

```
apps/web/              l'application Next.js : pages, composants
packages/backend/      l'API : routeurs tRPC, services, e-mails, stockage
packages/contracts/    les types et les schémas partagés par l'interface et le serveur
packages/finder-core/  le moteur de l'explorateur de fichiers, indépendant du stockage
prisma/                le schéma de la base et ses migrations
e2e/                   les tests de bout en bout
```

Une règle partage le territoire : **`apps/web` affiche, `packages/backend` décide.** L'interface ne parle jamais à la base ; le serveur vérifie les droits et valide chaque donnée.

Le projet est documenté chapitre par chapitre, dans [`apps/web/content/docs/dev`](apps/web/content/docs/dev). Pour commencer : [le parcours express](apps/web/content/docs/dev/parcours-express.mdx).

## La lancer sur sa machine

Il faut Node.js 22, corepack et Docker.

```bash
pnpm install
cp .env.dev.example .env
cp .env.dev.example apps/web/.env.local
pnpm dev:infra      # la base, le stockage et une boîte mail de test
pnpm db:migrate
pnpm db:seed:dev    # des comptes et des données de démonstration
pnpm dev
```

Le site répond sur http://localhost:3000. On s'y connecte avec `admin@akfc.demo` ou `membre@akfc.demo`, mot de passe `sandbox-demo`. En cas de souci, le chapitre [Mise en route](apps/web/content/docs/dev/demarrer/mise-en-route.mdx) détaille chaque étape.

Avant chaque commit, `pnpm check` lance les vérifications du projet, les tests unitaires, les types et le lint. À chaque push, GitHub Actions y ajoute les tests d'intégration, sur une vraie base, et les tests de bout en bout.
