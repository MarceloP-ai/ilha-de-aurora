#!/usr/bin/env python3
"""Extrai as amostras da folha de texturas do Pequeno Bosque
(399436_20_m9ja.png, JPEG 2048x1152) para um atlas de producao
4x3 de celulas 256x256, um destino por celula, com
crossfade de bordas para repeticao sem costura.

Destinos (linha, coluna):
 0 folhagem        1 casca          2 casca_pinheiro  3 topo_tronco
 4 grama           5 terra_raizes   6 rocha           7 madeira_morta
 8 arbusto         9 flores        10 folha_caida    11 cogumelo
"""
from PIL import Image, ImageEnhance
import numpy as np
import os

FONTE = os.path.expanduser(
    "~/workspace/user/files/399436_20_m9ja.png")
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)),
                     "..", "materiais", "texturas",
                     "bosque_atlas.png")
CEL = 256

# Recortes (x0, y0, x1, y1) medidos na folha 2048x1152,
# dentro de cada amostra, sem rotulos nem molduras.
RECORTES = [
    # Todos quadrados: nenhum destino e esticado para
    # caber na celula (auditoria 2026-12-16).
    ("folhagem",      (210, 286, 364, 440)),
    ("casca",         (1760, 286, 1914, 440)),
    ("casca_pinheiro", (560, 286, 714, 440)),
    ("topo_tronco",   (879, 287, 975, 383)),
    ("grama",         (86, 505, 216, 635)),
    ("terra_raizes",  (692, 505, 822, 635)),
    ("rocha",         (1490, 870, 1610, 990)),
    ("madeira_morta", (556, 715, 706, 865)),
    ("arbusto",       (86, 932, 224, 1070)),
    ("flores",        (260, 942, 398, 1080)),
    ("folha_caida",   (1878, 948, 1962, 1032)),
    ("cogumelo",      (914, 800, 962, 836)),
]


def sem_costura(img: Image.Image, faixa: int = 24) -> Image.Image:
    """Crossfade com a copia deslocada de meia celula nas
    bordas: a repeticao fecha sem linha dura."""
    a = np.asarray(img).astype(np.float32)
    h, w = a.shape[:2]
    deslocada = np.roll(np.roll(a, h // 2, axis=0), w // 2, axis=1)
    # Peso da copia deslocada: 0.5 nas bordas, 0 no centro.
    def peso(n):
        i = np.arange(n, dtype=np.float32)
        d = np.minimum(i, n - 1 - i)
        return np.clip(0.5 - d / (2.0 * faixa), 0.0, 0.5)
    wy = peso(h)[:, None, None]
    wx = peso(w)[None, :, None]
    wgt = np.maximum(wx, wy)
    # Onde a copia entra, a original sai na mesma medida
    # no lado oposto: soma dos pesos = 1 em toda a celula.
    saida = a * (1.0 - wgt) + deslocada * wgt
    return Image.fromarray(np.clip(saida, 0, 255).astype(np.uint8))


def diferenca_borda(img: Image.Image) -> float:
    a = np.asarray(img).astype(np.float32)
    dx = np.abs(a[:, 0] - a[:, -1]).mean()
    dy = np.abs(a[0, :] - a[-1, :]).mean()
    return float(max(dx, dy))


def main() -> None:
    folha = Image.open(FONTE).convert("RGB")
    atlas = Image.new("RGB", (CEL * 4, CEL * 3))
    for idx, (nome, caixa) in enumerate(RECORTES):
        bruto = folha.crop(caixa)
        if bruto.width != bruto.height:
            # Motivo nao quadrado: completa com a cor da
            # borda, nunca estica o desenho.
            lado = max(bruto.size)
            fundo = Image.new("RGB", (lado, lado),
                              bruto.getpixel((0, 0)))
            fundo.paste(bruto, ((lado - bruto.width) // 2,
                                (lado - bruto.height) // 2))
            bruto = fundo
        recorte = bruto.resize(
            (CEL, CEL), Image.LANCZOS)
        if nome == "madeira_morta":
            # Grao ao longo do tronco: no cilindro o eixo
            # do comprimento e o V, por isso roda 90 graus.
            recorte = recorte.rotate(90, expand=True)
        if nome in ("folhagem", "arbusto"):
            # Levanta as sombras sem lavar a cor original:
            # a copa lia densa e escura no lado norte.
            recorte = ImageEnhance.Brightness(recorte).enhance(1.13)
            recorte = ImageEnhance.Color(recorte).enhance(0.96)
        if nome == "rocha":
            recorte = ImageEnhance.Color(recorte).enhance(0.82)
        if nome == "topo_tronco":
            # Aneis centrados; fora do circulo fica casca
            # escura em vez do tronco deslocado da folha.
            a = np.asarray(recorte).astype(np.float32)
            yy, xx = np.mgrid[0:CEL, 0:CEL]
            fora = ((xx - CEL / 2) ** 2
                    + (yy - CEL / 2) ** 2) > (CEL * 0.49) ** 2
            a[fora] = a[fora] * 0.35 + np.array([52, 34, 20]) * 0.65
            recorte = Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))
        antes = diferenca_borda(recorte)
        # Topo do tronco e cogumelo sao motivos centrados,
        # nao repetem: sem crossfade.
        if nome not in ("topo_tronco", "cogumelo"):
            recorte = sem_costura(recorte)
        depois = diferenca_borda(recorte)
        print(f"{nome:16s} recorte={caixa} "
              f"borda {antes:5.1f} -> {depois:5.1f}")
        atlas.paste(recorte,
                    ((idx % 4) * CEL, (idx // 4) * CEL))
    atlas.save(SAIDA)
    print("atlas", SAIDA, atlas.size,
          os.path.getsize(SAIDA), "bytes")


if __name__ == "__main__":
    main()
