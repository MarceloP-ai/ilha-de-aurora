#!/usr/bin/env python3
"""Desenha os 26 icones da Ilha de Aurora EM CODIGO (PIL) — previa.

Um unico sistema de desenho compartilhado: mesma grade (36 unidades, como
o _draw_icon de ui/themed_buttons.gd), mesma paleta (PaletaCores.tres,
17 cores — nenhuma cor fora da paleta, so tintas/tons derivados),
mesmo contorno arredondado, mesma sombra colorida e mesmo brilho de vinil.

Saida: 26 PNG 256x256 RGBA com fundo transparente em OUT_DIR.
Nao toca em ui/icons/ nem em nenhum ficheiro de producao.
"""
import math
import os
from PIL import Image, ImageDraw, ImageFilter, ImageChops

OUT_DIR = os.path.expanduser("~/workspace/godot/ilha-de-aurora-icones-codigo")
SS = 1024                      # supersampling: desenha a 1024, reduz para 256
U = SS / 36.0                  # unidade da grade 36 (igual ao _draw_icon)

# ---------------------------------------------------------------- paleta
# Valores exatos de laboratorio_visual/referencias/paleta_cores.gd
def C(r, g, b):
    return (int(r * 255), int(g * 255), int(b * 255))

AREIA        = C(0.88, 0.76, 0.55)
AREIA_CLARA  = C(0.91, 0.80, 0.60)
GRAMA        = C(0.34, 0.70, 0.34)
GRAMA_ESCURA = C(0.28, 0.61, 0.30)
AGUA         = C(0.14, 0.74, 0.80)
ESPUMA       = C(0.40, 0.66, 0.78)
MAD_ESC      = C(0.42, 0.28, 0.14)
MAD_CLARA    = C(0.58, 0.40, 0.20)
DOURADO      = C(0.93, 0.86, 0.68)
FOLHA        = C(0.32, 0.58, 0.18)
ROCHA        = C(0.45, 0.47, 0.52)
CRISTAL      = C(0.72, 0.45, 0.85)
PELE         = C(0.93, 0.78, 0.62)
CABELO       = C(0.25, 0.16, 0.10)
CAMISA       = C(0.16, 0.55, 0.62)
PAINEL       = C(0.16, 0.12, 0.08)
CREME        = C(1.00, 0.97, 0.88)

# Tons derivados (misturas/escurecimentos da paleta — nenhuma cor nova):
def shade(col, f):
    return tuple(max(0, min(255, int(v * f))) for v in col)

def mix(a, b, t=0.5):
    return tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(3))

CORAL         = (228, 84, 48)                   # X de cancelar: dourado puxado p/ vermelho
CHAMA_LARANJA = mix(CORAL, DOURADO, 0.42)      # laranja vivo da chama (coral + dourado)
CHAMA_AMARELA = mix(DOURADO, CREME, 0.45)       # amarelo vivo da chama
CALCA         = (38, 64, 115)                   # calca azul-escura do Nino (camisa escurecida)
BRANCO        = (255, 255, 255)

OUT_W = 9          # espessura do contorno a 1024 px (~2,2 px a 256 px)

# ---------------------------------------------------------------- helpers
def new_layer():
    return Image.new("RGBA", (SS, SS), (0, 0, 0, 0))

def _xy(x, y):
    return (x * U, y * U)

def rr(d, x, y, w, h, fill, rad=None, outline=None, ow=OUT_W):
    """Retangulo arredondado na grade 36. outline = cor mais escura do fill."""
    if rad is None:
        rad = min(w, h) * 0.28
    x0, y0 = _xy(x, y)
    x1, y1 = _xy(x + w, y + h)
    if outline is not None:
        d.rounded_rectangle([x0, y0, x1, y1], radius=rad * U,
                            fill=fill, outline=outline, width=ow)
    else:
        d.rounded_rectangle([x0, y0, x1, y1], radius=rad * U, fill=fill)

def ell(d, x, y, w, h, fill, outline=None, ow=OUT_W):
    x0, y0 = _xy(x, y)
    x1, y1 = _xy(x + w, y + h)
    if outline is not None:
        d.ellipse([x0, y0, x1, y1], fill=fill, outline=outline, width=ow)
    else:
        d.ellipse([x0, y0, x1, y1], fill=fill)

def poly(d, pts, fill, outline=None, ow=OUT_W):
    p = [_xy(x, y) for x, y in pts]
    if outline is not None:
        d.polygon(p, fill=fill)
        d.line(p + [p[0]], fill=outline, width=ow, joint="curve")
    else:
        d.polygon(p, fill=fill)

def thick_line(d, p1, p2, fill, w):
    d.line([_xy(*p1), _xy(*p2)], fill=fill, width=int(w * U), joint="curve")
    for p in (p1, p2):
        ell(d, p[0] - w / 2, p[1] - w / 2, w, w, fill)

def rot_rect(d, cx, cy, w, h, angle_deg, fill, outline=None, rad=None):
    """Retangulo arredondado rodado em torno do centro (grade 36)."""
    tmp = new_layer()
    td = ImageDraw.Draw(tmp)
    rr(td, cx - w / 2, cy - h / 2, w, h, fill, rad=rad,
       outline=outline, ow=OUT_W)
    tmp = tmp.rotate(angle_deg, center=_xy(cx, cy), resample=Image.BICUBIC)
    d._image.paste(tmp, (0, 0), tmp)

def rot_ell(d, cx, cy, w, h, angle_deg, fill, outline=None):
    tmp = new_layer()
    td = ImageDraw.Draw(tmp)
    ell(td, cx - w / 2, cy - h / 2, w, h, fill, outline=outline, ow=OUT_W)
    tmp = tmp.rotate(angle_deg, center=_xy(cx, cy), resample=Image.BICUBIC)
    d._image.paste(tmp, (0, 0), tmp)

def flame(d, cx, base_y, w, h):
    """Chama em 3 camadas (laranja / amarelo / creme) — mesma regra p/ tocha e fogueira."""
    x0, x1 = cx - w / 2, cx + w / 2
    y0, y1 = base_y - h, base_y
    # camada externa
    poly(d, [(x0, y1), (x0 + w * 0.08, y0 + h * 0.55), (cx - w * 0.10, y0 + h * 0.22),
             (cx + w * 0.06, y0), (cx + w * 0.22, y0 + h * 0.38),
             (x1 - w * 0.05, y0 + h * 0.62), (x1, y1)],
         CHAMA_LARANJA, outline=shade(CHAMA_LARANJA, 0.6))
    # camada do meio
    mw, mh = w * 0.62, h * 0.62
    poly(d, [(cx - mw / 2, y1), (cx - mw / 2 + 1, y1 - mh * 0.55),
             (cx - 1, y1 - mh * 0.85), (cx + mw * 0.28, y1 - mh * 0.45),
             (cx + mw / 2, y1)],
         CHAMA_AMARELA)
    # nucleo
    nw, nh = w * 0.34, h * 0.38
    ell(d, cx - nw / 2, y1 - nh, nw, nh, CREME)

def nino_head(d, x, y, s=1.0):
    """Cabeca grande do Nino: pele + cabelo escuro + olhos. (x,y) = canto sup. esq. em grade."""
    w = 11 * s
    rr(d, x, y, w, w * 0.98, PELE, rad=3.2 * s, outline=shade(PELE, 0.62))
    # cabelo: franja por cima
    rr(d, x - 0.4 * s, y - 0.6 * s, w + 0.8 * s, w * 0.42, CABELO, rad=2.6 * s)
    rr(d, x + 0.6 * s, y + w * 0.30, w * 0.22, w * 0.30, CABELO, rad=1.0 * s)
    # olhos
    ell(d, x + w * 0.24, y + w * 0.52, w * 0.13, w * 0.20, CABELO)
    ell(d, x + w * 0.63, y + w * 0.52, w * 0.13, w * 0.20, CABELO)
    # sorriso
    d.arc([_xy(x + w * 0.32, y + w * 0.68), _xy(x + w * 0.68, y + w * 0.92)],
          start=15, end=165, fill=shade(PELE, 0.55), width=int(1.1 * U))

def finalize(layer):
    """Sombra colorida embaixo + brilho de vinil em cima + reduzir p/ 256."""
    # sombra: silhueta deslocada p/ baixo, cor painel, desfocada
    alpha = layer.split()[3]
    shadow = Image.new("RGBA", (SS, SS), (0, 0, 0, 0))
    tint = Image.new("RGBA", (SS, SS), PAINEL + (110,))
    shadow.paste(tint, (0, int(0.55 * U)), alpha)
    shadow = shadow.filter(ImageFilter.GaussianBlur(7))
    out = Image.alpha_composite(shadow, layer)
    # brilho de vinil: elipse branca no topo, mascarada pela silhueta
    gloss = Image.new("RGBA", (SS, SS), (0, 0, 0, 0))
    gd = ImageDraw.Draw(gloss)
    gd.ellipse([SS * 0.18, SS * 0.02, SS * 0.82, SS * 0.34],
               fill=BRANCO + (58,))
    gloss.putalpha(ImageChops.multiply(gloss.split()[3], alpha))
    out = Image.alpha_composite(out, gloss)
    return out.resize((256, 256), Image.LANCZOS)

# ---------------------------------------------------------------- icones
def ic_agachar(d):
    # Nino agachado: cabeca baixa, tronco turquesa compacto, pernas dobradas
    nino_head(d, 12.5, 3.5, 1.0)
    rr(d, 11, 15, 14, 9, CAMISA, rad=3.0, outline=shade(CAMISA, 0.6))
    rr(d, 7.5, 24.5, 21, 6.5, CALCA, rad=3.0, outline=shade(CALCA, 0.6))
    rr(d, 9, 24.5, 5, 6.5, PELE, rad=2.0)          # mao no joelho
    rr(d, 22, 24.5, 5, 6.5, PELE, rad=2.0)
    rr(d, 6, 31, 24, 3.5, GRAMA_ESCURA, rad=1.6)   # chao de relva

def ic_calor(d):
    # Fogueira: toros cruzados + chama em 3 camadas
    rot_rect(d, 18, 29, 24, 6, 14, MAD_ESC, outline=shade(MAD_ESC, 0.6), rad=2.6)
    rot_rect(d, 18, 29, 24, 6, -14, MAD_CLARA, outline=shade(MAD_CLARA, 0.6), rad=2.6)
    ell(d, 6.5, 27, 5, 5, AREIA_CLARA, outline=shade(AREIA_CLARA, 0.6))
    ell(d, 24.5, 27, 5, 5, AREIA_CLARA, outline=shade(AREIA_CLARA, 0.6))
    flame(d, 18, 29, 15, 24)

def ic_cancelar(d):
    rot_rect(d, 18, 18, 26, 7, 45, CORAL, outline=shade(CORAL, 0.55), rad=3.2)
    rot_rect(d, 18, 18, 26, 7, -45, CORAL, outline=shade(CORAL, 0.55), rad=3.2)

def ic_coletar(d):
    # Mao de brinquedo a segurar um tronco POR CIMA: palma pequena em cima,
    # 3 dedos separados a descer na face da frente do tronco + polegar
    # separado a direita. O tronco e o elemento dominante; a mao e pequena
    # e os dedos nao se fundem (cada um tem contorno proprio e vao de fundo).
    # Tronco (elemento dominante)
    rr(d, 4, 21, 28, 8, MAD_CLARA, rad=3.5, outline=shade(MAD_CLARA, 0.6))
    rr(d, 4, 21, 28, 2.6, mix(MAD_CLARA, CREME, 0.35), rad=1.2)
    ell(d, 29, 20.5, 6, 9, AREIA_CLARA, outline=shade(AREIA_CLARA, 0.6))
    ell(d, 30.8, 22.5, 2.6, 5.0, MAD_ESC)
    ell(d, 31.7, 24.0, 1.1, 2.0, MAD_CLARA)
    # Palma pequena por cima do tronco
    rr(d, 9, 7, 13, 8, PELE, rad=3.5, outline=shade(PELE, 0.62))
    # 3 dedos separados a descer na face da frente do tronco
    for fx in (10, 14.5, 19):
        rr(d, fx, 13, 3.4, 9.5, PELE, rad=1.7, outline=shade(PELE, 0.62))
    # Polegar separado, a direita, com vao de fundo ate ao 3.o dedo
    rr(d, 24.5, 14, 3.4, 7, PELE, rad=1.7, outline=shade(PELE, 0.62))

def ic_config(d):
    # Engrenagem dourada: 8 dentes + centro + furo
    for a in range(0, 360, 45):
        rot_rect(d, 18, 18, 7.5, 26, a, DOURADO, outline=shade(DOURADO, 0.6), rad=2.4)
    ell(d, 9, 9, 18, 18, DOURADO, outline=shade(DOURADO, 0.6))
    ell(d, 13.5, 13.5, 9, 9, MAD_ESC, outline=shade(MAD_ESC, 0.6))
    ell(d, 15.8, 15.8, 4.4, 4.4, CREME)

def ic_confirmar(d):
    # Visto verde: braco curto + braco comprido, com pontas redondas
    thick_line(d, (8, 19), (15, 26), FOLHA, 6.5)
    thick_line(d, (15, 26), (28, 10), FOLHA, 6.5)

def ic_criar(d):
    # Martelo: cabo na diagonal + cabeca de metal (cabo entra na cabeca)
    rot_rect(d, 19, 20, 6.5, 24, 38, MAD_ESC, outline=shade(MAD_ESC, 0.6), rad=2.8)
    rot_rect(d, 18, 10, 24, 9, 38, ROCHA, outline=shade(ROCHA, 0.55), rad=3.2)
    ell(d, 10.5, 7.5, 6, 6, AREIA_CLARA, outline=shade(AREIA_CLARA, 0.6))

def ic_dormir(d):
    # Lua crescente sonolenta sobre almofada de folhas
    mask = Image.new("L", (SS, SS), 0)
    md = ImageDraw.Draw(mask)
    md.ellipse([_xy(13, 2), _xy(30, 19)], fill=255)
    md.ellipse([_xy(19, 0.5), _xy(34, 15.5)], fill=0)
    moon = Image.new("RGBA", (SS, SS), (0, 0, 0, 0))
    moon.paste(Image.new("RGBA", (SS, SS), DOURADO + (255,)), (0, 0), mask)
    d._image.paste(moon, (0, 0), moon)
    ell(d, 17.5, 8.5, 1.8, 1.8, CABELO)   # olho fechado (sonolento)
    ell(d, 21.5, 9.5, 1.8, 1.8, CABELO)
    rr(d, 3, 22, 30, 8, FOLHA, rad=3.5, outline=shade(FOLHA, 0.55))
    rr(d, 5, 15.5, 12, 7, AREIA_CLARA, rad=3.0, outline=shade(AREIA_CLARA, 0.6))
    rr(d, 20, 24.5, 11, 4.5, GRAMA_ESCURA, rad=2.0)

def ic_facao(d):
    # Facao de verdade: lamina curva comprida + cabo castanho
    poly(d, [(15, 26), (15, 12), (17, 4), (21, 3), (23, 9), (22, 18), (20, 26)],
         ROCHA, outline=shade(ROCHA, 0.55))
    poly(d, [(19.5, 6), (21, 5.5), (21.6, 10), (20.5, 18), (18.5, 20), (17.5, 12)],
         AREIA_CLARA)
    rr(d, 14.5, 25.5, 6.5, 8.5, MAD_ESC, rad=2.6, outline=shade(MAD_ESC, 0.6))
    ell(d, 16, 27, 3.5, 3.5, DOURADO)

def ic_frio(d):
    # Floco de neve turquesa: 6 bracos + pontas
    for a in range(0, 180, 60):
        rad = math.radians(a)
        dx, dy = math.cos(rad) * 11, math.sin(rad) * 11
        thick_line(d, (18 - dx, 18 - dy), (18 + dx, 18 + dy), ESPUMA, 4.5)
        for s in (-1, 1):
            ex, ey = 18 + dx * s, 18 + dy * s
            ell(d, ex - 2.2, ey - 2.2, 4.4, 4.4, AGUA)
    ell(d, 14.5, 14.5, 7, 7, AGUA, outline=shade(AGUA, 0.6))
    ell(d, 16, 16, 3, 3, CREME)

def ic_lua(d):
    # Lua cheia creme com crateras
    ell(d, 9, 8, 18, 18, CREME, outline=shade(CREME, 0.72))
    ell(d, 14, 12, 4, 4, AREIA_CLARA)
    ell(d, 20, 17, 3, 3, AREIA_CLARA)
    ell(d, 21, 11.5, 2.2, 2.2, AREIA_CLARA)

def ic_machado(d):
    rot_rect(d, 19, 20, 6.5, 24, -32, MAD_ESC, outline=shade(MAD_ESC, 0.6), rad=2.8)
    poly(d, [(8, 6), (26, 4), (28, 11), (10, 14)], ROCHA,
         outline=shade(ROCHA, 0.55))
    ell(d, 9.5, 7, 5, 5, AREIA_CLARA, outline=shade(AREIA_CLARA, 0.6))

def ic_mochila(d):
    # Mochila com alcas: corpo castanho, aba de folha, bolso, alcas laterais
    rr(d, 9, 4, 4.5, 8, MAD_ESC, rad=2.0)    # alca esquerda
    rr(d, 22.5, 4, 4.5, 8, MAD_ESC, rad=2.0)  # alca direita
    rr(d, 14.5, 2.5, 7, 5, MAD_ESC, rad=2.2)  # pega de cima
    rr(d, 8, 9, 20, 22, MAD_CLARA, rad=4.5, outline=shade(MAD_CLARA, 0.6))
    rr(d, 8, 9, 20, 8, FOLHA, rad=3.5, outline=shade(FOLHA, 0.55))
    rr(d, 12.5, 20, 11, 9, FOLHA, rad=3.0, outline=shade(FOLHA, 0.55))
    ell(d, 16.2, 22.5, 3.6, 3.6, DOURADO)

def ic_pa(d):
    # Pa de cavar: cabo vertical ligado a lamina comprida e larga
    rr(d, 15.2, 4, 5.6, 21, MAD_ESC, rad=2.6, outline=shade(MAD_ESC, 0.6))
    ell(d, 15.5, 5, 5, 5, MAD_CLARA, outline=shade(MAD_CLARA, 0.6))
    poly(d, [(11, 23), (25, 23), (23.5, 33), (12.5, 33)], ROCHA,
         outline=shade(ROCHA, 0.55))
    ell(d, 14.5, 24.5, 7, 4, AREIA_CLARA)

def ic_picareta(d):
    # Picareta: cabo vertical ligado a cabeca curva com duas pontas
    rr(d, 15.2, 10, 5.6, 22, MAD_ESC, rad=2.6, outline=shade(MAD_ESC, 0.6))
    poly(d, [(4, 10), (10, 4.5), (18, 5), (26, 4.5), (32, 10), (27, 9.5),
             (18, 10.5), (9, 9.5)], ROCHA, outline=shade(ROCHA, 0.55))
    ell(d, 15.5, 5.5, 5, 5, AREIA_CLARA, outline=shade(AREIA_CLARA, 0.6))

def ic_pular(d):
    # Nino a saltar: bracos p'ra cima, pernas dobradas, linhas de movimento
    nino_head(d, 12.5, 2.5, 1.0)
    rr(d, 11, 14, 14, 9, CAMISA, rad=3.0, outline=shade(CAMISA, 0.6))
    rot_rect(d, 9.5, 12, 4.5, 9, -32, PELE, outline=shade(PELE, 0.62), rad=2.0)
    rot_rect(d, 26.5, 12, 4.5, 9, 32, PELE, outline=shade(PELE, 0.62), rad=2.0)
    rot_rect(d, 12, 24, 5, 7, -28, CALCA, outline=shade(CALCA, 0.6), rad=2.2)
    rot_rect(d, 19, 24, 5, 7, 28, CALCA, outline=shade(CALCA, 0.6), rad=2.2)
    thick_line(d, (10, 32), (14, 33.5), AGUA, 2.2)
    thick_line(d, (22, 33.5), (26, 32), AGUA, 2.2)

def ic_folhas(d):
    # Molho de 3 folhas verdes com caules
    rot_ell(d, 13, 14, 8, 15, -28, FOLHA, outline=shade(FOLHA, 0.55))
    rot_ell(d, 23, 14, 8, 15, 28, GRAMA, outline=shade(GRAMA, 0.55))
    rot_ell(d, 18, 11, 8, 16, 0, GRAMA_ESCURA, outline=shade(GRAMA_ESCURA, 0.55))
    thick_line(d, (18, 24), (18, 31), MAD_ESC, 3.5)
    thick_line(d, (18, 18), (18, 14), shade(FOLHA, 0.6), 2.0)

def ic_madeira(d):
    # Tronco deitado com aneis na ponta
    rr(d, 4, 13, 26, 10, MAD_CLARA, rad=4.5, outline=shade(MAD_CLARA, 0.6))
    rr(d, 4, 13, 26, 4, mix(MAD_CLARA, CREME, 0.35), rad=2.0)
    ell(d, 27, 12.5, 7.5, 11, AREIA_CLARA, outline=shade(AREIA_CLARA, 0.6))
    ell(d, 29, 14.8, 3.6, 6.4, MAD_ESC)
    ell(d, 30.2, 16.5, 1.4, 3.0, MAD_CLARA)

def ic_minerio(d):
    # Cristal roxo facetado
    poly(d, [(18, 3), (26, 9), (27, 20), (18, 33), (9, 20), (10, 9)],
         CRISTAL, outline=shade(CRISTAL, 0.5))
    poly(d, [(18, 3), (26, 9), (18, 18), (10, 9)], mix(CRISTAL, CREME, 0.45))
    poly(d, [(18, 18), (27, 20), (18, 33), (9, 20)], shade(CRISTAL, 0.7))
    thick_line(d, (15, 8), (17, 12), CREME, 2.0)

def ic_pedra(d):
    # Pedra arredondada cinzenta
    ell(d, 7, 13, 22, 15, ROCHA, outline=shade(ROCHA, 0.55))
    ell(d, 11, 15.5, 9, 5, mix(ROCHA, CREME, 0.35))
    ell(d, 21, 22, 5, 3, shade(ROCHA, 0.7))

def ic_sucata(d):
    # Sucata: chapa metalica dobrada + risca azul
    poly(d, [(6, 12), (24, 6), (30, 12), (28, 26), (10, 30), (5, 22)],
         ROCHA, outline=shade(ROCHA, 0.5))
    poly(d, [(8, 14), (22, 9.5), (26, 13), (12, 17.5)], ESPUMA)
    ell(d, 15, 18, 4, 4, MAD_ESC)
    ell(d, 16, 19, 2, 2, DOURADO)
    thick_line(d, (9, 24), (25, 20), shade(ROCHA, 0.7), 2.5)

def ic_rotacionar(d):
    # Seta circular turquesa com ponta de seta
    tmp = new_layer()
    td = ImageDraw.Draw(tmp)
    td.arc([_xy(5, 5), _xy(31, 31)], start=300, end=210,
           fill=AGUA, width=int(5.5 * U))
    d._image.paste(tmp, (0, 0), tmp)
    poly(d, [(24, 2), (31, 9), (22, 12)], AGUA, outline=shade(AGUA, 0.6))
    ell(d, 15.5, 15.5, 5, 5, DOURADO, outline=shade(DOURADO, 0.6))

def ic_sol_dia(d):
    # Sol com 8 raios curtos
    for a in range(0, 360, 45):
        rad = math.radians(a)
        x0 = 18 + math.cos(rad) * 10.5
        y0 = 18 + math.sin(rad) * 10.5
        x1 = 18 + math.cos(rad) * 14.5
        y1 = 18 + math.sin(rad) * 14.5
        thick_line(d, (x0, y0), (x1, y1), DOURADO, 4.2)
    ell(d, 10.5, 10.5, 15, 15, DOURADO, outline=shade(DOURADO, 0.6))
    ell(d, 14, 13, 4, 4, CREME)

def ic_sol_entardecer(d):
    # Meio sol a por-se: 3 raios + horizonte
    for a in (-50, -90, -130):
        rad = math.radians(a)
        x0 = 18 + math.cos(rad) * 8.5
        y0 = 18 + math.sin(rad) * 8.5
        x1 = 18 + math.cos(rad) * 13
        y1 = 18 + math.sin(rad) * 13
        thick_line(d, (x0, y0), (x1, y1), CHAMA_LARANJA, 4.0)
    tmp = new_layer()
    td = ImageDraw.Draw(tmp)
    td.pieslice([_xy(9, 8), _xy(27, 26)], start=180, end=360,
                fill=CHAMA_LARANJA, outline=shade(CHAMA_LARANJA, 0.6),
                width=OUT_W)
    d._image.paste(tmp, (0, 0), tmp)
    rr(d, 4, 25, 28, 5.5, MAD_ESC, rad=2.4, outline=shade(MAD_ESC, 0.6))
    rr(d, 4, 25, 28, 2.2, mix(MAD_ESC, CREME, 0.3), rad=1.0)

def ic_tocha(d):
    rr(d, 15, 19, 6, 14, MAD_ESC, rad=2.6, outline=shade(MAD_ESC, 0.6))
    ell(d, 13.5, 17.5, 9, 4.5, MAD_CLARA, outline=shade(MAD_CLARA, 0.6))
    flame(d, 18, 19, 14, 17)

def ic_luz(d):
    # Livro da Luz aberto com o sol a nascer das paginas:
    # capa turquesa, paginas creme, disco dourado com raios.
    for a in (-115, -90, -65):
        rad = math.radians(a)
        x0 = 18 + math.cos(rad) * 7.5
        y0 = 13.5 + math.sin(rad) * 7.5
        x1 = 18 + math.cos(rad) * 11.5
        y1 = 13.5 + math.sin(rad) * 11.5
        thick_line(d, (x0, y0), (x1, y1), DOURADO, 3.6)
    ell(d, 12.5, 8, 11, 11, DOURADO, outline=shade(DOURADO, 0.6))
    ell(d, 15.5, 10.5, 3.5, 3.5, CREME)
    # Capa aberta (duas metades) + paginas por cima.
    poly(d, [(18, 21), (5, 17.5), (5, 30), (18, 33.5)], CAMISA,
         outline=shade(CAMISA, 0.55))
    poly(d, [(18, 21), (31, 17.5), (31, 30), (18, 33.5)], CAMISA,
         outline=shade(CAMISA, 0.55))
    poly(d, [(18, 22.5), (7.5, 19.5), (7.5, 29.5), (18, 32)], CREME,
         outline=shade(CREME, 0.72))
    poly(d, [(18, 22.5), (28.5, 19.5), (28.5, 29.5), (18, 32)], CREME,
         outline=shade(CREME, 0.72))
    thick_line(d, (18, 22.5), (18, 32), shade(CREME, 0.72), 1.6)
    thick_line(d, (10, 23.5), (15.5, 25), DOURADO, 1.8)
    thick_line(d, (10, 26.5), (15.5, 28), DOURADO, 1.8)
    thick_line(d, (20.5, 25), (26, 23.5), DOURADO, 1.8)
    thick_line(d, (20.5, 28), (26, 26.5), DOURADO, 1.8)

ICONS = {
    "icone_agachar": ic_agachar,
    "icone_calor": ic_calor,
    "icone_cancelar": ic_cancelar,
    "icone_coletar": ic_coletar,
    "icone_config": ic_config,
    "icone_confirmar": ic_confirmar,
    "icone_criar": ic_criar,
    "icone_dormir": ic_dormir,
    "icone_facao": ic_facao,
    "icone_frio": ic_frio,
    "icone_lua": ic_lua,
    "icone_machado": ic_machado,
    "icone_mochila": ic_mochila,
    "icone_pa": ic_pa,
    "icone_picareta": ic_picareta,
    "icone_pular": ic_pular,
    "icone_recurso_folhas": ic_folhas,
    "icone_recurso_madeira": ic_madeira,
    "icone_recurso_minerio": ic_minerio,
    "icone_recurso_pedra": ic_pedra,
    "icone_recurso_sucata": ic_sucata,
    "icone_rotacionar": ic_rotacionar,
    "icone_sol_dia": ic_sol_dia,
    "icone_sol_entardecer": ic_sol_entardecer,
    "icone_tocha": ic_tocha,
    "icone_luz": ic_luz,
}

def main():
    os.makedirs(OUT_DIR, exist_ok=True)
    total = 0
    for name, fn in ICONS.items():
        layer = new_layer()
        d = ImageDraw.Draw(layer)
        fn(d)
        img = finalize(layer)
        assert img.size == (256, 256) and img.mode == "RGBA", name
        alpha = img.split()[3]
        assert alpha.getextrema()[1] > 0, name  # tem pixels visiveis
        assert alpha.getextrema()[0] == 0, name  # fundo transparente
        p = os.path.join(OUT_DIR, name + ".png")
        img.save(p)
        total += os.path.getsize(p)
        print(f"{name}.png  {os.path.getsize(p)} bytes")
    print(f"TOTAL {len(ICONS)} icones, {total} bytes -> {OUT_DIR}")

if __name__ == "__main__":
    main()
