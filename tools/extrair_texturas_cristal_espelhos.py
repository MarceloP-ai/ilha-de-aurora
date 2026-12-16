#!/usr/bin/env python3
"""Extrai as texturas de produção do Cristal do Sol e
dos espelhos Lua/Estrela/Sol das folhas do Marcelo.

Folhas (workspace/user/files):
- 396468_15_b2ky.png: cristal_sol, aro_bronze, pedra_altar
  (amostras grandes já na família pixel do jogo).
- 396464_14_w01e.png: disco, bronze, pedestal, aço,
  plataforma e símbolos (suaves; pixelados aqui para
  aproximar da família de pixel do jogo).

Método: recorte por destino, continuidade nas bordas por
offset + crossfade (sem espelho/caleidoscópio), pixelação
dos recortes dos espelhos (reduz + amplia nearest +
posteriza) e disco radial com simetria de 8 dobras, para
girar em passos de 45° sem desenho direcional torto.
Cor original preservada; alfa sempre opaco.
"""
import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageEnhance, ImageOps

RAIZ = Path(__file__).resolve().parents[1]
PASTA = RAIZ / "materiais" / "texturas"
FOLHAS = Path.home() / "workspace" / "user" / "files"
FOLHA_CRISTAL = FOLHAS / "396468_15_b2ky.png"
FOLHA_ESPELHOS = FOLHAS / "396464_14_w01e.png"


def continua(img: Image.Image, margem: int = 48) -> Image.Image:
    """Torna a amostra contínua nas bordas: mistura com a
    cópia deslocada meia imagem, peso 1 nas bordas e 0 no
    centro. As bordas opostas passam a ser vizinhas do
    centro original, logo contínuas; sem espelho, para não
    criar rosetas simétricas."""
    a = np.asarray(img.convert("RGB")).astype(np.float32)
    h, w, _ = a.shape
    b = np.roll(a, (h // 2, w // 2), axis=(0, 1))
    mx = min(margem, w // 2)
    my = min(margem, h // 2)
    xs = np.arange(w, dtype=np.float32)
    ys = np.arange(h, dtype=np.float32)
    dist_x = np.minimum(xs, w - 1 - xs)
    dist_y = np.minimum(ys, h - 1 - ys)
    wx = np.clip(1.0 - dist_x / max(mx, 1), 0, 1)
    wy = np.clip(1.0 - dist_y / max(my, 1), 0, 1)
    wx = 0.5 - 0.5 * np.cos(np.pi * wx)
    wy = 0.5 - 0.5 * np.cos(np.pi * wy)
    peso = np.maximum(wx[None, :], wy[:, None])[:, :, None]
    saida = a * (1 - peso) + b * peso
    # Suavização wrap de 1 px só junto às bordas.
    for _ in range(2):
        viz = (np.roll(saida, 1, 0) + np.roll(saida, -1, 0)
               + np.roll(saida, 1, 1) + np.roll(saida, -1, 1)) / 4
        borda = np.zeros(saida.shape[:2], bool)
        borda[:2, :] = borda[-2:, :] = True
        borda[:, :2] = borda[:, -2:] = True
        saida[borda] = saida[borda] * 0.45 + viz[borda] * 0.55
    return Image.fromarray(np.clip(saida, 0, 255).astype(np.uint8), "RGB")


def pixelar(img: Image.Image, celulas: int = 64,
            tamanho: int = 256, niveis: int = 5) -> Image.Image:
    """Pixelação na família do jogo: reduz para blocos de cor
    legíveis, posteriza e amplia nearest."""
    pequena = img.convert("RGB").resize(
        (celulas, celulas), Image.BOX)
    pequena = ImageOps.posterize(pequena, niveis)
    return pequena.resize((tamanho, tamanho), Image.NEAREST)


def reforcar(img: Image.Image, contraste: float,
             cor: float, brilho: float) -> Image.Image:
    """Amostras pálidas (pedestal/plataforma) liam como cor
    lisa no modelo; reforça sem trocar o matiz da folha."""
    img = ImageEnhance.Contrast(img).enhance(contraste)
    img = ImageEnhance.Color(img).enhance(cor)
    return ImageEnhance.Brightness(img).enhance(brilho)


def disco_radial(amostra: Image.Image, tamanho: int = 256) -> Image.Image:
    """Disco de espelho com desenho radial e simetria de 8
    dobras: girar 45° devolve o mesmo desenho (o espelho
    gira em passos de 45° no puzzle). Paleta do recorte."""
    base = np.asarray(amostra.convert("RGB")).astype(np.float32)
    claro = np.percentile(base, 88, axis=(0, 1))
    medio = np.percentile(base, 55, axis=(0, 1))
    escuro = np.percentile(base, 6, axis=(0, 1))
    yy, xx = np.mgrid[0:tamanho, 0:tamanho].astype(np.float32)
    cx = cy = (tamanho - 1) / 2.0
    dx, dy = (xx - cx) / cx, (yy - cy) / cy
    r = np.sqrt(dx * dx + dy * dy)
    ang = np.arctan2(dy, dx)
    # Brilho angular com período de 45° (8 dobras).
    brilho = 0.5 + 0.5 * np.cos(ang * 8.0)
    # Anéis concêntricos suaves + centro claro + borda escura.
    aneis = 0.5 + 0.5 * np.cos(r * math.pi * 5.0)
    t = np.clip(0.72 - 0.58 * r + 0.24 * brilho * (1 - r)
                + 0.16 * aneis, 0.0, 1.0)
    cor = np.empty((tamanho, tamanho, 3), np.float32)
    for c in range(3):
        cor[:, :, c] = np.where(
            t < 0.5,
            escuro[c] + (medio[c] - escuro[c]) * (t * 2),
            medio[c] + (claro[c] - medio[c]) * ((t - 0.5) * 2))
    borda = r > 0.93
    cor[borda] = escuro * 0.82 + medio * 0.18
    fora = r > 1.0
    cor[fora] = escuro
    img = Image.fromarray(np.clip(cor, 0, 255).astype(np.uint8), "RGB")
    return pixelar(img, celulas=96, tamanho=tamanho, niveis=6)


def erro_costura(img: Image.Image) -> float:
    a = np.asarray(img.convert("RGB")).astype(np.float32) / 255.0
    horiz = np.abs(a[:, 0] - a[:, -1]).mean()
    vert = np.abs(a[0, :] - a[-1, :]).mean()
    return float(max(horiz, vert))


def guardar(nome: str, img: Image.Image, relatorio: dict) -> None:
    img = img.convert("RGB")
    caminho = PASTA / nome
    img.save(caminho)
    relatorio[nome] = {
        "tamanho": list(img.size),
        "costura": round(erro_costura(img), 4),
        "media": [round(float(v), 3) for v in
                  np.asarray(img).reshape(-1, 3).mean(axis=0) / 255],
        "cores": len(img.getcolors(maxcolors=1 << 22) or []),
    }
    print(nome, relatorio[nome])


def main() -> None:
    cristal = Image.open(FOLHA_CRISTAL).convert("RGB")
    espelhos = Image.open(FOLHA_ESPELHOS).convert("RGB")
    rel: dict = {}

    # --- Folha do Cristal do Sol (amostras grandes) ---
    # cristal_sol: escala grande na aplicação (UV < 1) para
    # as facetas não lerem como colmeia no ovoide.
    guardar("puzzle_cristal_sol.png",
            continua(cristal.crop((96, 296, 660, 856))
                     .resize((256, 256), Image.LANCZOS)), rel)
    # aro_bronze: faixa de runas; recorta uma banda de runas
    # + rebites e repete ao comprido do aro.
    guardar("puzzle_aro_bronze.png",
            continua(cristal.crop((745, 330, 1306, 610))
                     .resize((512, 128), Image.LANCZOS),
                     margem=40), rel)
    guardar("puzzle_pedra_altar.png",
            continua(cristal.crop((1392, 296, 1954, 856))
                     .resize((256, 256), Image.LANCZOS)), rel)

    # --- Folha dos espelhos (pixelar para a família) ---
    guardar("puzzle_disco_espelho.png",
            disco_radial(espelhos.crop((556, 226, 700, 392))), rel)
    guardar("puzzle_bronze_espelho.png",
            continua(pixelar(
                espelhos.crop((1618, 228, 1778, 388))
                .resize((256, 256), Image.LANCZOS),
                celulas=80), margem=32), rel)
    guardar("puzzle_pedestal_espelho.png",
            continua(reforcar(pixelar(
                espelhos.crop((700, 578, 855, 733)), celulas=56),
                2.2, 1.2, 0.82), margem=32), rel)
    guardar("puzzle_aco_suporte.png",
            continua(pixelar(
                espelhos.crop((960, 552, 1150, 752)), celulas=56),
                margem=32), rel)
    guardar("puzzle_plataforma_espelho.png",
            continua(reforcar(pixelar(
                espelhos.crop((1582, 578, 1722, 718)), celulas=56),
                2.0, 1.15, 0.95), margem=32), rel)
    # Símbolos/gemas: ilustrações frontais, sem repetição.
    guardar("puzzle_gema_sol.png",
            pixelar(espelhos.crop((84, 848, 282, 1044)),
                    celulas=72), rel)
    guardar("puzzle_gema_lua.png",
            pixelar(espelhos.crop((792, 852, 938, 998)),
                    celulas=72), rel)
    guardar("puzzle_gema_estrela.png",
            pixelar(espelhos.crop((1048, 848, 1282, 1044)),
                    celulas=72), rel)
    guardar("puzzle_simbolo_lua.png",
            pixelar(espelhos.crop((572, 848, 768, 1044)),
                    celulas=72), rel)

    (PASTA / "puzzle_cristal_espelhos.json").write_text(
        json.dumps(rel, indent=1, ensure_ascii=False))
    print("OK", len(rel), "destinos")


if __name__ == "__main__":
    main()
