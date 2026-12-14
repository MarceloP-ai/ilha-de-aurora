#!/usr/bin/env python3
"""Extrai as texturas da nova fogueira da folha do Marcelo
(modelo de duas imagens, 2026-12-14): modelo
386692_33_s13u.jpg + texturas 386693_34_2wm5.jpg
(864x1152; amostras ~216x217 px + faixas).

Uso: python3 tools/extrair_texturas_fogueira.py <folha_texturas.jpg>
Saida: materiais/texturas/fogueira_*.png tileaveis + atlas
fogueira_atlas.png (3x2: pedra/madeira/casca/brasas/aneis/
cinza) usado pela malha fundida (1 draw call), textura da
chama pixel e sprites de faisca/fumaca com alfa.
"""
import hashlib
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "materiais", "texturas")
COLS = [(72, 288), (324, 540), (576, 792)]
ROWS = [(71, 288), (327, 545)]
NAMES = [["fogueira_pedra", "fogueira_casca", "fogueira_madeira"],
         ["fogueira_brasas", "fogueira_chama", None]]


def tileable(img, feather=36):
    a = np.asarray(img).astype(np.float32)
    h, w = a.shape[:2]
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


def alpha_do_branco(crop):
    """Sprite sobre papel branco -> RGBA (alfa = distancia ao branco)."""
    a = np.asarray(crop).astype(np.float32)
    alpha = 255.0 - a.min(axis=2)
    alpha = np.clip((alpha - 18.0) * 1.35, 0, 255)
    rgba = np.dstack([a, alpha]).astype(np.uint8)
    return Image.fromarray(rgba, "RGBA")


def main():
    im = Image.open(sys.argv[1]).convert("RGB")
    tiles = {}
    for r in range(2):
        for c in range(3):
            name = NAMES[r][c]
            if name is None:
                continue
            crop = im.crop((COLS[c][0] + 3, ROWS[r][0] + 3,
                            COLS[c][1] - 3, ROWS[r][1] - 3))
            crop = crop.resize((256, 256), Image.LANCZOS).filter(
                ImageFilter.UnsharpMask(2, 60, 2))
            if name != "fogueira_chama":
                crop = tileable(crop)
            tiles[name] = crop
            save(crop, name)
    # Faixa de aneis do tronco (y 594..668): um anel quadrado.
    anel = im.crop((96, 597, 168, 665)).resize((256, 256), Image.LANCZOS)
    tiles["fogueira_aneis"] = anel
    save(anel, "fogueira_aneis")
    # Faixa de cinza (y 779..852): tile horizontal esticado.
    cinza = im.crop((75, 782, 789, 849)).resize((256, 256), Image.LANCZOS)
    cinza = tileable(cinza)
    tiles["fogueira_cinza"] = cinza
    save(cinza, "fogueira_cinza")
    # Atlas 3x2 na ordem das regioes da malha fundida.
    ordem = ["fogueira_pedra", "fogueira_madeira", "fogueira_casca",
             "fogueira_brasas", "fogueira_aneis", "fogueira_cinza"]
    atlas = Image.new("RGB", (768, 512))
    for i, name in enumerate(ordem):
        atlas.paste(tiles[name], ((i % 3) * 256, (i // 3) * 256))
    save(atlas, "fogueira_atlas")
    # Sprites faisca (esquerda) e fumaca (direita) da amostra 2x3.
    faisca = alpha_do_branco(im.crop((585, 335, 685, 540)).resize(
        (128, 256), Image.LANCZOS))
    save(faisca, "fogueira_faisca")
    fumaca = alpha_do_branco(im.crop((688, 335, 790, 540)).resize(
        (128, 256), Image.LANCZOS))
    save(fumaca, "fogueira_fumaca")
    # Paleta amostrada (fileiras de swatches no fundo da folha).
    pal = []
    for y in (941, 1051):
        for x in (106, 214, 322, 430, 538, 646):
            px = im.crop((x, y, x + 40, y + 40)).resize((1, 1)).getpixel((0, 0))
            pal.append("#%02x%02x%02x" % px)
    print("paleta", " ".join(pal))


if __name__ == "__main__":
    main()
