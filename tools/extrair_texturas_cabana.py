#!/usr/bin/env python3
"""Extrai texturas da nova cabana da folha unica do Marcelo
(2026-12-14, 386701_35_v1o3.png, JPEG 1536x2048 com vistas
isometrica/frontal/lateral/posterior/interior).

Uso: python3 tools/extrair_texturas_cabana.py <folha> [folha_texturas]
A segunda folha (386713_0_nf86.png, 2048x2048, 2x2: tabuas/
pedra/palha/folhas) substitui troncos, pedra da base, palha,
pedra da chamine e musgo/hera; porta, piso, tecido e viga
continuam da primeira folha.
Saida: materiais/texturas/cabana_*.png tileaveis + atlas
cabana_atlas.png (3x3: troncos/pedra_base/palha, porta/
pedra_chamine/piso, tecido/musgo/viga) usado pela malha
fundida da cabana (scripts/cabana.gd). Os objetos do interior
da referencia sao ignorados a pedido do Marcelo: so o piso
de pedra/terra e aproveitado como textura.
"""
import hashlib
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "materiais", "texturas")

# Recortes medidos na folha 1536x2048.
CROPS = {
    # Parede lateral de troncos horizontais (vista lateral).
    "cabana_troncos": (1035, 1075, 1175, 1165),
    # Fundacao de pedra (vista frontal, faixa da base).
    "cabana_pedra_base": (900, 606, 1180, 650),
    # Palha do telhado sem hera (vista lateral, lado direito).
    "cabana_palha": (455, 895, 540, 978),
    # Porta de tabuas com ferragens (vista frontal).
    "cabana_porta": (1052, 425, 1188, 612),
    # Pedra da chamine (vista isometrica).
    "cabana_pedra_chamine": (188, 298, 238, 392),
    # Piso de pedra/terra do interior (sem objetos).
    "cabana_piso": (662, 1598, 742, 1682),
    # Pano pendurado na frente (vista frontal).
    "cabana_tecido": (1208, 418, 1332, 575),
    # Hera/musgo sobre a palha (vista lateral).
    "cabana_musgo": (230, 865, 435, 1025),
    # Viga de madeira escura (cumeeira, vista isometrica).
    "cabana_viga": (250, 870, 500, 896),
}
ORDEM_ATLAS = ["cabana_troncos", "cabana_pedra_base", "cabana_palha",
               "cabana_porta", "cabana_pedra_chamine", "cabana_piso",
               "cabana_tecido", "cabana_musgo", "cabana_viga"]


def tileable(img, feather=36):
    a = np.asarray(img).astype(np.float32)
    h, w = a.shape[:2]
    feather = max(4, min(feather, h // 4, w // 4))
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


# Quadrantes medidos na folha de texturas 2048x2048.
CROPS_TEXTURAS = {
    "cabana_troncos": (102, 102, 974, 974),       # tabuas
    "cabana_pedra_base": (1074, 102, 1946, 974),  # pedra
    "cabana_palha": (102, 1074, 974, 1946),       # palha
    # Mesma pedra, recorte deslocado para a chamine nao repetir
    # exatamente o desenho da fundacao.
    "cabana_pedra_chamine": (1300, 300, 1946, 946),
    "cabana_musgo": (1074, 1074, 1946, 1946),     # folhas/hera
}


def main():
    im = Image.open(sys.argv[1]).convert("RGB")
    print("folha", im.size)
    tiles = {}
    for name, box in CROPS.items():
        crop = im.crop(box).resize((256, 256), Image.LANCZOS).filter(
            ImageFilter.UnsharpMask(2, 60, 2))
        # Porta e tecido sao paineis unicos (nao tileaveis).
        if name not in ("cabana_porta", "cabana_tecido", "cabana_viga"):
            crop = tileable(crop)
        tiles[name] = crop
        save(crop, name)
    if len(sys.argv) > 2:
        im2 = Image.open(sys.argv[2]).convert("RGB")
        print("folha texturas", im2.size)
        for name, box in CROPS_TEXTURAS.items():
            crop = im2.crop(box).resize((256, 256), Image.LANCZOS).filter(
                ImageFilter.UnsharpMask(2, 60, 2))
            crop = tileable(crop)
            tiles[name] = crop
            save(crop, name)
    atlas = Image.new("RGB", (768, 768))
    for i, name in enumerate(ORDEM_ATLAS):
        atlas.paste(tiles[name], ((i % 3) * 256, (i // 3) * 256))
    save(atlas, "cabana_atlas")


if __name__ == "__main__":
    main()
