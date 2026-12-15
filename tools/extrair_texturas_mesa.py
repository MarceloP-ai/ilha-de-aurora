"""Texturas da folha da mesa de trabalho
(390766_17_dnli.png, 2026-12-14). Recorta as 5
amostras seamless da folha (madeira clara, madeira
escura, corda, tecido, metal de brinquedo), sem a
moldura arredondada nem os parafusos do metal, e
espelha 2x2 para repetir sem costura mantendo cor
e contraste originais. Saida:
materiais/texturas/mesa_*.png + atlas 3x2.
"""
import os
import statistics
import sys

from PIL import Image, ImageEnhance

RAIZ = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 \
    else os.path.dirname(os.path.dirname(
        os.path.abspath(__file__)))
FOLHA = os.path.expanduser(
    "~/workspace/user/files/390766_17_dnli.png")
SAIDA = os.path.join(RAIZ, "materiais", "texturas")
os.makedirs(SAIDA, exist_ok=True)

# Amostras na folha 2048x1152: quadrados de 120 px
# em x=1540/1693/1846, y=703/911. Recorte interior
# (x0, y0, x1, y1) sem moldura/sombra da borda.
RECORTES = {
    "mesa_madeira_clara": (1552, 715, 1648, 811),
    "mesa_madeira_escura": (1705, 715, 1801, 811),
    "mesa_corda": (1552, 923, 1648, 1019),
    "mesa_tecido": (1705, 923, 1801, 1019),
    # Metal: interior sem os 4 parafusos dos cantos.
    "mesa_metal": (1870, 935, 1942, 1007),
}


def espelhar(img):
    """2x2 espelhado: repete sem costura."""
    w, h = img.size
    saida = Image.new("RGB", (w * 2, h * 2))
    saida.paste(img, (0, 0))
    saida.paste(img.transpose(Image.FLIP_LEFT_RIGHT),
                (w, 0))
    saida.paste(img.transpose(Image.FLIP_TOP_BOTTOM),
                (0, h))
    saida.paste(img.transpose(Image.ROTATE_180),
                (w, h))
    return saida


def mediana(img):
    px = list(img.resize((32, 32)).getdata())
    return tuple(int(statistics.median(c))
                 for c in zip(*px))


def main():
    folha = Image.open(FOLHA).convert("RGB")
    print("folha", folha.size)
    texturas = {}
    for nome, caixa in RECORTES.items():
        recorte = folha.crop(caixa)
        tex = espelhar(recorte).resize(
            (192, 192), Image.NEAREST)
        # Cor/contraste da amostra preservados; leve
        # escurecida para a luz do lab nao lavar.
        tex = ImageEnhance.Color(tex).enhance(1.06)
        tex = ImageEnhance.Brightness(tex).enhance(0.94)
        caminho = os.path.join(SAIDA, nome + ".png")
        tex.save(caminho)
        texturas[nome] = tex
        print(nome, "recorte", caixa,
              "mediana #%02x%02x%02x" % mediana(tex),
              os.path.getsize(caminho), "bytes")
    ordem = list(RECORTES.keys())
    atlas = Image.new("RGB", (576, 384),
                      (246, 241, 228))
    for i, nome in enumerate(ordem):
        atlas.paste(texturas[nome],
                    ((i % 3) * 192, (i // 3) * 192))
    caminho = os.path.join(SAIDA, "mesa_atlas.png")
    atlas.save(caminho)
    print("atlas", caminho, os.path.getsize(caminho))


if __name__ == "__main__":
    main()
