import { expect, test } from "@playwright/test";

import { DISCIPLINES } from "./data.mjs";

/**
 * Un menu de la barre, ouvert d'un clic, se ferme quand on y choisit un lien. Le header reste en
 * place d'une page à l'autre : le menu restait ouvert par-dessus la nouvelle page (useDisclosure.ts).
 */
test.describe("Choisir un lien ferme le menu du header", () => {
  const { name, slug } = DISCIPLINES.publiee;

  test("à la souris", async ({ page }) => {
    await page.goto("/");
    const titre = page.getByRole("button", { name: "Nos disciplines" }).filter({ visible: true });
    await titre.click();
    await page.locator("[data-tour='header.submenu']").getByRole("link", { name }).filter({ visible: true }).click();
    await expect(page).toHaveURL(new RegExp(`/disciplines/${slug}$`));
    await expect(titre).toHaveAttribute("aria-expanded", "false");
  });

  test("au clavier, et le curseur revient au titre", async ({ page }) => {
    await page.goto("/");
    const titre = page.getByRole("button", { name: "Nos disciplines" }).filter({ visible: true });
    await titre.focus();
    await page.keyboard.press("Enter");
    await page.locator("[data-tour='header.submenu']").getByRole("link", { name }).filter({ visible: true }).focus();
    await page.keyboard.press("Enter");
    await expect(page).toHaveURL(new RegExp(`/disciplines/${slug}$`));
    await expect(titre).toHaveAttribute("aria-expanded", "false");
    await expect(titre).toBeFocused();
  });
});
