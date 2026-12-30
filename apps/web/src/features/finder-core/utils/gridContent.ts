import { APP_ROOT } from "@akfc/config/app.ts";
import type { FinderNode } from "@akfc/contracts/finder/index.ts";

import type { StatusFilter } from "#features/finder-core/state/useFinderStore.ts";
import { statusOf } from "#features/finder-core/utils/statusFolders.ts";

/**
 * Ce que montre le panneau central, à partir du contenu brut du dossier. Des fonctions pures : le
 * finder les appelle au rendu, et le React Compiler garde leur résultat.
 */

/** Un espace de groupe et son parent dans l'arbre des groupes (`storage.groupSpaceHierarchy`). */
export type GroupSpace = {
  groupId: string;
  parentGroupId: string | null;
  name: string;
  path: string;
};

/**
 * Le filtre du finder (prop `fileFilter`), puis la lentille de statut.
 *
 * On ne retire QUE des fichiers. Un dossier n'a pas de statut (il contient les deux sortes), et le
 * vider de ses fichiers filtrés ne le rend pas moins navigable.
 *
 * La lentille n'est jamais transmise à `FinderTree`, contrairement à `fileFilter` : l'arbre reste
 * stable quand on en change. Sinon, on ne saurait plus si un dossier a disparu parce qu'il est
 * filtré ou parce qu'il n'existe plus.
 */
export function filterVisibleFiles(
  files: FinderNode[],
  fileFilter: ((node: FinderNode) => boolean) | undefined,
  statusFilter: StatusFilter,
): FinderNode[] {
  const kept = fileFilter ? files.filter(fileFilter) : files;
  if (statusFilter === "all") return kept;
  return kept.filter((file) => statusOf(file) === statusFilter);
}

/**
 * L'imbrication des espaces de groupe, que le stockage range à plat : un sous-espace quitte la
 * racine des espaces et s'affiche dans celui de son groupe parent. L'arbre fait de même de son côté.
 */
export function nestGroupSpaces(
  folders: FinderNode[],
  spaces: GroupSpace[],
  currentPath: string,
): FinderNode[] {
  if (spaces.length === 0) return folders;
  const pathByGroupId = new Map(spaces.map((space) => [space.groupId, space.path]));

  if (currentPath === `${APP_ROOT}/collaborative-group-spaces`) {
    const spaceByPath = new Map(spaces.map((space) => [space.path, space]));
    return folders.filter((folder) => {
      const parentGroupId = spaceByPath.get(folder.path)?.parentGroupId;
      return !parentGroupId || !pathByGroupId.has(parentGroupId);
    });
  }

  const childSpaces = spaces.filter(
    (space) => space.parentGroupId && pathByGroupId.get(space.parentGroupId) === currentPath,
  );
  if (childSpaces.length === 0) return folders;
  return [
    ...folders,
    ...childSpaces.map((space): FinderNode => ({
      id: space.path,
      name: space.name,
      path: space.path,
      type: "folder",
      hasChildren: true,
    })),
  ];
}
