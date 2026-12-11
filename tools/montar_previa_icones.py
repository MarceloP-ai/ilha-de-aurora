#!/usr/bin/env python3
"""Gera as previas (grelha grande + legibilidade a 48 px) dos icones em codigo."""
import os
from PIL import Image, ImageDraw, ImageFont

SRC = os.path.expanduser("~/workspace/godot/ilha-de-aurora-icones-codigo")
OUT = os.path.expanduser("~/workspace/godot")
names = sorted(f[:-4] for f in os.listdir(SRC) if f.endswith(".png"))
assert len(names) == 25, names
F_B = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
F_R = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"

def sheet(cell, pad, lbl, fsize, bg, out, scale_icons=None):
    w = 5 * cell + 6 * pad
    h = 5 * (cell + lbl) + 6 * pad
    im = Image.new("RGB", (w, h), bg)
    d = ImageDraw.Draw(im)
    font = ImageFont.truetype(F_B if fsize > 15 else F_R, fsize)
    fg = (255, 247, 224) if bg[0] < 100 else (41, 31, 20)
    for i, n in enumerate(names):
        r, c = divmod(i, 5)
        x = pad + c * (cell + pad)
        y = pad + r * (cell + lbl + pad)
        ic = Image.open(os.path.join(SRC, n + ".png"))
        if scale_icons:
            ic = ic.resize((scale_icons, scale_icons), Image.LANCZOS)
        im.paste(ic, (x, y), ic)
        t = n[len("icone_"):]
        tw = d.textlength(t, font=font)
        d.text((x + (cell - tw) / 2, y + cell + 5), t, font=font, fill=fg)
    im.save(out)
    print(out, im.size)

# grelha grande sobre madeira escura (botoes reais)
sheet(256, 16, 34, 22, (41, 31, 20),
      os.path.join(OUT, "ilha-de-aurora-icones-codigo-previa.png"))
# grelha grande sobre fundo claro (segundo contexto de leitura)
sheet(256, 16, 34, 22, (245, 240, 228),
      os.path.join(OUT, "ilha-de-aurora-icones-codigo-previa-clara.png"))
# legibilidade a 48 px sobre madeira escura, ampliada 3x p/ ver
sheet(48, 14, 22, 13, (41, 31, 20),
      os.path.join(OUT, "ilha-de-aurora-icones-codigo-previa-48px.png"),
      scale_icons=48)
im = Image.open(os.path.join(OUT, "ilha-de-aurora-icones-codigo-previa-48px.png"))
im = im.resize((im.width * 3, im.height * 3), Image.NEAREST)
im.save(os.path.join(OUT, "ilha-de-aurora-icones-codigo-previa-48px.png"))
print("48px ampliada", im.size)
