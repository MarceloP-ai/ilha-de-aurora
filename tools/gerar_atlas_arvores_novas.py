#!/usr/bin/env python3
"""Atlas das arvores novas (producao, previa auditada 2026-12-19):
4x4 por destino (celula 512, margem 32, pitch 576).
Pintura por codigo com wrap (costura baixa) e seed fixa.
Destinos: 0 folha carvalho, 1 casca carvalho, 2 folha pinheiro,
3 casca pinheiro, 4 folha palmeira, 5 tronco palmeira, 6 flor ipe,
7 casca clara, 8 folha frutifera, 9 detalhe fruta, 10 folha outono,
11 folha mangue, 12 casca mangue, 13 folha muda, 14 solo folhas,
15 reserva petala."""
import colorsys, json, math, os, random
from PIL import Image, ImageDraw

CEL, MARGEM, PITCH, N = 512, 32, 576, 4
TAM = PITCH * N
RAIZ = os.path.dirname(os.path.abspath(__file__))


def cor(hexs):
    h = hexs.lstrip('#')
    return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))


def variar(c, f):
    return tuple(max(0, min(255, int(v * f))) for v in c)


class Celula:
    def __init__(self, base):
        self.img = Image.new('RGB', (CEL, CEL), base)
        self.d = ImageDraw.Draw(self.img, 'RGBA')

    def _wrap(self, fn):
        for dx in (-CEL, 0, CEL):
            for dy in (-CEL, 0, CEL):
                fn(dx, dy)

    def folha(self, x, y, comp, larg, ang, c, alpha=255):
        ca, sa = math.cos(ang), math.sin(ang)
        pts_local = [(-0.5, 0), (-0.38, -0.30), (-0.12, -0.50), (0.18, -0.48),
                     (0.42, -0.30), (0.50, 0), (0.42, 0.30), (0.18, 0.48),
                     (-0.12, 0.50), (-0.38, 0.30)]
        pts = [(x + (px * comp) * ca - (py * larg) * sa,
                y + (px * comp) * sa + (py * larg) * ca) for px, py in pts_local]
        self._wrap(lambda dx, dy: self.d.polygon(
            [(px + dx, py + dy) for px, py in pts], fill=c + (alpha,)))
        # nervura
        x1, y1 = x - 0.42 * comp * ca, y - 0.42 * comp * sa
        x2, y2 = x + 0.46 * comp * ca, y + 0.46 * comp * sa
        nv = variar(c, 0.84)
        self._wrap(lambda dx, dy: self.d.line(
            [x1 + dx, y1 + dy, x2 + dx, y2 + dy], fill=nv + (min(alpha, 60),), width=2))

    def circulo(self, x, y, r, c, alpha=255):
        self._wrap(lambda dx, dy: self.d.ellipse(
            [x - r + dx, y - r + dy, x + r + dx, y + r + dy], fill=c + (alpha,)))

    def linha(self, x1, y1, x2, y2, c, w=4, alpha=255):
        self._wrap(lambda dx, dy: self.d.line(
            [x1 + dx, y1 + dy, x2 + dx, y2 + dy], fill=c + (alpha,), width=w))

    def retangulo(self, x, y, w, h, c, alpha=255):
        self._wrap(lambda dx, dy: self.d.rectangle(
            [x + dx, y + dy, x + w + dx, y + h + dy], fill=c + (alpha,)))


def folhas(rng, base, paleta, n=190, comp=(52, 84), larg=(44, 66)):
    cel = Celula(base)
    for _ in range(n):
        c = cor(rng.choice(paleta))
        cel.folha(rng.uniform(0, CEL), rng.uniform(0, CEL),
                  rng.uniform(*comp), rng.uniform(*larg),
                  rng.uniform(0, math.tau), variar(c, rng.uniform(0.94, 1.05)))
    # luz agrupada: manchas claras grandes e suaves (sem luz pintada dura)
    for _ in range(20):
        cel.circulo(rng.uniform(0, CEL), rng.uniform(0, CEL),
                    rng.uniform(16, 42), variar(cor(paleta[-1]), 1.08), 30)
    return cel.img


def casca(rng, base, escura, clara, fissuras=46, placas=False):
    cel = Celula(base)
    for _ in range(fissuras):
        x = rng.uniform(0, CEL)
        y = rng.uniform(-40, CEL)
        comp = rng.uniform(90, 300)
        desvio = rng.uniform(-14, 14)
        c = cor(escura) if rng.random() < 0.62 else cor(clara)
        cel.linha(x, y, x + desvio, y + comp, variar(c, rng.uniform(0.85, 1.1)),
                  rng.randint(4, 11), rng.randint(150, 235))
    if placas:
        for _ in range(60):
            cel.retangulo(rng.uniform(0, CEL), rng.uniform(0, CEL),
                          rng.uniform(34, 84), rng.uniform(20, 44),
                          variar(cor(clara), rng.uniform(0.8, 1.08)), 120)
    for _ in range(240):
        cel.circulo(rng.uniform(0, CEL), rng.uniform(0, CEL),
                    rng.uniform(2, 6), variar(cor(escura), rng.uniform(0.8, 1.25)), 130)
    return cel.img


def construir():
    rng = random.Random(1812)
    celulas = {}
    celulas[0] = folhas(rng, cor('#3f7d31'),
                        ['#356b2a', '#4e8f3a', '#5da347', '#79b95a', '#93cc74'])
    celulas[1] = casca(rng, cor('#6d4c33'), '#4a3120', '#8a6544')
    # pinheiro: agulhas diagonais agrupadas
    cel = Celula(cor('#28573e'))
    for _ in range(150):
        x, y = rng.uniform(0, CEL), rng.uniform(0, CEL)
        base_ang = rng.uniform(0.45, 1.05) * rng.choice([-1, 1])
        for k in range(5):
            ang = base_ang + (k - 2) * 0.16
            comp = rng.uniform(38, 74)
            c = variar(cor(rng.choice(['#214c35', '#2f6a4a', '#3f855c', '#57a374'])),
                       rng.uniform(0.90, 1.10))
            cel.linha(x, y, x + math.cos(ang) * comp, y + math.sin(ang) * comp, c, 5, 215)
    celulas[2] = cel.img
    celulas[3] = casca(rng, cor('#7a4a34'), '#54301f', '#9c6a48', 34, placas=True)
    # palmeira: foliolos longos
    cel = Celula(cor('#3d8a3f'))
    for _ in range(340):
        x, y = rng.uniform(0, CEL), rng.uniform(0, CEL)
        ang = rng.uniform(-0.28, 0.28) + rng.choice([0, math.pi])
        comp = rng.uniform(88, 150)
        c = variar(cor(rng.choice(['#2f7333', '#46a04a', '#5cb85c', '#7fd07a'])),
                   rng.uniform(0.85, 1.12))
        cel.linha(x, y, x + math.cos(ang) * comp, y + math.sin(ang) * comp, c, 6, 205)
        cel.linha(x, y, x + math.cos(ang) * comp * 0.8,
                  y + math.sin(ang) * comp * 0.8 + 12, variar(c, 0.78), 4, 200)
    celulas[4] = cel.img
    # tronco palmeira: aneis horizontais com fibra
    cel = Celula(cor('#8a7355'))
    alt = CEL / 12.0
    y = -alt / 2.0
    while y < CEL:
        cel.retangulo(0, y, CEL, alt * 0.45, cor('#6e5940'), 190)
        cel.retangulo(0, y + alt * 0.45, CEL, 6, cor('#a68d68'), 200)
        y += alt
    for _ in range(320):
        x, yy = rng.uniform(0, CEL), rng.uniform(0, CEL)
        cel.linha(x, yy, x + rng.uniform(-8, 8), yy + rng.uniform(18, 44),
                  variar(cor('#5d4a34'), rng.uniform(0.85, 1.2)), 3, 150)
    celulas[5] = cel.img
    # flor ipe: cachos rosas com centro claro
    cel = Celula(cor('#c97ba4'))
    for _ in range(120):
        x, y = rng.uniform(0, CEL), rng.uniform(0, CEL)
        c = variar(cor(rng.choice(['#d98cb4', '#e7a7c6', '#f2c2d8', '#c46a96'])),
                   rng.uniform(0.88, 1.1))
        for k in range(5):
            ang = k * math.tau / 5 + rng.uniform(-0.2, 0.2)
            cel.circulo(x + math.cos(ang) * 17, y + math.sin(ang) * 17,
                        rng.uniform(14, 21), c, 235)
        cel.circulo(x, y, rng.uniform(6, 9), cor('#fff3d6'), 245)
    for _ in range(36):  # folhas raras entre flores
        cel.folha(rng.uniform(0, CEL), rng.uniform(0, CEL), 58, 30,
                  rng.uniform(0, math.tau), cor('#5d9a4c'), 220)
    celulas[6] = cel.img
    celulas[7] = casca(rng, cor('#9a8a76'), '#6f6152', '#bcae97', 30)
    celulas[8] = folhas(rng, cor('#2f6b35'),
                        ['#26572c', '#35793d', '#448c49', '#5aa85e', '#7cc47c'],
                        205, (50, 80), (42, 62))
    # fruta: laranja com pontinhos e brilho suave
    cel = Celula(cor('#e8862a'))
    for _ in range(420):
        cel.circulo(rng.uniform(0, CEL), rng.uniform(0, CEL), rng.uniform(2, 5),
                    variar(cor('#c96a1c'), rng.uniform(0.85, 1.15)), 150)
    for _ in range(30):
        cel.circulo(rng.uniform(0, CEL), rng.uniform(0, CEL), rng.uniform(18, 46),
                    cor('#f7b04d'), 52)
    celulas[9] = cel.img
    celulas[10] = folhas(rng, cor('#c96a2e'),
                         ['#a84e22', '#cf7326', '#e08f2e', '#eda83f', '#b83f2a'])
    celulas[11] = folhas(rng, cor('#2e6b57'),
                         ['#245544', '#33755f', '#418a6e', '#57a583', '#76bd9c'],
                         195, (52, 82), (42, 62))
    celulas[12] = casca(rng, cor('#5a4c3c'), '#3d332a', '#776653', 52)
    celulas[13] = folhas(rng, cor('#5f9c40'),
                         ['#4f8a35', '#67a848', '#7fbc58', '#9ccb74', '#b7dc96'],
                         175, (48, 76), (40, 58))
    # solo: terra com folhas caidas
    cel = Celula(cor('#7a5f42'))
    for _ in range(500):
        cel.circulo(rng.uniform(0, CEL), rng.uniform(0, CEL), rng.uniform(3, 9),
                    variar(cor(rng.choice(['#57402c', '#7d6042', '#8f714d'])),
                           rng.uniform(0.85, 1.12)), 170)
    for _ in range(90):
        cel.folha(rng.uniform(0, CEL), rng.uniform(0, CEL),
                  rng.uniform(48, 84), rng.uniform(28, 44), rng.uniform(0, math.tau),
                  variar(cor(rng.choice(['#7d9a45', '#a8843c', '#8a5f33', '#5f7d3a'])),
                         rng.uniform(0.85, 1.1)), 225)
    celulas[14] = cel.img
    # reserva petala
    cel = Celula(cor('#c98ba6'))
    for _ in range(130):
        cel.folha(rng.uniform(0, CEL), rng.uniform(0, CEL),
                  rng.uniform(46, 80), rng.uniform(30, 50), rng.uniform(0, math.tau),
                  variar(cor(rng.choice(['#bd7d9b', '#d69fb8', '#b06e8c', '#dfaec4'])),
                         rng.uniform(0.9, 1.05)), 235)
    celulas[15] = cel.img
    return {k: suavizar_costura(v) for k, v in celulas.items()}


def suavizar_costura(img, faixa=14):
    # pares de colunas/linhas opostas convergem: tile sem degrau
    px = img.load()
    for x in range(faixa):
        w = 0.5 * (1.0 - x / faixa)
        for y in range(CEL):
            a, b = px[x, y], px[CEL - 1 - x, y]
            px[x, y] = tuple(int(a[k] * (1 - w) + b[k] * w) for k in range(3))
            px[CEL - 1 - x, y] = tuple(int(b[k] * (1 - w) + a[k] * w) for k in range(3))
    for y in range(faixa):
        w = 0.5 * (1.0 - y / faixa)
        for x in range(CEL):
            a, b = px[x, y], px[x, CEL - 1 - y]
            px[x, y] = tuple(int(a[k] * (1 - w) + b[k] * w) for k in range(3))
            px[x, CEL - 1 - y] = tuple(int(b[k] * (1 - w) + a[k] * w) for k in range(3))
    return img


def metricas(img):
    px = img.load()
    soma = [0.0, 0.0, 0.0]
    n = 0
    for y in range(0, CEL, 4):
        for x in range(0, CEL, 4):
            r, g, b = px[x, y]
            soma[0] += r; soma[1] += g; soma[2] += b; n += 1
    r, g, b = [s / n / 255.0 for s in soma]
    lum = 0.2126 * r + 0.7152 * g + 0.0722 * b
    h, s, _v = colorsys.rgb_to_hsv(r, g, b)
    erro_x = erro_y = 0.0
    for i in range(CEL):
        a, bb = px[0, i], px[CEL - 1, i]
        erro_x += sum(abs(a[k] - bb[k]) for k in range(3)) / 3.0
        a, bb = px[i, 0], px[i, CEL - 1]
        erro_y += sum(abs(a[k] - bb[k]) for k in range(3)) / 3.0
    return {"lum": round(lum, 3), "sat": round(s, 3), "hue": round(h * 360),
            "costura_x": round(erro_x / CEL, 2), "costura_y": round(erro_y / CEL, 2)}


def main():
    celulas = construir()
    atlas = Image.new('RGB', (TAM, TAM), (0, 0, 0))
    rel = {}
    for idx, img in celulas.items():
        cx, cy = (idx % N) * PITCH, (idx // N) * PITCH
        # margem extrapolada por wrap da propria celula
        grande = Image.new('RGB', (PITCH, PITCH))
        for dx in (-CEL, 0, CEL):
            for dy in (-CEL, 0, CEL):
                grande.paste(img, (MARGEM + dx, MARGEM + dy))
        atlas.paste(grande, (cx, cy))
        rel[str(idx)] = metricas(img)
    # Producao: PNG em base64 em texto (push/CI sem binario
    # solto). Correr da raiz do projeto:
    #   python3 tools/gerar_atlas_arvores_novas.py
    import base64, hashlib, io, textwrap
    buf = io.BytesIO()
    atlas.save(buf, "PNG")
    dados = buf.getvalue()
    destino = "materiais/texturas/arvores_novas_atlas.b64.txt"
    with open(destino, "w") as f:
        f.write("\n".join(
            textwrap.wrap(base64.b64encode(dados).decode(), 76)) + "\n")
    print(destino, len(dados), hashlib.sha256(dados).hexdigest())
    for k in sorted(rel, key=int):
        print(k, rel[k])


if __name__ == '__main__':
    main()
