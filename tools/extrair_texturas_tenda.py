#!/usr/bin/env python3
"""Extrai as texturas da tenda improvisada da folha de
amostras do Marcelo (389470_6_d67f.png, 2048x2048, quatro
amostras grandes: vara de madeira, lona verde, corda e
pedras redondas com musgo), aprovada por ele em
2026-12-14 depois da analise da folha anterior (madeira e
pedra liam como parede; agora sao vara rustica e pedra
solta de ancoragem).

Uso: python3 tools/extrair_texturas_tenda.py <folha.png>
Saida: materiais/texturas/tenda_*.png (256x256, tileaveis)
+ tenda_atlas.png (3x2: madeira/lona/corda/pedra/terra/
ponta) usado pelas 5 partes individuais da tenda no
laboratorio. Madeira/lona/corda/pedra sao RECORTES DIRETOS
das amostras (sem detalhe procedural por cima): uma faixa
de uma so vara (sem a junta entre varas, veio ao comprido
no eixo V do cilindro), o miolo liso da lona (dobras do
topo da amostra fora; a dobra real vem da geometria
drapeada), uma so corda da amostra e as pedras redondas
inteiras. Tileaveis por mistura de bordas (madeira/lona/
corda) e espelho 2x2 (pedra), com a COR E O CONTRASTE
ORIGINAIS das amostras (nada de normalizar brilho: isso
estourava os claros e a textura lia lisa na camera do
jogo). A folha nao traz amostra de terra: o piso mantem
textura procedural deterministica; a ponta e aneis sobre
a madeira extraida.
"""
import hashlib
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "materiais", "texturas")

# Recortes (x0, y0, x1, y1) das amostras na folha
# 2048x2048 (amostras ~872x872: madeira/lona em
# y 102..975, corda/pedra em y 1073..1947).
CROPS = {
    # Faixa de UMA vara (juntas entre varas a x~314/530/
    # 753): recorte entre as juntas, veio vertical = eixo
    # V do cilindro, acompanha o comprimento da vara.
    "tenda_madeira": (345, 260, 500, 710),
    # Miolo liso da lona, abaixo das dobras desenhadas no
    # topo da amostra e fora da mancha central.
    "tenda_lona": (1400, 280, 1860, 740),
    # Uma so corda da amostra (fronteiras escuras entre
    # cordas a x~319/426): torcao grande e legivel, sem
    # comprimir demais no eixo V.
    "tenda_corda": (317, 1250, 427, 1700),
    # Pedras redondas com musgo: quarto da amostra, para
    # cada pedra ler grande na pedra de ancoragem.
    "tenda_pedra": (1300, 1300, 1706, 1706),
}
ORDEM_ATLAS = ["tenda_madeira", "tenda_lona", "tenda_corda",
               "tenda_pedra", "tenda_terra", "tenda_ponta"]


def tileable(img, feather=42):
    a = np.asarray(img).astype(np.float32)
    h, w = a.shape[:2]
    sh = np.roll(np.roll(a, h // 2, 0), w // 2, 1)
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.minimum(np.minimum(xx, w - 1 - xx),
                   np.minimum(yy, h - 1 - yy)).astype(np.float32)
    t = np.clip(d / feather, 0, 1)[..., None]
    t = t * t * (3 - 2 * t)
    return Image.fromarray(np.clip(a * t + sh * (1 - t), 0, 255).astype(np.uint8))


def tileable_vertical(img, feather=40):
    """Emenda so no eixo V (comprimento da vara/corda):
    mistura com a copia deslocada meia altura junto as
    bordas horizontais, sem borrar o veio/torcao."""
    a = np.asarray(img).astype(np.float32)
    h = a.shape[0]
    sh = np.roll(a, h // 2, 0)
    yy = np.arange(h, dtype=np.float32)
    d = np.minimum(yy, h - 1 - yy)
    t = np.clip(d / feather, 0, 1)[:, None, None]
    t = t * t * (3 - 2 * t)
    return Image.fromarray(
        np.clip(a * t + sh * (1 - t), 0, 255).astype(np.uint8))


def tileable_horizontal(img, feather=28):
    """Emenda no eixo U: mistura com a copia deslocada
    meia largura junto as bordas verticais (a fase da
    torcao nao fecha exata entre cordas vizinhas)."""
    a = np.asarray(img).astype(np.float32)
    w = a.shape[1]
    sh = np.roll(a, w // 2, 1)
    xx = np.arange(w, dtype=np.float32)
    d = np.minimum(xx, w - 1 - xx)
    t = np.clip(d / feather, 0, 1)[None, :, None]
    t = t * t * (3 - 2 * t)
    return Image.fromarray(
        np.clip(a * t + sh * (1 - t), 0, 255).astype(np.uint8))


def espelhar_horizontal(img):
    """256 de largura por espelho da metade: emenda perfeita
    no eixo U (volta do cilindro) sem borrar o veio."""
    base = img.resize((128, 256), Image.LANCZOS)
    out = Image.new("RGB", (256, 256))
    out.paste(base, (0, 0))
    out.paste(base.transpose(Image.FLIP_LEFT_RIGHT), (128, 0))
    return out


def espelhar_tileavel(img):
    """256x256 por espelho 2x2 do recorte: emenda perfeita
    nos dois eixos (a folha ja anuncia amostras seamless;
    o espelho garante a continuidade ao repetir no UV)."""
    base = img.resize((128, 128), Image.LANCZOS)
    out = Image.new("RGB", (256, 256))
    out.paste(base, (0, 0))
    out.paste(base.transpose(Image.FLIP_LEFT_RIGHT), (128, 0))
    out.paste(base.transpose(Image.FLIP_TOP_BOTTOM), (0, 128))
    out.paste(base.transpose(Image.ROTATE_180), (128, 128))
    return out


def emenda(img):
    """Diferenca media de cor entre bordas opostas (0 =
    tileavel perfeito)."""
    a = np.asarray(img).astype(np.float32)
    return float(np.abs(a[:, 0] - a[:, -1]).mean()
                 + np.abs(a[0, :] - a[-1, :]).mean())


def normalizar(img, alvo=0.88):
    """Brilho medio alto: a textura da detalhe, a cor de
    vertice da a cor (multiplicacao no material)."""
    a = np.asarray(img).astype(np.float32) / 255.0
    lum = a.mean()
    if lum > 0.01:
        a = np.clip(a * (alvo / lum), 0, 1)
    return Image.fromarray((a * 255).astype(np.uint8))


def contraste(img, forca=1.28, saturacao=1.16):
    """Contraste/saturacao suaves SEM estourar: estica em
    torno da media e comprime os extremos (soft clip),
    para o detalhe ler a distancia da camera do jogo."""
    a = np.asarray(img).astype(np.float32) / 255.0
    media = a.mean(axis=(0, 1), keepdims=True)
    a = media + (a - media) * forca
    cinza = a.mean(axis=2, keepdims=True)
    a = cinza + (a - cinza) * saturacao
    a = np.clip(a, 0, 1)
    a = a * a * (3 - 2 * a) * 0.18 + a * 0.82
    return Image.fromarray((np.clip(a, 0, 1) * 255).astype(np.uint8))


def sintetizar(nome, crop):
    """Base sem formas: paleta amostrada dos pixeis do material
    no recorte da folha + manchas de ruido em varias escalas."""
    a = np.asarray(crop).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    if nome == "tenda_lona":
        mask = (g > r + 8) & (g > b + 8)
    elif nome == "tenda_pedra":
        mask = (np.abs(r - g) < 22) & (np.abs(g - b) < 22) & (r > 60) & (r < 205)
    elif nome == "tenda_terra":
        mask = (r > g + 12) & (g > b + 8) & (r > 125)
    elif nome == "tenda_corda":
        mask = (r > g + 10) & (g > b + 6) & (r > 105)
    else:  # madeira
        mask = (r > g + 14) & (g > b + 8) & (r > 65) & (r < 215)
    pixeis = a[mask]
    if len(pixeis) < 200:
        pixeis = a.reshape(-1, 3)
    escura = np.percentile(pixeis, 22, axis=0)
    media = np.percentile(pixeis, 55, axis=0)
    clara = np.percentile(pixeis, 85, axis=0)
    rng = np.random.default_rng(sum(nome.encode()) * 104729)
    campo = np.zeros((256, 256), np.float32)
    for escala, peso in ((8, 0.55), (24, 0.30), (64, 0.15)):
        camada = rng.random((escala, escala)).astype(np.float32)
        camada = np.asarray(Image.fromarray(
            (camada * 255).astype(np.uint8)).resize(
            (256, 256), Image.BICUBIC)).astype(np.float32) / 255.0
        campo += camada * peso
    campo = (campo - campo.min()) / max(0.001, campo.max() - campo.min())
    base = np.zeros((256, 256, 3), np.float32)
    baixo = campo < 0.5
    t = np.where(baixo, campo * 2, (campo - 0.5) * 2)[..., None]
    base = np.where(baixo[..., None],
                    escura * (1 - t) + media * t,
                    media * (1 - t) + clara * t)
    print(nome, "paleta", escura.astype(int), media.astype(int),
          clara.astype(int), "pixeis", len(pixeis))
    return Image.fromarray(np.clip(base, 0, 255).astype(np.uint8))



def detalhe(nome, img):
    a = np.asarray(img).astype(np.float32)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    rng = np.random.default_rng(sum(nome.encode()) * 7919)
    ruido = rng.normal(0, 5, (h, w))[..., None]
    if nome == "tenda_madeira":
        # Veio ao comprido (eixo V do cilindro) + nos.
        veio = 14 * np.sin(xx * 0.55 + 6 * np.sin(yy * 0.02))
        veio += 8 * np.sin(xx * 1.7 + yy * 0.05)
        a += veio[..., None] + ruido
        for _ in range(5):
            cx, cy = rng.uniform(0, w), rng.uniform(0, h)
            d = np.sqrt((xx - cx) ** 2 + ((yy - cy) * 2.2) ** 2)
            a -= (26 * np.exp(-d / 7.0))[..., None]
    elif nome == "tenda_lona":
        # Trama fina (sem costuras em grade: liam xadrez).
        trama = 7 * np.sin(xx * 3.1) + 7 * np.sin(yy * 3.1)
        a += trama[..., None] + ruido * 0.6
        # Torcao diagonal dos fios.
        torcao = 30 * np.sin((xx + yy) * 0.42)
        a += torcao[..., None] + ruido
    elif nome == "tenda_pedra":
        a += ruido * 1.6
        for _ in range(7):  # fissuras curtas
            x0, y0 = rng.uniform(0, w), rng.uniform(0, h)
            ang = rng.uniform(0, 6.28)
            for s in range(38):
                x = int(x0 + np.cos(ang) * s + rng.normal(0, 1.2))
                y = int(y0 + np.sin(ang) * s + rng.normal(0, 1.2))
                if 0 <= x < w and 0 <= y < h:
                    a[y, x] *= 0.55
    elif nome == "tenda_terra":
        a += ruido * 1.8
        for _ in range(260):  # graos e pedrinhas
            x, y = int(rng.uniform(0, w)), int(rng.uniform(0, h))
            r = int(rng.uniform(1, 4))
            a[max(0, y - r):y + r, max(0, x - r):x + r] *= \
                rng.uniform(0.7, 1.25)
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def ponta_madeira(base):
    """Aneis de crescimento para as pontas cortadas das varas."""
    a = np.asarray(base).astype(np.float32)
    h, w = a.shape[:2]
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    d = np.sqrt((xx - w / 2) ** 2 + (yy - h / 2) ** 2)
    aneis = 22 * np.sin(d * 0.55) + 10 * np.sin(d * 1.6)
    a = a * 0.96 + aneis[..., None]
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def save(img, name):
    path = os.path.join(OUT, name + ".png")
    img.save(path, optimize=True)
    print(name, img.size, os.path.getsize(path),
          hashlib.md5(open(path, "rb").read()).hexdigest())


def main():
    im = Image.open(sys.argv[1]).convert("RGB")
    tiles = {}
    for nome, caixa in CROPS.items():
        crop = im.crop(caixa)
        crop = crop.filter(ImageFilter.UnsharpMask(2, 60, 2))
        # Recorte direto, sem detalhe procedural por cima:
        # as amostras novas ja trazem veio/trama/torcao/
        # fissura legiveis. Madeira: espelho horizontal
        # (emenda na volta do cilindro) + mistura vertical.
        # Corda: so mistura vertical (as bordas do recorte
        # sao as linhas escuras entre cordas, a volta fecha
        # escuro com escuro; espelho fazia chevron). Lona:
        # mistura de bordas. Pedra: espelho 2x2.
        if nome == "tenda_madeira":
            crop = tileable_vertical(espelhar_horizontal(crop))
        elif nome == "tenda_corda":
            crop = tileable_horizontal(tileable_vertical(
                crop.resize((256, 256), Image.LANCZOS)))
        elif nome == "tenda_lona":
            crop = tileable(
                crop.resize((256, 256), Image.LANCZOS), 56)
        else:
            crop = espelhar_tileavel(crop)
        params = {"tenda_lona": (1.14, 1.35),
                  "tenda_pedra": (1.25, 0.85)}.get(nome, (1.22, 1.12))
        crop = contraste(crop, *params)
        tiles[nome] = crop
        print(nome, "emenda", round(emenda(crop), 3))
        save(crop, nome)
    # Terra: sem amostra na folha -- procedural deterministica
    # na paleta de terra batida (como antes).
    terra = Image.new("RGB", (256, 256), (176, 138, 94))
    terra = sintetizar("tenda_terra", terra)
    terra = detalhe("tenda_terra", terra)
    terra = espelhar_tileavel(terra)
    terra = contraste(terra, 1.18, 1.08)
    tiles["tenda_terra"] = terra
    print("tenda_terra emenda", round(emenda(terra), 3))
    save(terra, "tenda_terra")
    tiles["tenda_ponta"] = ponta_madeira(tiles["tenda_madeira"])
    save(tiles["tenda_ponta"], "tenda_ponta")
    atlas = Image.new("RGB", (768, 512))
    for i, nome in enumerate(ORDEM_ATLAS):
        atlas.paste(tiles[nome], ((i % 3) * 256, (i // 3) * 256))
    save(atlas, "tenda_atlas")


if __name__ == "__main__":
    main()
