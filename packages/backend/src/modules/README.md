# `modules/` : un dossier par domaine

Chaque dossier porte un domaine de l'application : `posts`, `galleries`, `imageConsent`, `storage`, `tickets`… Ce qui sert à tous vit à côté, dans `src/` : `trpc/` (le contexte et les procédures), `lib/` (sessions, sécurité), `email/` et `prisma.ts`.

## Dans un module

- **`router.ts`** : les procédures tRPC du domaine. Une procédure contrôle l'accès, valide l'entrée avec Zod, puis agit. Quand le travail est court, il reste là (`posts/`).
- **`*.service.ts`** : la logique métier, dès qu'elle grossit ou qu'elle sert à plusieurs endroits. Le nom du fichier dit ce qu'il fait : `submitTicket.service.ts`, `resolveMoveIntent.service.ts`.
- **`*.test.ts`** et **`*.int.test.ts`** : les tests unitaires, et les tests d'intégration sur une vraie base.

Exemple, le module `auth` :

```
auth/
├── router.ts                  # connexion, déconnexion, mot de passe oublié…
├── getSessionFromRequest.ts   # qui fait cette requête ?
└── services/
```

## Le trajet d'une requête

```
navigateur
  → procédure tRPC : accès, puis validation de l'entrée (Zod)
    → service, si la logique le demande
      → base (Prisma) ou stockage (S3)
  → réponse typée
```

## Les règles

- Les schémas partagés avec l'interface vivent dans `packages/contracts`, pas ici.
- Le contrôle d'accès a lieu ici, toujours. L'écran peut masquer un bouton ; il ne protège rien.
- Un module n'est découpé que quand il en a besoin.

La documentation du projet détaille tout cela, dans `apps/web/content/docs/dev/api`.
