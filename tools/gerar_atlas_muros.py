#!/usr/bin/env python3
"""Atlas dos muros (producao, previa auditada 2026-12-19): 4x4 celulas de 512, passo 576,
margem extrapolada de 32 px contra sangramento de mipmap.
Destinos: 0 pedra rustica, 1 topo/cumeeira pedra, 2 pedra aparelhada,
3 base/argamassa, 4 tabuas, 5 topo madeira (topo do poste),
6 taipa, 7 telha, 8 tijolo, 9 topo tijolo, 10 pedra com musgo,
11 musgo/folha, 12 bambu, 13 corda, 14 ferro, 15 terra da base.
Padroes periodicos (costura), marcas grandes legiveis, sem ruido fino,
sem luz pintada, seed fixa (reproduzivel byte a byte)."""
import base64, colorsys, io, json, math, os, random, textwrap
from PIL import Image, ImageDraw

CEL, PASSO, MARGEM = 512, 576, 32
ATLAS = PASSO * 4


def wrap_draw(img, fn, seed):
    d = ImageDraw.Draw(img, "RGBA")
    for dx in (-CEL, 0, CEL):
        for dy in (-CEL, 0, CEL):
            fn(d, dx, dy, seed)
    return img


def manchas(img, rng, cores, n, rmin, rmax, alpha=(22, 52)):
    seed = rng.randrange(1 << 30)
    def fn(d, dx, dy, seed):
        r = random.Random(seed)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            rad = r.uniform(rmin, rmax)
            cor = r.choice(cores)
            a = r.randint(*alpha)
            for _ in range(3):
                jx, jy = r.uniform(-rad * .4, rad * .4), r.uniform(-rad * .3, rad * .3)
                rr = rad * r.uniform(.55, 1.0)
                d.ellipse([x + dx + jx - rr, y + dy + jy - rr * .62,
                           x + dx + jx + rr, y + dy + jy + rr * .62],
                          fill=cor + (a,))
    return wrap_draw(img, fn, seed)


def salpicos(img, rng, cores, n, tam=(5, 11), alpha=(50, 110)):
    seed = rng.randrange(1 << 30)
    def fn(d, dx, dy, seed):
        r = random.Random(seed)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            s = r.uniform(*tam)
            d.ellipse([x + dx, y + dy, x + dx + s, y + dy + s * .75],
                                fill=r.choice(cores) + (r.randint(*alpha),))
    return wrap_draw(img, fn, seed)


def variacao(rng, base, amp=14):
    d = rng.randint(-amp, amp)
    return tuple(max(0, min(255, c + d + rng.randint(-4, 4))) for c in base)


def fiadas(rng, argamassa, bases, linhas, larguras, junta=9, raio=16,
           musgo=False):
    """Fiadas de pedra/tijolo periodicas: larguras somam 512, desloca
    meia peca em linhas alternadas, desenha com wrap em x."""
    img = Image.new("RGB", (CEL, CEL), argamassa)
    img = manchas(img, rng, [variacao(rng, argamassa, 10)], 26, 34, 90)
    d = ImageDraw.Draw(img, "RGBA")
    alt = CEL / linhas
    for li in range(-1, linhas + 1):
        y0 = li * alt
        desloc = (sum(larguras) / 2) if li % 2 else 0
        x = -desloc
        i = 0
        while x < CEL:
            w = larguras[(i + li) % len(larguras)]
            cor = variacao(rng, rng.choice(bases), 13)
            for dx in (-CEL, 0, CEL):
                x0, x1 = x + dx + junta / 2, x + dx + w - junta / 2
                yy0, yy1 = y0 + junta / 2, y0 + alt - junta / 2
                d.rounded_rectangle([int(x0), int(yy0), int(x1), int(yy1)], radius=raio, fill=cor)
                # luz na aresta superior, sombra na inferior (volume toy)
                claro = tuple(min(255, c + 34) for c in cor)
                escuro = tuple(max(0, c - 38) for c in cor)
                d.line([x0 + raio, yy0 + 5, x1 - raio, yy0 + 5],
                       fill=claro + (170,), width=6)
                d.line([x0 + raio, yy1 - 5, x1 - raio, yy1 - 5],
                       fill=escuro + (170,), width=6)
                if musgo and rng.random() < 0.75:
                    for _ in range(rng.randint(3, 7)):
                        mx = rng.uniform(x0 + 14, x1 - 14)
                        my = yy0 + rng.uniform(2, 20)
                        mr = rng.uniform(9, 24)
                        verde = rng.choice([(86, 138, 62), (104, 156, 70),
                                            (66, 118, 58), (128, 170, 84)])
                        d.ellipse([mx - mr, my - mr * .45, mx + mr, my + mr * .45],
                                  fill=verde + (rng.randint(120, 200),))
            x += w
            i += 1
    img = salpicos(img, rng, [(255, 255, 255), (30, 30, 34)], 130,
                   tam=(4, 8), alpha=(26, 60))
    return img


def topo_lajes(rng, base, junta_cor, cols=3, rows=2):
    img = Image.new("RGB", (CEL, CEL), junta_cor)
    d = ImageDraw.Draw(img, "RGBA")
    for cx in range(cols):
        for cy in range(rows):
            x0, x1 = cx * CEL / cols, (cx + 1) * CEL / cols
            y0, y1 = cy * CEL / rows, (cy + 1) * CEL / rows
            cor = variacao(rng, base, 12)
            d.rounded_rectangle([int(x0 + 7), int(y0 + 7), int(x1 - 7), int(y1 - 7)],
                                radius=20, fill=cor)
            claro = tuple(min(255, c + 18) for c in cor)
            d.line([x0 + 24, y0 + 16, x1 - 24, y0 + 16],
                   fill=claro + (90,), width=5)
    img = manchas(img, rng, [variacao(rng, base, 16)], 30, 30, 84)
    img = salpicos(img, rng, [(255, 255, 255), (40, 40, 44)], 150,
                   tam=(4, 9), alpha=(26, 62))
    return img


def tabuas(rng):
    img = Image.new("RGB", (CEL, CEL), (74, 48, 30))
    d = ImageDraw.Draw(img, "RGBA")
    n = 6
    larg = CEL / n
    for i in range(n):
        x0 = i * larg
        cor = variacao(rng, rng.choice([(146, 102, 62), (158, 110, 66),
                                        (136, 94, 56)]), 10)
        d.rectangle([x0 + 3, 0, x0 + larg - 3, CEL], fill=cor)
        claro = tuple(min(255, c + 30) for c in cor)
        escuro = tuple(max(0, c - 34) for c in cor)
        d.line([x0 + 8, 0, x0 + 8, CEL], fill=claro + (130,), width=5)
        d.line([x0 + larg - 8, 0, x0 + larg - 8, CEL],
               fill=escuro + (150,), width=5)
        # veio vertical ondulado, quebrado
        for v in range(4):
            vx = x0 + larg * (0.22 + 0.18 * v) + rng.uniform(-4, 4)
            fase = rng.uniform(0, 6.28)
            y = rng.uniform(-40, 0)
            while y < CEL:
                comp = rng.uniform(90, 190)
                pts = [(vx + math.sin((yy) / 70.0 + fase) * 4, yy)
                       for yy in range(int(y), int(y + comp), 18)]
                d.line(pts, fill=escuro + (rng.randint(60, 105),), width=4)
                y += comp + rng.uniform(40, 110)
        # no da madeira ocasional
        if rng.random() < 0.8:
            kx, ky = x0 + larg * rng.uniform(.3, .7), rng.uniform(60, CEL - 60)
            for rr, a in ((17, 90), (11, 130), (5, 180)):
                d.ellipse([kx - rr, ky - rr * 1.25, kx + rr, ky + rr * 1.25],
                          outline=escuro + (a,), width=4)
    return img


def topo_madeira(rng):
    img = Image.new("RGB", (CEL, CEL), (104, 72, 44))
    img = manchas(img, rng, [(122, 86, 52), (92, 62, 38)], 24, 36, 92)
    d = ImageDraw.Draw(img, "RGBA")
    cx = cy = CEL / 2
    for rr in range(238, 18, -34):
        cor = variacao(rng, (196, 152, 102) if (rr // 34) % 2 else (172, 128, 82), 8)
        d.ellipse([cx - rr, cy - rr * .92, cx + rr, cy + rr * .92],
                  outline=cor + (210,), width=13)
    d.ellipse([cx - 20, cy - 18, cx + 20, cy + 18], fill=(150, 108, 66))
    return img


def taipa(rng):
    img = Image.new("RGB", (CEL, CEL), (192, 150, 106))
    img = manchas(img, rng, [(228, 192, 146), (202, 162, 114),
                             (222, 186, 150), (196, 150, 104)], 54, 40, 110)
    seed = rng.randrange(1 << 30)
    def palha(d, dx, dy, seed):
        r = random.Random(seed)
        for _ in range(240):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            ang = r.uniform(0, 6.28)
            comp = r.uniform(14, 34)
            d.line([x + dx, y + dy, x + dx + math.cos(ang) * comp,
                    y + dy + math.sin(ang) * comp],
                   fill=r.choice([(238, 208, 150), (188, 146, 96)]) + (120,),
                   width=4)
        for _ in range(7):  # fissuras finas curtas
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            pts = [(x + dx, y + dy)]
            for _ in range(5):
                x += r.uniform(-16, 16); y += r.uniform(14, 34)
                pts.append((x + dx, y + dy))
            d.line(pts, fill=(150, 112, 76, 130), width=3)
    img = wrap_draw(img, palha, seed)
    # ripas horizontais do entrançado sob a massa: bandas periodicas
    # discretas, para a face nao ler cartao liso a distancia do jogo.
    d = ImageDraw.Draw(img, "RGBA")
    for y in range(42, CEL, 86):
        d.line([0, y, CEL, y], fill=(146, 108, 70, 92), width=7)
        d.line([0, y + 8, CEL, y + 8], fill=(238, 204, 154, 72), width=4)
    img = salpicos(img, rng, [(240, 214, 168), (170, 128, 86)], 170,
                   tam=(4, 9), alpha=(36, 80))
    return img


def telha(rng):
    img = Image.new("RGB", (CEL, CEL), (122, 62, 44))
    d = ImageDraw.Draw(img, "RGBA")
    linhas, cols = 4, 4
    alt, larg = CEL / linhas, CEL / cols
    for li in range(-1, linhas + 1):
        y0 = li * alt
        desloc = larg / 2 if li % 2 else 0
        for ci in range(-1, cols + 1):
            x0 = ci * larg + desloc
            rt = random.Random(7000 + (li % linhas) * 31 + (ci % cols) * 7)
            cor = variacao(rt, rt.choice([(178, 100, 72), (188, 108, 78),
                                            (166, 90, 64)]), 10)
            d.rounded_rectangle([int(x0 + 4), int(y0 - alt * .18), int(x0 + larg - 4),
                                 int(y0 + alt * .96)], radius=26, fill=cor)
            claro = tuple(min(255, c + 38) for c in cor)
            escuro = tuple(max(0, c - 44) for c in cor)
            d.arc([x0 + 10, y0 + alt * .30, x0 + larg - 10, y0 + alt * 1.22],
                  start=15, end=165, fill=escuro + (190,), width=9)
            d.line([x0 + larg * .30, y0 + 6, x0 + larg * .30, y0 + alt * .72],
                   fill=claro + (120,), width=7)
    img = salpicos(img, rng, [(255, 220, 190), (110, 54, 38)], 110,
                   tam=(4, 8), alpha=(30, 70))
    return img


def musgo(rng):
    img = Image.new("RGB", (CEL, CEL), (62, 104, 54))
    img = manchas(img, rng, [(78, 128, 62), (52, 92, 48), (96, 148, 72),
                             (44, 80, 46)], 64, 34, 96, alpha=(60, 120))
    seed = rng.randrange(1 << 30)
    def folhas(d, dx, dy, seed):
        r = random.Random(seed)
        for _ in range(340):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            s = r.uniform(13, 30)
            ang = r.uniform(0, 6.28)
            cor = r.choice([(110, 168, 82), (88, 146, 66), (132, 188, 96),
                            (70, 124, 58)])
            pts = [(x + dx + math.cos(ang) * s, y + dy + math.sin(ang) * s),
                   (x + dx + math.cos(ang + 2.2) * s * .55,
                    y + dy + math.sin(ang + 2.2) * s * .55),
                   (x + dx - math.cos(ang) * s * .7, y + dy - math.sin(ang) * s * .7),
                   (x + dx + math.cos(ang - 2.2) * s * .55,
                    y + dy + math.sin(ang - 2.2) * s * .55)]
            d.polygon(pts, fill=cor + (r.randint(95, 160),))
    img = wrap_draw(img, folhas, seed)
    return img


def bambu(rng):
    img = Image.new("RGB", (CEL, CEL), (82, 98, 54))
    d = ImageDraw.Draw(img, "RGBA")
    n = 8
    larg = CEL / n
    for i in range(n):
        x0 = i * larg
        cor = variacao(rng, rng.choice([(132, 146, 84), (122, 136, 78),
                                        (142, 154, 90)]), 9)
        d.rectangle([x0 + 3, 0, x0 + larg - 3, CEL], fill=cor)
        claro = tuple(min(255, c + 36) for c in cor)
        escuro = tuple(max(0, c - 42) for c in cor)
        d.line([x0 + larg * .30, 0, x0 + larg * .30, CEL],
               fill=claro + (150,), width=8)
        d.line([x0 + larg - 7, 0, x0 + larg - 7, CEL],
               fill=escuro + (170,), width=6)
        # nos do colmo, desencontrados por coluna, periodicos em y
        passo = 170.67
        off = (i % 3) * passo / 3
        y = off - passo
        while y < CEL + passo:
            d.rectangle([x0 + 3, y - 9, x0 + larg - 3, y + 9],
                        fill=escuro + (220,))
            d.line([x0 + 3, y + 13, x0 + larg - 3, y + 13],
                   fill=claro + (170,), width=5)
            y += passo
    return img


def corda(rng):
    img = Image.new("RGB", (CEL, CEL), (132, 100, 64))
    d = ImageDraw.Draw(img, "RGBA")
    # Passo 128 e inclinacao 256/512: o desenho repete nas duas
    # bordas (a versao anterior tinha costura x/y > 5).
    for k in range(-4, 9):
        x = k * 128
        cor = (168, 132, 86) if k % 2 else (118, 88, 54)
        d.line([x - 24, CEL + 48, x + 280, -48], fill=cor, width=42)
        claro = tuple(min(255, c + 32) for c in cor)
        escuro = tuple(max(0, c - 34) for c in cor)
        d.line([x - 38, CEL + 48, x + 266, -48], fill=claro + (120,), width=7)
        d.line([x - 8, CEL + 48, x + 296, -48], fill=escuro + (120,), width=7)
    img = salpicos(img, rng, [(220, 186, 132), (96, 70, 42)], 120,
                   tam=(4, 8), alpha=(34, 78))
    return img


def ferro(rng):
    img = Image.new("RGB", (CEL, CEL), (58, 64, 74))
    img = manchas(img, rng, [(70, 78, 90), (48, 54, 64), (84, 92, 104)],
                  40, 36, 100, alpha=(50, 100))
    d = ImageDraw.Draw(img, "RGBA")
    for cx in (64, 192, 320, 448):
        for cy in (64, 192, 320, 448):
            d.ellipse([cx - 17, cy - 17, cx + 17, cy + 17], fill=(38, 42, 50))
            d.ellipse([cx - 12, cy - 13, cx + 8, cy + 7], fill=(112, 122, 138))
            d.ellipse([cx - 6, cy - 8, cx + 1, cy - 1], fill=(196, 208, 224))
    seed = rng.randrange(1 << 30)
    def riscos(d2, dx, dy, seed):
        r = random.Random(seed)
        for _ in range(60):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            comp = r.uniform(20, 70)
            d2.line([x + dx, y + dy, x + dx + comp, y + dy + r.uniform(-8, 8)],
                    fill=(170, 182, 200, r.randint(40, 90)), width=3)
    img = wrap_draw(img, riscos, seed)
    return img


def terra(rng):
    img = Image.new("RGB", (CEL, CEL), (128, 94, 64))
    img = manchas(img, rng, [(146, 110, 76), (110, 80, 54), (158, 124, 88)],
                  52, 36, 104)
    seed = rng.randrange(1 << 30)
    def pedras(d, dx, dy, seed):
        r = random.Random(seed)
        for _ in range(55):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            s = r.uniform(10, 26)
            cor = r.choice([(152, 142, 130), (136, 124, 112), (166, 154, 140)])
            d.rounded_rectangle([int(x + dx - s), int(y + dy - s * .6), int(x + dx + s),
                                 int(y + dy + s * .6)], radius=int(s * .4),
                                fill=cor + (r.randint(95, 160),))
            d.line([x + dx - s * .6, y + dy - s * .42, x + dx + s * .6,
                    y + dy - s * .42], fill=(226, 216, 200, 150), width=5)
    img = wrap_draw(img, pedras, seed)
    img = salpicos(img, rng, [(196, 158, 112), (84, 60, 40)], 220,
                   tam=(4, 9), alpha=(44, 96))
    return img


rng = random.Random(2026)
celulas = {}
# 0 pedra rustica: fiadas irregulares
celulas[0] = fiadas(rng, (96, 88, 80),
                    [(156, 150, 142), (142, 140, 134), (168, 158, 146),
                     (134, 132, 128)], 6, [150, 118, 132, 112], junta=11, raio=22)
celulas[1] = topo_lajes(rng, (138, 132, 120), (84, 78, 70))
# 2 pedra aparelhada: blocos grandes regulares
celulas[2] = fiadas(rng, (96, 88, 78),
                    [(142, 134, 120), (132, 126, 112), (152, 144, 128)],
                    5, [170, 171, 171], junta=10, raio=9)
celulas[3] = fiadas(rng, (150, 128, 104),
                    [(172, 150, 122), (160, 138, 110), (184, 162, 132)],
                    8, [86, 74, 92, 80, 84, 96], junta=8, raio=14)
celulas[4] = tabuas(rng)
celulas[5] = topo_madeira(rng)
celulas[6] = taipa(rng)
celulas[7] = telha(rng)
celulas[8] = fiadas(rng, (178, 158, 132),
                    [(150, 92, 72), (158, 98, 76), (142, 86, 66),
                     (164, 104, 80)], 8, [128, 128, 128, 128], junta=9, raio=7)
celulas[9] = topo_lajes(rng, (152, 94, 74), (178, 158, 132), cols=4, rows=4)
celulas[10] = fiadas(rng, (74, 80, 70),
                     [(128, 132, 122), (118, 124, 114), (140, 142, 130)],
                     6, [140, 124, 136, 112], junta=12, raio=24, musgo=True)
celulas[11] = musgo(rng)
celulas[12] = bambu(rng)
celulas[13] = corda(rng)
celulas[14] = ferro(rng)
celulas[15] = terra(rng)

atlas = Image.new("RGB", (ATLAS, ATLAS), (0, 0, 0))
for cel, img in celulas.items():
    ox, oy = (cel % 4) * PASSO, (cel // 4) * PASSO
    # margem extrapolada: estica as bordas 32 px
    grande = Image.new("RGB", (PASSO, PASSO))
    grande.paste(img.resize((PASSO, PASSO), Image.NEAREST), (0, 0))
    # centro exato 512, bordas = pixels da borda esticados
    grande.paste(img, (MARGEM, MARGEM))
    topo = img.crop((0, 0, CEL, 1)).resize((CEL, MARGEM), Image.NEAREST)
    base = img.crop((0, CEL - 1, CEL, CEL)).resize((CEL, MARGEM), Image.NEAREST)
    esq = img.crop((0, 0, 1, CEL)).resize((MARGEM, CEL), Image.NEAREST)
    dir_ = img.crop((CEL - 1, 0, CEL, CEL)).resize((MARGEM, CEL), Image.NEAREST)
    grande.paste(topo, (MARGEM, 0)); grande.paste(base, (MARGEM, MARGEM + CEL))
    grande.paste(esq, (0, MARGEM)); grande.paste(dir_, (MARGEM + CEL, MARGEM))
    for (cx, cy, px, py) in [(0, 0, 0, 0), (CEL - 1, 0, MARGEM + CEL, 0),
                             (0, CEL - 1, 0, MARGEM + CEL),
                             (CEL - 1, CEL - 1, MARGEM + CEL, MARGEM + CEL)]:
        grande.paste(img.crop((cx, cy, cx + 1, cy + 1)).resize(
            (MARGEM, MARGEM), Image.NEAREST), (px, py))
    atlas.paste(grande, (ox, oy))

# Producao: PNG embutido em b64 (texto, para push/CI sem
# binario solto), como arvores_novas/blocos.
buf = io.BytesIO()
atlas.save(buf, "PNG")
dados = buf.getvalue()
raiz = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
destino = os.path.join(raiz, "materiais/texturas/muros_atlas.b64.txt")
with open(destino, "w") as f:
    f.write("\n".join(textwrap.wrap(
        base64.b64encode(dados).decode(), 76)) + "\n")
print("atlas muros:", len(dados), "bytes ->", destino)

# metricas por celula: luminancia, saturacao, costura x/y
rel = {}
for cel, img in celulas.items():
    px = list(img.resize((128, 128)).getdata())
    lum = sum(0.2126 * r + 0.7152 * g + 0.0722 * b for r, g, b in px) / len(px) / 255
    sat = sum(colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)[1] for r, g, b in px) / len(px)
    hue = sum(colorsys.rgb_to_hsv(r / 255, g / 255, b / 255)[0] * 360 for r, g, b in px) / len(px)
    dados = img.load()
    cx = sum(abs(dados[0, y][c] - dados[CEL - 1, y][c])
             for y in range(0, CEL, 4) for c in range(3)) / (CEL / 4 * 3)
    cy = sum(abs(dados[x, 0][c] - dados[x, CEL - 1][c])
             for x in range(0, CEL, 4) for c in range(3)) / (CEL / 4 * 3)
    rel[str(cel)] = {"lum": round(lum, 3), "sat": round(sat, 3),
                     "hue": round(hue, 1), "costura_x": round(cx, 2),
                     "costura_y": round(cy, 2)}
print(json.dumps(rel, indent=1))
