#!/usr/bin/env python3
"""Extrai o botão de interação gerado pelo Marcelo.

A imagem de origem é JPEG com fundo branco e pontas pretas
cortadas nos quatro lados. O círculo dourado está centrado em
(1023,5; 1023,5), com raio exterior aproximado de 985 px.
Uma máscara circular antisserrilhada conserva o contorno escuro
do botão e remove fundo branco e pontas. Saída: PNG RGBA
512x512 em ui/botao_interacao.png.
"""

from pathlib import Path

import numpy as np
from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = Path.home() / "workspace/user/files/399413_18_zhe1.png"
OUTPUT = ROOT / "ui/botao_interacao.png"
CENTER = np.array([1023.5, 1023.5], dtype=np.float64)
RADIUS = 985.0
FEATHER = 3.0
SIZE = 512


def main() -> None:
    image = Image.open(SOURCE).convert("RGB")
    if image.size != (2048, 2048):
        raise SystemExit(f"tamanho inesperado da origem: {image.size}")

    rgb = np.asarray(image).astype(np.float64)
    yy, xx = np.mgrid[0:image.height, 0:image.width]
    distance = np.hypot(xx - CENTER[0], yy - CENTER[1])

    # Alfa circular com transição curta. Isto elimina as pontas
    # pretas exteriores ao círculo sem comer o contorno do botão.
    alpha = np.clip((RADIUS - distance) / FEATHER + 0.5, 0.0, 1.0)

    # Descontamina a franja branca junto à borda: pixels quase
    # brancos dentro da transição não devem criar halo claro.
    whiteness = np.clip((rgb.min(axis=2) - 225.0) / 30.0, 0.0, 1.0)
    edge = np.clip((distance - (RADIUS - 18.0)) / 18.0, 0.0, 1.0)
    alpha *= 1.0 - whiteness * edge

    rgba = np.dstack((rgb, alpha * 255.0)).astype(np.uint8)
    # RGB limpo onde é totalmente transparente (sem branco oculto).
    rgba[alpha <= 0.0, :3] = 0

    extracted = Image.fromarray(rgba, "RGBA")
    extracted = extracted.resize((SIZE, SIZE), Image.Resampling.LANCZOS)

    # O resize pode reintroduzir alfa residual nos cantos.
    out = np.asarray(extracted).copy()
    yy, xx = np.mgrid[0:SIZE, 0:SIZE]
    out_distance = np.hypot(xx - (SIZE - 1) / 2.0, yy - (SIZE - 1) / 2.0)
    out_radius = RADIUS * SIZE / image.width
    out_alpha = np.clip((out_radius - out_distance) / 1.5 + 0.5, 0.0, 1.0)
    out[..., 3] = np.minimum(out[..., 3], np.rint(out_alpha * 255.0)).astype(np.uint8)
    out[out[..., 3] == 0, :3] = 0

    OUTPUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray(out, "RGBA").save(OUTPUT, optimize=True)
    print(f"{OUTPUT} {SIZE}x{SIZE}")


if __name__ == "__main__":
    main()
