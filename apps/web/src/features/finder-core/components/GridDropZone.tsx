import clsx from "clsx";
import type { ComponentProps } from "react";
import type { FileAdapter } from "@akfc/contracts/finder/index.ts";

import { useFolderDropTarget } from "#features/finder-core/hooks/useFolderDropTarget.ts";

/**
 * Le panneau central, cible de dépôt du dossier qu'il affiche : on y glisse un fichier de l'arbre,
 * sur le fond comme sur les fichiers déjà là. Un dossier de la grille garde sa propre cible.
 *
 * Un composant à part pour que la surbrillance ne redessine que lui, pas tout le `Finder`.
 */
export function GridDropZone({
  folderPath,
  enabled,
  adapter,
  ...divProps
}: Omit<ComponentProps<"div">, "className"> & {
  folderPath: string;
  enabled: boolean;
  adapter: FileAdapter;
}) {
  const { isDragOver, handlers } = useFolderDropTarget(folderPath, { enabled, adapter });

  return (
    <div
      {...divProps}
      {...handlers}
      data-finder-drop-path={folderPath}
      className={clsx(
        "p-4 overflow-auto flex-1",
        isDragOver && "bg-info-muted/40 ring-2 ring-inset ring-ring",
      )}
    />
  );
}
