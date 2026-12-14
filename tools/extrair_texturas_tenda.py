#!/usr/bin/env python3
"""Extrai/gera as texturas da tenda improvisada da folha do
Marcelo (386716_1_svgt.png, 1536x2048): modelo completo +
partes individuais (estrutura/lona/cordas/pedras/piso).

Uso: python3 tools/extrair_texturas_tenda.py <folha.png>
Saida: materiais/texturas/tenda_*.png (256x256, tileaveis)
+ tenda_atlas.png (3x2: madeira/lona/corda/pedra/terra/
ponta) usado pelas 5 partes individuais da tenda no
laboratorio. Cada amostra e recortada da folha, tornada
tileavel, normalizada em brilho (a cor final vem da cor de
vertice) e reforcada com detalhe procedural deterministico:
veio da madeira, trama e costuras da lona, torcao da corda,
salpicos da pedra e da terra.
"""
import hashlib
import os
import sys

import numpy as np
from PIL import Image, ImageFilter

OUT = os.path.join(os.path.dirname(__file__), "..", "materiais", "texturas")

# Recortes (x0, y0, x1, y1) na folha 1536x2048.
CROPS = {
    "tenda_madeira": (250, 1150, 430, 1360),   # varas da parte 01
    "tenda_lona": (555, 350, 665, 490),        # lona do modelo iso
    "tenda_corda": (1030, 1120, 1260, 1330),   # espias da parte 03
    "tenda_pedra": (170, 1670, 380, 1840),     # pedras da parte 04
    "tenda_terra": (980, 1640, 1260, 1860),    # piso da parte 05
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


def normalizar(img, alvo=0.82):
    """Brilho medio alto: a textura da detalhe, a cor de
    vertice da a cor (multiplicacao no material)."""
    a = np.asarray(img).astype(np.float32) / 255.0
    lum = a.mean()
    if lum > 0.01:
        a = np.clip(a * (alvo / lum), 0, 1)
    return Image.fromarray((a * 255).astype(np.uint8))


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
        # Trama fina + costuras com pesponto.
        trama = 7 * np.sin(xx * 3.1) + 7 * np.sin(yy * 3.1)
        a += trama[..., None] + ruido * 0.6
        for pos in (64, 128, 192):
            a[:, max(0, pos - 2):pos + 2] *= 0.86
            a[max(0, pos - 2):pos + 2, :] *= 0.90
            for k in range(0, w, 16):
                a[k:k + 7, max(0, pos - 5):pos - 3] *= 1.18
                a[k:k + 7, pos + 3:pos + 5] *= 1.18
    elif nome == "tenda_corda":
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
    a = a * 1.12 + aneis[..., None]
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
        crop = im.crop(caixa).resize((256, 256), Image.LANCZOS)
        crop = crop.filter(ImageFilter.UnsharpMask(2, 70, 2))
        crop = sintetizar(nome, crop)
        crop = tileable(crop)
        crop = normalizar(crop)
        crop = detalhe(nome, crop)
        tiles[nome] = crop
        save(crop, nome)
    tiles["tenda_ponta"] = ponta_madeira(tiles["tenda_madeira"])
    save(tiles["tenda_ponta"], "tenda_ponta")
    atlas = Image.new("RGB", (768, 512))
    for i, nome in enumerate(ORDEM_ATLAS):
        atlas.paste(tiles[nome], ((i % 3) * 256, (i // 3) * 256))
    save(atlas, "tenda_atlas")


if __name__ == "__main__":
    main()
