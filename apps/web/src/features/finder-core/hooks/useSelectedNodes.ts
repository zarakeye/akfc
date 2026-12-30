import { useFinderStore } from "#features/finder-core/state/useFinderStore.ts";
import { buildNodePool, resolveSelectedNodes } from "#features/finder-core/utils/selectionNodes.ts";

/**
 * Les éléments sélectionnés, et tous ceux que le finder connaît.
 *
 * Tous, et pas seulement ceux du dossier affiché : la sélection peut contenir des éléments cochés
 * depuis l'arbre ou la recherche (cf. selectionNodes.ts).
 */
export function useSelectedNodes() {
  const folders = useFinderStore((s) => s.folders);
  const files = useFinderStore((s) => s.files);
  const contentCache = useFinderStore((s) => s.contentCache);
  const searchResults = useFinderStore((s) => s.search.results);
  const roots = useFinderStore((s) => s.selection.roots);

  const nodePool = buildNodePool({ folders, files, contentCache, searchResults });
  return { selectedNodes: resolveSelectedNodes(roots, nodePool), allNodes: Array.from(nodePool.values()) };
}
