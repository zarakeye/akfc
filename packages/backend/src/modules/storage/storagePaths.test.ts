import { describe, expect, it } from "vitest";

import { isUnderExcluded } from "./expandSelection";
import { isProtectedEntityFolderPath } from "./protectedEntityFolder";
import { isTrashStoragePath } from "#modules/trash/utils.ts";

/** Les chemins du stockage : ce qui est dans un dossier, ce qui est protégé, ce qui est jeté. */
describe("isUnderExcluded : dans un dossier exclu, ou à côté", () => {
  const excluded = ["AKFC/photos"];

  it("le dossier exclu lui-même, et ce qu'il contient", () => {
    expect(isUnderExcluded("AKFC/photos", excluded)).toBe(true);
    expect(isUnderExcluded("AKFC/photos/stage.jpg", excluded)).toBe(true);
  });

  it("un dossier au nom voisin n'est pas dedans", () => {
    expect(isUnderExcluded("AKFC/photos-2/stage.jpg", excluded)).toBe(false);
  });
});

describe("isProtectedEntityFolderPath : les dossiers que le site gère seul", () => {
  const space = "AKFC/collaborative-group-spaces/tchoy-lee-fut-c" + "a".repeat(24);

  it("le dossier des espaces de groupe et l'espace d'un groupe sont protégés", () => {
    expect(isProtectedEntityFolderPath("AKFC/collaborative-group-spaces")).toBe(true);
    expect(isProtectedEntityFolderPath(space)).toBe(true);
  });

  it("un sous-dossier créé dans l'espace ne l'est pas", () => {
    expect(isProtectedEntityFolderPath(`${space}/comptes-rendus`)).toBe(false);
  });
});

describe("isTrashStoragePath : le stockage caché de la corbeille", () => {
  it("reconnaît un fichier jeté, pas un fichier ordinaire", () => {
    expect(isTrashStoragePath("AKFC", "AKFC/bin/.trash/photo.jpg")).toBe(true);
    expect(isTrashStoragePath("AKFC", "AKFC/bin/photo.jpg")).toBe(false);
  });
});
