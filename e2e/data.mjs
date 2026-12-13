// @ts-check
/**
 * Les données de test, connues d'avance : `prepare.mjs` les écrit dans la base, les tests les
 * lisent ici. Un identifiant ou un titre ne s'écrit qu'une fois.
 */

/** Mot de passe de tous les comptes de test (au moins 12 caractères, comme l'exige le site). */
export const PASSWORD = "e2e-mot-de-passe";

export const USERS = {
  admin: { id: "e2e-admin", email: "admin@e2e.test", firstName: "Adèle" },
  membreA: { id: "e2e-membre-a", email: "membre-a@e2e.test", firstName: "Bruno" },
  membreB: { id: "e2e-membre-b", email: "membre-b@e2e.test", firstName: "Chloé" },
  limite: { id: "e2e-limite", email: "limite@e2e.test", firstName: "Damien" },
  oubli: { id: "e2e-oubli", email: "oubli@e2e.test", firstName: "Emma" },
  droitImage: { id: "e2e-droit-image", email: "droit-image@e2e.test", firstName: "Fanny" },
  mineur: { id: "e2e-mineur", email: "mineur@e2e.test", firstName: "Gaspard" },
  mineurPages: { id: "e2e-mineur-pages", email: "mineur-pages@e2e.test", firstName: "Lison" },
  // Tags de personnes sur un média : un majeur (formulaire en ligne), un refus saisi par le club,
  // un mineur sans demande à son parent. À eux seuls, pour ne dépendre d'aucun autre fichier de tests.
  tagAccord: { id: "e2e-tag-accord", email: "tag-accord@e2e.test", firstName: "Hugo" },
  tagRefus: { id: "e2e-tag-refus", email: "tag-refus@e2e.test", firstName: "Inès" },
  tagMineur: { id: "e2e-tag-mineur", email: "tag-mineur@e2e.test", firstName: "Jules" },
  // Un membre qui quitte le club : il a commenté, réagi et envoyé un fichier, puis son compte
  // est supprimé. À lui seul, puisque le test le supprime.
  partant: { id: "e2e-partant", email: "partant@e2e.test", firstName: "Kévin" },
  // Majorité non renseignée, passé en majeur par le tri de la liste des utilisateurs. À lui seul.
  majorite: { id: "e2e-majorite", email: "majorite@e2e.test", firstName: "Lucas" },
  // Modifie son profil (pseudo). À lui seul.
  profil: { id: "e2e-profil", email: "profil@e2e.test", firstName: "Maël" },
  // Majorité non renseignée, ajouté au groupe système Bureau (devient majeur). À lui seul.
  bureau: { id: "e2e-bureau", email: "bureau@e2e.test", firstName: "Ysé" },
  // Inscrit mineur, il a eu 18 ans : son parent avait signé, il reconfirme. À lui seul.
  dixHuit: { id: "e2e-dix-huit", email: "dix-huit@e2e.test", firstName: "Noé" },
  // Mineurs qui demandent à leur parent leur date de naissance (corrigée ; date de majeur confirmée).
  // Adresses en « zz- » : la liste des utilisateurs, triée par adresse, garde les autres en page 1.
  mineurDate: { id: "e2e-mineur-date", email: "zz-lou@e2e.test", firstName: "Lou" },
  mineurMajeur: { id: "e2e-mineur-majeur", email: "zz-tom@e2e.test", firstName: "Tom" },
  // Change son mot de passe (ses autres sessions sont fermées). À lui seul.
  motDePasse: { id: "e2e-mot-de-passe", email: "zz-mot-de-passe@e2e.test", firstName: "Oscar" },
  // Essaie de faux mots de passe : la limite des essais doit valoir pour toutes les entrées.
  limiteMdp: { id: "e2e-limite-mdp", email: "zz-limite-mdp@e2e.test", firstName: "Hugo" },
  // Instructeur non administrateur (co-anime le stage) : il envoie des photos dans son espace personnel.
  instructeur: { id: "e2e-instructeur", email: "zz-instructeur@e2e.test", firstName: "Iris" },
};

/** Les deux mineurs de la date de naissance : un nom, un parent (Lou a une date, Tom aucune). */
export const BIRTH_DATE = {
  lastName: "Datier",
  louBirthDate: "2013-02-02T00:00:00.000Z",
  guardianLou: { name: "Inès Datier", email: "zz-parent-lou@e2e.test", relation: "mère" },
  guardianTom: { name: "Paul Datier", email: "zz-parent-tom@e2e.test", relation: "père" },
};

/** Le membre devenu majeur : sa date de naissance (vérifiée) et l'autorisation signée par son parent. */
export const DIX_HUIT = {
  lastName: "Dixhuit",
  birthDate: "2000-03-01T00:00:00.000Z",
  guardian: { name: "Rémi Dixhuit", email: "parent-dix-huit@e2e.test", relation: "père" },
  formKey: "_private/image-consent/e2e-dix-huit/parent.pdf",
};

/** L'actualité publiée que commente le membre partant, et le fichier qu'il a envoyé. */
export const PARTANT_POST = { id: 900001, title: "Actualité du membre partant (e2e)" };
// Une actualité publiée réservée au test des liens dans les commentaires.
export const COMMENT_POST = { id: 900002, title: "Actualité à commenter (e2e)" };
export const PARTANT_MEDIA = { id: "e2e-media-partant", key: "AKFC/e2e/partant.png" };

/** Le média sur lequel on tague des personnes. */
export const TAG_MEDIA = { id: "e2e-media-tags", key: "AKFC/e2e/tags.png" };
export const RANGE_PENDING = { id: "e2e-media-plage", key: "AKFC/e2e/plage-en-attente.png" };
// « Ce dossier, sauf ce sous-dossier, mais cette photo du sous-dossier » : un déplacement garde la structure.
export const MOVE_TREE = {
  folder: "AKFC/common-repository/deplacer-e2e",
  top: "AKFC/common-repository/deplacer-e2e/a.png",
  excluded: "AKFC/common-repository/deplacer-e2e/garde",
  left: "AKFC/common-repository/deplacer-e2e/garde/b.png",
  reselected: "AKFC/common-repository/deplacer-e2e/garde/c.png",
  target: "AKFC/common-repository/arrivee-e2e",
};
/** Le tableau des droits d'une galerie : un média à elle seule, que l'on tague par la modale. */
/** Une galerie PUBLIQUE et son média : un refus d'une personne taguée bloque et masque. */
export const TAG_PUBLIC_GALLERY = { title: "Galerie publique des tags", slug: "e2e-galerie-tags-publique", mediaId: "e2e-media-tags-public", key: "AKFC/e2e/tags-public.png" };
/** Un média pour les contenus du constructeur (une actualité) : tout y est sur le site public. */
export const TAG_PAGE_MEDIA = { id: "e2e-media-tags-page", key: "AKFC/e2e/tags-page.png", post: "Actualité des tags (e2e)" };
export const TAG_GALLERY = { title: "Galerie des tags (e2e)", slug: "e2e-galerie-tags", mediaId: "e2e-media-tags-ui", key: "AKFC/e2e/tags-ui.png" };

/** Le membre « mineur » : son identité et son parent référent, saisis par le club. */
export const MINOR = {
  lastName: "Martin",
  birthDate: "2012-05-04T00:00:00.000Z",
  guardian: { name: "Hélène Martin", email: "parent-mineur@e2e.test", relation: "mère" },
  /** Parent du second mineur (parcours par les pages : un autre compte, pour ne pas croiser l'attente entre deux envois). */
  guardianPages: { name: "Paul Martin", email: "parent-mineur-pages@e2e.test", relation: "père" },
};

export const DISCIPLINES = {
  publiee: { name: "Discipline publiée (e2e)", slug: "e2e-publiee" },
  brouillon: { name: "Discipline en brouillon (e2e)", slug: "e2e-brouillon" },
  // Avant « Discipline publiée » dans l'alphabet, mais dans une famille de rang 2 : la galerie
  // publique la range après (l'ordre du menu, famille d'abord).
  seconde: { name: "Arnis (e2e)", slug: "e2e-arnis" },
};

/**
 * Deux créneaux de la discipline « seconde » : un pour adolescents (le jeudi, comme le Tchoy Lee Fut
 * des 12-16 ans), un pour adultes. Inscriptions aux cours et majorité pré-cochée.
 */
export const COURSES = /** @type {const} */ ({
  ados: { day: "THURSDAY", beginTime: 1800, durationMinutes: 90, audience: "TEENAGERS" },
  adultes: { day: "TUESDAY", beginTime: 2000, durationMinutes: 90, audience: "ADULTS" },
});

/** Deux familles, rangées à l'inverse de l'alphabet de leurs disciplines. */
export const FAMILIES = {
  premiere: { name: "Famille de rang 1 (e2e)", slug: "e2e-famille-1", sortOrder: 1 },
  seconde: { name: "Famille de rang 2 (e2e)", slug: "e2e-famille-2", sortOrder: 2 },
};

/** Un document adressé au seul membre A. */
export const DOCUMENT_A = {
  id: "e2e-doc-a",
  title: "Convocation e2e du membre A",
  key: "AKFC/e2e/convocation-membre-a.pdf",
};

/** Un stage en brouillon, sans séance : ses dates s'ajoutent depuis son édition. */
export const SEMINAR = { label: "Stage e2e", slug: "e2e-stage" };

/** Droits à l'image du membre « droitImage » au départ : accordés depuis le 1er septembre 2026. */
export const CONSENT_SINCE = "2026-09-01T12:00:00.000Z";

/** Le plus petit PDF qu'un navigateur accepte d'afficher. */
export const TINY_PDF = "%PDF-1.4\n1 0 obj<</Type/Catalog/Pages 2 0 R>>endobj\n2 0 obj<</Type/Pages/Kids[]/Count 0>>endobj\ntrailer<</Root 1 0 R>>\n%%EOF\n";

/** Une image PNG d'un pixel, pour les galeries de test. */
export const TINY_PNG_BASE64 =
  "iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mP8z8BQDwAEhQGAhKmMIQAAAABJRU5ErkJggg==";

/** Un dossier jeté, avec un fichier dedans : on ne l'efface qu'en entier (trash.purge). */
export const TRASHED_FOLDER = {
  id: "e2e-corbeille",
  displayName: "dossier-jete-e2e",
  previousPath: "AKFC/common-repository/dossier-jete-e2e",
  storageRoot: "AKFC/bin/.trash/e2e-corbeille/dossier-jete-e2e",
  fileKey: "AKFC/bin/.trash/e2e-corbeille/dossier-jete-e2e/photo.png",
};

/**
 * Un groupe collaboratif (membre A éditeur, membre B lecteur) et un fichier jeté par l'admin dans
 * son espace : n'importe quel éditeur du groupe peut le restaurer, pas un lecteur.
 */
export const ATELIER = { id: "e2egroupeatelier", name: "Atelier e2e", slug: "atelier-e2e" };
/** Un fichier présent dans l'espace « Atelier » : la recherche de « Mes espaces » doit le trouver. */
export const ATELIER_FILE = {
  id: "e2e-media-atelier",
  name: "planning-atelier.png",
  key: "AKFC/collaborative-group-spaces/atelier-e2e-e2egroupeatelier/planning-atelier.png",
};
export const TRASHED_IN_GROUP = {
  id: "e2e-corbeille-groupe",
  displayName: "notes-atelier.png",
  previousPath: "AKFC/collaborative-group-spaces/atelier-e2e-e2egroupeatelier/notes-atelier.png",
  storageRoot: "AKFC/bin/.trash/e2e-corbeille-groupe/notes-atelier.png",
};
