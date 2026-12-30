import { APP_ROOT } from "@akfc/config/app.ts";
import type { FinderNode } from "@akfc/contracts/finder/index.ts";
import { describe, expect, it } from "vitest";

import { filterVisibleFiles, nestGroupSpaces, type GroupSpace } from "./gridContent.ts";

const file = (name: string, status: "pending" | "published", kind = "image") =>
  ({ id: name, path: `${APP_ROOT}/courses/${name}`, name, type: "file", meta: { status, kind } }) as FinderNode;

describe("filterVisibleFiles", () => {
  const files = [file("a.jpg", "pending"), file("b.jpg", "published"), file("c.pdf", "published", "document")];
  const onlyImages = (node: FinderNode) => node.meta?.kind === "image";

  it("rend la liste elle-même quand rien ne filtre", () => {
    expect(filterVisibleFiles(files, undefined, "all")).toBe(files);
  });

  it("ne garde que le statut de la lentille", () => {
    expect(filterVisibleFiles(files, undefined, "pending").map((f) => f.name)).toEqual(["a.jpg"]);
    expect(filterVisibleFiles(files, undefined, "published").map((f) => f.name)).toEqual(["b.jpg", "c.pdf"]);
  });

  it("applique le filtre du finder ET la lentille", () => {
    expect(filterVisibleFiles(files, onlyImages, "published").map((f) => f.name)).toEqual(["b.jpg"]);
  });
});

describe("nestGroupSpaces", () => {
  const root = `${APP_ROOT}/collaborative-group-spaces`;
  const space = (groupId: string, parentGroupId: string | null): GroupSpace => ({
    groupId,
    parentGroupId,
    name: `Espace ${groupId}`,
    path: `${root}/${groupId}`,
  });
  const folder = (groupId: string) =>
    ({ id: groupId, path: `${root}/${groupId}`, name: groupId, type: "folder" }) as FinderNode;
  const spaces = [space("parent", null), space("enfant", "parent"), space("perdu", "inconnu")];
  const names = (nodes: FinderNode[]) => nodes.map((node) => node.name);

  it("ne touche à rien sans espace", () => {
    const folders = [folder("parent")];
    expect(nestGroupSpaces(folders, [], root)).toBe(folders);
  });

  it("retire de la racine le sous-espace dont le parent existe, et lui seul", () => {
    const folders = [folder("parent"), folder("enfant"), folder("perdu"), folder("hors-groupe")];
    expect(names(nestGroupSpaces(folders, spaces, root))).toEqual(["parent", "perdu", "hors-groupe"]);
  });

  it("montre le sous-espace dans son parent, après les dossiers réels", () => {
    expect(names(nestGroupSpaces([folder("photos")], spaces, `${root}/parent`))).toEqual([
      "photos",
      "Espace enfant",
    ]);
  });

  it("laisse les autres dossiers tels quels", () => {
    const folders = [folder("photos")];
    expect(nestGroupSpaces(folders, spaces, `${APP_ROOT}/courses`)).toBe(folders);
  });
});
