import type { Tour } from "../tour.types";

/**
 * La démo — une galerie de bout en bout, sous la garde du droit à l'image : la créer avec les
 * trois photos de « Exercice galerie » (prisma/seed.sandbox.decor.mjs, seedGalerieDecor), voir le
 * tableau du droit à l'image changer selon le public choisi, l'enregistrer ; puis la supprimer.
 *
 * Les trois photos montrent les trois réponses possibles : une personne qui a tout accordé (vert),
 * une qui n'a pas répondu (signalée, jamais bloquante), une qui n'a autorisé que l'espace membres
 * (rouge pour une galerie publique : le serveur refuse d'enregistrer ; verte pour les membres).
 *
 * Un parcours se rejoue : la galerie créée est supprimée au second tuto (son slug resterait pris),
 * et le sélecteur de médias peut s'ouvrir là où on l'a laissé (`skipWhen`).
 */
const NAME = "Stage d'été";
const ROOT = "AKFC";
const FOLDER = "Exercice galerie";
const PHOTOS = ["galerie-1-en-regle", "galerie-2-en-attente", "galerie-3-espace-membres"] as const;
const inFolder = { target: "finder.content", text: PHOTOS[0] };

export const demoGaleriesCreer: Tour = {
  id: "demo.galeries.creer",
  title: "Créer une galerie",
  description: "Choisir trois photos, voir le droit à l'image de chacune selon le public, créer la galerie.",
  audience: "admin",
  routes: [/^\/dashboard\/galleries/],
  startRoute: "/dashboard/galleries",
  doc: "/docs/dev/galeries/une-galerie-une-selection",
  demoOnly: true,
  steps: [
    {
      target: "galleries.list.create",
      title: "Ouvrez le formulaire",
      body: "Une galerie ne contient aucun fichier : elle désigne des photos de la bibliothèque. Cliquez sur « Créer une galerie ».",
      advance: { kind: "click" },
    },
    {
      target: "galleries.form.title",
      title: "Un titre",
      body: "Le nom de la galerie ; son adresse (le slug) se remplit d'après lui.",
      advance: { kind: "input" },
      expect: NAME,
    },
    {
      target: "galleries.form.add-media",
      title: "Ajoutez des photos",
      body: "« Ajouter des médias » ouvre la bibliothèque, en mode panier.",
      advance: { kind: "click" },
    },
    {
      target: "finder.breadcrumb",
      targetText: ROOT,
      title: "Revenez à la racine",
      body: "Le sélecteur s'ouvre là où on l'a laissé. Un clic sur la racine, dans le fil d'Ariane.",
      advance: { kind: "click" },
      optional: true,
      skipWhen: [{ target: "finder.content", text: FOLDER }, inFolder],
    },
    {
      target: "finder.content",
      targetText: FOLDER,
      title: "Le dossier d'exercice",
      body: "Trois photos y attendent, préparées pour la démo. Ouvrez-le.",
      advance: { kind: "click" },
      skipWhen: inFolder,
    },
    ...PHOTOS.map((photo, i) => ({
      target: "finder.content",
      targetText: photo,
      title: i === 0 ? "Choisissez les trois photos" : `Photo ${i + 1}`,
      body: i === 0 ? "Un clic met une photo dans le panier, en bas ; un second l'en retire." : "Celle-ci aussi.",
      advance: { kind: "click" as const },
    })),
    {
      target: "picker.submit",
      title: "Ajoutez-les",
      body: "« Ajouter à la galerie » : les trois photos rejoignent le formulaire.",
      advance: { kind: "click" },
    },
    {
      target: "galleries.form.images",
      title: "Le droit à l'image, photo par photo",
      body: "La galerie est publique. La première photo est en règle : l'instructeur a tout accordé. La deuxième montre Camille, qui n'a pas répondu : elle est signalée, mais reste permise. La troisième montre une personne qui n'a autorisé que l'espace membres : en rouge, elle empêche d'enregistrer.",
      advance: { kind: "next" },
    },
    {
      target: "galleries.form.visibility",
      targetText: "Membres",
      title: "Changez de public",
      body: "Réservez la galerie aux membres connectés.",
      advance: { kind: "click" },
    },
    {
      target: "galleries.form.images",
      title: "Plus de rouge",
      body: "Pour l'espace membres, la troisième photo est autorisée : la voilà en règle. Le tableau suit le public choisi, et le serveur refait le même calcul à l'enregistrement.",
      advance: { kind: "next" },
    },
    {
      target: "galleries.form.create",
      title: "Créez",
      body: "Cette fois, on crée pour de vrai : la démo est faite pour ça.",
      advance: { kind: "click" },
    },
    {
      target: "galleries.detail.meta",
      title: "Galerie créée",
      body: "Sa fiche : réservée aux membres, avec ses trois photos. Un membre connecté la voit dans « Galeries » du site, un visiteur non ; le panneau de la démo vous y mène.",
      advance: { kind: "next" },
    },
  ],
};

export const demoGaleriesSupprimer: Tour = {
  id: "demo.galeries.supprimer",
  title: "Supprimer la galerie",
  description: "Supprimer la galerie de l'exercice : les photos restent dans la bibliothèque.",
  audience: "admin",
  routes: [/^\/dashboard\/galleries/],
  startRoute: "/dashboard/galleries",
  doc: "/docs/dev/galeries/une-galerie-une-selection",
  demoOnly: true,
  steps: [
    {
      target: "galleries.list.table",
      targetText: NAME,
      targetPick: "button[aria-label^='Supprimer']",
      title: "La corbeille de sa ligne",
      body: "Une galerie se supprime depuis la liste.",
      advance: { kind: "click" },
    },
    {
      target: "delete.confirm",
      title: "Confirmez",
      body: "La suppression est définitive ; on la confirme en tapant la phrase. Les photos, elles, restent dans la bibliothèque.",
      advance: { kind: "input" },
      expect: `supprimer ${NAME}`,
    },
    {
      target: "delete.confirm.submit",
      title: "Supprimez",
      body: "« Supprimer définitivement ».",
      advance: { kind: "click" },
    },
    {
      target: "galleries.list.table",
      title: "Partie",
      body: "La galerie a quitté la liste. Les trois photos sont toujours dans « Exercice galerie », prêtes pour un autre essai.",
      advance: { kind: "next" },
    },
  ],
};
