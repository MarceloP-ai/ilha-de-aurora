#!/usr/bin/env python3
"""Monta o botão de interação na família visual dos demais botões.

A segunda arte gerada pelo Marcelo (399423_19_656m.png, JPEG
2048x2048 apesar da extensão) corrigiu a mão: os cinco dedos
estão completos e a estrela não cobre nenhum dedo. Mas o aro
bege continua muito mais grosso que o dos botões atuais, o
fundo é branco e há pontas pretas cortadas nos quatro lados.

Por isso só a mão, a manga e a estrela são extraídas, por cor e
componentes ligados, sem nenhum recorte geométrico sobre os
dedos. O ícone é levemente aquecido para os tons bege/dourados
dos demais ícones e montado sobre a base do botão Pular, com o
interior marrom refeito e o aro fino original preservado.
Saída: PNG RGBA 512x512 transparente em ui/botao_interacao.png.
"""

from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter
from scipy import ndimage

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path.home() / "workspace/user/files/399423_19_656m.png"
BASE_SOURCE = ROOT / "ui/botao_pular.png"
OUTPUT = ROOT / "ui/botao_interacao.png"
SIZE = 512
BUTTON_DIAMETER = 494  # margem de 9 px, como a arte anterior
ICON_HEIGHT = 316  # ~62% do botão, como pular/coletar


def family_base() -> Image.Image:
    """Base do botão Pular com o ícone apagado e interior refeito."""
    base = Image.open(BASE_SOURCE).convert("RGBA").resize(
        (SIZE, SIZE), Image.Resampling.LANCZOS
    )
    arr = np.asarray(base).astype(np.float32)
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    cx = cy = (SIZE - 1) / 2
    r = np.hypot(xx - cx, yy - cy) / (SIZE / 2)

    # Interior marrom suave, mais claro no alto, como nos demais.
    inner = np.zeros((SIZE, SIZE, 4), np.float32)
    t = np.clip(r / 0.885, 0, 1)
    top = np.array([126, 80, 45.0])
    mid = np.array([105, 64, 36.0])
    edge = np.array([80, 47, 28.0])
    for c in range(3):
        inner[:, :, c] = np.where(
            t < 0.55,
            top[c] + (mid[c] - top[c]) * (t / 0.55),
            mid[c] + (edge[c] - mid[c]) * ((t - 0.55) / 0.45),
        )
    inner[:, :, :3] += ((cy - yy) / SIZE * 10)[:, :, None]
    # Variação pictórica discreta para o interior não ler chapado.
    rng = np.random.default_rng(20261216)
    noise = np.asarray(
        Image.fromarray((rng.random((32, 32)) * 255).astype(np.uint8))
        .resize((SIZE, SIZE), Image.Resampling.BICUBIC)
        .filter(ImageFilter.GaussianBlur(6))
    ).astype(np.float32)
    inner[:, :, :3] += ((noise - noise.mean()) / 255.0 * 9)[:, :, None]
    inner[:, :, 3] = 255
    mask_inner = np.clip((0.888 - r) / 0.018, 0, 1)
    arr = arr * (1 - mask_inner[:, :, None]) + inner * mask_inner[:, :, None]
    # Sombra interna junto ao aro.
    arr[:, :, :3] *= 1 - (np.exp(-(((r - 0.862) / 0.022) ** 2)) * 0.20)[:, :, None]
    base = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGBA")

    # Círculo com margem, cantos transparentes, sem pontas.
    alpha = np.asarray(base.getchannel("A")).astype(np.float32)
    circ = np.clip((0.995 - r) / 0.006, 0, 1) * 255
    base.putalpha(Image.fromarray(np.minimum(alpha, circ).astype(np.uint8)))
    scaled = base.resize(
        (BUTTON_DIAMETER, BUTTON_DIAMETER), Image.Resampling.LANCZOS
    )
    canvas = Image.new("RGBA", (SIZE, SIZE), (0, 0, 0, 0))
    offset = (SIZE - BUTTON_DIAMETER) // 2
    canvas.alpha_composite(scaled, (offset, offset))
    return canvas


def extract_icon() -> Image.Image:
    """Extrai mão + manga + estrela sem recortar os dedos."""
    src = Image.open(SOURCE).convert("RGB")
    if src.size != (2048, 2048):
        raise SystemExit(f"tamanho inesperado da origem: {src.size}")
    a = np.asarray(src).astype(int)
    yy, xx = np.mgrid[0:2048, 0:2048]
    r = np.hypot(xx - 1023.5, yy - 1023.5)

    # Creme da luva/estrela dentro do disco interior. Os três
    # componentes grandes são mão, manga e estrela; o aro grosso,
    # o fundo branco e as pontas pretas ficam de fora por cor e
    # por raio, sem elipse nem caixa sobre os dedos.
    cream = (
        (r < 760)
        & (a[:, :, 0] > 175)
        & (a[:, :, 1] > 135)
        & (a[:, :, 2] > 85)
        & (a[:, :, 0] - a[:, :, 2] > 35)
    )
    labels, count = ndimage.label(cream)
    sizes = ndimage.sum(cream, labels, range(1, count + 1))
    mask = np.isin(labels, [i + 1 for i, s in enumerate(sizes) if s > 1000])
    if int((sizes > 1000).sum()) != 3:
        raise SystemExit("componentes mão/manga/estrela não encontrados")

    # Sombreamento bege encostado ao creme e contorno escuro
    # adjacente. A dilatação é menor que os vãos entre os dedos,
    # portanto os vãos continuam abertos e nenhum dedo é comido.
    tan = (
        (a[:, :, 0] > 130)
        & (a[:, :, 1] > 90)
        & (a[:, :, 2] > 55)
        & (a[:, :, 0] - a[:, :, 2] > 35)
    )
    mask |= tan & ndimage.binary_dilation(mask, iterations=10)
    mask = ndimage.binary_fill_holes(mask)
    dark = (a[:, :, 0] < 105) & (a[:, :, 1] < 70) & (a[:, :, 2] < 45)
    mask |= dark & ndimage.binary_dilation(mask, iterations=7)
    labels, count = ndimage.label(mask)
    sizes = ndimage.sum(mask, labels, range(1, count + 1))
    mask = np.isin(labels, [i + 1 for i, s in enumerate(sizes) if s > 1000])

    ys, xs = np.where(mask)
    box = (int(xs.min()), int(ys.min()), int(xs.max()) + 1, int(ys.max()) + 1)
    rgb = a.astype(np.float32)
    # Aquece o creme pálido para o bege/dourado dos demais
    # ícones, preservando sombreamento e contorno escuro.
    warm = np.array([0.98, 0.88, 0.72], np.float32)
    light = a[:, :, 0] > 130
    rgb[light] *= warm
    rgba = np.zeros((2048, 2048, 4), np.uint8)
    rgba[:, :, :3] = np.clip(rgb, 0, 255)
    rgba[~mask, :3] = (70, 42, 24)  # RGB limpo sob o alfa zero
    rgba[:, :, 3] = mask * 255
    icon = Image.fromarray(rgba, "RGBA").crop(box)
    scale = ICON_HEIGHT / icon.height
    icon = icon.resize(
        (round(icon.width * scale), ICON_HEIGHT), Image.Resampling.LANCZOS
    )
    print(f"ícone origem bbox={box} final={icon.size}")
    return icon


def main() -> None:
    out = family_base()
    icon = extract_icon()
    pos = ((SIZE - icon.width) // 2, (SIZE - icon.height) // 2 + 4)

    # Sombra suave do ícone sobre o interior, como nos demais.
    shadow = Image.new("RGBA", (SIZE, SIZE), (35, 18, 10, 0))
    silhouette = Image.new("RGBA", icon.size, (35, 18, 10, 0))
    silhouette.putalpha(
        icon.getchannel("A").point(lambda v: int(v * 0.38))
    )
    shadow.alpha_composite(silhouette, (pos[0] + 3, pos[1] + 7))
    out.alpha_composite(shadow.filter(ImageFilter.GaussianBlur(4)))
    out.alpha_composite(icon, pos)

    arr = np.asarray(out).copy()
    arr[arr[:, :, 3] == 0, :3] = 0
    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(arr, "RGBA").save(OUTPUT, optimize=True)
    print(f"{OUTPUT} {SIZE}x{SIZE}")


if __name__ == "__main__":
    main()
