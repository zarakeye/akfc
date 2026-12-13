import { JSX, useEffect, useMemo, useState } from 'react';
import Finder from '#features/finder-core/components/Finder.tsx';
import { Modal } from '#components/ui/Modal.tsx';
import type { FileAdapter, FinderNode } from '@akfc/contracts/finder/index.ts';
import { usePickerCartStore } from '@akfc/finder-core/cart/usePickerCartStore.ts';
import { PickerCart } from '#features/finder-core/components/PickerCart.tsx';
import {
  isPickable,
  isMediaNode,
} from '#features/finder-core/utils/statusFolders.ts';

type Props = {
  open: boolean;
  onClose: () => void;
  /**
   * Reçoit les chemins du panier. S'il échoue (promesse rejetée), le sélecteur affiche
   * le message et reste ouvert, panier compris : rien n'est perdu.
   */
  onSubmit: (selectedPaths: string[]) => void | Promise<void>;
  adapter: FileAdapter;
  /**
   * Chemin racine de l'arbre du finder embarqué dans le picker.
   *
   * Propagé tel quel au composant `<Finder>` pour alimenter sa TreeView.
   * Pour AKFC, c'est typiquement l'`appRoot` du projet (ex: "AKFC").
   */
  rootPath: string;
  /**
   * Filtre des FICHIERS affichés dans le Finder embarqué. Par défaut : médias
   * visuels seulement (images + vidéos), via `isMediaNode`. Surchargeable pour
   * réutiliser le picker dans un autre contexte (audio only, tout, etc.).
   * Les dossiers ne sont jamais filtrés (navigation préservée).
   */
  fileFilter?: (node: FinderNode) => boolean;
  /** Libellé du bouton de validation : le sélecteur sert aux galeries, aux pages, aux fiches… */
  submitLabel?: string;
  /**
   * Pour un champ qui ne prend qu'un média (image d'un résumé, image dans un texte) :
   * en choisir un remplace le précédent, au lieu d'en accumuler que le champ ignorerait.
   */
  single?: boolean;
};

/**
 * MediaPicker
 *
 * Picker média basé sur le Finder complet, en mode PANIER. L'utilisateur
 * pioche des médias en cliquant dessus (dans la grille — et, livraison 2, dans
 * l'arbre) ; chaque clic épingle/retire le média du panier, qui SURVIT à la
 * navigation entre dossiers. On peut donc accumuler des médias de plusieurs
 * dossiers, puis valider l'ensemble.
 *
 * ─── Règle métier : published only ──────────────────────────────────────────
 *
 * Seuls les médias publiés sont épinglables. On filtre à la SOURCE : le clic
 * n'épingle un fichier que s'il est `isPickable` (fichier + published). Un
 * média en attente/corbeille reste visible (pour pouvoir le publier via le
 * Finder), mais cliquer dessus ne l'ajoute pas au panier.
 *
 * ─── Source de vérité ───────────────────────────────────────────────────────
 *
 * Le panier vit dans `usePickerCartStore` (`@akfc/finder-core`), partagé
 * et portable. Ce composant ne fait que le brancher au Finder (pickMode +
 * onPickToggle) et au bandeau (PickerCart). La validation extrait les paths du
 * panier et les passe à `onSubmit`.
 */
export function MediaPicker({
  open,
  onClose,
  onSubmit,
  adapter,
  rootPath,
  fileFilter = isMediaNode,
  submitLabel,
  single = false,
}: Props): JSX.Element {
  const items = usePickerCartStore((s) => s.items);
  const toggleCart = usePickerCartStore((s) => s.toggleCart);
  const removeFromCart = usePickerCartStore((s) => s.removeFromCart);
  const clearCart = usePickerCartStore((s) => s.clearCart);
  const [submitting, setSubmitting] = useState(false);
  const [submitError, setSubmitError] = useState<string | null>(null);

  // Le panier est une ressource de session : on le vide à l'ouverture du
  // picker pour repartir d'une sélection vierge, et à la fermeture pour ne
  // pas laisser de résidu d'une session sur l'autre.
  useEffect(() => {
    if (open) clearCart();
  }, [open, clearCart]);

  // Liste ordonnée des nodes du panier (Map → tableau, ordre d'insertion).
  const cartNodes = useMemo(() => Array.from(items.values()), [items]);
  const cartCount = cartNodes.length;

  // Décision d'épinglage : seuls les FICHIERS publiés sont pickables.
  //
  // On passe le nœud ENTIER. L'ancienne version reconstruisait un objet
  // `{ type: 'file', path: node.path }` — ce qui privait `isPickable` de
  // `meta`, donc de `meta.status`, donc de la seule source fiable du statut.
  // Elle ne pouvait plus que le déduire du chemin, qui ne porte pas le statut.
  function handlePickToggle(node: FinderNode) {
    if (!isPickable(node)) return; // non-publié ou dossier → on n'épingle pas
    // Un seul média : le nouveau remplace l'ancien (le recliquer le retire).
    if (single && !items.has(node.path)) clearCart();
    toggleCart(node);
  }

  async function handleSubmit(): Promise<void> {
    if (cartCount === 0 || submitting) return;

    // `node.path` est la clé de stockage (`MediaAsset.fullPath`) : c'est ce que
    // `media.resolveByPaths`, au bout de `onSubmit`, sait retrouver.
    const paths = cartNodes.map((n) => n.path);
    setSubmitting(true);
    setSubmitError(null);
    try {
      await onSubmit(paths);
    } catch (err) {
      // Le sélecteur reste ouvert, panier compris : on peut corriger ou réessayer.
      setSubmitError(err instanceof Error ? err.message : "L'ajout a échoué.");
      setSubmitting(false);
      return;
    }
    setSubmitting(false);
    clearCart();
    onClose();
  }

  function handleClose() {
    clearCart();
    onClose();
  }

  return (
    <Modal open={open} onClose={handleClose}>
      <div className="p-4 border-b font-medium">Sélectionner des médias</div>

      {/* Règle posée d'emblée : seuls les médias validés sont épinglables. */}
      <div className="px-4 py-2 border-b bg-info-muted text-xs text-info">
        {single ? (
          <>
            Cliquez sur un média <strong>validé</strong> pour le choisir&nbsp;: ce
            champ n&apos;en prend qu&apos;un, un autre clic le remplace.
          </>
        ) : (
          <>
            Cliquez sur un média <strong>validé</strong> pour l&apos;ajouter à la
            sélection. Vous pouvez naviguer entre les dossiers&nbsp;: la sélection
            est conservée.
          </>
        )}{' '}
        Un média en attente ou à la corbeille reste visible mais
        n&apos;est pas sélectionnable tant qu&apos;il n&apos;est pas validé.
      </div>

      <div className="flex-1 overflow-auto">
        <Finder
          adapter={adapter}
          rootPath={rootPath}
          fileFilter={fileFilter}
          pickMode
          isInCart={(path) => items.has(path)}
          onPickToggle={handlePickToggle}
        />
      </div>

      {/* Bandeau panier — vignettes de la sélection, retrait individuel. */}
      <PickerCart nodes={cartNodes} onRemove={removeFromCart} onClear={clearCart} />

      <div className="p-4 border-t flex justify-between items-center">
        <span className="text-sm text-muted-foreground">
          {cartCount} média{cartCount > 1 ? 's' : ''} sélectionné
          {cartCount > 1 ? 's' : ''}
          {submitError && (
            <span className="ml-3 text-destructive" role="alert">
              {submitError}
            </span>
          )}
        </span>

        <div className="flex gap-2">
          <button type="button" onClick={handleClose} className="px-3 py-1 border rounded">
            Annuler
          </button>

          <button
            type="button"
            onClick={() => void handleSubmit()}
            disabled={cartCount === 0 || submitting}
            data-tour="picker.submit"
            className="px-3 py-1 bg-brand text-brand-foreground rounded disabled:opacity-50"
          >
            {submitLabel ?? (single ? 'Choisir ce média' : 'Ajouter la sélection')}
          </button>
        </div>
      </div>
    </Modal>
  );
}