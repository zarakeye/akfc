/**
 * « Se souvenir de mon adresse » : l'adresse de connexion gardée dans le navigateur, pour remplir
 * le champ à la visite suivante. Seulement l'adresse, jamais le mot de passe (le gestionnaire de
 * mots de passe du navigateur s'en charge, s'il le veut), et seulement à la demande du membre :
 * la case est décochée par défaut, car un ordinateur peut être partagé.
 *
 * `localStorage` plutôt qu'un cookie : rien à envoyer au serveur à chaque requête, la valeur ne
 * sert qu'au formulaire. Il peut être indisponible (navigation privée de certains navigateurs,
 * stockage plein, réglages) : chaque accès est protégé, et l'échec se contente d'oublier.
 */
const KEY = "akfc.login.email";

/** Pour useSyncExternalStore : un autre onglet qui retient ou oublie l'adresse. */
export function subscribeRememberedEmail(onChange: () => void): () => void {
  window.addEventListener("storage", onChange);
  return () => window.removeEventListener("storage", onChange);
}

export function readRememberedEmail(): string | null {
  try {
    return window.localStorage.getItem(KEY);
  } catch {
    return null;
  }
}

export function rememberEmail(email: string): void {
  try {
    window.localStorage.setItem(KEY, email);
  } catch {
    // Stockage indisponible : on ne s'en souviendra pas, la connexion n'en souffre pas.
  }
}

export function forgetEmail(): void {
  try {
    window.localStorage.removeItem(KEY);
  } catch {
    // Rien à effacer.
  }
}
