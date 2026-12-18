#!/usr/bin/env python3
"""Atlas proprio da nova Cabana a partir das amostras do ZIP
lume_texturas_cabana_2 (512x512 por destino).

Correcoes aplicadas as amostras antes de montar o atlas:
- viga_poste: metade clara espelhada + equalizacao do
  gradiente horizontal (luz pintada metade clara/escura).
- palha: costura vertical fechada por blend com copia
  deslocada + dessaturacao (amarelo saturado demais).
- pano_cru: dobras/sombra pintadas achatadas por divisao
  pela versao muito desfocada (fica a trama).
- musgo: dessaturado e puxado do amarelo para o verde.
- corda/pedra/topo: entram inteiras; o recorte fino e feito
  na janela UV (corda so em tiras, pedra recorte central,
  topo um tronco so).

Layout: grelha 4x3, conteudo 512, margem (gutter) 32 px de
cada lado com extrapolacao das bordas -> pitch 576,
atlas 2304x1728. Margem anti-sangramento para mipmaps.
Regioes: 0 tabua horizontal, 1 topo madeira, 2 palha,
3 porta, 4 pedra pes, 5 piso, 6 pano, 7 musgo, 8 viga,
9 corda, 10 fundo escuro (tabua escurecida), 11 livre.
"""
import colorsys
from pathlib import Path

import numpy as np
from PIL import Image, ImageFilter

BASE = Path.home() / "workspace/godot"
SRC = BASE / "cabana-texturas-zip-analise/extraido"
OUT = (BASE / "ilha-de-aurora/materiais"
       "/texturas/cabana_atlas_zip.png")
CONTACT = (BASE / "cabana-nova-producao-capturas"
           "/atlas-zip-destinos.png")
CELL, GUTTER = 512, 32
PITCH = CELL + 2 * GUTTER
COLS, ROWS = 4, 3


def load(name):
    return np.asarray(Image.open(SRC / name).convert("RGB"),
                      dtype=np.float64) / 255.0


def desaturate(img, amount):
    lum = img @ np.array([0.2126, 0.7152, 0.0722])
    return img * (1 - amount) + lum[..., None] * amount


def flatten_light(img, radius, strength):
    """Divide pela iluminacao de baixa frequencia."""
    pil = Image.fromarray((img * 255).astype(np.uint8))
    blur = np.asarray(pil.filter(
        ImageFilter.GaussianBlur(radius)), dtype=np.float64) / 255.0
    mean = blur.mean(axis=(0, 1), keepdims=True)
    corrected = img / np.maximum(blur, 1e-4) * mean
    return img * (1 - strength) + corrected * strength


def seamless_blend(img, band=96):
    """Fecha costuras X/Y misturando copia deslocada meia
    imagem nas faixas de borda (sem espelho simetrico)."""
    out = img.copy()
    h, w, _ = img.shape
    for axis, size in ((1, w), (0, h)):
        shifted = np.roll(out, size // 2, axis=axis)
        ramp = np.zeros(size)
        ramp[:band] = np.linspace(0.5, 0.0, band)
        ramp[-band:] = np.linspace(0.0, 0.5, band)
        shape = [1, 1, 1]
        shape[axis] = size
        a = ramp.reshape(shape)
        out = out * (1 - a) + shifted * a
    return out


def fix_viga(img):
    left = img[:, :256]
    mirrored = np.concatenate([left, left[:, ::-1]], axis=1)
    # Equaliza gradiente horizontal residual por coluna.
    lum = mirrored @ np.array([0.2126, 0.7152, 0.0722])
    col = lum.mean(axis=0)
    kernel = np.ones(65) / 65
    smooth = np.convolve(np.pad(col, 32, mode="edge"),
                         kernel, mode="valid")
    factor = smooth.mean() / np.maximum(smooth, 1e-4)
    factor = 1 + (factor - 1) * 0.8
    return mirrored * factor[None, :, None]


def edge_crossfade_x(img, band=140):
    """Fecha a costura X: a faixa esquerda funde para o
    espelho da borda direita, logo a borda esquerda passa a
    ser igual a direita (continuidade ao repetir)."""
    out = img.copy()
    w = img.shape[1]
    for x in range(band):
        a = 1.0 - x / band
        a = a * a * (3 - 2 * a)
        out[:, x] = img[:, x] * (1 - a) + img[:, w - 1 - x] * a
    return out


def fix_palha(img):
    out = edge_crossfade_x(img, band=140)
    out = edge_crossfade_x(np.transpose(out, (1, 0, 2)),
                           band=80)
    out = np.transpose(out, (1, 0, 2))
    out = desaturate(out, 0.28)
    out = out * np.array([0.97, 0.95, 0.90])
    return out


def fix_pano(img):
    out = flatten_light(img, radius=42, strength=0.82)
    return desaturate(out, 0.08)


def fix_musgo(img):
    out = seamless_blend(img, band=90)
    out = desaturate(out, 0.38)
    out = out * np.array([0.82, 0.94, 0.80])
    return flatten_light(out, radius=36, strength=0.35)


def seam_error(img):
    dx = np.abs(img[:, 0] - img[:, -1]).mean()
    dy = np.abs(img[0] - img[-1]).mean()
    return dx * 255, dy * 255


def main():
    tabua = load("tabua_horizontal.png")
    samples = [
        ("tabua_horizontal", tabua),
        ("topo_madeira", load("topo_madeira.png")),
        ("palha", fix_palha(load("palha.png"))),
        ("porta", load("tabua_vertical_porta.png")),
        ("pedra_pes", load("pedra_pes.png")),
        ("piso_tabuas", load("piso_tabuas.png")),
        ("pano_cru", fix_pano(load("pano_cru.png"))),
        ("musgo", fix_musgo(load("musgo.png"))),
        ("viga_poste", fix_viga(load("viga_poste.png"))),
        ("corda", load("corda.png")),
        ("fundo_escuro", tabua * np.array([0.42, 0.36, 0.30])),
    ]
    atlas = np.zeros((ROWS * PITCH, COLS * PITCH, 3))
    for idx, (name, img) in enumerate(samples):
        img = np.clip(img, 0, 1)
        ex, ey = seam_error(img)
        lum = (img @ np.array([0.2126, 0.7152, 0.0722])).mean()
        print(f"{idx:2d} {name:18s} costura X {ex:5.1f} "
              f"Y {ey:5.1f} lum {lum:.3f}")
        padded = np.pad(img, ((GUTTER, GUTTER), (GUTTER, GUTTER),
                              (0, 0)), mode="edge")
        r, c = divmod(idx, COLS)
        atlas[r * PITCH:(r + 1) * PITCH,
              c * PITCH:(c + 1) * PITCH] = padded
    OUT.parent.mkdir(parents=True, exist_ok=True)
    Image.fromarray((atlas * 255).astype(np.uint8)).save(OUT)
    print("atlas", OUT, atlas.shape[1], "x", atlas.shape[0])
    # Contact sheet rotulada (celulas reduzidas + nomes).
    from PIL import ImageDraw
    thumb, label_h = 320, 26
    sheet = Image.new("RGB", (COLS * thumb, ROWS * (thumb + label_h)),
                      (24, 24, 28))
    draw = ImageDraw.Draw(sheet)
    for idx, (name, img) in enumerate(samples):
        r, c = divmod(idx, COLS)
        im = Image.fromarray(
            (np.clip(img, 0, 1) * 255).astype(np.uint8))
        im = im.resize((thumb, thumb), Image.LANCZOS)
        sheet.paste(im, (c * thumb, r * (thumb + label_h) + label_h))
        draw.text((c * thumb + 8, r * (thumb + label_h) + 6),
                  f"{idx} {name}", fill=(240, 235, 220))
    sheet.save(CONTACT)
    print("contact", CONTACT)


if __name__ == "__main__":
    main()
