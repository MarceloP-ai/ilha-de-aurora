#!/usr/bin/env python3
"""Recorta a folha de icones do Marcelo (438208, 48 icones,
grade 6x8, fundo preto JPEG) com alpha limpo sem halo e gera
o atlas do HUD/mochila/loja/status.

Alpha: flood-fill a partir das bordas sobre pixels quase
pretos (fundo conectado); partes escuras internas do icone
(corvo, carvao) NAO viram transparentes. Borda com feather
por distancia + despill (despremultiplica o preto do JPEG).
Cada icone e normalizado para caber em 112 px numa celula de
128, centrado. Saida: PNG + .b64.txt (export Android).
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
    "~/workspace/user/files/438208_1_v1ad.png")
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


def alpha_limpo(rgb):
    """rgb float 0..1 HxWx3 -> alpha 0..1 sem halo preto."""
    lum = rgb.max(axis=2)
    # Fundo: quase preto conectado a borda da celula.
    quase_preto = lum < 0.16
    rotulos, _ = ndimage.label(quase_preto)
    borda = np.unique(np.concatenate([
        rotulos[0, :], rotulos[-1, :],
        rotulos[:, 0], rotulos[:, -1]]))
    fundo = np.isin(rotulos, borda[borda > 0])
    # Feather: distancia ao fundo solido vira rampa de alpha
    # so na faixa de transicao (pixels escuros de borda).
    dist = ndimage.distance_transform_edt(~fundo)
    alpha = np.clip(dist / 2.2, 0.0, 1.0)
    # Pixels claros sao solidos mesmo colados ao fundo.
    alpha = np.maximum(alpha, np.clip((lum - 0.10) / 0.18, 0, 1))
    alpha[fundo & (lum < 0.05)] = 0.0
    return alpha


def recortar(celula_rgb, preencher_buracos=False):
    rgb = celula_rgb.astype(np.float64) / 255.0
    alpha = alpha_limpo(rgb)
    solido = None
    if preencher_buracos:
        # Minerios: facetas escuras internas nao sao buracos;
        # fecho morfologico sela as fendas ate a borda.
        mascara = ndimage.binary_closing(
            alpha > 0.3, structure=np.ones((9, 9)))
        solido = ndimage.binary_fill_holes(mascara)
        alpha = np.maximum(alpha, solido.astype(np.float64))
    # Despill contido: o JPEG mistura preto na borda;
    # despremultiplica no maximo 1,6x (sem franja branca).
    a = np.maximum(alpha, 0.62)[..., None]
    rgb_limpo = np.clip(rgb / a, 0, 1)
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
        icone = recortar(np.asarray(celula), 13 <= i <= 17)
        atlas.alpha_composite(icone, (cx * CELULA, cy * CELULA))
        alfa = np.asarray(icone)[..., 3]
        print(f"{i:2d} {nome:18s} alpha>0 "
              f"{(alfa > 0).mean():.2%} solido {(alfa > 250).mean():.2%}")
    # Quantizado 256 cores: 1,0 MB -> ~0,22 MB sem perda
    # visivel a 44-64 px (tamanho real no HUD/mochila).
    atlas = atlas.quantize(
        colors=256, method=Image.Quantize.FASTOCTREE)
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
