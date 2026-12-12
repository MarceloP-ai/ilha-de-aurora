#!/usr/bin/env python3
"""Icone do bau (laboratorio, 2026-12-12).

Mesmo sistema desenhado em codigo dos icones de producao
(tools/desenhar_icones_novos.py: grade 36, paleta, contorno,
sombra, brilho). Saida em laboratorio_visual/ui/icones_guia/
— producao intocada; na aplicacao, o PNG sobe para ui/icons/
pelo pai (upload web-UI).

Icone: bau de tabuas com cintas escuras e fecho dourado,
a combinar com a peca 3D de laboratorio_visual/ilha/
mobilia_casa.gd.
"""
import os
import sys

sys.path.insert(0, os.path.expanduser("~/workspace/godot/ilha-de-aurora/tools"))
from desenhar_icones_novos import *  # noqa: F401,F403
from PIL import ImageDraw

OUT_DIR = os.path.expanduser(
    "~/workspace/godot/ilha-de-aurora/laboratorio_visual/ui/icones_guia")


def ic_bau(d):
    # Tampa abaulada (faixa superior) + corpo de tabuas.
    rr(d, 4, 9, 28, 7, mix(MAD_CLARA, MAD_ESC, 0.25), rad=2.4,
       outline=shade(MAD_ESC, 0.55))
    rr(d, 4, 15, 28, 15, MAD_CLARA, rad=1.6,
       outline=shade(MAD_CLARA, 0.55))
    for y in (20.5, 25.5):
        thick_line(d, (5, y), (31, y), shade(MAD_CLARA, 0.72), 1.1)
    # Cintas escuras verticais (tampa + corpo).
    for x in (8.5, 24.5):
        rr(d, x, 8.6, 3.2, 21.8, MAD_ESC, rad=1.2,
           outline=shade(MAD_ESC, 0.55))
    # Base escura.
    rr(d, 3.6, 28.6, 28.8, 3.2, MAD_ESC, rad=1.2,
       outline=shade(MAD_ESC, 0.55))
    # Fecho dourado ao centro.
    rr(d, 15.2, 13.4, 5.6, 6.4, DOURADO, rad=1.2,
       outline=shade(DOURADO, 0.55))
    ell(d, 16.9, 16.4, 2.2, 2.2, shade(DOURADO, 0.6))


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    layer = new_layer()
    d = ImageDraw.Draw(layer)
    ic_bau(d)
    img = finalize(layer)
    assert img.size == (256, 256) and img.mode == "RGBA"
    alpha = img.split()[3]
    assert alpha.getextrema()[1] > 0 and alpha.getextrema()[0] == 0
    p = os.path.join(OUT_DIR, "icone_bau.png")
    img.save(p)
    print(f"icone_bau.png  {os.path.getsize(p)} bytes")


if __name__ == "__main__":
    main()
