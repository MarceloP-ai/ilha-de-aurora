"""Texturas/paleta da folha da arvore
(390390_13_h8fq.png, 2026-12-14). A folha nao traz
amostras seamless separadas, por isso cada textura e
gerada da paleta real recortada da vista (folha
clara/media/escura, casca, relva, terra da base):
ruido pixelado toroidal (repete sem costura) com as
cores medidas, na familia pixelada do jogo.
Saida: materiais/texturas/arvore_*.png + atlas 3x2.
"""
import math
import os
import random
import statistics
import sys
from collections import Counter

from PIL import Image, ImageEnhance

RAIZ = os.path.abspath(sys.argv[1]) if len(sys.argv) > 1 \
    else os.path.dirname(os.path.dirname(
        os.path.abspath(__file__)))
FOLHA = os.path.expanduser(
    "~/workspace/user/files/390390_13_h8fq.png")
SAIDA = os.path.join(RAIZ, "materiais", "texturas")
os.makedirs(SAIDA, exist_ok=True)

# Recortes (x0, y0, x1, y1) na folha 2048x1151,
# em zonas interiores de cada material.
RECORTES = {
    "arvore_folha_clara": ((762, 128, 832, 198), "folha"),
    "arvore_folha_media": ((255, 245, 328, 318), "folha"),
    "arvore_folha_escura": ((642, 238, 712, 312), "folha"),
    "arvore_casca": ((282, 405, 322, 495), "casca"),
    "arvore_relva": ((170, 530, 420, 546), "relva"),
    "arvore_terra": ((180, 550, 400, 572), "terra"),
}


def paleta(recorte, n=9):
    """Cores dominantes do recorte, ordenadas por
    luminancia (escura -> clara)."""
    img = recorte.convert("RGB").resize((48, 48))
    img = img.quantize(colors=32,
                       method=Image.MEDIANCUT).convert("RGB")
    contagem = Counter(img.getdata())
    cores = [c for c, _ in contagem.most_common(24)]
    cores.sort(key=lambda c: 0.3 * c[0] + 0.59 * c[1]
               + 0.11 * c[2])
    # Amostra uniforme da gama para nao achatar.
    if len(cores) > n:
        passo = (len(cores) - 1) / (n - 1)
        cores = [cores[round(i * passo)] for i in range(n)]
    return cores


def ruido_toroidal(rng, celulas_x, celulas_y, tamanho=64):
    """Ruido de valor com wrap (seamless), 0..1."""
    grade = [[rng.random() for _ in range(celulas_x)]
             for _ in range(celulas_y)]
    saida = []
    for y in range(tamanho):
        linha = []
        gy = y / tamanho * celulas_y
        y0 = int(math.floor(gy)) % celulas_y
        y1 = (y0 + 1) % celulas_y
        fy = gy - math.floor(gy)
        fy = fy * fy * (3 - 2 * fy)
        for x in range(tamanho):
            gx = x / tamanho * celulas_x
            x0 = int(math.floor(gx)) % celulas_x
            x1 = (x0 + 1) % celulas_x
            fx = gx - math.floor(gx)
            fx = fx * fx * (3 - 2 * fx)
            v = (grade[y0][x0] * (1 - fx) * (1 - fy)
                 + grade[y0][x1] * fx * (1 - fy)
                 + grade[y1][x0] * (1 - fx) * fy
                 + grade[y1][x1] * fx * fy)
            linha.append(v)
        saida.append(linha)
    return saida


def gerar(cores, tipo, semente):
    rng = random.Random(semente)
    if tipo == "casca":
        # Veio vertical: varia depressa em x, devagar em y.
        ruido = ruido_toroidal(rng, 16, 4)
        detalhe = ruido_toroidal(rng, 32, 8)
    elif tipo == "terra":
        ruido = ruido_toroidal(rng, 10, 10)
        detalhe = ruido_toroidal(rng, 24, 24)
    else:
        ruido = ruido_toroidal(rng, 9, 9)
        detalhe = ruido_toroidal(rng, 22, 22)
    img = Image.new("RGB", (64, 64))
    px = img.load()
    for y in range(64):
        for x in range(64):
            v = ruido[y][x] * 0.72 + detalhe[y][x] * 0.28
            if tipo == "terra":
                # Estratos horizontais da lateral da base.
                banda = 0.5 + 0.5 * math.sin(
                    y / 64 * math.tau * 3)
                v = v * 0.55 + banda * 0.45
            if tipo == "casca" and (x % 16) in (0, 1):
                v *= 0.72  # sulcos verticais
            idx = int(v * len(cores))
            idx = max(0, min(len(cores) - 1, idx))
            if rng.random() < 0.05:  # salpico pixel
                idx = max(0, min(len(cores) - 1,
                                 idx + rng.choice((-2, 2))))
            px[x, y] = cores[idx]
    return img.resize((256, 256), Image.NEAREST)


def mediana(img):
    px = list(img.resize((32, 32)).getdata())
    return tuple(int(statistics.median(c))
                 for c in zip(*px))


def main():
    folha = Image.open(FOLHA)
    print("folha", folha.size)
    texturas = {}
    for i, (nome, (caixa, tipo)) in enumerate(
            RECORTES.items()):
        cores = paleta(folha.crop(caixa))
        tex = gerar(cores, tipo, 1400 + i * 17)
        # A luz ambiente do laboratorio lava as cores;
        # escurece e satura para ler como na folha.
        tex = ImageEnhance.Color(tex).enhance(1.18)
        tex = ImageEnhance.Brightness(tex).enhance(
            0.80 if tipo in ("folha", "relva") else 0.88)
        caminho = os.path.join(SAIDA, nome + ".png")
        tex.save(caminho)
        texturas[nome] = tex
        print(nome, "recorte", caixa,
              "mediana #%02x%02x%02x" % mediana(tex),
              "paleta", ["#%02x%02x%02x" % c
                         for c in cores],
              os.path.getsize(caminho), "bytes")
    ordem = list(RECORTES.keys())
    atlas = Image.new("RGB", (768, 512))
    for i, nome in enumerate(ordem):
        atlas.paste(texturas[nome],
                    ((i % 3) * 256, (i // 3) * 256))
    caminho = os.path.join(SAIDA, "arvore_atlas.png")
    atlas.save(caminho)
    print("atlas", caminho, os.path.getsize(caminho))


if __name__ == "__main__":
    main()
