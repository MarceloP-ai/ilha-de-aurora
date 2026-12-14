"""Pelagem do urso maximo: gera fios (alfa para o
shell de pelagem) e normal map a partir da amostra
de pelagem da folha. Saida em materiais/texturas/:
urso_pelagem_fios.png, urso_pelagem_normal.png."""
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFilter

RAIZ = os.path.abspath(sys.argv[-1])
TEX = os.path.join(RAIZ, "materiais", "texturas")

# Fios: milhares de tracos curtos inclinados, alfa
# forte na base e fino na ponta (shell texturing).
random.seed(14)
tam = 512
fios = Image.new("RGBA", (tam, tam), (0, 0, 0, 0))
desenho = ImageDraw.Draw(fios)
for _ in range(9000):
    x = random.uniform(-10, tam + 10)
    y = random.uniform(-10, tam + 10)
    comp = random.uniform(9, 20)
    ang = math.radians(random.uniform(58, 82))
    x2 = x + math.cos(ang) * comp * 0.35
    y2 = y + math.sin(ang) * comp
    tom = random.randint(150, 255)
    desenho.line([x, y, x2, y2],
                 fill=(tom, tom, tom, 235), width=2)
    desenho.line([x2, y2,
                  x2 + (x2 - x) * 0.4,
                  y2 + (y2 - y) * 0.4],
                 fill=(tom, tom, tom, 90), width=1)
fios.save(os.path.join(TEX, "urso_pelagem_fios.png"))

# Normal map da amostra de pelagem (Sobel na
# luminancia, tileavel por wrap).
amostra = Image.open(
    os.path.join(TEX, "urso_pelagem.png")).convert("L")
amostra = amostra.resize((256, 256))
px = amostra.load()
normal = Image.new("RGB", (256, 256))
np_ = normal.load()
forca = 2.2
for y in range(256):
    for x in range(256):
        dx = (px[(x + 1) % 256, y]
              - px[(x - 1) % 256, y]) / 255.0 * forca
        dy = (px[x, (y + 1) % 256]
              - px[x, (y - 1) % 256]) / 255.0 * forca
        inv = 1.0 / math.sqrt(dx * dx + dy * dy + 1.0)
        np_[x, y] = (int((-dx * inv * 0.5 + 0.5) * 255),
                     int((dy * inv * 0.5 + 0.5) * 255),
                     int((inv * 0.5 + 0.5) * 255))
normal = normal.filter(ImageFilter.GaussianBlur(0.6))
normal.save(os.path.join(TEX, "urso_pelagem_normal.png"))
print("pelagem gerada: fios + normal")
