import { describe, expect, test } from "vitest";

import { outputSide, renameForType } from "./cropOutput";

describe("Le fichier produit par un recadrage", () => {
  test("rend la résolution de la photo, sans l'agrandir ni dépasser le plafond", () => {
    // Photo 4000 × 3000 dans un établi de 500 px : un pixel d'établi vaut 8 pixels de photo.
    const base = { imageWidth: 4000, imageHeight: 3000, workspaceWidth: 500 };
    expect(outputSide({ ...base, gridWidth: 200, gridHeight: 200, zoom: 1 })).toBe(1600);
    // Zoomer resserre le cadre sur la photo : moins de pixels réels.
    expect(outputSide({ ...base, gridWidth: 200, gridHeight: 200, zoom: 2 })).toBe(800);
    // Plafond.
    expect(outputSide({ ...base, gridWidth: 500, gridHeight: 500, zoom: 1 })).toBe(4000);
    expect(outputSide({ ...base, gridWidth: 500, gridHeight: 500, zoom: 1, maxSide: 1024 })).toBe(1024);
  });

  test("le nom suit le format obtenu", () => {
    expect(renameForType("Stage 2026.JPG", "image/webp")).toBe("Stage 2026.webp");
    expect(renameForType("photo.jpeg", "image/avif")).toBe("photo.avif");
    expect(renameForType("scan.png", "image/jpeg")).toBe("scan.jpg");
    expect(renameForType("sans-extension", "image/png")).toBe("sans-extension.png");
  });
});