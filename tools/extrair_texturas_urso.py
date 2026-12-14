#!/usr/bin/env python3
"""Extrai as texturas do urso da folha do Marcelo
(390343_12_igvk.png, 1536x2048), criatura para a
caverna, com o mapa de destinos escrito na folha:
cabeca/torso/patas em pelagem marrom, focinho e
interior (barriga) em bege/marrom claro, garras e
focinho escuro (nariz/olhos) em pedra/cinza escuro e
detalhe de musgo/floresta em verde suave. Medidas da
folha: quadrupede 1,75 m de altura e 2,40 m de
comprimento, bipede 2,85 m, ombros 1,55 m, Nino
~2,59 m.

Uso: python3 tools/extrair_texturas_urso.py <folha.png>
Saida: materiais/texturas/urso_*.png (256x256,
tileaveis) + urso_atlas.png (3x2: pelagem/bege/
garras/musgo/pelagem_escura/bege_claro). Recortes
DIRETOS das quatro amostras seamless da folha, com
cor e contraste originais (nada de normalizar
brilho). Tileaveis por mistura de bordas. A pelagem
escura deriva da pelagem principal (dorso/corocova)
e o bege claro deriva do focinho (topo do focinho).
"""
import hashlib
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..",
                   "materiais", "texturas")

# Amostras na folha 1536x2048: quatro retangulos de
# ~195x194 em y 1689..1883 (medidos por varredura de
# pixeis saturados/escuros fora do fundo claro), na
# ordem escrita na folha: pelagem principal (marrom
# quente), focinho e interior (bege), garras e
# focinho escuro (pedra/cinza), detalhe de musgo.
CROPS = {
    "urso_pelagem": (65, 1689, 260, 1883),
    "urso_bege": (281, 1689, 474, 1883),
    "urso_garras": (495, 1689, 689, 1883),
    "urso_musgo": (709, 1689, 904, 1883),
}
# Atlas por destino do shader: 0 pelagem, 1 bege,
# 2 garras/nariz/olhos, 3 musgo, 4 pelagem escura
# (dorso), 5 bege claro (topo do focinho).
ORDEM_ATLAS = ["urso_pelagem", "urso_bege",
               "urso_garras", "urso_musgo",
               "urso_pelagem_escura", "urso_bege_claro"]


def espelhar_tileavel(img):
    # Mistura de bordas com a copia deslocada meia
    # tile: mantem a amostra legivel sem caleidoscopio
    # (mesma tecnica do extrator da caverna).
    base = img.resize((256, 256), Image.LANCZOS)
    a = np.asarray(base).astype(np.float32)
    h, w = a.shape[:2]
    sh = np.roll(np.roll(a, h // 2, 0), w // 2, 1)
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.minimum(np.minimum(xx, w - 1 - xx),
                   np.minimum(yy, h - 1 - yy)).astype(np.float32)
    t = np.clip(d / 84.0, 0, 1)[..., None]
    t = t * t * (3 - 2 * t)
    return Image.fromarray(
        np.clip(a * t + sh * (1 - t), 0, 255).astype(np.uint8))


def emenda(img):
    a = np.asarray(img).astype(np.float32)
    return float(np.abs(a[:, 0] - a[:, -1]).mean()
                 + np.abs(a[0, :] - a[-1, :]).mean())


def contraste(img, forca=1.18, saturacao=1.08, brilho=1.0):
    """Contraste/saturacao suaves SEM estourar (soft
    clip), cor original das amostras preservada."""
    a = np.asarray(img).astype(np.float32) / 255.0
    media = a.mean(axis=(0, 1), keepdims=True)
    a = media + (a - media) * forca
    cinza = a.mean(axis=2, keepdims=True)
    a = cinza + (a - cinza) * saturacao
    a = np.clip(a * brilho, 0, 1)
    a = a * a * (3 - 2 * a) * 0.15 + a * 0.85
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


def escurecer(img, fator=0.78):
    a = np.asarray(img).astype(np.float32) * fator
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def clarear(img, fator=1.10):
    a = np.asarray(img).astype(np.float32) * fator
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def save(img, name):
    path = os.path.join(OUT, name + ".png")
    img.save(path, optimize=True)
    print(name, img.size, os.path.getsize(path),
          hashlib.md5(open(path, "rb").read()).hexdigest())


def main():
    im = Image.open(sys.argv[1]).convert("RGB")
    tiles = {}
    for nome, caixa in CROPS.items():
        crop = im.crop(caixa)
        crop = crop.filter(ImageFilter.UnsharpMask(2, 60, 2))
        if nome == "urso_pelagem":
            crop = contraste(espelhar_tileavel(crop),
                             1.16, 1.10)
        elif nome == "urso_bege":
            crop = contraste(espelhar_tileavel(crop),
                             1.12, 1.04, 1.02)
        elif nome == "urso_garras":
            # Garras/nariz/olhos: escuro legivel, sem
            # virar buraco preto nas patas.
            crop = contraste(espelhar_tileavel(crop),
                             1.18, 0.95, 1.05)
        else:
            crop = contraste(espelhar_tileavel(crop),
                             1.16, 1.14)
        tiles[nome] = crop
        print(nome, "emenda", round(emenda(crop), 3))
        save(crop, nome)
    tiles["urso_pelagem_escura"] = escurecer(
        tiles["urso_pelagem"])
    print("urso_pelagem_escura emenda",
          round(emenda(tiles["urso_pelagem_escura"]), 3))
    save(tiles["urso_pelagem_escura"],
         "urso_pelagem_escura")
    tiles["urso_bege_claro"] = clarear(tiles["urso_bege"])
    print("urso_bege_claro emenda",
          round(emenda(tiles["urso_bege_claro"]), 3))
    save(tiles["urso_bege_claro"], "urso_bege_claro")
    atlas = Image.new("RGB", (768, 512))
    for i, nome in enumerate(ORDEM_ATLAS):
        atlas.paste(tiles[nome], ((i % 3) * 256,
                                  (i // 3) * 256))
    save(atlas, "urso_atlas")


if __name__ == "__main__":
    main()
