'use client';

import type { FinderNode } from '@akfc/contracts/finder/index.ts';

import { trpc } from '#core/trpc/trpcClient.ts';
import { APP_ROOT } from '@akfc/config/app.ts';

import { useFinderStore } from '#features/finder-core/state/useFinderStore.ts';
import { exclusionsUnder } from '#features/finder-core/utils/selectionNodes.ts';

/** Les statuts qu'on choisit. La corbeille a son propre geste, confirmé (`useNodeActions.deleteNodes`). */
export type ChoosableStatus = 'pending' | 'published';

/**
 * Change le statut d'une sélection : `media.setStatus`, **un UPDATE, pas un déplacement**. Le
 * binaire ne bouge pas, `MediaAsset.status` est la vérité. Un fichier envoie son chemin, un dossier
 * le sien : le backend met à jour tout ce qu'il contient.
 *
 * Si la sélection contient un fichier publié encore affiché par une page ou une galerie, le backend
 * (`assertStatusChangeDoesntUnpublishReferencedAssets`) refuse la sortie de `published` en nommant
 * les contenus. Le refus est exposé via `error`.
 */
export function useStatusChange() {
  const reloadFolderContent = useFinderStore((s) => s.reloadFolderContent);
  const exitMultiSelect = useFinderStore((s) => s.exitMultiSelect);
  const utils = trpc.useUtils();

  const mutation = trpc.media.setStatus.useMutation({
    onSuccess: () => {
      // Le décompte `pending` change : la cloche est dans le cache, un invalidate suffit.
      utils.storage.getAttentionCounts.invalidate();
      reloadFolderContent();
      exitMultiSelect();
    },
  });

  function setStatus(nodes: FinderNode[], status: ChoosableStatus): void {
    mutation.mutate({
      appRoot: APP_ROOT,
      sources: nodes.map((node) => ({ kind: node.type, path: node.path })),
      // Ce qu'on a décoché sous un dossier coché ne change pas de statut.
      excluded: exclusionsUnder(nodes, useFinderStore.getState().selection),
      status,
    });
  }

  return { setStatus, isPending: mutation.isPending, error: mutation.error?.message ?? null };
}
