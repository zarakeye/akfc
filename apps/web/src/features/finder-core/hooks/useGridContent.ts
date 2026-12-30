import { trpc } from "#core/trpc/trpcClient.ts";
import type { FinderNode } from "@akfc/contracts/finder/index.ts";

import { useFinderStore } from "#features/finder-core/state/useFinderStore.ts";
import { filterVisibleFiles, nestGroupSpaces } from "#features/finder-core/utils/gridContent.ts";
import { groupNodes, sortNodes } from "#features/finder-core/utils/sortNodes.ts";

/**
 * Ce que montre le panneau central : le contenu du dossier, filtré, trié, puis découpé en groupes.
 * Les trois vues (grille, tableau, liste) lisent le même résultat.
 *
 * Un hook à part, et pas des lignes dans `Finder` : le React Compiler garde en mémoire ce que rend
 * un hook, alors qu'au milieu des effets et des gestionnaires de `Finder` il y renonce, et la liste
 * serait retriée à chaque rendu.
 */
export function useGridContent({
  fileFilter,
  readOnly,
}: {
  fileFilter?: (node: FinderNode) => boolean;
  readOnly: boolean;
}) {
  const folders = useFinderStore((s) => s.folders);
  const files = useFinderStore((s) => s.files);
  const currentPath = useFinderStore((s) => s.currentPath);
  const statusFilter = useFinderStore((s) => s.statusFilter);
  const sort = useFinderStore((s) => s.sort);
  const { data: groupSpaceHierarchy } = trpc.storage.groupSpaceHierarchy.useQuery();

  const visibleFiles = filterVisibleFiles(files, fileFilter, statusFilter);
  // Finder MEMBRE (readOnly) : l'imbrication est déjà faite par son adaptateur. La refaire ici
  // donnerait des doublons.
  const displayFolders = readOnly
    ? folders
    : nestGroupSpaces(folders, groupSpaceHierarchy ?? [], currentPath);
  const sortedItems = sortNodes([...displayFolders, ...visibleFiles], sort);

  return { displayFolders, sortedItems, groups: groupNodes(sortedItems, sort.primary) };
}
