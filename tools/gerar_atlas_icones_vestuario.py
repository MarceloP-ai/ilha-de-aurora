#!/usr/bin/env python3
"""Recorta a folha de vestuario do Marcelo (438659, grade
6x5, fundo branco) e gera o atlas das 19 pecas vendidas no
Mercador (tecido/couro/ferro/aco), com o MESMO metodo do
atlas anterior (tools/gerar_atlas_icones_folha.py):
flood-fill do branco das bordas, feather por distancia,
despill e quantizacao SO do RGB preservando o alpha --
sem halo nem fragmentos no contorno.

Extras da folha (capuz, coroa, manto, avental, bracal,
luvas, cinto, lenco, medalhao, capa, mochila, escudo)
NAO entram: margem futura, sem ordem do Marcelo.

A folha traz so 2 icones de botas (couro e aco); os pes de
tecido e de ferro sao variantes graduadas em cor desses
icones (tecido mais claro/quente = botas macias; ferro
mais escuro = botas de ferro), assadas no atlas.

Saida: PNG + .b64.txt (export Android include_filter).
Grade do atlas: 5 colunas x 4 linhas, celula 128, na ordem
do catalogo de scripts/vestuario.gd (ORDEM).
"""
import base64
import io
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from gerar_atlas_icones_folha import recortar  # noqa: E402

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLHA = os.path.expanduser(
    "~/workspace/user/files/438659_1_mv1x.png")
SAIDA_PNG = os.path.join(
    RAIZ, "materiais/texturas/icones_vestuario_atlas.png")
SAIDA_B64 = SAIDA_PNG + ".b64.txt"
CELULA = 128
COLUNAS_ATLAS, LINHAS_ATLAS = 5, 4
COLUNAS_FOLHA, LINHAS_FOLHA = 6, 5

# (id, coluna, linha na folha, buracos, graduacao RGB)
PECAS = [
    ("tecido_cabeca", 0, 0, False, None),
    ("tecido_torso", 0, 1, False, None),
    ("tecido_pernas", 0, 3, False, None),
    ("tecido_pes", 4, 3, False, (1.18, 1.08, 0.92)),
    ("couro_cabeca", 1, 0, True, None),
    ("couro_torso", 1, 1, False, None),
    ("couro_ombros", 0, 2, False, None),
    ("couro_pernas", 1, 3, False, None),
    ("couro_pes", 4, 3, False, None),
    ("ferro_cabeca", 2, 0, True, None),
    ("ferro_torso", 2, 1, False, None),
    ("ferro_ombros", 1, 2, False, None),
    ("ferro_pernas", 2, 3, False, None),
    ("ferro_pes", 5, 3, False, (0.70, 0.72, 0.78)),
    ("aco_cabeca", 3, 0, True, None),
    ("aco_torso", 3, 1, False, None),
    ("aco_ombros", 2, 2, False, None),
    ("aco_pernas", 3, 3, False, None),
    ("aco_pes", 5, 3, False, None),
]


def main():
    folha = Image.open(FOLHA).convert("RGB")
    print("folha", folha.size)
    cw, ch = folha.width // COLUNAS_FOLHA, \
        folha.height // LINHAS_FOLHA
    atlas = Image.new(
        "RGBA", (COLUNAS_ATLAS * CELULA,
                 LINHAS_ATLAS * CELULA), (0, 0, 0, 0))
    for i, (nome, cx, cy, buracos, grau) in enumerate(PECAS):
        celula = folha.crop(
            (cx * cw, cy * ch, (cx + 1) * cw, (cy + 1) * ch))
        icone = recortar(np.asarray(celula), buracos=buracos)
        if grau is not None:
            arr = np.asarray(icone).astype(np.float64)
            for canal in range(3):
                arr[..., canal] = np.clip(
                    arr[..., canal] * grau[canal], 0, 255)
            icone = Image.fromarray(
                arr.astype(np.uint8), "RGBA")
        ax, ay = i % COLUNAS_ATLAS, i // COLUNAS_ATLAS
        atlas.alpha_composite(
            icone, (ax * CELULA, ay * CELULA))
        alfa = np.asarray(icone)[..., 3]
        rotulos, total = ndimage.label(alfa > 10)
        fragmentos = sum(
            1 for j in range(1, total + 1)
            if (rotulos == j).sum() <= 14)
        print(f"{i:2d} {nome:16s} alpha>0 "
              f"{(alfa > 0).mean():.2%} solido "
              f"{(alfa > 250).mean():.2%} "
              f"fragmentos {fragmentos}")
    # Quantiza SO o RGB, preserva o alpha (32 niveis).
    arr = np.asarray(atlas).copy()
    arr[..., 3] = (np.round(arr[..., 3] / 255.0 * 31)
                   / 31 * 255).astype(np.uint8)
    atlas = Image.fromarray(arr, "RGBA")
    rgb_q = atlas.convert("RGB").quantize(
        colors=256, method=Image.Quantize.FASTOCTREE)
    atlas = rgb_q.convert("RGBA")
    atlas.putalpha(Image.fromarray(arr[..., 3], "L"))
    arr = np.asarray(atlas).copy()
    for i in range(len(PECAS)):
        cx, cy = i % COLUNAS_ATLAS, i // COLUNAS_ATLAS
        celula = arr[cy * CELULA:(cy + 1) * CELULA,
                     cx * CELULA:(cx + 1) * CELULA]
        rotulos, total = ndimage.label(celula[..., 3] > 10)
        for j in range(1, total + 1):
            comp = rotulos == j
            if comp.sum() <= 3:
                celula[comp, 3] = 0
    atlas = Image.fromarray(arr, "RGBA")
    atlas.save(SAIDA_PNG, optimize=True)
    buf = io.BytesIO()
    atlas.save(buf, "PNG", optimize=True)
    b64 = base64.b64encode(buf.getvalue()).decode()
    linhas = [b64[i:i + 100] for i in range(0, len(b64), 100)]
    with open(SAIDA_B64, "w") as f:
        f.write("\n".join(linhas) + "\n")
    print("atlas", atlas.size, "png", len(buf.getvalue()),
          "b64", len(b64))


if __name__ == "__main__":
    sys.exit(main())
