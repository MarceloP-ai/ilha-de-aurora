#!/usr/bin/env python3
"""Atlas do bloco de pedra (producao, previa auditada): 4x4 células 512, passo 576, margem 32.
Destinos topo/lateral por variante: 0/1 rústica, 2/3 clássica,
4/5 aparelhada, 6/7 musgo, 8/9 rachada, 10/11 seixos, 12/13 ardósia,
14/15 arenito. Wrap seamless, marcas grandes, sem luz pintada, sem
círculos regulares, sem ruído fino (moiré), junta legível à distância."""
import json, math, random, colorsys
from PIL import Image, ImageDraw

CEL, PASSO, MARGEM = 512, 576, 32
ATLAS = PASSO * 4

def wrap_draw(img, fn, seed=1812):
    d = ImageDraw.Draw(img, "RGBA")
    for dx in (-CEL, 0, CEL):
        for dy in (-CEL, 0, CEL):
            fn(d, dx, dy, seed)
    return img

def manchas(base, cores, n=34, rmin=34, rmax=96, alpha=(22, 50), seed=1812):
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
                        y+dy+jy+math.sin(t)*rr*.66*r.uniform(.7,1.0))
                       for t in [i*6.283/7 + r.uniform(-.25,.25) for i in range(7)]]
                d.polygon(pts, fill=cor + (a,))
    return wrap_draw(img, fn, seed)

def graos(img, cores, n=200, tam=(6, 13), seed=77):
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            sz = r.uniform(*tam)
            pts = [(x+dx+math.cos(t)*sz, y+dy+math.sin(t)*sz*.72)
                   for t in [i*6.283/5 + r.uniform(-.3,.3) for i in range(5)]]
            d.polygon(pts, fill=r.choice(cores) + (r.randint(55, 115),))
    return wrap_draw(img, fn, seed)

def pedras_pintadas(img, cores, junta, n=26, smin=46, smax=96, seed=99, alpha=235):
    """Pedras irregulares grandes com junta escura entre elas (rústica/seixos)."""
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            sz = r.uniform(smin, smax)
            cor = r.choice(cores)
            angs = [i*6.283/7 + r.uniform(-.3,.3) for i in range(7)]
            pts = [(x+dx+math.cos(t)*sz*r.uniform(.62,1.0),
                    y+dy+math.sin(t)*sz*.72*r.uniform(.62,1.0)) for t in angs]
            d.polygon(pts, fill=cor + (alpha,), outline=junta + (210,), width=7)
            # faceta clara deslocada (volume sem luz pintada forte)
            pts2 = [(px + (x+dx-px)*.28, py + (y+dy-py)*.28 - sz*.10) for px, py in pts]
            d.polygon(pts2, fill=tuple(min(255, c+22) for c in cor) + (90,))
    return wrap_draw(img, fn, seed)

def juntas_blocos(img, junta, realce, linhas=3, seed=55, alpha=225):
    """Aparelhada: fiadas regulares desencontradas, junta escura legível."""
    def fn(d, dx, dy, s):
        r = random.Random(s)
        alt = CEL / linhas
        for i in range(linhas + 1):
            y = i * alt + dy
            d.line([dx-4, y, dx+CEL+4, y], fill=junta + (alpha,), width=9)
            d.line([dx-4, y+7, dx+CEL+4, y+7], fill=realce + (90,), width=4)
        for i in range(linhas):
            desloc = (i % 2) * CEL / 4
            for k in range(3):
                x = dx + desloc + k * CEL / 2
                d.line([x, dy+i*alt, x, dy+(i+1)*alt], fill=junta + (alpha,), width=9)
                d.line([x+7, dy+i*alt+4, x+7, dy+(i+1)*alt-4], fill=realce + (80,), width=4)
    return wrap_draw(img, fn, seed)

def rachaduras(img, cor, n=9, seed=123):
    """Rachadura afilada: larga no inicio, fina na ponta (nao rabisco)."""
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            ang = r.uniform(0, 6.283)
            pts = [(x+dx, y+dy)]
            for _ in range(r.randint(4, 6)):
                ang += r.uniform(-.5, .5)
                passo = r.uniform(34, 68)
                x += math.cos(ang)*passo; y += math.sin(ang)*passo
                pts.append((x+dx, y+dy))
            for i in range(len(pts)-1):
                larg = max(3, 12 - i*2)
                d.line([pts[i], pts[i+1]], fill=cor + (205,), width=larg)
            bx, by = pts[len(pts)//2]
            d.line([bx, by, bx+r.uniform(-56,56), by+r.uniform(-56,56)],
                   fill=cor + (140,), width=3)
    return wrap_draw(img, fn, seed)

def musgo_pintado(img, cores, n=46, seed=321):
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            rad = r.uniform(20, 52)
            for _ in range(5):
                jx, jy = r.uniform(-rad*.7, rad*.7), r.uniform(-rad*.5, rad*.5)
                rr = rad * r.uniform(.35, .7)
                pts = [(x+dx+jx+math.cos(t)*rr, y+dy+jy+math.sin(t)*rr*.7)
                       for t in [i*6.283/6 + r.uniform(-.4,.4) for i in range(6)]]
                d.polygon(pts, fill=r.choice(cores) + (r.randint(65, 120),))
    return wrap_draw(img, fn, seed)

def laminas(img, cores, junta, n=7, seed=444):
    """Ardosia: laminas quebradas com falhas e clivagem diagonal curta
    (nunca linhas cheias tipo tabua/persiana)."""
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for i in range(n):
            y0 = (i + r.uniform(.15, .6)) * CEL / n
            x = -20
            while x < CEL:
                comp = r.uniform(170, 330)
                incl = r.uniform(-7, 7)
                pts = [(xx+dx, y0+dy+incl*(xx-x)/max(comp,1)+math.sin(xx/120.0+i*2)*2.5)
                       for xx in range(int(x), int(x+comp)+1, 28)]
                d.line(pts, fill=junta + (185,), width=r.randint(5, 8))
                d.line([(px, py+8) for px, py in pts],
                       fill=r.choice(cores) + (95,), width=4)
                x += comp + r.uniform(28, 74)
        for _ in range(16):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            comp = r.uniform(36, 84); ang = r.uniform(-.9, -.35)
            d.line([x+dx, y+dy, x+dx+math.cos(ang)*comp, y+dy+math.sin(ang)*comp],
                   fill=r.choice(cores) + (r.randint(70, 115),), width=5)
    return wrap_draw(img, fn, seed)

def placas_ardosia(img, cores, junta, realce, n=30, seed=444):
    """Ardosia: placas angulares irregulares sobrepostas com clivagem
    diagonal curta dentro de cada placa. Sem linhas longas horizontais
    (era o que lia tabua/persiana no closeup)."""
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            sz = r.uniform(46, 100)
            cor = r.choice(cores)
            giro = r.uniform(-0.5, 0.5)
            angs = [i*6.283/r.randint(5, 7) + giro + r.uniform(-.28, .28)
                    for i in range(6)]
            pts = [(x+dx+math.cos(t)*sz*r.uniform(.55, 1.0),
                    y+dy+math.sin(t)*sz*.62*r.uniform(.55, 1.0)) for t in angs]
            d.polygon(pts, fill=cor + (225,), outline=junta + (215,), width=6)
            # faceta clara deslocada: degrau de placa, nao luz pintada
            pts2 = [(px + (x+dx-px)*.30, py + (y+dy-py)*.30 - sz*.08)
                    for px, py in pts]
            d.polygon(pts2, fill=tuple(min(255, c+20) for c in cor) + (85,))
            # clivagem diagonal curta dentro da placa
            for _ in range(r.randint(1, 3)):
                cx = x+dx+r.uniform(-sz*.35, sz*.35)
                cy = y+dy+r.uniform(-sz*.25, sz*.25)
                comp = r.uniform(26, 58); ang = r.uniform(-.95, -.4)
                d.line([cx, cy, cx+math.cos(ang)*comp, cy+math.sin(ang)*comp],
                       fill=realce + (r.randint(70, 115),), width=4)
    return wrap_draw(img, fn, seed)

def facetas_minerais(img, claro, escuro, n=10, seed=900, alpha=(9, 20)):
    """Facetas angulares grandes de valor baixo sobre qualquer celula:
    profundidade mineral sem desenho repetido nem luz pintada."""
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for _ in range(n):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            sz = r.uniform(90, 190)
            cor = claro if r.random() < .5 else escuro
            pts = [(x+dx+math.cos(t)*sz*r.uniform(.6, 1.0),
                    y+dy+math.sin(t)*sz*.7*r.uniform(.6, 1.0))
                   for t in [i*6.283/6 + r.uniform(-.3, .3) for i in range(6)]]
            d.polygon(pts, fill=cor + (r.randint(*alpha),))
        # brilho mineral esparso (mica): pontos pequenos, mipmap dissolve
        for _ in range(46):
            x, y = r.uniform(0, CEL), r.uniform(0, CEL)
            sz = r.uniform(3, 7)
            pts = [(x+dx+math.cos(t)*sz, y+dy+math.sin(t)*sz*.7)
                   for t in [i*6.283/4 + r.uniform(-.3, .3) for i in range(4)]]
            d.polygon(pts, fill=claro + (r.randint(40, 80),))
    return wrap_draw(img, fn, seed)

def estratos(img, cores, n=5, seed=555):
    def fn(d, dx, dy, s):
        r = random.Random(s)
        for i in range(n):
            y0 = (i + r.uniform(.2, .8)) * CEL / n
            x = -10
            while x < CEL:
                comp = r.uniform(120, 260)
                pts = [(xx+dx, y0+dy+math.sin(xx/95.0+i)*r.uniform(3,7))
                       for xx in range(int(x), int(x+comp)+1, 24)]
                d.line(pts, fill=r.choice(cores) + (r.randint(95, 140),),
                       width=r.randint(14, 24))
                x += comp + r.uniform(60, 150)
    return wrap_draw(img, fn, seed)

def base_celula(base, manchas_c, grao_c, seed, grao_n=240):
    img = manchas(base, manchas_c, seed=seed)
    img = graos(img, grao_c, n=grao_n, seed=seed+1)
    return img

celulas = {}
# A rústica: pedras grandes cinza quente, junta escura
img = base_celula((138,134,126), [(150,146,136),(126,122,114)], [(162,158,148),(116,112,104)], 10)
celulas[0] = pedras_pintadas(img, [(152,148,138),(140,136,128),(162,156,144),(132,130,124)], (84,82,76), n=40, smin=48, smax=98, seed=11)
img = base_celula((126,122,114), [(138,134,124),(114,110,102)], [(148,144,134),(104,100,94)], 12)
celulas[1] = pedras_pintadas(img, [(140,136,126),(128,124,116),(148,142,132)], (76,74,68), n=40, smin=48, smax=98, seed=13)
# B clássica: cinza liso legível, quase sem desenho (base barata)
img = base_celula((150,150,146), [(160,160,154),(140,140,136),(156,154,148)], [(168,168,162),(132,132,128)], 20, grao_n=210)
celulas[2] = pedras_pintadas(img, [(158,158,152),(146,146,142),(164,162,156)], (134,134,130), n=20, smin=60, smax=108, seed=21, alpha=105)
img = base_celula((136,136,132), [(146,146,140),(126,126,122)], [(154,154,148),(118,118,114)], 22, grao_n=210)
celulas[3] = pedras_pintadas(img, [(144,144,140),(134,134,130),(150,148,144)], (122,122,118), n=20, smin=60, smax=108, seed=23, alpha=100)
# C aparelhada: blocos talhados claros, junta marcada (não lavada)
img = base_celula((168,162,150), [(178,172,158),(156,150,138)], [(186,180,166),(146,140,128)], 30)
celulas[4] = juntas_blocos(img, (96,90,80), (196,190,174), linhas=3, seed=31)
img = base_celula((156,150,138), [(166,160,146),(144,138,126)], [(174,168,154),(134,128,116)], 32)
celulas[5] = juntas_blocos(img, (88,82,72), (184,178,162), linhas=3, seed=33)
# D musgo: pedra úmida + musgo verde quente (não neon, não menta)
img = base_celula((122,124,112), [(134,136,122),(110,112,100)], [(144,146,132),(100,102,90)], 40)
img = pedras_pintadas(img, [(132,134,120),(120,122,110),(140,140,126)], (72,76,64), n=28, smin=40, smax=82, seed=41)
celulas[6] = musgo_pintado(img, [(78,118,62),(64,104,54),(92,130,70),(56,94,50)], n=36, seed=42)
img = base_celula((110,112,100), [(122,124,110),(98,100,88)], [(132,134,120),(90,92,80)], 43)
img = pedras_pintadas(img, [(120,122,108),(108,110,98)], (64,68,56), n=28, smin=40, smax=82, seed=44)
celulas[7] = musgo_pintado(img, [(70,108,56),(58,96,48),(84,120,64)], n=32, seed=45)
# E rachada: clássica escurecida + rachaduras ramificadas
img = base_celula((132,130,124), [(144,142,134),(120,118,112)], [(154,152,144),(110,108,102)], 50)
img = pedras_pintadas(img, [(140,138,130),(128,126,120)], (104,102,96), n=20, smin=58, smax=104, seed=54, alpha=110)
celulas[8] = rachaduras(img, (66,64,60), n=5, seed=51)
img = base_celula((120,118,112), [(132,130,122),(108,106,100)], [(142,140,132),(98,96,90)], 52)
img = pedras_pintadas(img, [(128,126,118),(116,114,108)], (94,92,86), n=20, smin=58, smax=104, seed=55, alpha=110)
celulas[9] = rachaduras(img, (60,58,54), n=4, seed=53)
# F seixos: muitas pedrinhas arredondadas multitone (não concreto)
img = base_celula((140,134,122), [(150,144,130),(128,122,110)], [(160,154,140),(118,112,100)], 60)
celulas[10] = pedras_pintadas(img, [(166,158,142),(148,142,130),(178,168,150),(134,130,122),(156,146,128)], (92,86,76), n=72, smin=32, smax=62, seed=61)
img = base_celula((128,122,110), [(138,132,118),(116,110,98)], [(148,142,128),(106,100,88)], 62)
celulas[11] = pedras_pintadas(img, [(154,146,130),(136,130,118),(164,154,138)], (82,76,66), n=72, smin=32, smax=62, seed=63)
# G ardósia: azul-cinza escuro legível (não preto), placas angulares
# irregulares (linhas longas liam tábua/persiana no closeup)
img = base_celula((92,100,112), [(112,122,136),(72,80,94)], [(116,124,136),(70,78,90)], 70)
celulas[12] = placas_ardosia(img, [(118,128,142),(100,110,124),(132,140,152),(88,98,112)],
                             (50,56,66), (150,160,174), n=42, seed=71)
img = base_celula((82,90,102), [(102,112,126),(62,70,84)], [(106,114,126),(60,68,80)], 72)
celulas[13] = placas_ardosia(img, [(106,116,130),(90,100,114),(120,128,140),(78,88,102)],
                             (42,48,58), (138,148,162), n=44, seed=73)
# H arenito: quente, estratos suaves — transição p/ areia
img = base_celula((192,162,120), [(214,186,142),(168,138,96)], [(218,192,150),(170,142,102)], 80, grao_n=210)
img = estratos(img, [(168,136,94),(216,190,148)], n=6, seed=81)
celulas[14] = juntas_blocos(img, (146,116,78), (224,198,156), linhas=2, seed=84, alpha=165)
img = base_celula((180,150,108), [(202,174,132),(156,126,86)], [(206,180,138),(158,130,90)], 82, grao_n=210)
img = estratos(img, [(156,124,84),(204,178,136)], n=7, seed=83)
celulas[15] = juntas_blocos(img, (134,104,68), (212,186,144), linhas=2, seed=85, alpha=170)

# profundidade mineral por codigo em todas as celulas (facetas de
# valor + brilho de mica esparso), seed propria por celula
for cel in list(celulas):
    celulas[cel] = facetas_minerais(celulas[cel], (238,234,226), (36,34,32),
                                    seed=900 + cel * 17)

def costura_final(img, faixa=30):
    """Fecha a costura toroidal: desenhos alpha com wrap acumulam
    opacidade nas bordas; mistura as faixas opostas ate as arestas
    coincidirem, sem apagar o motivo."""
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

for cel in list(celulas):
    celulas[cel] = costura_final(celulas[cel])

atlas = Image.new("RGB", (ATLAS, ATLAS), (0,0,0))
for cel, img in celulas.items():
    cx, cy = (cel % 4) * PASSO, (cel // 4) * PASSO
    grande = Image.new("RGB", (PASSO, PASSO))
    for dx in (-CEL, 0, CEL):
        for dy in (-CEL, 0, CEL):
            grande.paste(img, (MARGEM+dx, MARGEM+dy))
    atlas.paste(grande, (cx, cy))
# Producao: PNG em base64 em texto (push/CI sem binario solto),
# mesmo padrao do bloco de areia.
# Correr da raiz do projeto: python3 tools/gerar_atlas_bloco_pedra.py
import base64, hashlib, io, textwrap
buf = io.BytesIO()
atlas.save(buf, "PNG")
dados = buf.getvalue()
destino = "materiais/texturas/bloco_pedra_atlas.b64.txt"
with open(destino, "w") as f:
    f.write("\n".join(textwrap.wrap(base64.b64encode(dados).decode(), 76)) + "\n")
print(destino, len(dados), hashlib.sha256(dados).hexdigest())

def costura(img):
    px = img.load()
    sx = sum(abs(px[0,y][c]-px[CEL-1,y][c]) for y in range(0,CEL,4) for c in range(3))/(CEL/4*3)
    sy = sum(abs(px[x,0][c]-px[x,CEL-1][c]) for x in range(0,CEL,4) for c in range(3))/(CEL/4*3)
    return round(sx,2), round(sy,2)
def metricas(img):
    peq = img.resize((64,64)); px = list(peq.getdata())
    m = [sum(p[i] for p in px)/len(px) for i in range(3)]
    h, sat, _ = colorsys.rgb_to_hsv(m[0]/255, m[1]/255, m[2]/255)
    lum = (0.2126*m[0]+0.7152*m[1]+0.0722*m[2])/255
    lums = [(0.2126*p[0]+0.7152*p[1]+0.0722*p[2])/255 for p in px]
    ml = sum(lums)/len(lums)
    desvio = (sum((v-ml)**2 for v in lums)/len(lums))**0.5
    # razao_linha: gradiente vertical/horizontal. Linhas longas
    # horizontais (tabua/persiana) empurram a razao para cima.
    cinza = img.convert("L").resize((128,128)); cp = cinza.load()
    gx = sum(abs(cp[x+1,y]-cp[x,y]) for x in range(127) for y in range(128))/(127*128)
    gy = sum(abs(cp[x,y+1]-cp[x,y]) for x in range(128) for y in range(127))/(128*127)
    return {"lum": round(lum,3), "hue": round(h*360), "sat": round(sat,3),
            "desvio": round(desvio,3), "razao_linha": round(gy/max(gx,0.01),3)}
rel = {str(c): {"costura_x": costura(i)[0], "costura_y": costura(i)[1], **metricas(i)}
       for c, i in sorted(celulas.items())}
print("atlas", atlas.size, "costura max x", max(v["costura_x"] for v in rel.values()),
      "y", max(v["costura_y"] for v in rel.values()))
for c in sorted(rel, key=int):
    print(c, rel[c])
