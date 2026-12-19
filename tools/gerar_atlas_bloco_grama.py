#!/usr/bin/env python3
"""Atlas pintado por destino dos blocos de grama (producao).
Grade 4x4, célula 512px, desenho com wrap para costura seamless.
Destinos: 0 topo vivo, 1 lateral viva, 2 terra, 3 fundo,
4 topo seco, 5 lateral seca, 6 pedra/musgo, 7 folha/flor,
8 topo musgo, 9 lateral musgo, 10 topo sombra, 11 lateral sombra,
12 topo outono, 13 lateral outono, 14 topo areia-grama, 15 lateral areia.
"""
import json, math, random
from PIL import Image, ImageDraw

C = 512
rng = random.Random(1812)
MARGEM = 32
PASSO = C + 2 * MARGEM
atlas = Image.new("RGB", (PASSO * 4, PASSO * 4), (0, 0, 0))

def cell_img(idx):
    return Image.new("RGB", (C, C), (0, 0, 0))

def wrap_draw(img, fn):
    """Desenha fn(draw, dx, dy) em 9 offsets para seamless."""
    d = ImageDraw.Draw(img)
    for dx in (-C, 0, C):
        for dy in (-C, 0, C):
            fn(d, dx, dy)

def clusters(img, palette, n, rmin, rmax, seed):
    """Manchas irregulares (polígono com jitter), nunca elipse/círculo:
    o motivo circular da terra lia como bolhas repetidas."""
    r = random.Random(seed)
    items = []
    for _ in range(n):
        x, y = r.uniform(0, C), r.uniform(0, C)
        rad = r.uniform(rmin, rmax)
        squash = r.uniform(0.55, 1.0)
        giro = r.uniform(0, math.tau)
        lados = r.randint(7, 10)
        pts = []
        for k in range(lados):
            ang = giro + k * math.tau / lados
            rr = rad * r.uniform(0.62, 1.18)
            pts.append((math.cos(ang) * rr, math.sin(ang) * rr * squash))
        items.append((x, y, pts, r.choice(palette)))
    def fn(d, dx, dy):
        for x, y, pts, col in items:
            d.polygon([(x + dx + px, y + dy + py) for px, py in pts], fill=col)
    wrap_draw(img, fn)

def leaf_marks(img, palette, n, seed, lmin=14, lmax=34):
    """Folha arredondada (largura senoidal, ponta romba), duas escalas."""
    r = random.Random(seed)
    items = []
    for _ in range(n):
        items.append((r.uniform(0, C), r.uniform(0, C),
                      r.uniform(lmin, lmax), r.uniform(0, math.tau),
                      r.choice(palette)))
    def fn(d, dx, dy):
        for x, y, ln, ang, col in items:
            w = ln * 0.34
            ux, uy = math.cos(ang), math.sin(ang)
            vx, vy = -uy, ux
            pts = []
            for lado in (1, -1):
                passos = range(7) if lado == 1 else range(6, -1, -1)
                for i in passos:
                    t = i / 6.0
                    larg = w * (math.sin(math.pi * (0.12 + 0.76 * t)) ** 0.8)
                    cx = x + dx + ux * ln * (t - 0.42)
                    cy = y + dy + uy * ln * (t - 0.42)
                    pts.append((cx + vx * larg * lado, cy + vy * larg * lado))
            d.polygon(pts, fill=col)
    wrap_draw(img, fn)

def speckles(img, palette, n, seed, smin=3, smax=8):
    r = random.Random(seed)
    items = [(r.uniform(0, C), r.uniform(0, C), r.uniform(smin, smax),
              r.choice(palette)) for _ in range(n)]
    def fn(d, dx, dy):
        for x, y, s, col in items:
            d.rectangle([x + dx, y + dy, x + dx + s, y + dy + s], fill=col)
    wrap_draw(img, fn)

VIVO_BASE = (72, 146, 60)
VIVO = [(56, 124, 46), (82, 160, 60), (104, 182, 74), (64, 140, 52),
        (104, 176, 76), (44, 108, 40)]
SECO_BASE = (166, 162, 84)
SECO = [(128, 140, 58), (168, 172, 86), (188, 190, 104), (112, 126, 52),
        (202, 198, 120)]
TERRA_BASE = (122, 84, 52)
TERRA = [(104, 70, 42), (140, 98, 60), (92, 60, 38), (156, 112, 70),
         (116, 78, 48)]

def topo(base, pal, seed):
    img = Image.new("RGB", (C, C), base)
    clusters(img, pal, 150, 24, 54, seed)
    leaf_marks(img, pal, 430, seed + 1, 30, 64)
    leaf_marks(img, pal, 200, seed + 2, 16, 30)
    speckles(img, pal, 180, seed + 3, 5, 10)
    return img

def terra(seed, base=TERRA_BASE, pal=TERRA, fissura=(78, 52, 34), n_fissura=46, larg_fissura=4):
    img = Image.new("RGB", (C, C), base)
    clusters(img, pal, 240, 16, 44, seed)
    # pedrinhas
    clusters(img, [(138, 124, 110), (124, 110, 96), (148, 134, 118)],
             26, 5, 11, seed + 5)
    speckles(img, pal, 1100, seed + 6, 3, 8)
    # fissuras curtas
    r = random.Random(seed + 7)
    lines = []
    for _ in range(n_fissura):
        x, y = r.uniform(0, C), r.uniform(0, C)
        ang = r.uniform(0, math.tau); ln = r.uniform(24, 70)
        lines.append((x, y, x + math.cos(ang) * ln, y + math.sin(ang) * ln))
    def fn(d, dx, dy):
        for x1, y1, x2, y2 in lines:
            d.line([x1 + dx, y1 + dy, x2 + dx, y2 + dy],
                   fill=fissura, width=larg_fissura)
    wrap_draw(img, fn)
    return img

def lateral(grass_base, grass_pal, seed, terra_base=TERRA_BASE, terra_pal=TERRA, franja=1.0, fissura=(78, 52, 34), n_fissura=46, larg_fissura=4):
    img = terra(seed, terra_base, terra_pal, fissura, n_fissura, larg_fissura)
    d = ImageDraw.Draw(img)
    r = random.Random(seed + 20)
    # franja de grama no topo com pingos irregulares (wrap em x)
    depth = []
    base_depth = int(72 * franja)
    for x in range(C + 1):
        depth.append(base_depth + 20 * math.sin(x / C * math.tau * 3 + seed)
                     + 12 * math.sin(x / C * math.tau * 7 + seed * 2))
    for dx in (-C, 0, C):
        pts = [(dx, -4), (dx + C, -4)]
        pts += [(dx + x, depth[x]) for x in range(C, -1, -8)]
        d.polygon(pts, fill=grass_base)
    # pingos apontados pendurados
    drips = [(r.uniform(0, C), r.uniform(34, 96), r.uniform(12, 30),
              r.choice(grass_pal)) for _ in range(64)]
    def fn(dd, dx, dy):
        if dy != 0:
            return
        for x, ln, w, col in drips:
            pts = [(x + dx - w, 40), (x + dx + w, 40)]
            for i in range(5):
                t = i / 4.0
                pts.append((x + dx + w * math.cos(math.pi * t),
                            40 + ln * (0.55 + 0.45 * math.sin(math.pi * t))))
            dd.polygon(pts, fill=col)
    wrap_draw(img, fn)
    # folhas na franja
    leaf_img = Image.new("RGB", (C, C), grass_base)
    leaf_marks(leaf_img, grass_pal, 360, seed + 21, 22, 48)
    mask = Image.new("L", (C, C), 0)
    md = ImageDraw.Draw(mask)
    pts = [(0, 0), (C, 0)] + [(x, depth[x] + 26) for x in range(C, -1, -8)]
    md.polygon(pts, fill=255)
    img.paste(leaf_img, (0, 0), mask)
    # raízes finas descendo da franja
    roots = [(r.uniform(0, C), r.uniform(50, 130) * franja, r.uniform(-18, 18))
             for _ in range(18)]
    def fn2(dd, dx, dy):
        if dy != 0:
            return
        for x, ln, sway in roots:
            dd.line([x + dx, 70, x + dx + sway, 70 + ln],
                    fill=(104, 78, 50), width=3)
    wrap_draw(img, fn2)
    # sombra sob a franja (AO pintado agrupado)
    sh = Image.new("RGBA", (C, C), (0, 0, 0, 0))
    sd = ImageDraw.Draw(sh)
    for i in range(30):
        a = int(38 * (1 - i / 30))
        y = base_depth + i
        sd.line([0, y, C, y], fill=(30, 40, 20, a))
    img = Image.alpha_composite(img.convert("RGBA"), sh).convert("RGB")
    return img

cells = []
cells.append(topo(VIVO_BASE, VIVO, 101))                    # 0 topo vivo
cells.append(lateral(VIVO_BASE, VIVO, 202))                 # 1 lateral viva
cells.append(terra(303))                                    # 2 terra
cells.append(terra(404, (96, 66, 42),
                   [(82, 56, 36), (110, 76, 48), (70, 46, 30)]))  # 3 fundo
cells.append(topo(SECO_BASE, SECO, 505))                    # 4 topo seco
cells.append(lateral(SECO_BASE, SECO, 606))                 # 5 lateral seca
# 6 pedra com musgo
img = Image.new("RGB", (C, C), (128, 126, 118))
clusters(img, [(110, 108, 100), (146, 144, 134), (96, 96, 90),
               (160, 158, 148)], 220, 16, 44, 707)
clusters(img, [(84, 128, 64), (104, 150, 76), (66, 108, 54)],
         90, 10, 30, 708)
speckles(img, [(90, 90, 84), (170, 168, 158)], 700, 709, 3, 7)
cells.append(img)
# 7 folha larga / flor (destino lâmina e pétala)
img = Image.new("RGB", (C, C), (62, 138, 54))
clusters(img, VIVO, 160, 22, 52, 808)
leaf_marks(img, VIVO, 260, 809, 40, 90)
speckles(img, [(246, 240, 200), (250, 214, 92), (244, 170, 196)],
         60, 810, 5, 10)
# reserva creme (canto inferior direito) para tingir pétalas/centro
# pelo mesmo shader do bloco: cor de vértice x creme ~ cor da flor
d = ImageDraw.Draw(img)
d.rectangle([C - 112, C - 112, C - 16, C - 16], fill=(248, 244, 232))
d.ellipse([C - 104, C - 104, C - 24, C - 24], fill=(252, 248, 238))
cells.append(img)


MUSGO_BASE = (54, 106, 50)
MUSGO = [(40, 86, 38), (68, 124, 56), (86, 144, 66), (48, 98, 46),
         (100, 154, 74), (60, 116, 58)]
SOMBRA_BASE = (56, 104, 80)
SOMBRA = [(42, 84, 66), (68, 120, 90), (86, 142, 106), (52, 96, 84),
          (100, 156, 120), (46, 90, 76)]
OUTONO_BASE = (168, 104, 44)
OUTONO = [(142, 78, 34), (188, 120, 48), (208, 148, 62), (124, 88, 36),
          (196, 96, 40), (164, 132, 54)]
AREIA_BASE = (222, 196, 142)
AREIA = [(206, 178, 122), (234, 210, 158), (196, 166, 110),
         (240, 220, 172), (214, 186, 130)]
TERRA_UMIDA = [(70, 58, 40), (88, 72, 50), (58, 48, 34), (98, 82, 56)]
TERRA_FRIA = [(74, 66, 54), (92, 84, 68), (62, 56, 46), (104, 94, 76)]
TERRA_QUENTE = [(110, 70, 40), (132, 88, 52), (96, 58, 34), (146, 102, 62)]

cells.append(topo(MUSGO_BASE, MUSGO, 909))                  # 8 topo musgo
cells.append(lateral(MUSGO_BASE, MUSGO, 1010, (82, 68, 46), TERRA_UMIDA, 1.25))  # 9
cells.append(topo(SOMBRA_BASE, SOMBRA, 1111))               # 10 topo sombra
cells.append(lateral(SOMBRA_BASE, SOMBRA, 1212, (84, 76, 62), TERRA_FRIA, 1.1))  # 11
cells.append(topo(OUTONO_BASE, OUTONO, 1313))               # 12 topo outono
cells.append(lateral(OUTONO_BASE, OUTONO, 1414, (122, 80, 48), TERRA_QUENTE))    # 13
# 14 topo areia-grama: areia com manchas de grama rala
img = topo(AREIA_BASE, AREIA, 1515)
clusters(img, [(104, 152, 72), (84, 134, 60), (124, 168, 84)], 46, 18, 42, 1516)
leaf_marks(img, [(96, 146, 66), (118, 164, 78), (76, 124, 54)], 200, 1517, 16, 36)
cells.append(img)
# 15 lateral areia: corpo de areia, franja de grama rala e curta
cells.append(lateral((96, 146, 66), [(84, 134, 60), (118, 164, 78),
                     (70, 118, 52)], 1616, AREIA_BASE, AREIA, 0.30,
                     fissura=(188, 160, 112), n_fissura=16, larg_fissura=2))

def com_margem(c):
    # margem extrapolada das bordas: anti-sangramento em mipmap
    m = Image.new("RGB", (PASSO, PASSO))
    m.paste(c, (MARGEM, MARGEM))
    m.paste(c.crop((0, 0, 1, C)).resize((MARGEM, C)), (0, MARGEM))
    m.paste(c.crop((C - 1, 0, C, C)).resize((MARGEM, C)), (MARGEM + C, MARGEM))
    m.paste(c.crop((0, 0, C, 1)).resize((C, MARGEM)), (MARGEM, 0))
    m.paste(c.crop((0, C - 1, C, C)).resize((C, MARGEM)), (MARGEM, MARGEM + C))
    for (sx, sy, dx, dy) in [(0, 0, 0, 0), (C - 1, 0, MARGEM + C, 0),
                             (0, C - 1, 0, MARGEM + C),
                             (C - 1, C - 1, MARGEM + C, MARGEM + C)]:
        m.paste(c.crop((sx, sy, sx + 1, sy + 1)).resize((MARGEM, MARGEM)), (dx, dy))
    return m

for i, c in enumerate(cells):
    atlas.paste(com_margem(c), ((i % 4) * PASSO, (i // 4) * PASSO))

# Producao: PNG em base64 em texto (push/CI sem binario solto).
# Correr da raiz do projeto: python3 tools/gerar_atlas_bloco_grama.py
import base64, hashlib, io, textwrap
buf = io.BytesIO()
atlas.save(buf, "PNG")
dados = buf.getvalue()
destino = "materiais/texturas/bloco_grama_atlas.b64.txt"
with open(destino, "w") as f:
    f.write("\n".join(textwrap.wrap(base64.b64encode(dados).decode(), 76)) + "\n")
print(destino, len(dados), hashlib.sha256(dados).hexdigest())
