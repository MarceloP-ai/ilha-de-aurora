#!/usr/bin/env python3
"""Gera ui/splash_ilha.png (boot splash + fundo do loading).

Arte própria desenhada em código na família do jogo
(madeira quente, areia, folha, turquesa — ver
ui/themed_buttons.gd): ilha-diorama em miniatura com o
Nino, céu em gradiente e mar turquesa, para a transição
splash -> loading -> jogo não piscar. Supersampling 2x.
"""
from PIL import Image, ImageDraw, ImageFont

S = 2
W, H = 1280 * S, 720 * S
img = Image.new("RGB", (W, H))
d = ImageDraw.Draw(img, "RGBA")


def lerp(a, b, t):
    return tuple(int(a[i] + (b[i] - a[i]) * t) for i in range(3))


# Céu: azul do topo ao creme do horizonte (Skybox diorama).
topo, meio, horizonte = (74, 144, 217), (140, 199, 242), (214, 238, 250)
for y in range(H):
    t = y / H
    cor = lerp(topo, meio, t / 0.55) if t < 0.55 else lerp(
        meio, horizonte, (t - 0.55) / 0.45)
    d.line([(0, y), (W, y)], fill=cor)

# Sol com halo (canto superior direito).
sx, sy = 1090 * S, 118 * S
for r, a in [(150, 36), (110, 52), (78, 80)]:
    d.ellipse([sx - r * S, sy - r * S, sx + r * S, sy + r * S],
              fill=(255, 214, 92, a))
d.ellipse([sx - 52 * S, sy - 52 * S, sx + 52 * S, sy + 52 * S],
          fill=(255, 205, 74))
d.ellipse([sx - 52 * S, sy - 52 * S, sx + 30 * S, sy + 30 * S],
          fill=(255, 224, 130))


def nuvem(cx, cy, esc):
    # Nuvem de blocos arredondados (família das nuvens do jogo).
    for dx, dy, w, h in [(-70, 8, 150, 44), (-38, -14, 110, 52),
                         (28, -6, 120, 48), (66, 12, 96, 38)]:
        x0 = (cx + dx * esc) * S
        y0 = (cy + dy * esc) * S
        d.rounded_rectangle(
            [x0, y0, x0 + w * esc * S, y0 + h * esc * S],
            radius=20 * esc * S, fill=(255, 255, 255, 235))


nuvem(215, 105, 1.0)
nuvem(905, 190, 0.72)
nuvem(430, 66, 0.58)

# Mar turquesa com espuma.
mar_y = 512 * S
for y in range(mar_y, H):
    t = (y - mar_y) / (H - mar_y)
    d.line([(0, y), (W, y)], fill=lerp((64, 196, 205), (24, 128, 160), t))
for i, (fx, fy, fw) in enumerate([(120, 585, 190), (880, 620, 240),
                                  (300, 665, 150), (1020, 560, 130),
                                  (60, 650, 110)]):
    d.arc([fx * S, fy * S, (fx + fw) * S, (fy + 34) * S],
          15, 165, fill=(255, 255, 255, 190), width=5 * S)

# Base da maquete (madeira) e sombra no mar.
cx = 640 * S
d.ellipse([cx - 430 * S, 540 * S, cx + 430 * S, 640 * S],
          fill=(10, 90, 120, 90))
d.polygon([(cx - 400 * S, 520 * S), (cx + 400 * S, 520 * S),
           (cx + 345 * S, 592 * S), (cx - 345 * S, 592 * S)],
          fill=(92, 61, 41))
d.polygon([(cx - 400 * S, 520 * S), (cx + 400 * S, 520 * S),
           (cx + 392 * S, 540 * S), (cx - 392 * S, 540 * S)],
          fill=(122, 84, 54))

# Areia e relva da ilha.
d.ellipse([cx - 398 * S, 392 * S, cx + 398 * S, 560 * S],
          fill=(237, 219, 173))
d.ellipse([cx - 398 * S, 392 * S, cx + 398 * S, 520 * S],
          fill=(243, 229, 190))
d.ellipse([cx - 330 * S, 330 * S, cx + 330 * S, 520 * S],
          fill=(96, 178, 84))
d.ellipse([cx - 330 * S, 330 * S, cx + 250 * S, 470 * S],
          fill=(116, 196, 96))

# Montanha com platô das ruínas (esquerda) e colina (direita).
d.polygon([(cx - 300 * S, 452 * S), (cx - 190 * S, 252 * S),
           (cx - 60 * S, 452 * S)], fill=(128, 134, 146))
d.polygon([(cx - 300 * S, 452 * S), (cx - 190 * S, 252 * S),
           (cx - 190 * S, 452 * S)], fill=(150, 156, 168))
d.polygon([(cx - 232 * S, 330 * S), (cx - 190 * S, 252 * S),
           (cx - 148 * S, 330 * S), (cx - 190 * S, 306 * S)],
          fill=(245, 248, 252))
for px in (-238, -206, -174):
    d.rectangle([(cx + px * S, 356 * S), (cx + (px + 16) * S, 412 * S)],
                fill=(226, 220, 204))
d.rectangle([(cx - 246 * S, 340 * S), (cx - 150 * S, 358 * S)],
            fill=(214, 206, 188))
d.ellipse([cx + 120 * S, 372 * S, cx + 330 * S, 500 * S],
          fill=(86, 166, 78))
# Obelisco na colina.
d.polygon([(cx + 216 * S, 400 * S), (cx + 228 * S, 312 * S),
           (cx + 242 * S, 400 * S)], fill=(140, 146, 158))
d.rectangle([(cx + 204 * S, 398 * S), (cx + 254 * S, 412 * S)],
            fill=(170, 162, 144))

# Palmeira (esquerda, na areia) e árvore redonda (direita).
d.line([(cx - 352 * S, 500 * S), (cx - 330 * S, 408 * S)],
       fill=(122, 84, 54), width=13 * S)
for ang in range(6):
    import math
    a = math.radians(195 + ang * 30)
    ex = cx - 330 * S + math.cos(a) * 74 * S
    ey = 408 * S + math.sin(a) * 46 * S
    d.line([(cx - 330 * S, 408 * S), (ex, ey)],
           fill=(52, 148, 66), width=11 * S)
d.rectangle([(cx + 300 * S, 452 * S), (cx + 318 * S, 502 * S)],
            fill=(110, 74, 44))
for dx, dy, r in [(0, 0, 52), (-42, 22, 38), (42, 22, 38), (0, -36, 40)]:
    d.ellipse([cx + (309 + dx - r) * S, (430 + dy - r) * S,
               cx + (309 + dx + r) * S, (430 + dy + r) * S],
              fill=(64, 158, 70))

# Fogueira pequena na praia.
fx, fy = cx - 120 * S, 512 * S
for dx in (-26, 0, 26):
    d.ellipse([fx + (dx - 13) * S, fy - 8 * S, fx + (dx + 13) * S,
               fy + 12 * S], fill=(128, 134, 146))
d.polygon([(fx - 16 * S, fy), (fx, fy - 44 * S), (fx + 16 * S, fy)],
          fill=(255, 140, 38))
d.polygon([(fx - 8 * S, fy), (fx, fy - 26 * S), (fx + 8 * S, fy)],
          fill=(255, 205, 74))

# Nino (cabeça grande, mochila) no centro da praia.
nx, ny = cx + 40 * S, 470 * S
d.rounded_rectangle([nx - 34 * S, ny - 58 * S, nx + 6 * S, ny + 6 * S],
                    radius=14 * S, fill=(146, 96, 52))  # mochila
d.rounded_rectangle([nx - 26 * S, ny - 62 * S, nx + 30 * S, ny + 16 * S],
                    radius=16 * S, fill=(41, 140, 158))  # camiseta
d.rounded_rectangle([nx - 24 * S, ny + 12 * S, nx - 2 * S, ny + 48 * S],
                    radius=9 * S, fill=(90, 66, 48))  # perna
d.rounded_rectangle([nx + 6 * S, ny + 12 * S, nx + 28 * S, ny + 48 * S],
                    radius=9 * S, fill=(90, 66, 48))
d.ellipse([nx - 28 * S, ny + 42 * S, nx + 2 * S, ny + 58 * S],
          fill=(70, 48, 34))  # sapato
d.ellipse([nx + 4 * S, ny + 42 * S, nx + 34 * S, ny + 58 * S],
          fill=(70, 48, 34))
d.rounded_rectangle([nx + 24 * S, ny - 54 * S, nx + 44 * S, ny - 6 * S],
                    radius=10 * S, fill=(237, 199, 158))  # braço
d.ellipse([nx - 46 * S, ny - 150 * S, nx + 50 * S, ny - 56 * S],
          fill=(237, 199, 158))  # cabeça
d.pieslice([nx - 48 * S, ny - 158 * S, nx + 52 * S, ny - 78 * S],
           180, 360, fill=(62, 44, 34))  # cabelo
d.ellipse([nx - 20 * S, ny - 106 * S, nx - 8 * S, ny - 90 * S],
          fill=(40, 32, 28))
d.ellipse([nx + 14 * S, ny - 106 * S, nx + 26 * S, ny - 90 * S],
          fill=(40, 32, 28))
d.arc([nx - 12 * S, ny - 92 * S, nx + 18 * S, ny - 68 * S],
      20, 160, fill=(150, 96, 70), width=4 * S)

# Título em placa de madeira.
try:
    fonte = ImageFont.truetype(
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 64 * S)
except OSError:
    fonte = ImageFont.load_default()
texto = "Ilha de Aurora"
caixa = d.textbbox((0, 0), texto, font=fonte)
tw = caixa[2] - caixa[0]
px0, py0 = cx - tw // 2 - 44 * S, 44 * S
px1, py1 = cx + tw // 2 + 44 * S, 44 * S + 104 * S
d.rounded_rectangle([px0, py0, px1, py1], radius=26 * S,
                    fill=(107, 74, 44), outline=(237, 219, 173),
                    width=6 * S)
d.text((cx - tw // 2, py0 + 16 * S), texto, font=fonte,
       fill=(255, 247, 224))

img = img.resize((1280, 720), Image.LANCZOS)
img.save("ui/splash_ilha.png")
print("ui/splash_ilha.png 1280x720")
