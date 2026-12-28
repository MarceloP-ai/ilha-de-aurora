#!/usr/bin/env python3
"""Atlas das variantes dos cidadaos comuns do vilarejo.

Recolor por tile a partir de modelos/cidadao_campones_atlas.png
(modelo do Protagonista Campones, integrado como cidadaos com
variantes por ordem do Marcelo, 2026-12-28; Nino continua o
protagonista). Cada variante mantem 1 material: o GLB e o mesmo
(modelos/cidadao_campones.glb.b64.txt) e so o albedo muda, com a
luminancia de cada pixel preservada (dobra, costura, sujeira da
barra e AO pintado continuam a ler). O emissivo (amuleto ambar)
e partilhado e nao muda.

Tiles 4x4 de 256 px, ordem de construir.py do modelo fonte:
linho, linho_escuro, ardosia, ardosia_escura, couro_queimado,
couro, ferro_gasto, madeira, pele, cabelo, remendo, rosto,
olho, boca, emissivo, junta_ao.
linho = tunica; linho_escuro = barra/punhos/alforje;
ardosia = colete + calca; ardosia_escura = lenco + rolo.

Saida por variante: modelos/cidadao_campones_atlas_<nome>.png
(fonte local) e .png.b64.txt (runtime/export Android, padrao
include_filter *.b64.txt). Raimundo usa o atlas original do GLB.
"""
import base64
import os

from PIL import Image

BASE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "modelos")
TILES = ["linho", "linho_escuro", "ardosia", "ardosia_escura",
         "couro_queimado", "couro", "ferro_gasto", "madeira",
         "pele", "cabelo", "remendo", "rosto",
         "olho", "boca", "emissivo", "junta_ao"]

# nome -> ({tile: cor alvo hex}, multiplicador de pele/rosto)
VARIANTES = {
    "anselmo": ({"linho": "#7a8a52", "linho_escuro": "#5c6b3e",
                 "ardosia": "#a05a38", "ardosia_escura": "#7c4226",
                 "cabelo": "#2a2018", "remendo": "#6b7a44"}, 0.92),
    "baltazar": ({"linho": "#5a72a0", "linho_escuro": "#44587e",
                  "ardosia": "#6e4a2c", "ardosia_escura": "#8a3428",
                  "cabelo": "#9a958c", "remendo": "#54688c"}, 1.06),
    "lourenco": ({"linho": "#c79a3e", "linho_escuro": "#a67c2e",
                  "ardosia": "#3f5c46", "ardosia_escura": "#2f4636",
                  "cabelo": "#9a4a22", "remendo": "#b08a3a"}, 1.03),
}


def hex_rgb(h):
    return tuple(int(h[i:i + 2], 16) for i in (1, 3, 5))


def luminancia(px):
    return 0.2126 * px[0] + 0.7152 * px[1] + 0.0722 * px[2]


def main():
    atlas = Image.open(os.path.join(BASE, "cidadao_campones_atlas.png")).convert("RGBA")
    assert atlas.size == (1024, 1024), atlas.size
    # Luminancia media por tile (referencia do rácio de sombra).
    medias = {}
    for i, nome in enumerate(TILES):
        ox, oy = (i % 4) * 256, (i // 4) * 256
        tile = atlas.crop((ox, oy, ox + 256, oy + 256))
        px = list(tile.getdata())
        medias[nome] = sum(luminancia(p) for p in px) / len(px)
    for nome, (cores, pele_mult) in VARIANTES.items():
        img = atlas.copy()
        for tile_nome, alvo_hex in cores.items():
            i = TILES.index(tile_nome)
            ox, oy = (i % 4) * 256, (i // 4) * 256
            alvo = hex_rgb(alvo_hex)
            media = medias[tile_nome]
            tile = img.crop((ox, oy, ox + 256, oy + 256))
            dados = []
            for p in tile.getdata():
                r = max(0.45, min(1.55, luminancia(p) / media))
                dados.append((min(255, int(alvo[0] * r)),
                              min(255, int(alvo[1] * r)),
                              min(255, int(alvo[2] * r)), p[3]))
            tile.putdata(dados)
            img.paste(tile, (ox, oy))
        for tile_nome in ("pele", "rosto"):
            i = TILES.index(tile_nome)
            ox, oy = (i % 4) * 256, (i // 4) * 256
            tile = img.crop((ox, oy, ox + 256, oy + 256))
            tile.putdata([(min(255, int(p[0] * pele_mult)),
                           min(255, int(p[1] * pele_mult)),
                           min(255, int(p[2] * pele_mult)), p[3])
                          for p in tile.getdata()])
            img.paste(tile, (ox, oy))
        caminho = os.path.join(BASE, "cidadao_campones_atlas_%s.png" % nome)
        img.save(caminho)
        with open(caminho, "rb") as f:
            b64 = base64.encodebytes(f.read()).decode()
        # Linhas de 76 colunas, como os .b64.txt existentes.
        limpo = b64.replace("\n", "")
        linhas = "\n".join(limpo[i:i + 76] for i in range(0, len(limpo), 76)) + "\n"
        with open(caminho + ".b64.txt", "w") as f:
            f.write(linhas)
        print(nome, os.path.getsize(caminho), "bytes png,",
              len(linhas), "bytes b64")


if __name__ == "__main__":
    main()
