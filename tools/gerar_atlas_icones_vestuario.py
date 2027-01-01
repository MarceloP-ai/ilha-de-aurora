#!/usr/bin/env python3
"""Recorta a folha de vestuario do Marcelo (438659, grade
6x5, fundo branco) e gera o atlas das 23 pecas vendidas no
Mercador (tecido/couro/ferro/aco + capuz/coroa/manto/capa),
com o MESMO metodo do
atlas anterior (tools/gerar_atlas_icones_folha.py):
flood-fill do branco das bordas, feather por distancia,
despill e quantizacao SO do RGB preservando o alpha --
sem halo nem fragmentos no contorno.

Extras integrados por ordem do Marcelo (itens 1-4,
2026-12-31): capuz, coroa, manto e capa. Os restantes
(avental, bracal, luvas, cinto, lenco, medalhao, mochila,
escudo) continuam fora.

A folha traz 2 pares de botas (couro e aco). Tecido e
ferro partem desses recortes mas ganham silhueta/detalhe
proprios assados no atlas: botas macias mais baixas e
largas, com faixa de costura; botas de ferro mais
escuras, com placas/rivetes e friso de bronze -- nao sao
so graduacao de cor (mascara difere, medido no log).

Saida: PNG + .b64.txt (export Android include_filter).
Grade do atlas: 5 colunas x 5 linhas, celula 128, na ordem
do catalogo de scripts/vestuario.gd (ORDEM).
"""
import base64
import io
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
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
COLUNAS_ATLAS, LINHAS_ATLAS = 5, 5
COLUNAS_FOLHA, LINHAS_FOLHA = 6, 5

# (id, coluna, linha na folha, buracos, graduacao RGB)
PECAS = [
    ("tecido_cabeca", 0, 0, False, None),
    ("tecido_torso", 0, 1, False, None),
    ("tecido_pernas", 0, 3, False, None),
    ("tecido_pes", 4, 3, False, None),
    ("couro_cabeca", 1, 0, True, None),
    ("couro_torso", 1, 1, False, None),
    ("couro_ombros", 0, 2, False, None),
    ("couro_pernas", 1, 3, False, None),
    ("couro_pes", 4, 3, False, None),
    ("ferro_cabeca", 2, 0, True, None),
    ("ferro_torso", 2, 1, False, None),
    ("ferro_ombros", 1, 2, False, None),
    ("ferro_pernas", 2, 3, False, None),
    ("ferro_pes", 5, 3, False, None),
    ("aco_cabeca", 3, 0, True, None),
    ("aco_torso", 3, 1, False, None),
    ("aco_ombros", 2, 2, False, None),
    ("aco_pernas", 3, 3, False, None),
    ("aco_pes", 5, 3, False, None),
    ("capuz", 4, 0, True, None),
    ("coroa", 5, 0, False, None),
    ("manto", 4, 1, False, None),
    ("capa", 3, 4, False, None),
]


def _bbox_alpha(img):
    alfa = np.asarray(img)[..., 3]
    ys, xs = np.where(alfa > 10)
    return xs.min(), ys.min(), xs.max() + 1, ys.max() + 1


def _botas_tecido(icone):
    """Botas macias: cano mais baixo/largo + costura."""
    x0, y0, x1, y1 = _bbox_alpha(icone)
    corte = icone.crop((x0, y0, x1, y1))
    # Achata a silhueta (cano curto) e alarga o pe.
    novo = corte.resize(
        (min(120, round(corte.width * 1.08)),
         round(corte.height * 0.80)), Image.LANCZOS)
    saida = Image.new("RGBA", (CELULA, CELULA), (0, 0, 0, 0))
    saida.alpha_composite(
        novo, ((CELULA - novo.width) // 2,
               CELULA - novo.height - 7))
    arr = np.asarray(saida).astype(np.float64)
    for canal, fator in enumerate((1.16, 1.05, 0.88)):
        arr[..., canal] = np.clip(
            arr[..., canal] * fator, 0, 255)
    saida = Image.fromarray(arr.astype(np.uint8), "RGBA")
    # Faixas de costura claras sobre o cano, recortadas
    # pelo alpha existente.
    desenho = Image.new("RGBA", saida.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(desenho)
    for x in (34, 82):
        d.line([(x, 52), (x + 18, 52)],
               fill=(246, 220, 176, 235), width=3)
        d.line([(x, 62), (x + 18, 62)],
               fill=(112, 70, 38, 220), width=2)
    alfa = np.asarray(saida)[..., 3]
    darr = np.asarray(desenho).copy()
    darr[..., 3] = np.minimum(darr[..., 3], alfa)
    saida.alpha_composite(Image.fromarray(darr, "RGBA"))
    return saida


def _botas_ferro(icone):
    """Botas de ferro: cano mais curto/estreito que o
    aco, placas, rivetes e friso bronze."""
    x0, y0, x1, y1 = _bbox_alpha(icone)
    corte = icone.crop((x0, y0, x1, y1))
    novo = corte.resize(
        (round(corte.width * 0.92),
         round(corte.height * 0.96)), Image.LANCZOS)
    icone = Image.new("RGBA", (CELULA, CELULA), (0, 0, 0, 0))
    icone.alpha_composite(
        novo, ((CELULA - novo.width) // 2,
               CELULA - novo.height - 7))
    arr = np.asarray(icone).astype(np.float64)
    for canal, fator in enumerate((0.68, 0.72, 0.80)):
        arr[..., canal] = np.clip(
            arr[..., canal] * fator, 0, 255)
    saida = Image.fromarray(arr.astype(np.uint8), "RGBA")
    desenho = Image.new("RGBA", saida.size, (0, 0, 0, 0))
    d = ImageDraw.Draw(desenho)
    # Placas horizontais na biqueira/cano dos dois pes.
    for x0 in (18, 70):
        for y in (58, 76, 94, 106):
            d.line([(x0, y), (x0 + 40, y - 4)],
                   fill=(38, 42, 50, 235), width=3)
            d.line([(x0, y + 3), (x0 + 40, y - 1)],
                   fill=(205, 190, 150, 210), width=2)
        for x, y in ((x0 + 7, 66), (x0 + 31, 64),
                     (x0 + 8, 86), (x0 + 32, 84)):
            d.ellipse([x - 3, y - 3, x + 3, y + 3],
                      fill=(190, 145, 82, 255),
                      outline=(52, 40, 24, 255), width=1)
    alfa = np.asarray(saida)[..., 3]
    darr = np.asarray(desenho).copy()
    darr[..., 3] = np.minimum(darr[..., 3], alfa)
    saida.alpha_composite(Image.fromarray(darr, "RGBA"))
    return saida


def main():
    folha = Image.open(FOLHA).convert("RGB")
    print("folha", folha.size)
    cw, ch = folha.width // COLUNAS_FOLHA, \
        folha.height // LINHAS_FOLHA
    atlas = Image.new(
        "RGBA", (COLUNAS_ATLAS * CELULA,
                 LINHAS_ATLAS * CELULA), (0, 0, 0, 0))
    icones = {}
    for i, (nome, cx, cy, buracos, grau) in enumerate(PECAS):
        celula = folha.crop(
            (cx * cw, cy * ch, (cx + 1) * cw, (cy + 1) * ch))
        icone = recortar(np.asarray(celula), buracos=buracos)
        if nome == "tecido_pes":
            icone = _botas_tecido(icone)
        elif nome == "ferro_pes":
            icone = _botas_ferro(icone)
        elif grau is not None:
            arr = np.asarray(icone).astype(np.float64)
            for canal in range(3):
                arr[..., canal] = np.clip(
                    arr[..., canal] * grau[canal], 0, 255)
            icone = Image.fromarray(
                arr.astype(np.uint8), "RGBA")
        icones[nome] = icone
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
    for a, b in (("tecido_pes", "couro_pes"),
                 ("ferro_pes", "aco_pes")):
        ma = np.asarray(icones[a])[..., 3] > 10
        mb = np.asarray(icones[b])[..., 3] > 10
        print(f"mascara {a} x {b}: difere "
              f"{(ma ^ mb).sum()} px")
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
