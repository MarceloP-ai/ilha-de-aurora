#!/usr/bin/env python3
"""Recorta a folha de icones do Marcelo (438283, 48 icones,
grade 6x8, fundo branco puro) com alpha limpo sem halo e
gera o atlas do HUD/mochila/loja/status.

Substitui a folha de fundo preto (438208) por ordem do
Marcelo (2026-12-31): a branca nao traz os pontinhos de
selecao que deixavam pedacos no contorno.

Alpha: flood-fill a partir das bordas sobre pixels quase
brancos (fundo conectado); brancos internos do icone
(lamina, olho, mostrador do relogio, la) NAO viram
transparentes. Borda com feather por distancia + despill
(despremultiplica o branco). Buracos brancos cercados
grandes (interior do arco, cabo em D da pa, pegas da
tesoura, linha de pesca, bolsos entre flechas/folhas)
sao fundo e abrem; o mostrador creme do relogio nao esta
na lista e fica.
Cada icone e normalizado para caber em 112 px numa celula
de 128, centrado. Saida: PNG + .b64.txt (export Android).
Quantiza-se SO o RGB, preservando o alpha: quantizar o
RGBA inteiro espalha fragmentos de alpha pelo fundo.
"""
import base64
import io
import os
import sys

import numpy as np
from PIL import Image
from scipy import ndimage

RAIZ = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
FOLHA = os.path.expanduser(
    "~/workspace/user/files/438283_0_zejt.png")
SAIDA_PNG = os.path.join(
    RAIZ, "materiais/texturas/icones_folha_atlas.png")
SAIDA_B64 = SAIDA_PNG + ".b64.txt"
CELULA = 128
ALVO = 112
COLUNAS, LINHAS = 6, 8

# Ordem da folha (linha a linha), nomes usados no jogo.
NOMES = [
    "espada", "escudo", "arco", "aljava", "clava", "machado",
    "picareta", "picareta_lendaria", "machadinha", "pa",
    "tesoura_solta", "pescar",
    "madeira", "pedra", "carvao", "cobre", "ferro", "ouro",
    "ambar", "la", "couro", "carne", "pao", "maca",
    "fruta", "trigo", "cenoura", "abobora", "balde", "tocha",
    "atacar", "escudo_botao", "esquiva", "interagir",
    "agachar", "construir",
    "mochila", "config", "furtivo", "tosquiar", "cortar",
    "minerar",
    "vida", "energia", "moedas", "relogio", "lobo", "corvo",
]

# Icones com bolsos de fundo branco cercados pelo desenho:
# arco, aljava, pa, tesoura solta, pescar, fruta, balde.
BURACOS = {2, 3, 9, 10, 11, 24, 28}


def alpha_limpo(rgb, buracos=False):
    """rgb float 0..1 HxWx3 -> alpha 0..1 sem halo branco."""
    mn = rgb.min(axis=2)
    sat = rgb.max(axis=2) - mn
    # Fundo: quase branco conectado a borda da celula.
    quase_branco = (mn > 0.93) & (sat < 0.06)
    rotulos, _ = ndimage.label(quase_branco)
    borda = np.unique(np.concatenate([
        rotulos[0, :], rotulos[-1, :],
        rotulos[:, 0], rotulos[:, -1]]))
    fundo = np.isin(rotulos, borda[borda > 0])
    # Feather: distancia ao fundo vira rampa de alpha so na
    # faixa de transicao (pixels claros de borda, ex. la).
    dist = ndimage.distance_transform_edt(~fundo)
    alpha = np.clip(dist / 2.2, 0.0, 1.0)
    # Pixels escuros ou saturados sao solidos mesmo colados
    # ao fundo (contorno do desenho nao afina).
    alpha = np.maximum(alpha, np.clip((0.97 - mn) / 0.30, 0, 1))
    alpha = np.maximum(alpha, np.clip((sat - 0.04) / 0.20, 0, 1))
    alpha[fundo & (mn > 0.985)] = 0.0
    if buracos:
        # Bolsos de branco puro cercados sao fundo (interior
        # do arco, pegas da tesoura...). So nos icones da
        # lista BURACOS: o mostrador do relogio e branco
        # cercado legitimo e nao entra.
        puro = (mn > 0.97) & (sat < 0.03)
        rotulos, total = ndimage.label(puro)
        borda = set(np.unique(np.concatenate([
            rotulos[0, :], rotulos[-1, :],
            rotulos[:, 0], rotulos[:, -1]]))) - {0}
        for j in range(1, total + 1):
            if j not in borda:
                comp = rotulos == j
                if comp.sum() > 80:
                    alpha[comp] = 0.0
    # Fragmentos soltos minusculos de alpha (poeira).
    rotulos, total = ndimage.label(alpha > 0.04)
    for j in range(1, total + 1):
        comp = rotulos == j
        if comp.sum() <= 14:
            alpha[comp] = 0.0
    return alpha


def recortar(celula_rgb, buracos=False, preencher_buracos=False):
    rgb = celula_rgb.astype(np.float64) / 255.0
    alpha = alpha_limpo(rgb, buracos)
    solido = None
    if preencher_buracos:
        # Minerios: facetas claras internas nao sao buracos;
        # fecho morfologico sela as fendas ate a borda.
        mascara = ndimage.binary_closing(
            alpha > 0.3, structure=np.ones((9, 9)))
        solido = ndimage.binary_fill_holes(mascara)
        alpha = np.maximum(alpha, solido.astype(np.float64))
    # Despill contido: a borda mistura branco do fundo;
    # despremultiplica no maximo 1/0,62 (sem franja escura).
    a = np.maximum(alpha, 0.62)[..., None]
    rgb_limpo = np.clip((rgb - (1.0 - a)) / a, 0, 1)
    if solido is not None:
        rgb_limpo[solido] = rgb[solido]  # interior sem despill
    rgba = np.dstack([rgb_limpo, alpha])
    # Bbox do conteudo visivel.
    ys, xs = np.where(alpha > 0.04)
    if len(xs) == 0:
        raise ValueError("celula vazia")
    x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    corte = rgba[y0:y1, x0:x1]
    img = Image.fromarray(
        (np.clip(corte, 0, 1) * 255).astype(np.uint8), "RGBA")
    escala = ALVO / max(img.width, img.height)
    novo = (max(1, round(img.width * escala)),
            max(1, round(img.height * escala)))
    img = img.resize(novo, Image.LANCZOS)
    # Poeira pos-resize (1-3 px); pedacos legitimos da
    # corda do arco/linha de pesca sao maiores e ficam.
    arr = np.asarray(img).copy()
    rotulos, total = ndimage.label(arr[..., 3] > 4)
    for j in range(1, total + 1):
        comp = rotulos == j
        if comp.sum() <= 3:
            arr[comp, 3] = 0
    img = Image.fromarray(arr, "RGBA")
    celula = Image.new("RGBA", (CELULA, CELULA), (0, 0, 0, 0))
    celula.alpha_composite(
        img, ((CELULA - novo[0]) // 2, (CELULA - novo[1]) // 2))
    return celula


def main():
    folha = Image.open(FOLHA).convert("RGB")
    print("folha", folha.size)
    cw, ch = folha.width // COLUNAS, folha.height // LINHAS
    atlas = Image.new(
        "RGBA", (COLUNAS * CELULA, LINHAS * CELULA), (0, 0, 0, 0))
    for i, nome in enumerate(NOMES):
        cx, cy = i % COLUNAS, i // COLUNAS
        celula = folha.crop(
            (cx * cw, cy * ch, (cx + 1) * cw, (cy + 1) * ch))
        # Minerios: fecha fendas claras internas.
        icone = recortar(np.asarray(celula),
                         buracos=i in BURACOS,
                         preencher_buracos=13 <= i <= 17)
        atlas.alpha_composite(icone, (cx * CELULA, cy * CELULA))
        alfa = np.asarray(icone)[..., 3]
        rotulos, total = ndimage.label(alfa > 10)
        fragmentos = sum(
            1 for j in range(1, total + 1)
            if (rotulos == j).sum() <= 14)
        print(f"{i:2d} {nome:18s} alpha>0 "
              f"{(alfa > 0).mean():.2%} solido "
              f"{(alfa > 250).mean():.2%} fragmentos {fragmentos}")
    # Quantiza SO o RGB e preserva o alpha: quantizar o
    # RGBA inteiro espalhava alpha>0 em milhares de
    # fragmentos pelo fundo -- os pedacos no contorno.
    # Alpha em 32 niveis, suficiente para o feather.
    arr = np.asarray(atlas).copy()
    arr[..., 3] = (np.round(arr[..., 3] / 255.0 * 31)
                   / 31 * 255).astype(np.uint8)
    atlas = Image.fromarray(arr, "RGBA")
    rgb_q = atlas.convert("RGB").quantize(
        colors=256, method=Image.Quantize.FASTOCTREE)
    atlas = rgb_q.convert("RGBA")
    atlas.putalpha(Image.fromarray(arr[..., 3], "L"))
    # Limpeza final pos-quantizacao do alpha: poeira de
    # 1-3 px por celula (a corda do arco, 9-11 px, fica).
    arr = np.asarray(atlas).copy()
    for i in range(COLUNAS * LINHAS):
        cx, cy = i % COLUNAS, i // COLUNAS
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
