#!/usr/bin/env python3
"""Atlas bloco de agua (producao): 4x4 celulas 512, passo 576, margem 32.
Destinos superficie/lateral por variante: 0/1 turquesa, 2/3 classica,
4/5 profunda, 6/7 rasa, 8/9 correnteza, 10/11 espuma, 12/13 lume,
14/15 queda. Wrap seamless, causticas em arcos grandes, sem luz pintada,
sem ruido fino (moire), espuma legivel a distancia."""
import json, math, random, colorsys
from PIL import Image, ImageDraw, ImageFilter

CEL, PASSO, MARGEM = 512, 576, 32
ATLAS = PASSO * 4

def wrap_draw(img, fn, seed=1812):
    d = ImageDraw.Draw(img, "RGBA")
    for dx in (-CEL, 0, CEL):
        for dy in (-CEL, 0, CEL):
            fn(d, dx, dy, seed)
    return img


def fita(d, pts, larg, cor):
    """Fita poligonal unica: ImageDraw.line com joint traceja a alfa."""
    if len(pts) < 2:
        return
    esq, dir_ = [], []
    for i, (x, y) in enumerate(pts):
        x0, y0 = pts[max(0, i - 1)]; x1, y1 = pts[min(len(pts) - 1, i + 1)]
        vx, vy = x1 - x0, y1 - y0
        m = max(0.001, (vx * vx + vy * vy) ** 0.5)
        nx, ny = -vy / m * larg / 2, vx / m * larg / 2
        esq.append((x + nx, y + ny)); dir_.append((x - nx, y - ny))
    d.polygon(esq + dir_[::-1], fill=cor)

def manchas(base, cores, n=30, rmin=44, rmax=120, alpha=(18, 42), seed=1812):
    img = Image.new("RGB", (CEL, CEL), base)
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            rad = r.uniform(rmin, rmax)
            cor = r.choice(cores); a = r.randint(*alpha)
            for _ in range(3):
                jx, jy = r.uniform(-rad*.4, rad*.4), r.uniform(-rad*.3, rad*.3)
                rr = rad * r.uniform(.55, 1.0)
                pts = [(x+dx+jx+math.cos(t)*rr*r.uniform(.7,1.0),
                        y+dy+jy+math.sin(t)*rr*.6*r.uniform(.7,1.0))
                       for t in [i*6.283/7 + r.uniform(-.25,.25) for i in range(7)]]
                d.polygon(pts, fill=cor + (a,))
    return wrap_draw(img, fn, seed)

def causticas(img, cor, n=26, seed=77, alpha=(46, 96), larg=(5, 10)):
    """Arcos curtos de luz refratada: nunca linhas retas longas."""
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            comp = r.uniform(70, 170); ang = r.uniform(0, 6.283)
            curva = r.uniform(-0.5, 0.5)
            pts = []
            for k in range(9):
                t = k / 8.0
                px = x + dx + math.cos(ang) * comp * (t - .5) \
                    - math.sin(ang) * math.sin(t * math.pi) * comp * curva * .35
                py = y + dy + math.sin(ang) * comp * (t - .5) \
                    + math.cos(ang) * math.sin(t * math.pi) * comp * curva * .35
                pts.append((px, py))
            a0 = r.randint(*alpha); w0 = r.randint(*larg)
            for esc, fa in ((2.4, 0.35), (1.5, 0.55), (0.8, 0.9)):
                fita(d, pts, max(2, int(w0 * esc)), cor + (int(a0 * fa),))
    return wrap_draw(img, fn, seed)

def ondas(img, cor, n=9, seed=99, alpha=(52, 92)):
    """Crista de onda: arco largo quebrado, com falhas (nunca persiana)."""
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for i in range(n):
            y0 = (i + r.uniform(.2, .8)) * CEL / n
            x = -30
            while x < CEL:
                comp = r.uniform(150, 300)
                amp = r.uniform(5, 13); fase = r.uniform(0, 6.28)
                pts = [(xx+dx, y0+dy+math.sin(xx/64.0+fase)*amp)
                       for xx in range(int(x), int(x+comp)+1, 20)]
                fita(d, pts, r.randint(9, 15), cor + (r.randint(*alpha),))
                x += comp + r.uniform(50, 130)
    return wrap_draw(img, fn, seed)

def espuma_pintada(img, n=34, seed=321, alpha=(120, 210), rmax=58):
    """Manchas de espuma agrupadas: aglomerado de bolhas achatadas."""
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            rad = r.uniform(18, rmax)
            for _ in range(6):
                jx, jy = r.uniform(-rad*.8, rad*.8), r.uniform(-rad*.45, rad*.45)
                rr = rad * r.uniform(.28, .62)
                pts = [(x+dx+jx+math.cos(t)*rr, y+dy+jy+math.sin(t)*rr*.62)
                       for t in [i*6.283/7 + r.uniform(-.35,.35) for i in range(7)]]
                d.polygon(pts, fill=(244, 252, 250) + (r.randint(*alpha),))
    return wrap_draw(img, fn, seed)

def bolhas(img, cor, n=60, seed=444):
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            rr = r.uniform(4, 11)
            d.ellipse([x+dx-rr, y+dy-rr, x+dx+rr, y+dy+rr],
                      outline=cor + (r.randint(70, 130),), width=3)
            d.ellipse([x+dx-rr*.35, y+dy-rr*.5, x+dx+rr*.1, y+dy-rr*.05],
                      fill=(255, 255, 255) + (110,))
    return wrap_draw(img, fn, seed)

def correnteza(img, cor, espuma, n=12, seed=555, alpha=(58, 104)):
    """Estrias de fluxo horizontais onduladas com pontas de espuma."""
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for i in range(n):
            y0 = (i + r.uniform(.15, .85)) * CEL / n
            x = -20
            while x < CEL:
                comp = r.uniform(190, 360)
                amp = r.uniform(3, 8); fase = r.uniform(0, 6.28)
                pts = [(xx+dx, y0+dy+math.sin(xx/88.0+fase)*amp)
                       for xx in range(int(x), int(x+comp)+1, 22)]
                fita(d, pts, r.randint(7, 13), cor + (r.randint(*alpha),))
                if r.random() < .55:
                    ex, ey = pts[-1]
                    for _ in range(4):
                        rr = r.uniform(5, 13)
                        cx = ex + r.uniform(-16, 10); cy = ey + r.uniform(-9, 9)
                        d.ellipse([cx-rr, cy-rr*.6, cx+rr, cy+rr*.6],
                                  fill=espuma + (r.randint(110, 180),))
                x += comp + r.uniform(36, 110)
    return wrap_draw(img, fn, seed)

def queda(img, cor, espuma, n=16, seed=666, alpha=(60, 110)):
    """Estrias verticais de queda com falhas (nunca codigo de barras)."""
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for i in range(n):
            x0 = (i + r.uniform(.15, .85)) * CEL / n
            y = -20
            while y < CEL:
                comp = r.uniform(170, 340)
                amp = r.uniform(3, 8); fase = r.uniform(0, 6.28)
                pts = [(x0+dx+math.sin(yy/92.0+fase)*amp, yy+dy)
                       for yy in range(int(y), int(y+comp)+1, 22)]
                fita(d, pts, r.randint(9, 17), cor + (r.randint(*alpha),))
                if r.random() < .4:
                    ex, ey = pts[-1]
                    rr = r.uniform(6, 14)
                    d.ellipse([ex-rr, ey-rr*.6, ex+rr, ey+rr*.6],
                              fill=espuma + (r.randint(100, 170),))
                y += comp + r.uniform(40, 120)
    return wrap_draw(img, fn, seed)

def brilhos(img, cores, n=90, seed=777):
    """Plankton lume: pontos de brilho esparsos com halo curto."""
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            cor = r.choice(cores)
            rr = r.uniform(7, 15)
            d.ellipse([x+dx-rr, y+dy-rr, x+dx+rr, y+dy+rr],
                      fill=cor + (r.randint(26, 52),))
            rr2 = rr * .38
            d.ellipse([x+dx-rr2, y+dy-rr2, x+dx+rr2, y+dy+rr2],
                      fill=(235, 255, 252) + (r.randint(150, 220),))
    return wrap_draw(img, fn, seed)

def profundidade(img, escuro, claro, seed=888):
    """Facetas grandes de valor: profundidade sem luz pintada."""
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for _ in range(10):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            sz = r.uniform(100, 210)
            cor = claro if r.random() < .5 else escuro
            pts = [(x+dx+math.cos(t)*sz*r.uniform(.6, 1.0),
                    y+dy+math.sin(t)*sz*.66*r.uniform(.6, 1.0))
                   for t in [i*6.283/6 + r.uniform(-.3,.3) for i in range(6)]]
            d.polygon(pts, fill=cor + (r.randint(10, 24),))
    return wrap_draw(img, fn, seed)

celulas = {}
# A turquesa: familia do jogo, causticas claras, espuma discreta
img = manchas((28, 152, 166), [(48, 176, 182), (20, 130, 148)], seed=10)
img = causticas(img, (190, 246, 240), n=20, seed=11, alpha=(30, 62), larg=(8, 14))
celulas[0] = espuma_pintada(img, n=10, seed=12, alpha=(70, 130), rmax=42)
img = manchas((34, 152, 166), [(54, 176, 180), (22, 126, 146)], seed=13)
celulas[1] = causticas(img, (170, 234, 232), n=11, seed=14, alpha=(14, 32), larg=(8, 14))
# B classica: azul de lago, ondas legiveis
img = manchas((48, 134, 200), [(70, 158, 220), (36, 112, 178)], seed=20)
img = ondas(img, (190, 228, 252), n=8, seed=21, alpha=(22, 44))
celulas[2] = causticas(img, (170, 220, 250), n=14, seed=22, alpha=(24, 52), larg=(8, 14))
img = manchas((42, 118, 184), [(60, 140, 204), (30, 96, 160)], seed=23)
celulas[3] = causticas(img, (170, 220, 250), n=11, seed=24, alpha=(16, 36), larg=(8, 14))
# C profunda: azul-marinho legivel (nunca preto), pouca espuma
img = manchas((24, 88, 144), [(38, 110, 168), (16, 64, 118)], seed=30)
img = causticas(img, (120, 190, 226), n=16, seed=31, alpha=(30, 64))
celulas[4] = espuma_pintada(img, n=4, seed=32, alpha=(56, 104), rmax=36)
img = manchas((20, 72, 124), [(30, 94, 150), (13, 54, 100)], seed=33)
celulas[5] = img
# D rasa: palida translucida, fundo de areia insinuado
img = manchas((54, 168, 180), [(78, 192, 194), (40, 146, 164)], seed=40)
img = causticas(img, (230, 252, 248), n=18, seed=41, alpha=(34, 66), larg=(8, 14))
celulas[6] = espuma_pintada(img, n=10, seed=42, alpha=(64, 116), rmax=40)
img = manchas((60, 162, 176), [(84, 186, 190), (46, 140, 160)], seed=43)
celulas[7] = causticas(img, (220, 252, 248), n=9, seed=44, alpha=(14, 32), larg=(8, 14))
# E correnteza: fluxo horizontal com pontas de espuma
img = manchas((32, 146, 164), [(52, 170, 182), (22, 124, 148)], seed=50)
celulas[8] = correnteza(img, (196, 248, 244), (244, 252, 250), seed=51)
img = manchas((32, 140, 160), [(50, 164, 178), (22, 118, 142)], seed=52)
celulas[9] = correnteza(img, (176, 236, 234), (240, 250, 248), n=6, seed=53, alpha=(20, 42))
# F espuma: marola branca sobre turquesa (nunca neve solida)
img = manchas((40, 158, 174), [(62, 182, 190), (30, 136, 158)], seed=60)
img = ondas(img, (226, 250, 248), n=8, seed=61, alpha=(70, 120))
celulas[10] = espuma_pintada(img, n=40, seed=62, alpha=(104, 178), rmax=60)
img = manchas((40, 150, 168), [(60, 174, 184), (28, 128, 150)], seed=63)
celulas[11] = espuma_pintada(img, n=5, seed=64, alpha=(30, 60), rmax=34)
# G lume: azul profundo com plankton brilhante (identidade LUME)
img = manchas((22, 84, 140), [(36, 110, 164), (14, 62, 116)], seed=70)
img = causticas(img, (130, 210, 240), n=14, seed=71, alpha=(28, 58))
celulas[12] = brilhos(img, [(110, 240, 230), (140, 220, 255), (170, 255, 235)],
                      n=150, seed=72)
img = manchas((18, 70, 122), [(30, 94, 148), (11, 52, 100)], seed=73)
celulas[13] = brilhos(img, [(110, 240, 230), (140, 220, 255)], n=120, seed=74)
# H queda: superficie agitada, lateral em estrias verticais
img = manchas((58, 176, 190), [(80, 198, 204), (42, 152, 172)], seed=80)
img = espuma_pintada(img, n=26, seed=81, alpha=(88, 156), rmax=50)
celulas[14] = causticas(img, (230, 255, 252), n=20, seed=82, alpha=(50, 96))
img = manchas((58, 168, 186), [(80, 192, 200), (42, 144, 168)], seed=83)
celulas[15] = queda(img, (214, 250, 248), (246, 253, 251), n=11, seed=84, alpha=(38, 74))

for cel in list(celulas):
    celulas[cel] = profundidade(celulas[cel], (8, 40, 70), (235, 255, 252),
                                seed=900 + cel * 17)

def costura_final(img, faixa=30):
    px = img.load()
    for y in range(CEL):
        for x in range(faixa):
            t = 0.5 * (1.0 - x / faixa)
            a = px[x, y]; b = px[CEL - 1 - x, y]
            px[x, y] = tuple(round(a[c] * (1 - t) + b[c] * t) for c in range(3))
            px[CEL - 1 - x, y] = tuple(round(b[c] * (1 - t) + a[c] * t) for c in range(3))
    for x in range(CEL):
        for y in range(faixa):
            t = 0.5 * (1.0 - y / faixa)
            a = px[x, y]; b = px[x, CEL - 1 - y]
            px[x, y] = tuple(round(a[c] * (1 - t) + b[c] * t) for c in range(3))
            px[x, CEL - 1 - y] = tuple(round(b[c] * (1 - t) + a[c] * t) for c in range(3))
    return img

def suavizar_toroidal(img, raio=1.6):
    grande = Image.new("RGB", (CEL * 3, CEL * 3))
    for dx in (0, CEL, CEL * 2):
        for dy in (0, CEL, CEL * 2):
            grande.paste(img, (dx, dy))
    grande = grande.filter(ImageFilter.GaussianBlur(raio))
    return grande.crop((CEL, CEL, CEL * 2, CEL * 2))

for cel in list(celulas):
    celulas[cel] = costura_final(suavizar_toroidal(celulas[cel]))

atlas = Image.new("RGB", (ATLAS, ATLAS), (0, 0, 0))
for cel, img in celulas.items():
    cx, cy = (cel % 4) * PASSO, (cel // 4) * PASSO
    grande = Image.new("RGB", (PASSO, PASSO))
    for dx in (-CEL, 0, CEL):
        for dy in (-CEL, 0, CEL):
            grande.paste(img, (MARGEM + dx, MARGEM + dy))
    atlas.paste(grande, (cx, cy))
# Producao: PNG em base64 em texto (push/CI sem binario solto),
# mesmo padrao dos blocos de grama/areia/pedra. O preset Android
# inclui *.b64.txt no export (auditar_atlas_export guarda isto).
# Correr da raiz do projeto: python3 tools/gerar_atlas_bloco_agua.py
import base64, hashlib, io, textwrap
buf = io.BytesIO()
atlas.save(buf, "PNG", optimize=True)
dados = buf.getvalue()
destino = "materiais/texturas/bloco_agua_atlas.b64.txt"
with open(destino, "w") as f:
    f.write("\n".join(textwrap.wrap(base64.b64encode(dados).decode(), 76)) + "\n")
print(destino, len(dados), hashlib.sha256(dados).hexdigest())

def costura(img):
    px = img.load()
    sx = sum(abs(px[0, y][c] - px[CEL-1, y][c]) for y in range(0, CEL, 4)
             for c in range(3)) / (CEL / 4 * 3)
    sy = sum(abs(px[x, 0][c] - px[x, CEL-1][c]) for x in range(0, CEL, 4)
             for c in range(3)) / (CEL / 4 * 3)
    return round(sx, 2), round(sy, 2)

def metricas(img):
    peq = img.resize((64, 64)); px = list(peq.getdata())
    m = [sum(p[i] for p in px) / len(px) for i in range(3)]
    h, sat, _ = colorsys.rgb_to_hsv(m[0] / 255, m[1] / 255, m[2] / 255)
    lum = (0.2126 * m[0] + 0.7152 * m[1] + 0.0722 * m[2]) / 255
    lums = [(0.2126 * p[0] + 0.7152 * p[1] + 0.0722 * p[2]) / 255 for p in px]
    ml = sum(lums) / len(lums)
    desvio = (sum((v - ml) ** 2 for v in lums) / len(lums)) ** 0.5
    cinza = img.convert("L").resize((128, 128)); cp = cinza.load()
    gx = sum(abs(cp[x+1, y] - cp[x, y]) for x in range(127)
             for y in range(128)) / (127 * 128)
    gy = sum(abs(cp[x, y+1] - cp[x, y]) for x in range(128)
             for y in range(127)) / (128 * 127)
    return {"lum": round(lum, 3), "hue": round(h * 360), "sat": round(sat, 3),
            "desvio": round(desvio, 3), "razao_linha": round(gy / max(gx, 0.01), 3)}

rel = {str(c): {"costura_x": costura(i)[0], "costura_y": costura(i)[1],
                **metricas(i)} for c, i in sorted(celulas.items())}
print("atlas", atlas.size, "costura max x",
      max(v["costura_x"] for v in rel.values()),
      "y", max(v["costura_y"] for v in rel.values()))
for c in sorted(rel, key=int):
    print(c, rel[c])
