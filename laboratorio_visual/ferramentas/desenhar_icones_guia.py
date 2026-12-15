#!/usr/bin/env python3
"""Icones novos do guia da Mochila (laboratorio, 2026-12-12).

Mesmo sistema desenhado em codigo dos 26 icones de producao
(tools/desenhar_icones_novos.py: grade 36, paleta, contorno,
sombra, brilho). Saida em laboratorio_visual/ui/icones_guia/
— producao intocada; na aplicacao, estes PNG sobem para
ui/icons/ pelo pai (upload web-UI).

Icones: chapeu/camisa/escudo (lugares vazios do guia),
cabana/cama/tenda/caverna (crafts reais), cerca/corda/mesa
(placeholders do guia, sistemas ainda nao existem).
"""
import os
import sys

sys.path.insert(0, os.path.expanduser("~/workspace/godot/ilha-de-aurora/tools"))
from desenhar_icones_novos import *  # noqa: F401,F403
from desenhar_icones_novos import _xy
from PIL import ImageDraw

OUT_DIR = os.path.expanduser(
    "~/workspace/godot/ilha-de-aurora/laboratorio_visual/ui/icones_guia")


def ic_chapeu(d):
    # Aba larga + copa arredondada, palha/areia com faixa folha.
    ell(d, 3, 21, 30, 6, AREIA, outline=shade(AREIA, 0.62))
    rr(d, 10, 9, 16, 13, AREIA_CLARA, rad=5, outline=shade(AREIA_CLARA, 0.62))
    rr(d, 10, 18.5, 16, 3.4, FOLHA, rad=1.4)


def ic_camisa(d):
    # Camisa do Nino (turquesa) de frente.
    poly(d, [(13, 7), (9, 9), (5, 16), (10, 19), (10, 29), (26, 29),
             (26, 19), (31, 16), (27, 9), (23, 7), (20, 10), (16, 10)],
         CAMISA, outline=shade(CAMISA, 0.6))
    rr(d, 10, 25.5, 16, 3.5, shade(CAMISA, 0.78), rad=1.2)


def ic_escudo(d):
    poly(d, [(18, 4), (29, 8), (29, 18), (18, 32), (7, 18), (7, 8)],
         MAD_CLARA, outline=shade(MAD_CLARA, 0.55))
    poly(d, [(18, 8), (25.5, 11), (25.5, 17.5), (18, 28), (10.5, 17.5),
             (10.5, 11)], DOURADO, outline=shade(DOURADO, 0.65))
    ell(d, 15.2, 14.2, 5.6, 5.6, MAD_ESC)


def ic_cabana(d):
    # Cabana de troncos (o Abrigo do jogo com a cara do guia).
    rr(d, 8, 16, 20, 14, MAD_CLARA, rad=1.5, outline=shade(MAD_CLARA, 0.55))
    for i in range(3):
        thick_line(d, (8.5, 20 + i * 4), (27.5, 20 + i * 4),
                   shade(MAD_CLARA, 0.72), 1.1)
    poly(d, [(4, 17), (18, 6), (32, 17), (28, 17), (18, 9.5), (8, 17)],
         MAD_ESC, outline=shade(MAD_ESC, 0.6))
    rr(d, 15, 21, 6, 9, PAINEL, rad=2.2)


def ic_tenda(d):
    # Tenda improvisada: lona verde em A, hastes cruzadas no
    # topo, entrada escura sem haste no meio, pedras na bainha.
    poly(d, [(18, 7), (31, 29), (5, 29)], FOLHA,
         outline=shade(FOLHA, 0.55))
    poly(d, [(18, 7), (31, 29), (18, 29)], shade(FOLHA, 0.82))
    poly(d, [(18, 16), (23.5, 29), (12.5, 29)], PAINEL)
    thick_line(d, (14.5, 4.5), (21.5, 11), MAD_ESC, 2.2)
    thick_line(d, (21.5, 4.5), (14.5, 11), MAD_CLARA, 2.2)
    thick_line(d, (7, 29), (3.5, 32), AREIA, 1.6)
    thick_line(d, (29, 29), (32.5, 32), AREIA, 1.6)
    ell(d, 5, 28.5, 5, 3.6, ROCHA, outline=shade(ROCHA, 0.6))
    ell(d, 26, 28.5, 5, 3.6, ROCHA, outline=shade(ROCHA, 0.6))


def ic_caverna(d):
    # Abrigo em caverna: casca rochosa arredondada, boca
    # escura em arco com postes de madeira e pedras com
    # musgo na base.
    poly(d, [(6, 30), (5, 18), (9, 10), (15, 6), (22, 6),
             (28, 10), (31, 18), (30, 30)], ROCHA,
         outline=shade(ROCHA, 0.55))
    poly(d, [(18, 6), (22, 6), (28, 10), (31, 18), (30, 30),
             (18, 30)], shade(ROCHA, 0.82))
    rr(d, 12.5, 15, 11, 15, PAINEL, rad=5)
    rr(d, 11, 14, 2.6, 16, MAD_CLARA, rad=1.0,
       outline=shade(MAD_CLARA, 0.55))
    rr(d, 22.4, 14, 2.6, 16, MAD_CLARA, rad=1.0,
       outline=shade(MAD_CLARA, 0.55))
    rr(d, 10.5, 12.5, 15, 3, MAD_ESC, rad=1.2)
    ell(d, 8, 8.5, 7, 3.4, FOLHA, outline=shade(FOLHA, 0.6))
    ell(d, 3.5, 27.5, 6, 4, ROCHA, outline=shade(ROCHA, 0.6))
    ell(d, 26.5, 27.5, 6, 4, ROCHA, outline=shade(ROCHA, 0.6))
    ell(d, 27.5, 26.8, 4, 2.2, FOLHA)

def ic_cama(d):
    # Cama de folhas: monte verde + travesseiro creme.
    rr(d, 4, 20, 28, 9, FOLHA, rad=4, outline=shade(FOLHA, 0.6))
    rr(d, 6, 15, 11, 7, CREME, rad=3, outline=shade(CREME, 0.68))
    for x in (14, 20, 26):
        thick_line(d, (x, 23), (x + 2.5, 19.5), GRAMA, 1.5)
    rr(d, 4, 28, 28, 3, MAD_ESC, rad=1.2)


def ic_cerca(d):
    for x in (8, 24):
        rr(d, x, 9, 4.5, 20, MAD_CLARA, rad=1.6,
           outline=shade(MAD_CLARA, 0.55))
    rr(d, 5, 14, 26, 4, MAD_ESC, rad=1.6, outline=shade(MAD_ESC, 0.6))
    rr(d, 5, 22, 26, 4, MAD_ESC, rad=1.6, outline=shade(MAD_ESC, 0.6))


def ic_corda(d):
    # Novelo: aneis concentricos (contorno grosso, centro vazio).
    for r, col in [(12.5, MAD_CLARA), (9.0, AREIA), (5.5, MAD_CLARA)]:
        x0, y0 = _xy(18 - r, 17 - r * 0.8)
        x1, y1 = _xy(18 + r, 17 + r * 0.8)
        d.ellipse([x0, y0, x1, y1], outline=col, width=int(2.9 * U))
    # Ponta solta a sair por baixo do novelo (sem ler como lupa).
    thick_line(d, (24, 26.5), (29, 31), AREIA, 2.4)
    thick_line(d, (29, 31), (33, 29.5), AREIA, 2.4)


def ic_mesa(d):
    # Mesa de trabalho: tampo grosso + pernas + ferramenta em cima.
    rr(d, 5, 13, 26, 5, MAD_CLARA, rad=1.6, outline=shade(MAD_CLARA, 0.55))
    for x in (8, 24):
        rr(d, x, 18, 4, 12, MAD_ESC, rad=1.2, outline=shade(MAD_ESC, 0.6))
    rr(d, 8, 24, 20, 3, MAD_ESC, rad=1.2)
    thick_line(d, (13, 12), (20, 6), ROCHA, 3.2)
    rr(d, 18.5, 4, 7, 4.5, ROCHA, rad=1.4, outline=shade(ROCHA, 0.6))


def ic_arvore(d):
    # Arvore colocavel: copa voxel escalonada com flores,
    # tronco grosso com raizes, lanterna pendurada e base
    # octogonal de maquete (folha 390390_13_h8fq.png).
    rr(d, 5, 28.5, 26, 3.5, MAD_ESC, rad=1.4,
       outline=shade(MAD_ESC, 0.6))
    rr(d, 6.5, 26.8, 23, 2.4, GRAMA, rad=1.0,
       outline=shade(GRAMA, 0.6))
    poly(d, [(15, 28), (16, 19), (20, 19), (21, 28)],
         MAD_CLARA, outline=shade(MAD_CLARA, 0.55))
    thick_line(d, (16, 27.5), (11.5, 28.5), MAD_ESC, 2.2)
    thick_line(d, (20, 27.5), (24.5, 28.5), MAD_ESC, 2.2)
    thick_line(d, (16.5, 20.5), (11, 17.5), MAD_ESC, 2.0)
    thick_line(d, (19.5, 20.5), (24.5, 17.5), MAD_ESC, 2.0)
    ell(d, 4, 12, 13, 11, FOLHA, outline=shade(FOLHA, 0.55))
    ell(d, 19, 12, 13, 11, FOLHA, outline=shade(FOLHA, 0.55))
    ell(d, 10, 4, 16, 13, GRAMA, outline=shade(GRAMA, 0.55))
    ell(d, 11.5, 13.5, 13, 10, GRAMA_ESCURA,
        outline=shade(GRAMA_ESCURA, 0.6))
    ell(d, 13, 6, 4, 3.4, mix(GRAMA, CREME, 0.35))
    for x, y in [(9, 10), (25, 9), (20, 15.5)]:
        ell(d, x, y, 2.4, 2.4, CREME)
        ell(d, x + 0.7, y + 0.7, 1.0, 1.0, DOURADO)
    # Lanterna ambar pendurada no galho esquerdo.
    thick_line(d, (11, 17.5), (11, 20), PAINEL, 1.2)
    rr(d, 9.2, 20, 3.6, 4.2, DOURADO, rad=0.8,
       outline=shade(DOURADO, 0.55))
    rr(d, 8.8, 19.2, 4.4, 1.2, PAINEL, rad=0.5)


ICONS_GUIA = {
    "icone_chapeu": ic_chapeu,
    "icone_camisa": ic_camisa,
    "icone_escudo": ic_escudo,
    "icone_cabana": ic_cabana,
    "icone_cama": ic_cama,
    "icone_tenda": ic_tenda,
    "icone_caverna": ic_caverna,
    "icone_cerca": ic_cerca,
    "icone_corda": ic_corda,
    "icone_mesa": ic_mesa,
    "icone_arvore": ic_arvore,
}


def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    for name, fn in ICONS_GUIA.items():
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
