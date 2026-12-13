#!/usr/bin/env python3
"""Extrai as texturas do templo da folha de texturas do Marcelo
(modelo de duas imagens, 2026-12-13): folha do modelo
374786_23_wq0e.jpg + folha só de texturas 374787_24_4u1y.jpg
(864x1152; grade de amostras 242x242 px detectada).

Uso: python3 tools/extrair_texturas_templo.py <folha_texturas.jpg>
Saída: materiais/texturas/templo_*.png (tileáveis por blend de
offset; trepadeiras com alfa recortado do papel quadriculado).
"""
import hashlib
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "materiais", "texturas")
COLS = [(42, 284), (311, 553), (579, 821)]
ROWS = [(86, 328), (359, 601)]
NAMES = [["templo_tijolo", "templo_piso", "templo_tijolo_musgo"],
         ["templo_coluna", "templo_pedra_irregular", "templo_madeira"]]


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
    for r in range(2):
        for c in range(3):
            crop = im.crop((COLS[c][0] + 3, ROWS[r][0] + 3,
                            COLS[c][1] - 3, ROWS[r][1] - 3))
            crop = crop.resize((256, 256), Image.LANCZOS).filter(
                ImageFilter.UnsharpMask(2, 60, 2))
            if NAMES[r][c] != "templo_coluna":
                crop = tileable(crop)
            save(crop, NAMES[r][c])
    fr = im.crop((45, 650, 818, 708)).resize((1024, 80), Image.LANCZOS)
    a = np.asarray(fr).astype(np.float32)
    w = a.shape[1]
    sh = np.roll(a, w // 2, 1)
    xx = np.arange(w)
    t = np.clip(np.minimum(xx, w - 1 - xx) / 48.0, 0, 1)
    t = (t * t * (3 - 2 * t))[None, :, None]
    save(Image.fromarray(np.clip(a * t + sh * (1 - t), 0, 255).astype(np.uint8)),
         "templo_friso")
    save(im.crop((45, 854, 564, 913)).resize((1024, 116), Image.LANCZOS),
         "templo_bronze_placa")
    save(im.crop((582, 854, 818, 913)).resize((512, 128), Image.LANCZOS),
         "templo_bronze_dobradica")
    for i, (x0, x1) in enumerate([(47, 289), (307, 552), (572, 817)], 1):
        crop = im.crop((x0, 741, x1, 841)).convert("RGBA")
        a = np.asarray(crop).astype(np.int16)
        rgb = a[..., :3]
        mx, mn = rgb.max(2), rgb.min(2)
        alpha = np.where((mx > 200) & ((mx - mn) < 45), 0, 255).astype(np.uint8)
        alpha = np.asarray(Image.fromarray(alpha).filter(ImageFilter.GaussianBlur(1.2)))
        out = np.dstack([rgb.astype(np.uint8), alpha])
        save(Image.fromarray(out).resize((512, 208), Image.LANCZOS),
             "templo_trepadeira%d" % i)


if __name__ == "__main__":
    main()
