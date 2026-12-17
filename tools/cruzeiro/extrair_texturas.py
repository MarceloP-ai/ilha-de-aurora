"""Extrai as 6 amostras da folha do cruzeiro por destino.

Folha: workspace/user/files/402627_4_s32r.png (2048x1365).
Destinos: bote_laranja, casco_branco, casco_azul, madeira_clara,
metal_enferrujado e colete_laranja. A ferrugem da folha e pesada
para um naufragio recente: pixels quentes de ferrugem sao puxados
para a cor base de cada destino (suavizacao medida no fim).
Crossfade simetrico de bordas para repetir sem costura dura.
Uso: python3 extrair_texturas.py
"""
import os

import numpy as np
from PIL import Image, ImageEnhance

BASE = os.path.dirname(os.path.abspath(__file__))
SRC = "/home/hatch/workspace/user/files/402627_4_s32r.png"
BOXES = {
    "bote_laranja": (37, 968, 351, 1276),
    "casco_branco": (368, 968, 673, 1276),
    "casco_azul": (702, 968, 1007, 1276),
    "madeira_clara": (1032, 968, 1343, 1276),
    "metal_enferrujado": (1368, 968, 1676, 1276),
    "colete_laranja": (1696, 968, 2013, 1276),
}
# Cor base para onde a ferrugem e suavizada, por destino.
BASE_COR = {
    "casco_branco": (238, 236, 228),
    "casco_azul": (34, 74, 132),
    "metal_enferrujado": (112, 116, 120),
    "bote_laranja": (242, 104, 24),
}
TAM = 256


def crossfade(c):
    orig = np.asarray(c).astype(np.float32)
    a = orig.copy()
    w = 20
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


def suavizar_ferrugem(c, cor_base, forca=0.55):
    """Puxa pixels quentes (R alto, B baixo) para a cor base."""
    a = np.asarray(c).astype(np.float32)
    quente = np.clip((a[:, :, 0] - a[:, :, 2] - 45) / 130.0, 0, 1)
    peso = (quente * forca)[:, :, None]
    base = np.array(cor_base, dtype=np.float32)[None, None, :]
    # Mantem parte da luminancia original para nao achatar.
    lum = a.mean(axis=2, keepdims=True)
    alvo = base * (0.82 + 0.36 * lum / 255.0)
    a = a * (1 - peso) + alvo * peso
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def fracao_ferrugem(c):
    a = np.asarray(c).astype(np.float32)
    return float(((a[:, :, 0] - a[:, :, 2]) > 80).mean())


def main():
    im = Image.open(SRC).convert("RGB")
    os.makedirs(os.path.join(BASE, "texturas"), exist_ok=True)
    for nome, box in BOXES.items():
        inner = (box[0] + 8, box[1] + 8, box[2] - 8, box[3] - 8)
        c = im.crop(inner)
        antes = fracao_ferrugem(c)
        if nome == "colete_laranja":
            # Amostra e o colete inteiro com fivela: recorta a
            # faixa laranja lateral, sem a fita central.
            w, h = c.size
            c = c.crop((int(w * 0.04), int(h * 0.08),
                        int(w * 0.34), int(h * 0.92)))
            c = ImageEnhance.Contrast(c).enhance(0.8)
        if nome in BASE_COR:
            c = suavizar_ferrugem(c, BASE_COR[nome])
        c = c.resize((128, 128), Image.LANCZOS).resize(
            (TAM, TAM), Image.NEAREST)
        if nome in ("bote_laranja", "colete_laranja"):
            c = ImageEnhance.Color(c).enhance(1.05)
        c = crossfade(c)
        saida = os.path.join(BASE, "texturas", nome + ".png")
        c.save(saida)
        a = np.asarray(c).astype(float)
        costura = float(np.abs(a[:, 0] - a[:, -1]).mean()
                        + np.abs(a[0, :] - a[-1, :]).mean()) / 2
        print(nome, c.size, os.path.getsize(saida), "bytes",
              "ferrugem", round(antes, 3), "->",
              round(fracao_ferrugem(c), 3),
              "costura", round(costura, 2))


if __name__ == "__main__":
    main()
