#!/usr/bin/env python3
"""Atlas do bloco de areia (producao, previa auditada 2026-12-19): 4x4 células de 512, passo 576,
margem extrapolada de 32 px contra sangramento de mipmap.
Destinos: 0/1 praia seca topo/lateral, 2 fundo, 3 concha/detalhe,
4/5 molhada, 6/7 duna, 8/9 grossa/cascalho, 10/11 conchas,
12/13 submersa, 14/15 margem/espuma.
Desenho com wrap (seamless), marcas grandes legíveis, sem ruído fino,
sem círculos regulares, sem luz pintada."""
import json, math, random
from PIL import Image, ImageDraw

CEL, PASSO, MARGEM = 512, 576, 32
# Seed fixa: wrap_draw usa random global; sem isto o atlas
# nao era reproduzivel (auditoria de producao 2026-12-19).
random.seed(1812)
ATLAS = PASSO * 4

def wrap_draw(img, fn):
    """Desenha fn(draw, dx, dy, seed) em 9 deslocamentos, mesmo padrão
    (seed fixa) p/ costura seamless de verdade."""
    d = ImageDraw.Draw(img, "RGBA")
    seed = random.random()
    for dx in (-CEL, 0, CEL):
        for dy in (-CEL, 0, CEL):
            fn(d, dx, dy, seed)
    return img

def manchas(rng, base, cores, n, rmin, rmax, alpha=(24, 56)):
    img = Image.new("RGB", (CEL, CEL), base)
    def fn(d, dx, dy, seed):
        r = random.Random(seed)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            rad = r.uniform(rmin, rmax)
            cor = r.choice(cores)
            a = r.randint(*alpha)
            # mancha irregular: 3 elipses sobrepostas com jitter
            for _ in range(3):
                jx, jy = r.uniform(-rad*.4, rad*.4), r.uniform(-rad*.3, rad*.3)
                rr = rad * r.uniform(.55, 1.0)
                d.ellipse([x+dx+jx-rr, y+dy+jy-rr*.62, x+dx+jx+rr, y+dy+jy+rr*.62],
                          fill=cor + (a,))
    return wrap_draw(img, fn)

def graos(img, rng, cores, n, tam=(4, 9)):
    def fn(d, dx, dy, seed):
        r = random.Random(seed)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            s = r.uniform(*tam)
            d.ellipse([x+dx, y+dy, x+dx+s, y+dy+s*.8],
                      fill=r.choice(cores) + (r.randint(60, 125),))
    return wrap_draw(img, fn)

def ondulacoes(img, rng, cor_clara, cor_sombra, n=5, amp=18):
    """Marcas de onda de duna: arcos suaves irregulares (não listras)."""
    def fn(d, dx, dy, seed):
        r = random.Random(seed)
        for i in range(n):
            y0 = (i + r.uniform(.15, .85)) * CEL / n
            fase = r.uniform(0, 6.28)
            # arcos quebrados com falhas: ondulação, não veio de madeira
            x = -20
            while x < CEL:
                comp = r.uniform(90, 210)
                pts_c, pts_s = [], []
                for xx in range(int(x), int(x + comp) + 1, 16):
                    y = y0 + math.sin(xx / CEL * 6.28 + fase) * amp * .35
                    pts_c.append((xx + dx, y + dy))
                    pts_s.append((xx + dx, y + dy + r.uniform(8, 13)))
                d.line(pts_s, fill=cor_sombra + (17,), width=r.randint(5, 8))
                d.line(pts_c, fill=cor_clara + (27,), width=r.randint(4, 6))
                x += comp + r.uniform(50, 130)
    return wrap_draw(img, fn)

def estratos(img, rng, cores, n=5):
    """Bandas horizontais irregulares na lateral (sedimento)."""
    def fn(d, dx, dy, seed):
        r = random.Random(seed)
        for i in range(n):
            y0 = (i + r.uniform(.2, .8)) * CEL / n
            x = -10
            while x < CEL:
                comp = r.uniform(110, 240)
                pts = [(xx + dx, y0 + dy + math.sin(xx / 90.0 + i) * r.uniform(3, 7))
                       for xx in range(int(x), int(x + comp) + 1, 24)]
                d.line(pts, fill=r.choice(cores) + (r.randint(12, 26),),
                       width=r.randint(7, 12))
                x += comp + r.uniform(60, 150)
    return wrap_draw(img, fn)

def celula_topo(rng, base, manchas_c, grao_c, onda=None, grao_n=340):
    img = manchas(rng, base, manchas_c, 40, 30, 88)
    if onda:
        img = ondulacoes(img, rng, onda[0], onda[1])
    img = graos(img, rng, grao_c, grao_n, tam=(3, 7))
    return img

def celula_lateral(rng, base, manchas_c, grao_c, estrato_c, topo_claro=None, prof_topo=26):
    img = manchas(rng, base, manchas_c, 36, 34, 92)
    img = estratos(img, rng, estrato_c)
    img = graos(img, rng, grao_c, 300, tam=(3, 7))
    if topo_claro:  # faixa clara rasa no topo da lateral (crista seca)
        d = ImageDraw.Draw(img, "RGBA")
        for x in range(0, CEL, 8):
            prof = max(2.0, prof_topo + 8 * math.sin(x / CEL * 6.283 * 2) + rng.uniform(-5, 5))
            d.rectangle([x, 0, x + 8, prof], fill=topo_claro + (150,))
    return img

rng = random.Random(1812)
celulas = {}

# 0/1 praia seca: areia clara quente, sem amarelo neon
celulas[0] = celula_topo(rng, (228, 198, 142),
    [(240, 218, 168), (222, 192, 132), (236, 210, 156)],
    [(246, 226, 182), (214, 182, 122), (228, 200, 146)],
    onda=((248, 230, 188), (206, 174, 114)))
celulas[1] = celula_lateral(rng, (216, 186, 128),
    [(230, 202, 146), (206, 174, 114), (224, 196, 140)],
    [(240, 216, 168), (198, 166, 106)],
    [(200, 168, 108), (234, 208, 156)], topo_claro=(244, 224, 178))
# 2 fundo: areia escura compacta
celulas[2] = celula_topo(rng, (168, 138, 96),
    [(178, 148, 106), (156, 126, 86)], [(188, 158, 116), (146, 118, 80)])
# 3 concha/detalhe: reserva creme/rosa p/ conchas, estrela, espuma
img = Image.new("RGB", (CEL, CEL), (246, 234, 214))
d = ImageDraw.Draw(img, "RGBA")
for i, cor in enumerate([(250, 240, 222), (244, 214, 196), (238, 196, 178),
                         (252, 248, 238), (240, 168, 128)]):
    d.rectangle([i * 102, 0, i * 102 + 102, CEL], fill=cor)
celulas[3] = img
# 4/5 molhada: mais escura e saturada, lisa (pouco grão)
celulas[4] = celula_topo(rng, (230, 200, 158),
    [(216, 182, 136), (202, 168, 120), (212, 178, 132)],
    [(228, 198, 156), (198, 166, 120)],
    onda=((232, 204, 164), (196, 164, 118)), grao_n=170)
celulas[5] = celula_lateral(rng, (222, 192, 150),
    [(206, 172, 128), (192, 158, 114)], [(220, 188, 146), (188, 156, 112)],
    [(190, 158, 114), (212, 180, 136)])
# 6/7 duna: clara, ondulação marcada
celulas[6] = celula_topo(rng, (238, 214, 162),
    [(246, 226, 180), (228, 200, 142)], [(250, 234, 194), (220, 190, 130)],
    onda=((252, 238, 200), (214, 182, 120)))
celulas[7] = celula_lateral(rng, (226, 198, 140),
    [(236, 210, 156), (212, 182, 122)], [(244, 222, 176), (204, 172, 112)],
    [(206, 174, 114), (240, 216, 168)], topo_claro=(250, 232, 190))
# 8/9 grossa/cascalho: grão grande, pedrinhas pintadas irregulares
img = celula_topo(rng, (216, 188, 140),
    [(226, 200, 154), (202, 174, 124)], [(238, 216, 176), (190, 162, 112)],)
def cascalho(d, dx, dy, seed):
    r = random.Random(99)
    for _ in range(52):
        x, y = r.uniform(0, CEL), r.uniform(0, CEL)
        s = r.uniform(8, 18)
        cor = r.choice([(214, 196, 168), (198, 178, 148), (226, 210, 182),
                        (188, 168, 140), (206, 186, 158)])
        pts = [(x+dx+math.cos(a)*s*r.uniform(.6,1.0),
                y+dy+math.sin(a)*s*.7*r.uniform(.6,1.0))
               for a in [i*6.28/6 + r.uniform(-.2,.2) for i in range(6)]]
        d.polygon(pts, fill=cor + (185,))
celulas[8] = wrap_draw(img, cascalho)
celulas[9] = celula_lateral(rng, (206, 178, 130),
    [(216, 188, 142), (192, 164, 114)], [(228, 204, 160), (182, 154, 104)],
    [(186, 158, 106), (222, 196, 148)])
celulas[9] = wrap_draw(celulas[9], cascalho)
# 10/11 conchas: praia seca com conchinhas pintadas discretas
img = celulas[0].copy()
def conchinhas(d, dx, dy, seed):
    r = random.Random(77)
    for _ in range(14):
        x, y = r.uniform(0, CEL), r.uniform(0, CEL)
        s = r.uniform(10, 17)
        cor = r.choice([(250, 240, 222), (244, 214, 196), (252, 248, 238)])
        d.pieslice([x+dx-s, y+dy-s*.8, x+dx+s, y+dy+s*.8], 200, 340,
                   fill=cor + (235,))
        for k in range(3):
            ang = math.radians(225 + k * 45)
            d.line([x+dx, y+dy+s*.55, x+dx+math.cos(ang)*s, y+dy+math.sin(ang)*s*.8],
                   fill=(206, 178, 150, 160), width=3)
celulas[10] = wrap_draw(img, conchinhas)
celulas[11] = celulas[1].copy()
# 12/13 submersa: areia sob água turquesa (tingida, ondulação de fundo)
celulas[12] = celula_topo(rng, (212, 216, 190),
    [(186, 206, 178), (168, 194, 164), (182, 202, 174)],
    [(206, 220, 192), (162, 186, 156)],
    onda=((216, 230, 204), (156, 182, 152)), grao_n=240)
celulas[13] = celula_lateral(rng, (202, 210, 186),
    [(176, 194, 168), (160, 182, 154)], [(196, 210, 184), (154, 178, 148)],
    [(156, 180, 150), (184, 200, 172)])
# 14/15 margem/espuma: molhada com faixa de espuma irregular no topo
img = celulas[4].copy()
d = ImageDraw.Draw(img, "RGBA")
r = random.Random(55)
for x in range(0, CEL, 6):
    if r.random() < 0.22:
        continue  # falhas na espuma
    prof = 20 + 9 * math.sin(x / CEL * 6.283 * 2) + r.uniform(-8, 8)
    d.rectangle([x, 0, x + 6, prof], fill=(248, 252, 250, 125))
for _ in range(46):  # bolhas de espuma esparsas
    x, y = r.uniform(0, CEL), r.uniform(0, 120)
    s = r.uniform(4, 11)
    d.ellipse([x, y, x + s, y + s * .7], fill=(255, 255, 255, r.randint(90, 180)))
celulas[14] = img
celulas[15] = celula_lateral(rng, (212, 180, 136),
    [(204, 170, 126), (192, 158, 114)], [(220, 188, 146), (186, 154, 110)],
    [(188, 156, 112), (210, 178, 134)], topo_claro=(248, 252, 250),
    prof_topo=8)

atlas = Image.new("RGB", (ATLAS, ATLAS), (0, 0, 0))
for cel, img in celulas.items():
    cx, cy = (cel % 4) * PASSO, (cel // 4) * PASSO
    # margem extrapolada: borda replicada (wrap) de 32 px
    grande = Image.new("RGB", (PASSO, PASSO))
    for dx in (-CEL, 0, CEL):
        for dy in (-CEL, 0, CEL):
            grande.paste(img, (MARGEM + dx, MARGEM + dy))
    atlas.paste(grande, (cx, cy))

# Producao: PNG em base64 em texto (push/CI sem binario solto).
# Correr da raiz do projeto: python3 tools/gerar_atlas_bloco_areia.py
import base64, hashlib, io, textwrap
buf = io.BytesIO()
atlas.save(buf, "PNG")
dados = buf.getvalue()
destino = "materiais/texturas/bloco_areia_atlas.b64.txt"
with open(destino, "w") as f:
    f.write("\n".join(textwrap.wrap(base64.b64encode(dados).decode(), 76)) + "\n")
print(destino, len(dados), hashlib.sha256(dados).hexdigest())
