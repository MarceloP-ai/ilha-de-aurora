"""Extrai as 4 amostras da folha 399643_24_gmy6.png por destino.

Destinos: folhas_verdes, folhas_secas, galho (casca rodada para os
veios correrem ao longo do galho) e frutinha (so a cor: a amostra
tem sombreamento de esfera, entao o contraste e achatado).
Crossfade simetrico de bordas para repetir sem costura dura.
Uso: python3 tools/amontoado_folhas/extrair_texturas.py
(Python do sistema, com PIL). Saida: atlas partilhado 2x2
materiais/texturas/amontoado_folhas_atlas.png (512x512;
celula 256 com amostra 192 centrada e gutter de 32 px com
wrap da propria amostra, para mipmaps nao sangrarem entre
celulas). Celulas: (0,0) folhas_verdes, (1,0) folhas_secas,
(0,1) galho, (1,1) frutinha.
"""
import os

import numpy as np
from PIL import Image, ImageEnhance

BASE = os.path.dirname(os.path.abspath(__file__))
SRC = "/home/hatch/workspace/user/files/399643_24_gmy6.png"
# Limites medidos das amostras na folha 2048x1152.
BOXES = {
    "folhas_verdes": (79, 664, 504, 1090),
    "folhas_secas": (568, 664, 992, 1090),
    "galho": (1056, 664, 1480, 1090),
    "frutinha": (1544, 664, 1969, 1090),
}
TAM = 192


def crossfade(c):
    orig = np.asarray(c).astype(np.float32)
    a = orig.copy()
    w = 16
    for i in range(w):
        t = 0.5 * ((w - i) / w) ** 2
        a[:, i] = orig[:, i] * (1 - t) + orig[:, -1 - i] * t
        a[:, -1 - i] = orig[:, -1 - i] * (1 - t) + orig[:, i] * t
    orig = a.copy()
    for i in range(w):
        t = 0.5 * ((w - i) / w) ** 2
        a[i, :] = orig[i, :] * (1 - t) + orig[-1 - i, :] * t
        a[-1 - i, :] = orig[-1 - i, :] * (1 - t) + orig[i, :] * t
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


CELULAS = {"folhas_verdes": (0, 0), "folhas_secas": (1, 0),
           "galho": (0, 1), "frutinha": (1, 1)}
GUTTER = 32


def amostra(im, nome, box):
    # Recorte interno de 10 px: sem borda da folha.
    inner = (box[0] + 10, box[1] + 10, box[2] - 10, box[3] - 10)
    c = im.crop(inner)
    if nome == "galho":
        # Veios horizontais na folha -> verticais, para
        # correrem ao longo do comprimento (UV v) do galho.
        c = c.rotate(90, expand=True)
    if nome == "frutinha":
        # So a cor: centro da amostra, contraste achatado
        # para apagar o sombreamento de esfera.
        w, h = c.size
        c = c.crop((int(w * 0.30), int(h * 0.55),
                    int(w * 0.70), int(h * 0.92)))
        c = ImageEnhance.Contrast(c).enhance(0.45)
        c = ImageEnhance.Color(c).enhance(1.25)
        c = ImageEnhance.Brightness(c).enhance(0.98)
    # Pixel legivel: reduz e amplia sem suavizar tudo.
    c = c.resize((96, 96), Image.LANCZOS).resize(
        (TAM, TAM), Image.NEAREST)
    if nome in ("folhas_verdes", "folhas_secas"):
        c = ImageEnhance.Contrast(c).enhance(1.06)
    return crossfade(c)


def main():
    im = Image.open(SRC).convert("RGB")
    celula = TAM + 2 * GUTTER
    atlas = Image.new("RGB", (celula * 2, celula * 2))
    for nome, box in BOXES.items():
        c = amostra(im, nome, box)
        # Gutter com wrap da propria amostra (tile 3x3 cortado):
        # o shader amostra so o miolo 192, os mipmaps leem o
        # gutter da mesma textura em vez da celula vizinha.
        grande = Image.new("RGB", (TAM * 3, TAM * 3))
        for ty in range(3):
            for tx in range(3):
                grande.paste(c, (tx * TAM, ty * TAM))
        com_gutter = grande.crop((TAM - GUTTER, TAM - GUTTER,
                                  TAM + TAM + GUTTER,
                                  TAM + TAM + GUTTER))
        cx, cy = CELULAS[nome]
        atlas.paste(com_gutter, (cx * celula, cy * celula))
        a = np.asarray(c).astype(float)
        costura = float(np.abs(a[:, 0] - a[:, -1]).mean()
                        + np.abs(a[0, :] - a[-1, :]).mean()) / 2
        print(nome, "celula", (cx, cy), "costura", round(costura, 2))
    raiz = os.path.abspath(os.path.join(BASE, "..", ".."))
    saida = os.path.join(raiz, "materiais", "texturas",
                         "amontoado_folhas_atlas.png")
    atlas.save(saida)
    print("atlas", atlas.size, os.path.getsize(saida), "bytes", saida)


if __name__ == "__main__":
    main()
