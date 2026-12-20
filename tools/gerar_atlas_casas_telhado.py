#!/usr/bin/env python3
"""Atlas pintado por codigo das casas com telhado (producao).

4x4 celulas de 512, margem 32, costura toroidal. Escreve
materiais/texturas/casas_telhado_atlas.b64.txt (texto, para
push/CI sem binario solto). Origem: previa telhados-previa
auditada 8,57, verde sem chevron e palha menos esteira
(2026-12-20). Reproduzivel: seeds fixas por celula.
"""
import json, math, random
from PIL import Image, ImageDraw

CELL, N, MARGIN = 512, 4, 32
S = CELL * N
img = Image.new("RGB", (S, S), (128, 128, 128))

def cell_origin(i):
    return (i % N) * CELL, (i // N) * CELL

def jitter(c, amt, rng):
    d = rng.uniform(-amt, amt)
    return tuple(max(0, min(255, int(v + d + rng.uniform(-amt * 0.22, amt * 0.22)))) for v in c)

class Cell:
    """Desenha com wrap toroidal dentro da área útil da célula (512-2*32)."""
    def __init__(self, idx, base):
        self.ox, self.oy = cell_origin(idx)
        self.u = CELL - 2 * MARGIN
        self.im = Image.new("RGB", (CELL, CELL), base)
    def flush(self):
        # margem recebe a continuacao toroidal do padrao (anti-bleeding de mipmap),
        # em vez de cor solida que vazava clara nas bordas
        tile = self.im.crop((MARGIN, MARGIN, MARGIN + self.u, MARGIN + self.u))
        for dx in (-self.u, 0, self.u):
            for dy in (-self.u, 0, self.u):
                if dx or dy:
                    self.im.paste(tile, (MARGIN + dx, MARGIN + dy))
        img.paste(self.im, (self.ox, self.oy))
        return self
    def rect(self, x, y, w, h, fill):
        d = ImageDraw.Draw(self.im)
        for dx in (-self.u, 0, self.u):
            for dy in (-self.u, 0, self.u):
                X = MARGIN + x + dx; Y = MARGIN + y + dy
                d.rectangle([X, Y, X + w - 1, Y + h - 1], fill=fill)
    def line(self, x0, y0, x1, y1, fill, width=2):
        d = ImageDraw.Draw(self.im)
        for dx in (-self.u, 0, self.u):
            for dy in (-self.u, 0, self.u):
                d.line([MARGIN+x0+dx, MARGIN+y0+dy,
                        MARGIN+x1+dx, MARGIN+y1+dy], fill=fill, width=width)
    def ellipse(self, x, y, w, h, fill):
        d = ImageDraw.Draw(self.im)
        for dx in (-self.u, 0, self.u):
            for dy in (-self.u, 0, self.u):
                X = MARGIN + x + dx; Y = MARGIN + y + dy
                d.ellipse([X, Y, X + w, Y + h], fill=fill)

def grain(c, base, amt, rng, n=2600, px=6):
    for _ in range(n):
        x = rng.randrange(c.u); y = rng.randrange(c.u)
        c.rect(x, y, px, px, jitter(base, amt, rng))

def telhas(idx, base, dark, light, seed, rows=7, cols=8, curve=True):
    """Telha canal: canal simetrico (vale escuro nas duas bordas, crista clara no
    centro) para a repeticao horizontal nao mostrar costura; tons periodicos."""
    rng = random.Random(seed)
    c = Cell(idx, base)
    rh = c.u // rows; cw = c.u // cols
    tones = [0, 10, -8, 6, -4, 12, -10, 4]
    for r in range(rows):
        for col in range(cols):
            x = col * cw; y = r * rh
            tone = jitter(base, 4, rng)
            tone = tuple(max(0, min(255, v + tones[col % len(tones)])) for v in tone)
            c.rect(x, y, cw, rh, tone)
            if curve:
                # vale nas bordas + crista central: simetrico, costura x ~0
                c.rect(x, y, max(3, cw // 7), rh, jitter(dark, 6, rng))
                c.rect(x + cw - max(3, cw // 7), y, max(3, cw // 7), rh, jitter(dark, 6, rng))
                c.rect(x + cw // 2 - cw // 9, y, max(4, cw // 5), rh, jitter(light, 6, rng))
                c.rect(x + cw // 4, y, 3, rh, jitter(light, 8, rng))
                c.rect(x + 3 * cw // 4, y, 3, rh, jitter(light, 8, rng))
            c.rect(x, y + rh - 7, cw, 7, jitter(dark, 6, rng))       # sombra da fileira
            c.rect(x, y, cw, 3, jitter(light, 6, rng))                # brilho topo
    grain(c, base, 12, rng, 700, 5)
    return c.flush()

def palha(idx, base, dark, light, seed):
    """Palha em feixes irregulares (melhoria 2026-12-20, lia esteira):
    feixes de largura e valor variados por camada, fios com inclinação e
    comprimentos variados agrupados por feixe, sombra de camada ondulada
    (não régua reta), pontas/franja penduradas sobre a camada de baixo com
    espaçamento e comprimento sorteados, fios longos cruzando a borda e
    manchas de valor. Tudo com wrap toroidal da Cell (costura x contínua)."""
    rng = random.Random(seed)
    c = Cell(idx, base)
    rows = 7; rh = c.u // rows
    def shift(col, d):
        return tuple(max(0, min(255, int(v + d))) for v in col)
    # 1ª passagem: camadas e feixes
    for r in range(rows):
        y = r * rh
        row_tone = shift(jitter(base, 6, rng), rng.uniform(-13, 13))  # valor por camada
        c.rect(0, y, c.u, rh, row_tone)
        # manchas suaves de valor (quebram o campo uniforme)
        for _ in range(12):
            c.ellipse(rng.randrange(c.u), y + rng.randrange(rh - 12),
                      rng.randint(36, 96), rng.randint(10, 26),
                      shift(row_tone, rng.uniform(-13, 13)))
        # feixes: larguras e valores irregulares, sulco inclinado entre eles
        bx = 0
        while bx < c.u:
            bw = rng.randint(22, 48)
            if c.u - bx < 34:
                bw = c.u - bx
            btone = shift(row_tone, rng.uniform(-17, 17))
            # gradiente dentro da camada: topo mais claro, base mais escura
            for k, d in enumerate((7, 0, -8)):
                yy = y + k * rh // 3
                c.rect(bx, yy, bw, rh // 3 + 1, shift(btone, d + rng.uniform(-3, 3)))
            slant = rng.randint(-4, 4)
            c.line(bx, y, bx + slant, y + rh, jitter(dark, 10, rng), rng.choice((3, 3, 4)))
            if rng.random() < 0.65:  # fio claro ao lado do sulco, nem sempre
                c.line(bx + 5, y, bx + 5 + slant, y + rh, jitter(light, 14, rng), 2)
            # fios agrupados no feixe: inclinados, comprimentos variados
            for _ in range(int(bw * 1.75)):
                fx = bx + rng.randint(2, max(3, bw - 3))
                ln = rng.randint(16, rh + 8)
                fy = y + rng.randint(-8, max(1, rh - 16))
                dx = rng.randint(-5, 5)
                pick = rng.random()
                col = jitter(light if pick < 0.42 else dark if pick < 0.8 else btone, 17, rng)
                c.line(fx, fy, fx + dx, fy + ln, col, rng.choice((2, 2, 3, 3, 4)))
            bx += bw
    # 2ª passagem: sombra ondulada, franja e fios longos sobre a camada de baixo
    for r in range(rows):
        y = r * rh
        # sombra da borda com altura ondulada (sem linha reta de esteira)
        for xs in range(0, c.u, 14):
            off = int(3.2 * math.sin(xs * 0.045 + r * 2.3) + rng.randint(-2, 2))
            h = 9 - off
            if h > 2:
                blend = tuple((a * 2 + b) // 3 for a, b in zip(dark, base))
                c.rect(xs, y + rh - h, 14, h, jitter(blend, 8, rng))
        # fios longos pendurados cruzando a borda da camada
        for _ in range(95):
            fx = rng.randrange(c.u)
            fy = y + rng.randint(rh // 3, rh - 18)
            ln = (y + rh - fy) + rng.randint(8, 30)
            if r == rows - 1:
                ln = min(ln, y + rh - fy + 4)
            col = jitter(light if rng.random() < 0.5 else dark, 15, rng)
            c.line(fx, fy, fx + rng.randint(-4, 4), fy + ln, col, rng.choice((2, 3, 3)))
        # franja: pontas com espaçamento/comprimento/inclinação sorteados,
        # algumas claras (ponta seca), outras na sombra
        fx = rng.randint(0, 7)
        while fx < c.u:
            ln = rng.randint(10, 27)
            if r == rows - 1:
                ln = min(ln, 12)
            col = jitter(light if rng.random() < 0.38 else dark, 12, rng)
            c.line(fx, y + rh - 7, fx + rng.randint(-4, 4), y + rh - 7 + ln,
                   col, rng.choice((3, 3, 4, 5)))
            fx += rng.randint(5, 13)
        # brilho do topo quebrado em trechos (não faixa contínua)
        for xs in range(0, c.u, 18):
            if rng.random() < 0.72:
                c.rect(xs, y + rng.randint(0, 2), rng.randint(8, 18), 3, jitter(light, 10, rng))
    grain(c, base, 13, rng, 800, 4)
    return c.flush()

def tabuas(idx, base, dark, light, seed, vertical=True):
    """Tabuas com junta escura nas duas bordas (costura de repeticao le como
    junta), veio curto dentro da tabua (sem diagonal longa) e nos."""
    rng = random.Random(seed)
    c = Cell(idx, base)
    n = 7; w = c.u // n
    tones = [0, 12, -10, 6, -6, 10, -2]
    for i in range(n):
        tone = tuple(max(0, min(255, v + tones[i])) for v in jitter(base, 5, rng))
        if vertical:
            c.rect(i * w, 0, w, c.u, tone)
            c.rect(i * w, 0, 4, c.u, jitter(dark, 6, rng))
            c.rect(i * w + w - 4, 0, 4, c.u, jitter(dark, 6, rng))
            c.rect(i * w + w // 2 - 2, 0, 4, c.u, jitter(light, 8, rng))
            for _ in range(30):  # veio curto e vertical
                x = i * w + rng.randint(7, w - 9)
                yy = rng.randrange(c.u - 70)
                c.line(x, yy, x, yy + rng.randint(28, 64), jitter(dark, 16, rng), 2)
            for _ in range(3):  # nos
                x = i * w + rng.randint(12, w - 16); yy = rng.randrange(c.u - 16)
                c.ellipse(x, yy, 9, 12, jitter(dark, 10, rng))
                c.ellipse(x + 3, yy + 3, 4, 6, jitter(light, 10, rng))
            for yy in (26, c.u - 30):
                c.ellipse(i * w + w // 2 - 4, yy, 8, 8, (52, 44, 40))
        else:
            c.rect(0, i * w, c.u, w, tone)
            c.rect(0, i * w, c.u, 4, jitter(dark, 6, rng))
            c.rect(0, i * w + w - 4, c.u, 4, jitter(dark, 6, rng))
            c.rect(0, i * w + w // 2 - 2, c.u, 4, jitter(light, 8, rng))
            for _ in range(30):
                yy = i * w + rng.randint(7, w - 9)
                xx = rng.randrange(c.u - 70)
                c.line(xx, yy, xx + rng.randint(28, 64), yy, jitter(dark, 16, rng), 2)
    grain(c, base, 10, rng, 500, 5)
    return c.flush()

def ardosia(idx, base, dark, light, seed):
    rng = random.Random(seed)
    c = Cell(idx, base)
    rows = 7; rh = c.u // rows
    for r in range(rows):
        y = r * rh; off = (r % 2) * 40
        x = -off
        while x < c.u:
            w = rng.randint(70, 110)
            c.rect(x, y, w, rh, jitter(base, 9, rng))
            c.rect(x, y + rh - 8, w, 8, jitter(dark, 8, rng))
            c.rect(x + w - 4, y, 4, rh, jitter(dark, 8, rng))
            c.rect(x + 4, y + 3, w - 12, 4, jitter(light, 10, rng))
            x += w
    grain(c, base, 16, rng, 1200, 5)
    return c.flush()

def parede(idx, base, dark, light, seed, pedra=False):
    rng = random.Random(seed)
    c = Cell(idx, base)
    if pedra:
        rows = 7; rh = c.u // rows
        for r in range(rows):
            y = r * rh; x = -(r % 2) * 50
            while x < c.u:
                w = rng.randint(80, 130)
                c.rect(x + 2, y + 2, w - 4, rh - 4, jitter(dark, 8, rng))
                c.rect(x + 6, y + 6, w - 12, rh - 12, jitter(base, 22, rng))
                c.rect(x + 6, y + 6, w - 12, 5, jitter(light, 10, rng))
                c.rect(x + 6, y + rh - 12, w - 12, 6, jitter(dark, 8, rng))
                x += w
    else:
        grain(c, base, 11, rng, 5200, 6)
        for _ in range(14):  # manchas suaves
            c.ellipse(rng.randrange(c.u), rng.randrange(c.u), rng.randint(14, 36), rng.randint(8, 20), jitter(tuple((a+b)//2 for a,b in zip(base,light)), 8, rng))
    return c.flush()

def madeira_escura(idx, seed):
    return tabuas(idx, (104, 72, 46), (66, 44, 28), (140, 102, 66), seed, vertical=False)

def musgo(idx, base, seed):
    rng = random.Random(seed)
    c = telhas(idx, base, (58, 84, 48), (150, 178, 110), seed, rows=7, cols=8)
    for _ in range(240):
        c.ellipse(rng.randrange(c.u), rng.randrange(c.u), rng.randint(10, 34), rng.randint(7, 20),
                  jitter((86, 128, 62), 22, rng))
    return c.flush()

# índice: destino
telhas(0,  (196, 96, 62),  (140, 60, 38),  (232, 146, 102), 11)          # A cerâmica
palha(1,   (210, 176, 106), (156, 122, 66), (242, 216, 152), 22)          # B palha
tabuas(2,  (150, 106, 66), (102, 68, 40),  (196, 150, 100), 33)           # C tábuas
ardosia(3, (88, 98, 110), (54, 62, 72),   (130, 140, 150), 44)           # D ardósia
telhas(4,  (62, 124, 90), (44, 92, 68),   (96, 158, 120), 55)           # E verde esmaltada
musgo(5,   (150, 104, 74), 66)                                            # F musgo
tabuas(6,  (122, 84, 58),  (80, 52, 34),   (168, 124, 88), 77)            # G tábua escura
telhas(7,  (176, 74, 58),  (120, 44, 34),  (220, 122, 96), 88, rows=8, cols=8)  # H cerâmica fina
parede(8,  (232, 212, 178), (196, 172, 134), (242, 228, 200), 99)         # parede taipa
parede(9,  (168, 158, 146), (116, 106, 94), (204, 196, 182), 111, pedra=True)  # parede pedra
madeira_escura(10, 122)                                                   # vigas/beiral
parede(11, (226, 196, 160), (188, 156, 118), (246, 222, 190), 133)        # parede areia
telhas(12, (206, 120, 70), (148, 78, 42),  (240, 168, 112), 144)          # cumeeira cerâmica
palha(13,  (186, 150, 88), (132, 102, 54), (224, 192, 128), 155)          # cumeeira palha
ardosia(14,(84, 94, 106),  (50, 58, 68),   (126, 136, 146), 166)          # cumeeira ardósia
parede(15, (96, 152, 76), (70, 118, 54),  (124, 178, 98), 177)          # grama chão

import base64, io, os, textwrap
buf = io.BytesIO()
img.save(buf, "PNG", optimize=True)
dados = buf.getvalue()
raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
destino = os.path.join(
    raiz, "materiais/texturas/casas_telhado_atlas.b64.txt")
with open(destino, "w") as f:
    f.write("\n".join(textwrap.wrap(
        base64.b64encode(dados).decode(), 76)) + "\n")
print("atlas casas_telhado:", len(dados), "bytes ->", destino)

# metrica de costura: diferenca media entre bordas opostas
import numpy as np
a = np.asarray(img).astype(float)
seams = []
for i in range(16):
    ox, oy = cell_origin(i)
    u = CELL - 2 * MARGIN
    left = a[oy+MARGIN:oy+MARGIN+u, ox+MARGIN]
    right = a[oy+MARGIN:oy+MARGIN+u, ox+MARGIN+u-1]
    top = a[oy+MARGIN, ox+MARGIN:ox+MARGIN+u]
    bot = a[oy+MARGIN+u-1, ox+MARGIN:ox+MARGIN+u]
    seams.append([round(float(np.abs(left-right).mean()), 2),
                  round(float(np.abs(top-bot).mean()), 2)])
print("atlas", img.size, "pior costura",
      max(max(s) for s in seams))
