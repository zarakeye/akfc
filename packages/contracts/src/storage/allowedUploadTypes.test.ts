import { describe, expect, it } from "vitest";

import { uploadTypeError } from "./allowedUploadTypes";

/** Ce qu'un envoi annonce (son nom, son type) doit être cohérent et faire partie des formats permis. */
describe("uploadTypeError : le type d'un fichier envoyé", () => {
  it("accepte une extension en majuscules", () => {
    expect(uploadTypeError("photo.JPG", "image/jpeg")).toBeNull();
  });

  it("refuse un format hors liste, en donnant les formats acceptés", () => {
    expect(uploadTypeError("facture.exe", "application/octet-stream")).toMatch(/^Format non accepté \(\.exe\)\. Formats acceptés : jpg/);
  });

  it("refuse un fichier sans extension", () => {
    expect(uploadTypeError("photo", "image/jpeg")).toMatch(/^Format non accepté\. /);
  });

  it("refuse un contenu qui ne correspond pas à l'extension", () => {
    expect(uploadTypeError("photo.jpg", "application/pdf")).toBe("Le contenu de « photo.jpg » ne correspond pas à son extension .jpg.");
  });

  it("laisse l'extension décider quand le navigateur ne connaît pas le type", () => {
    expect(uploadTypeError("doc.pdf", "application/octet-stream")).toBeNull();
  });

  it("ignore les paramètres du type", () => {
    expect(uploadTypeError("notes.txt", "text/plain; charset=utf-8")).toBeNull();
  });
});
