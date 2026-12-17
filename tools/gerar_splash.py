#!/usr/bin/env python3
"""Gera ui/splash_ilha.png a partir da arte da fogueira.

A arte aprovada pelo Marcelo (2026-12-16, Nino sentado
a beira da fogueira com a cabana atras) vive em
ui/loading_fogueira.png e e o fundo da tela de loading,
onde o titulo e composto em codigo (ui/loading.gd).
O boot splash do Godot nao aceita nos, por isso este
script compoe a mesma placa de madeira com o titulo
sobre a arte, nas mesmas coordenadas da tela de
loading (placa centrada em x=600, y=24..104 em
1280x720), para a transicao splash -> loading nao
piscar nem saltar. Supersampling 2x.
"""
from PIL import Image, ImageDraw, ImageFont

S = 2
W, H = 1280 * S, 720 * S
img = Image.open("ui/loading_fogueira.png").convert("RGB")
img = img.resize((W, H), Image.LANCZOS)
d = ImageDraw.Draw(img, "RGBA")

px0, py0 = (600 - 270) * S, 24 * S
px1, py1 = (600 + 270) * S, 104 * S
d.rounded_rectangle(
    [px0 + 4 * S, py0 + 6 * S, px1 + 4 * S, py1 + 6 * S],
    radius=22 * S, fill=(30, 18, 8, 110))
d.rounded_rectangle(
    [px0, py0, px1, py1], radius=22 * S,
    fill=(107, 74, 44, 242), outline=(237, 219, 173),
    width=5 * S)
for vy in (44, 64, 84):
    d.line([(px0 + 26 * S, vy * S), (px1 - 26 * S, vy * S)],
           fill=(122, 84, 54, 90), width=3 * S)
for nx, ny in [(px0 + 24 * S, py0 + 20 * S),
               (px1 - 24 * S, py0 + 20 * S),
               (px0 + 24 * S, py1 - 20 * S),
               (px1 - 24 * S, py1 - 20 * S)]:
    d.ellipse([nx - 6 * S, ny - 6 * S, nx + 6 * S, ny + 6 * S],
              fill=(232, 184, 84), outline=(146, 104, 40),
              width=2 * S)

try:
    fonte = ImageFont.truetype(
        "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf",
        54 * S)
except OSError:
    fonte = ImageFont.load_default()
texto = "Ilha de Aurora"
caixa = d.textbbox((0, 0), texto, font=fonte)
tw = caixa[2] - caixa[0]
th = caixa[3] - caixa[1]
tx = 600 * S - tw // 2 - caixa[0]
ty = 64 * S - th // 2 - caixa[1]
d.text((tx + 3 * S, ty + 3 * S), texto, font=fonte,
       fill=(43, 26, 12))
d.text((tx, ty), texto, font=fonte, fill=(255, 247, 224))

img = img.resize((1280, 720), Image.LANCZOS)
img.save("ui/splash_ilha.png", optimize=True)
print("ui/splash_ilha.png 1280x720 (fogueira + titulo)")
