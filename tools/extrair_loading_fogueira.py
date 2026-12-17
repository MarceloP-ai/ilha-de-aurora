#!/usr/bin/env python3
"""Extrai o fundo da fogueira e a silhueta do Nino a correr.

A arte gerada pelo Marcelo (402629_5_mxp3.png, JPEG
2048x1152 apesar da extensao) traz duas coisas numa so
imagem: em cima, a cena noturna do Nino sentado a beira
da fogueira com a cabana atras (2048x710); em baixo, 8
quadros da silhueta do Nino a correr com uma tocha,
sobre o quadriculado de "transparencia" desenhado na
propria imagem (nao e alfa de verdade).

Saidas:
- ui/loading_fogueira.png (1600x900): recorte 16:9 da
  cena centrado no Nino, na fogueira e na cabana
  (x 380..1642 da arte), sem esticar.
- ui/nino_correndo.png (1024x512 RGBA): folha de
  sprites 4x2, celulas de 256x256, silhuetas extraidas
  por cor (azul-marinho escuro + chama saturada) com o
  quadriculado removido, pes alinhados na mesma linha
  de chao e quadros na ordem de leitura (linha de cima
  0..3, linha de baixo 4..7). A animacao e o avanco
  sobre a barra vivem em ui/loading.gd.
"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path.home() / "workspace/user/files/402629_5_mxp3.png"
FUNDO = ROOT / "ui/loading_fogueira.png"
SPRITE = ROOT / "ui/nino_correndo.png"

CENA_ALTURA = 710          # cena termina em y=710; quadriculado depois
RECORTE_X = 380            # recorte 16:9: Nino + fogueira + cabana
RECORTE_LARGURA = 1262     # 710 * 16/9
CELULA = 256
QUADRO_ALTURA = 224        # altura util da silhueta dentro da celula
CHAO = 240                 # linha dos pes dentro da celula


def fundo(img: Image.Image) -> None:
    cena = img.crop((RECORTE_X, 0,
                     RECORTE_X + RECORTE_LARGURA, CENA_ALTURA))
    cena = cena.resize((1600, 900), Image.Resampling.LANCZOS)
    cena.save(FUNDO, optimize=True)
    print("ui/loading_fogueira.png 1600x900")


def quadros(img: Image.Image) -> list[Image.Image]:
    arr = np.asarray(img).astype(np.int16)
    faixa = arr[CENA_ALTURA + 1:, :, :]
    maior = faixa.max(axis=2)
    menor = faixa.min(axis=2)
    # Silhueta: azul-marinho escuro. Chama/tocha: saturada.
    # Quadriculado: claro e sem saturacao.
    mascara = (maior < 170) | ((maior - menor) > 60)
    rotulos, _ = ndimage.label(mascara)
    pecas = []
    for i, fatia in enumerate(ndimage.find_objects(rotulos), 1):
        area = int((rotulos[fatia] == i).sum())
        if area > 2000:  # so as 8 silhuetas, sem poeira do JPEG
            pecas.append((fatia[0].start, fatia[1].start, i, fatia))
    # Ordem de leitura: linha de cima primeiro, depois a de baixo.
    pecas.sort(key=lambda p: (p[0] // 100, p[1]))
    assert len(pecas) == 8, f"esperava 8 quadros, achei {len(pecas)}"

    # Alfa suave a partir da mascara: erode 1 px para tirar
    # a franja clara do quadriculado e desfoca a borda.
    alfa = Image.fromarray((mascara * 255).astype(np.uint8))
    alfa = alfa.filter(ImageFilter.MinFilter(3))
    alfa = alfa.filter(ImageFilter.GaussianBlur(1.2))
    rgba = np.dstack([faixa.astype(np.uint8),
                      np.asarray(alfa)]).astype(np.uint8)
    # Onde o alfa e parcial, empurra a cor para longe do
    # quadriculado claro (descontamina a franja).
    parcial = (rgba[:, :, 3] > 0) & (rgba[:, :, 3] < 250)
    escuro = rgba[:, :, :3].max(axis=2) < 200
    rgba[parcial & escuro, :3] = np.minimum(
        rgba[parcial & escuro, :3], 90)
    folha = Image.fromarray(rgba, "RGBA")

    quadros = []
    for _, _, _, fatia in pecas:
        caixa = (fatia[1].start, fatia[0].start,
                 fatia[1].stop, fatia[0].stop)
        quadro = folha.crop(caixa)
        escala = QUADRO_ALTURA / quadro.height
        quadro = quadro.resize(
            (round(quadro.width * escala), QUADRO_ALTURA),
            Image.Resampling.LANCZOS)
        celula = Image.new("RGBA", (CELULA, CELULA), (0, 0, 0, 0))
        celula.alpha_composite(
            quadro, ((CELULA - quadro.width) // 2,
                     CHAO - QUADRO_ALTURA))
        quadros.append(celula)
    return quadros


def sprite(img: Image.Image) -> None:
    folha = Image.new("RGBA", (CELULA * 4, CELULA * 2), (0, 0, 0, 0))
    for i, quadro in enumerate(quadros(img)):
        folha.alpha_composite(
            quadro, ((i % 4) * CELULA, (i // 4) * CELULA))
    folha.save(SPRITE, optimize=True)
    print("ui/nino_correndo.png 1024x512 (8 quadros 256x256)")


if __name__ == "__main__":
    imagem = Image.open(SOURCE).convert("RGB")
    fundo(imagem)
    sprite(imagem)
