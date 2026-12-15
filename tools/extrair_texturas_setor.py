"""Texturas do setor da ilha (folhas 390781_19_nfqc
e 390782_20_vnd6, 2026-12-14) -- laboratorio.
Recorta as amostras das duas folhas (terreno 24x24
+ falésia/caverna/props), sem moldura, e espelha
2x2 para repetir sem costura mantendo cor e
contraste originais. Cogumelos e lanterna sao
amostras de objeto (nao seamless): recorte direto,
destino = cores/detalhe dos props. Saida:
materiais/texturas/setor_*.png + atlas 4x3.
"""
import os
import sys

from PIL import Image

RAIZ = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 \
    else os.path.dirname(os.path.dirname(
        os.path.abspath(__file__)))
SAIDA = os.path.join(RAIZ, "materiais", "texturas")
os.makedirs(SAIDA, exist_ok=True)

FOLHA1 = os.path.expanduser(
    "~/workspace/user/files/390781_19_nfqc.png")
FOLHA2 = os.path.expanduser(
    "~/workspace/user/files/390782_20_vnd6.png")

# Amostras nas folhas 2048x1151 (recorte interior,
# sem moldura): (folha, x0, y0, x1, y1, espelhar)
RECORTES = {
    "setor_grama": (1, 1640, 754, 1744, 834, True),
    "setor_terra": (1, 1784, 754, 1888, 834, True),
    "setor_agua": (1, 1570, 934, 1674, 1018, True),
    "setor_espuma": (1, 1714, 934, 1818, 1018, True),
    "setor_caminho": (1, 1857, 934, 1961, 1018, True),
    "setor_pedra_falesia": (2, 1570, 754, 1674, 848, True),
    "setor_pedra_escada": (2, 1714, 754, 1818, 848, True),
    "setor_tronco": (2, 1857, 754, 1961, 848, True),
    "setor_folhagem": (2, 1570, 934, 1674, 1032, True),
    "setor_cogumelos": (2, 1714, 934, 1818, 1032, False),
    "setor_lanterna": (2, 1857, 934, 1961, 1032, False),
}
ORDEM_ATLAS = [
    "setor_grama", "setor_terra", "setor_agua",
    "setor_espuma", "setor_caminho",
    "setor_pedra_falesia", "setor_pedra_escada",
    "setor_tronco", "setor_folhagem",
    "setor_cogumelos", "setor_lanterna",
]


def espelhar(img):
    """2x2 espelhado + fusao das bordas: repete
    sem costura nem linha de espelho."""
    import numpy as np
    w, h = img.size
    saida = Image.new("RGB", (w * 2, h * 2))
    saida.paste(img, (0, 0))
    saida.paste(img.transpose(Image.FLIP_LEFT_RIGHT),
                (w, 0))
    saida.paste(img.transpose(Image.FLIP_TOP_BOTTOM),
                (0, h))
    saida.paste(img.transpose(Image.ROTATE_180), (w, h))
    a = np.asarray(saida).astype(np.float32)
    # Desloca meia textura e funde a cruz central,
    # onde ficariam as linhas de espelho.
    a = np.roll(a, (h // 2, w // 2), axis=(0, 1))
    faixa = 18
    for eixo, centro in ((1, w), (0, h)):
        for d in range(-faixa, faixa):
            peso = 0.5 + d / (2.0 * faixa)
            i = centro + d
            j = centro - d - 1
            if eixo == 1:
                a[:, i] = a[:, i] * peso \
                    + a[:, j] * (1.0 - peso)
            else:
                a[i, :] = a[i, :] * peso \
                    + a[j, :] * (1.0 - peso)
    return Image.fromarray(
        np.clip(a, 0, 255).astype("uint8"))


def main():
    folhas = {1: Image.open(FOLHA1).convert("RGB"),
              2: Image.open(FOLHA2).convert("RGB")}
    imagens = {}
    for nome, (folha, x0, y0, x1, y1, esp) \
            in RECORTES.items():
        recorte = folhas[folha].crop((x0, y0, x1, y1))
        if esp:
            recorte = espelhar(recorte)
        recorte = recorte.resize((256, 256),
                                 Image.NEAREST)
        imagens[nome] = recorte
        caminho = os.path.join(SAIDA, nome + ".png")
        recorte.save(caminho)
        print(nome, recorte.size,
              os.path.getsize(caminho))
    atlas = Image.new("RGB", (1024, 768))
    for i, nome in enumerate(ORDEM_ATLAS):
        atlas.paste(imagens[nome],
                    ((i % 4) * 256, (i // 4) * 256))
    caminho = os.path.join(SAIDA, "setor_atlas.png")
    atlas.save(caminho)
    print("setor_atlas", atlas.size,
          os.path.getsize(caminho))


if __name__ == "__main__":
    main()
