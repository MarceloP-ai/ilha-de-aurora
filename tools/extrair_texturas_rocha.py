#!/usr/bin/env python3
"""Extrai as texturas da nova rocha da folha do Marcelo
(modelo de duas imagens, 2026-12-13): modelo
384070_31_31np.jpg + texturas 384071_32_edj7.jpg
(864x1152; grade de amostras 242x242 px).

Uso: python3 tools/extrair_texturas_rocha.py <folha_texturas.jpg>
Saida: materiais/texturas/rocha_*.png tileaveis + atlas
rocha_atlas.png (3x2) usado pela malha fundida da rocha
comum (1 superficie/draw call por rocha).
"""
import hashlib
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "materiais", "texturas")
COLS = [(42, 284), (311, 553), (579, 821)]
ROWS = [(86, 328), (359, 601)]
NAMES = [["rocha_face", "rocha_rachada", "rocha_musgo"],
         ["rocha_estratos", "rocha_areia", "rocha_entulho"]]


def tileable(img, feather=36):
    a = np.asarray(img).astype(np.float32)
    h, w, _ = a.shape
    sh = np.roll(np.roll(a, h // 2, 0), w // 2, 1)
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.minimum(np.minimum(xx, w - 1 - xx),
                   np.minimum(yy, h - 1 - yy)).astype(np.float32)
    t = np.clip(d / feather, 0, 1)[..., None]
    t = t * t * (3 - 2 * t)
    return Image.fromarray(np.clip(a * t + sh * (1 - t), 0, 255).astype(np.uint8))


def save(img, name):
    path = os.path.join(OUT, name + ".png")
    img.save(path, optimize=True)
    print(name, img.size, os.path.getsize(path),
          hashlib.md5(open(path, "rb").read()).hexdigest())


def main():
    im = Image.open(sys.argv[1]).convert("RGB")
    tiles = []
    for r in range(2):
        for c in range(3):
            crop = im.crop((COLS[c][0] + 3, ROWS[r][0] + 3,
                            COLS[c][1] - 3, ROWS[r][1] - 3))
            crop = crop.resize((256, 256), Image.LANCZOS).filter(
                ImageFilter.UnsharpMask(2, 60, 2))
            crop = tileable(crop)
            tiles.append(crop)
            save(crop, NAMES[r][c])
    # Atlas 3x2 na mesma ordem das amostras; a malha mapeia
    # cada regiao com margem para os mipmaps nao sangrarem.
    atlas = Image.new("RGB", (768, 512))
    for i, tile in enumerate(tiles):
        atlas.paste(tile, ((i % 3) * 256, (i // 3) * 256))
    save(atlas, "rocha_atlas")
    # Paleta amostrada dos swatches da folha.
    sw = [(116, 985), (205, 985), (294, 985), (383, 985),
          (472, 985), (561, 985), (116, 1065), (205, 1065),
          (294, 1065), (383, 1065), (472, 1065), (561, 1065)]
    cores = []
    for x, y in sw:
        px = np.asarray(im.crop((x - 8, y - 8, x + 8, y + 8))).reshape(-1, 3)
        cores.append("#%02x%02x%02x" % tuple(np.median(px, axis=0).astype(int)))
    print("paleta", " ".join(cores))


if __name__ == "__main__":
    main()
