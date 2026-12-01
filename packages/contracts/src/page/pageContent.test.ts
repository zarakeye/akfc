import { describe, expect, it, vi } from "vitest";

import { avatarUserIdsFromContent, extractMediaIdsFromContent } from "./extractMediaIds";
import { parsePageContentV1 } from "./parseContent";

/**
 * Un contenu de page est lu tel qu'il a été enregistré, peut-être par une version ancienne du site :
 * la lecture ne doit jamais casser une page, ni la vider pour un seul bloc fautif.
 */

let n = 0;
/** Chaque bloc porte un identifiant (`id`), exigé par le contrat. */
const gallery = (...ids: string[]) => ({ id: `b${(n += 1)}`, type: "image-gallery", items: ids.map((mediaId) => ({ mediaId })) });

describe("parsePageContentV1 : lire sans jamais casser", () => {
  vi.spyOn(console, "warn").mockImplementation(() => {});

  it("rien d'enregistré donne une page vide", () => {
    expect(parsePageContentV1(null)).toEqual({ version: 1, blocks: [] });
  });

  it("une autre version donne une page vide", () => {
    expect(parsePageContentV1({ version: 2, blocks: [] })).toEqual({ version: 1, blocks: [] });
  });

  it("un bloc fautif est écarté, les autres restent", () => {
    const out = parsePageContentV1({ version: 1, blocks: [gallery("a"), { id: "x", type: "inconnu" }, gallery("b")] });
    expect(out.blocks).toHaveLength(2);
    expect(extractMediaIdsFromContent(out)).toEqual(["a", "b"]);
  });
});

describe("extractMediaIdsFromContent : les médias qu'une page utilise", () => {
  const content = parsePageContentV1({
    version: 1,
    blocks: [
      gallery("g1", "commun"),
      {
        id: "texte",
        type: "tiptap",
        content: { type: "doc", content: [{ type: "library-image", attrs: { mediaId: "texte1" } }] },
      },
      gallery("commun"),
    ],
  });

  it("trouve ceux des galeries et ceux insérés dans le texte riche", () => {
    expect(extractMediaIdsFromContent(content)).toEqual(expect.arrayContaining(["g1", "commun", "texte1"]));
  });

  it("compte une fois un média présent dans deux blocs", () => {
    expect(extractMediaIdsFromContent(content)).toHaveLength(3);
  });

  it("un avatar n'est pas un média de la bibliothèque", () => {
    const withAvatar = parsePageContentV1({
      version: 1,
      blocks: [{ id: "mt", type: "media-text", media: { kind: "avatar", userId: "u1" }, content: { type: "doc", content: [] } }],
    });
    expect(withAvatar.blocks).toHaveLength(1);
    expect(extractMediaIdsFromContent(withAvatar)).toEqual([]);
    expect(avatarUserIdsFromContent(withAvatar)).toEqual(["u1"]);
  });
});
