#!/usr/bin/env python3
"""Extrai as texturas dos vagalumes da folha do Marcelo (duas
imagens, 2026-12-13): modelo 378626_27_jnky.jpg + texturas
378627_28_gnxj.jpg (864x1152; grade 242x242).
Uso: python3 tools/extrair_texturas_vagalumes.py <folha_texturas.jpg>
Saida: materiais/texturas/vagalume_*.png (casco/torax tileaveis,
abdomen brilhante, asa e halo com alfa).
"""
import hashlib
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "materiais", "texturas")
COLS = [(44, 288), (310, 553), (575, 819)]
ROWS = [(46, 288), (311, 552)]


def tileable(img, feather=36):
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


def cell(im, c, r):
    crop = im.crop((COLS[c][0] + 3, ROWS[r][0] + 3,
                    COLS[c][1] - 3, ROWS[r][1] - 3))
    return crop.resize((256, 256), Image.LANCZOS).filter(
        ImageFilter.UnsharpMask(2, 60, 2))


def main():
    im = Image.open(sys.argv[1]).convert("RGB")
    # Linha 1: casco escuro, torax laranja, abdomen brilhante.
    save(tileable(cell(im, 0, 0)), "vagalume_casco")
    save(tileable(cell(im, 1, 0)), "vagalume_torax")
    save(cell(im, 2, 0), "vagalume_abdomen")
    # Abdomen segmentado (linha 2, meio) como detalhe do ventre.
    save(tileable(cell(im, 1, 1)), "vagalume_ventre")
    # Asa: recorte da asa direita do par (linha 2, esquerda).
    # Alfa pela "cianidade" (asa palida azulada vs papel branco
    # quadriculado) + escurecimento das nervuras.
    wing = im.crop((168, 352, 272, 548)).resize((128, 256), Image.LANCZOS)
    a = np.asarray(wing).astype(np.float32)
    cyan = (a[..., 1] + a[..., 2]) / 2.0 - a[..., 0]
    dark = 255.0 - a.mean(2)
    alpha = np.clip((cyan - 15.0) * 11.0 + np.clip(dark - 42, 0, 255) * 2.2, 0, 255)
    alpha = np.asarray(Image.fromarray(alpha.astype(np.uint8)).filter(
        ImageFilter.GaussianBlur(1.2))).astype(np.float32)
    # Reforca a cor da asa para ler translucida sobre a noite.
    rgb = np.clip(a * np.array([0.82, 1.02, 1.05]), 0, 255)
    save(Image.fromarray(np.dstack([rgb, alpha[..., None]]).astype(np.uint8),
                         "RGBA"), "vagalume_asa")
    # Halo: gradiente radial verde-amarelo (cor do abdomen da
    # folha) com alfa suave — brilho falso, sem OmniLight.
    size = 128
    yy, xx = np.mgrid[0:size, 0:size]
    d = np.sqrt((xx - size / 2 + 0.5) ** 2 + (yy - size / 2 + 0.5) ** 2)
    t = np.clip(1.0 - d / (size / 2), 0, 1)
    alpha = (t ** 2.2) * 255
    core = np.array([245, 255, 190], dtype=np.float32)
    edge = np.array([150, 230, 80], dtype=np.float32)
    rgb = edge[None, None, :] * (1 - t[..., None]) + core[None, None, :] * t[..., None]
    save(Image.fromarray(np.dstack([rgb, alpha[..., None]]).astype(np.uint8),
                         "RGBA"), "vagalume_halo")
    # Paleta amostrada dos swatches (linhas inferiores da folha).
    pal = []
    for y in (935, 1055):
        for x in (105, 230, 360, 490, 615, 740):
            px = im.crop((x - 18, y - 18, x + 18, y + 18)).resize((1, 1))
            pal.append("#%02x%02x%02x" % px.getpixel((0, 0)))
    print("paleta", " ".join(pal))


if __name__ == "__main__":
    main()
