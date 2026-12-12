#!/usr/bin/env python3
"""Icones da construcao modular (laboratorio, 2026-12-12).

Mesmo sistema desenhado em codigo dos icones de producao
(tools/desenhar_icones_novos.py: grade 36, paleta, contorno,
sombra, brilho). Saida em laboratorio_visual/ui/icones_guia/
— producao intocada; na aplicacao, estes PNG sobem para
ui/icons/ pelo pai (upload web-UI).

Icones: chao/parede/porta/telhado (pecas modulares; a regra
do Marcelo: chao primeiro, depois paredes e portas).
"""
import os
import sys

sys.path.insert(0, os.path.expanduser("~/workspace/godot/ilha-de-aurora/tools"))
from desenhar_icones_novos import *  # noqa: F401,F403
from PIL import ImageDraw

OUT_DIR = os.path.expanduser(
    "~/workspace/godot/ilha-de-aurora/laboratorio_visual/ui/icones_guia")


def ic_chao(d):
    # Laje de tabuas em perspectiva (losango) com sulcos.
    poly(d, [(18, 8), (32, 17), (18, 27), (4, 17)],
         MAD_CLARA, outline=shade(MAD_CLARA, 0.55))
    for t in (0.33, 0.66):
        x1 = 4 + (18 - 4) * t
        y1 = 17 + (8 - 17) * t
        x2 = 18 + (32 - 18) * t
        y2 = 27 + (17 - 27) * t
        thick_line(d, (x1, y1), (x2, y2), shade(MAD_CLARA, 0.7), 1.1)
    poly(d, [(4, 17), (18, 27), (18, 30.5), (4, 20.5)], MAD_ESC)
    poly(d, [(32, 17), (18, 27), (18, 30.5), (32, 20.5)],
         shade(MAD_ESC, 0.8))


def ic_parede(d):
    # Painel de tabuas verticais com travessas e postes.
    rr(d, 7, 6, 22, 24, MAD_CLARA, rad=1.5,
       outline=shade(MAD_CLARA, 0.55))
    for x in (12.5, 18, 23.5):
        thick_line(d, (x, 7), (x, 29), shade(MAD_CLARA, 0.72), 1.1)
    for y in (11, 24):
        rr(d, 6, y, 24, 3.4, MAD_ESC, rad=1.2,
           outline=shade(MAD_ESC, 0.6))
    for x in (5.5, 27):
        rr(d, x, 5, 3.6, 26, MAD_ESC, rad=1.4,
           outline=shade(MAD_ESC, 0.55))


def ic_porta(d):
    # Moldura + folha entreaberta com macaneta dourada.
    rr(d, 8, 4, 20, 28, MAD_ESC, rad=1.6, outline=shade(MAD_ESC, 0.55))
    rr(d, 11, 7, 14, 25, PAINEL, rad=1.2)
    poly(d, [(11, 7), (22, 9.5), (22, 32), (11, 32)],
         mix(MAD_CLARA, MAD_ESC, 0.35), outline=shade(MAD_ESC, 0.6))
    for y in (14, 25):
        thick_line(d, (11.5, y), (21.5, y + 1.6),
                   shade(MAD_ESC, 0.85), 1.4)
    ell(d, 19.4, 19.4, 3.2, 3.2, DOURADO, outline=shade(DOURADO, 0.6))


def ic_telhado(d):
    # Piramide de folhas (palha) com beiral de madeira.
    poly(d, [(18, 5), (33, 24), (3, 24)], FOLHA,
         outline=shade(FOLHA, 0.55))
    poly(d, [(18, 5), (33, 24), (18, 24)], shade(FOLHA, 0.82))
    for x, y in ((11, 17), (15, 12.5), (21, 12.5), (25, 17),
                 (13.5, 21), (22.5, 21)):
        thick_line(d, (x, y), (x + 1.6, y + 3.2), GRAMA_ESCURA, 1.3)
    rr(d, 3, 24, 30, 4, MAD_ESC, rad=1.4, outline=shade(MAD_ESC, 0.6))
    ell(d, 16.2, 3.6, 3.6, 3.6, MAD_CLARA, outline=shade(MAD_CLARA, 0.6))


ICONS_CONSTRUCAO = {
    "icone_chao": ic_chao,
    "icone_parede": ic_parede,
    "icone_porta": ic_porta,
    "icone_telhado": ic_telhado,
}


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, fn in ICONS_CONSTRUCAO.items():
        layer = new_layer()
        d = ImageDraw.Draw(layer)
        fn(d)
        img = finalize(layer)
        assert img.size == (256, 256) and img.mode == "RGBA", name
        alpha = img.split()[3]
        assert alpha.getextrema()[1] > 0 and alpha.getextrema()[0] == 0, name
        p = os.path.join(OUT_DIR, name + ".png")
        img.save(p)
        print(f"{name}.png  {os.path.getsize(p)} bytes")


if __name__ == "__main__":
    main()
