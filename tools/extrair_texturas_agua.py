#!/usr/bin/env python3
"""Extrai as texturas da agua da folha do Marcelo (duas imagens,
2026-12-13): modelo 378620_25_c0pt.jpg + texturas
378621_26_m66g.jpg (864x1152; grade 242x242 detectada).
Uso: python3 tools/extrair_texturas_agua.py <folha_texturas.jpg>
Saida: materiais/texturas/agua_*.png + espuma_faixa.png
(tileaveis por blend de offset; espuma/bolhas com alfa).
"""
import hashlib
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "materiais", "texturas")
COLS = [(44, 288), (310, 553), (575, 819)]
ROWS = [(46, 288), (311, 552)]
NAMES = [["agua_superficie", "agua_ondas", "agua_profunda"],
         ["agua_margem", "agua_causticas", "agua_bolhas"]]


def tileable(img, feather=40):
    a = np.asarray(img).astype(np.float32)
    h, w = a.shape[:2]
    sh = np.roll(np.roll(a, h // 2, 0), w // 2, 1)
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.minimum(np.minimum(xx, w - 1 - xx),
                   np.minimum(yy, h - 1 - yy)).astype(np.float32)
    t = np.clip(d / feather, 0, 1)
    t = (t * t * (3 - 2 * t))[..., None]
    return Image.fromarray(np.clip(a * t + sh * (1 - t), 0, 255).astype(np.uint8))


def save(img, name):
    path = os.path.join(OUT, name + ".png")
    img.save(path, optimize=True)
    print(name, img.size, os.path.getsize(path),
          hashlib.md5(open(path, "rb").read()).hexdigest())


def main():
    im = Image.open(sys.argv[1]).convert("RGB")
    for r in range(2):
        for c in range(3):
            crop = im.crop((COLS[c][0] + 3, ROWS[r][0] + 3,
                            COLS[c][1] - 3, ROWS[r][1] - 3))
            crop = crop.resize((256, 256), Image.LANCZOS).filter(
                ImageFilter.UnsharpMask(2, 60, 2))
            if NAMES[r][c] == "agua_bolhas":
                # Bolhas brancas com alfa sobre fundo transparente.
                a = np.asarray(crop).astype(np.float32)
                lum = a.mean(2)
                alpha = np.clip((lum - 165) * 3.2, 0, 255)
                out = np.dstack([np.full_like(a, 245), alpha[..., None]])
                save(tileable(Image.fromarray(out.astype(np.uint8), "RGBA")),
                     NAMES[r][c])
            elif NAMES[r][c] == "agua_margem":
                save(crop, NAMES[r][c])  # margem: nao tileavel na vertical
            else:
                save(tileable(crop), NAMES[r][c])
    # Faixa de espuma (onda branca) -> RGBA tileavel na horizontal.
    strip = im.crop((44, 599, 819, 672)).resize((1024, 96), Image.LANCZOS)
    a = np.asarray(strip).astype(np.float32)
    lum = a.mean(2)
    alpha = np.clip((lum - 150) * 2.6, 0, 255)
    out = np.dstack([np.full_like(a, 250), alpha[..., None]]).astype(np.uint8)
    # blend horizontal para fechar o tile
    af = out.astype(np.float32)
    w = af.shape[1]
    sh = np.roll(af, w // 2, 1)
    xx = np.arange(w)
    t = np.clip(np.minimum(xx, w - 1 - xx) / 64.0, 0, 1)
    t = (t * t * (3 - 2 * t))[None, :, None]
    save(Image.fromarray(np.clip(af * t + sh * (1 - t), 0, 255).astype(np.uint8), "RGBA"),
         "espuma_faixa")
    # Faixa margem (espuma sobre areia) como referencia de cor da beira.
    save(im.crop((44, 695, 819, 767)).resize((1024, 96), Image.LANCZOS),
         "agua_faixa_margem")
    # Paleta amostrada dos swatches (linhas inferiores da folha).
    pal = []
    for y in (935, 1055):
        for x in (105, 230, 360, 490, 615, 740):
            px = im.crop((x - 18, y - 18, x + 18, y + 18)).resize((1, 1))
            pal.append("#%02x%02x%02x" % px.getpixel((0, 0)))
    print("paleta", " ".join(pal))


if __name__ == "__main__":
    main()
