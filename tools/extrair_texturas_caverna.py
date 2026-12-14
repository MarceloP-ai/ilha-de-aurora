#!/usr/bin/env python3
"""Extrai as texturas do abrigo em caverna da folha do
Marcelo (389490_8_swsp.png, 1536x2048): modelo montado,
partes individuais, medidas/escala (Nino ~2,59 m) e quatro
amostras seamless -- rocha da caverna azul-cinza, piso de
pedra rustico, pedra com musgo e viga de madeira rustica.
Folha no metodo recomendado (partes individuais + medidas
+ figura de escala + amostras separadas), analisada e
aprovada em 2026-12-14.

Uso: python3 tools/extrair_texturas_caverna.py <folha.png>
Saida: materiais/texturas/caverna_*.png (256x256,
tileaveis) + caverna_atlas.png (3x2: rocha/piso/musgo/
madeira/rocha_escura/ponta) usado pelas 5 partes
individuais da caverna no laboratorio. Recortes DIRETOS
das amostras, com a cor e o contraste originais (nada de
normalizar brilho: isso estourava os claros na tenda e a
textura lia lisa). Tileaveis por espelho 2x2 (rocha/piso/
musgo) e espelho horizontal + mistura vertical (madeira,
veio ao comprido no eixo V da viga). A rocha escura e a
rocha da amostra escurecida para o interior/fundo; a
ponta e aneis sobre a madeira extraida.
"""
import hashlib
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "materiais", "texturas")

# Amostras na folha 1536x2048: quatro quadrados de
# 300x300 em y 1608..1908 (medidos por varredura de
# pixeis fora do fundo claro).
CROPS = {
    "caverna_rocha": (65, 1608, 365, 1908),
    "caverna_piso": (433, 1608, 733, 1908),
    "caverna_musgo": (802, 1608, 1102, 1908),
    # Faixa de uma so viga (juntas entre vigas a
    # x~1245/1320/1395): veio vertical = eixo V.
    "caverna_madeira": (1252, 1640, 1314, 1880),
}
ORDEM_ATLAS = ["caverna_rocha", "caverna_piso", "caverna_musgo",
               "caverna_madeira", "caverna_rocha_escura",
               "caverna_ponta"]


def tileable_vertical(img, feather=40):
    a = np.asarray(img).astype(np.float32)
    h = a.shape[0]
    sh = np.roll(a, h // 2, 0)
    yy = np.arange(h, dtype=np.float32)
    d = np.minimum(yy, h - 1 - yy)
    t = np.clip(d / feather, 0, 1)[:, None, None]
    t = t * t * (3 - 2 * t)
    return Image.fromarray(
        np.clip(a * t + sh * (1 - t), 0, 255).astype(np.uint8))


def espelhar_horizontal(img):
    base = img.resize((128, 256), Image.LANCZOS)
    out = Image.new("RGB", (256, 256))
    out.paste(base, (0, 0))
    out.paste(base.transpose(Image.FLIP_LEFT_RIGHT), (128, 0))
    return out


def espelhar_tileavel(img):
    # Mistura de bordas com a copia deslocada meia tile:
    # o espelho 2x2 criava padroes em caleidoscopio nas
    # superficies grandes da caverna (olhos de musgo no
    # topo). A mistura mantem a amostra legivel.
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
    """Contraste/saturacao suaves SEM estourar (soft clip),
    cor original das amostras preservada."""
    a = np.asarray(img).astype(np.float32) / 255.0
    media = a.mean(axis=(0, 1), keepdims=True)
    a = media + (a - media) * forca
    cinza = a.mean(axis=2, keepdims=True)
    a = cinza + (a - cinza) * saturacao
    a = np.clip(a * brilho, 0, 1)
    a = a * a * (3 - 2 * a) * 0.15 + a * 0.85
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


def escurecer(img, fator=0.62):
    a = np.asarray(img).astype(np.float32) * fator
    # Interior um pouco mais azulado/frio.
    a[..., 0] *= 0.92
    a[..., 2] *= 1.06
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def ponta_madeira(base):
    a = np.asarray(base).astype(np.float32)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.sqrt((xx - w / 2) ** 2 + (yy - h / 2) ** 2)
    aneis = 22 * np.sin(d * 0.55) + 10 * np.sin(d * 1.6)
    a = a * 0.96 + aneis[..., None]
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
        if nome == "caverna_madeira":
            crop = tileable_vertical(espelhar_horizontal(crop))
            crop = contraste(crop, 1.18, 1.10)
        elif nome == "caverna_piso":
            # Piso um tom mais claro: no interior nao pode
            # ler como buraco preto.
            crop = contraste(espelhar_tileavel(crop),
                             1.14, 0.92, 1.07)
        elif nome == "caverna_musgo":
            crop = contraste(espelhar_tileavel(crop), 1.16, 1.14)
        else:
            crop = contraste(espelhar_tileavel(crop), 1.20, 0.95)
        tiles[nome] = crop
        print(nome, "emenda", round(emenda(crop), 3))
        save(crop, nome)
    tiles["caverna_rocha_escura"] = escurecer(tiles["caverna_rocha"])
    print("caverna_rocha_escura emenda",
          round(emenda(tiles["caverna_rocha_escura"]), 3))
    save(tiles["caverna_rocha_escura"], "caverna_rocha_escura")
    tiles["caverna_ponta"] = ponta_madeira(tiles["caverna_madeira"])
    save(tiles["caverna_ponta"], "caverna_ponta")
    atlas = Image.new("RGB", (768, 512))
    for i, nome in enumerate(ORDEM_ATLAS):
        atlas.paste(tiles[nome], ((i % 3) * 256, (i // 3) * 256))
    save(atlas, "caverna_atlas")


if __name__ == "__main__":
    main()
