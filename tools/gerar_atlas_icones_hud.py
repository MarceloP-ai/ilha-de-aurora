#!/usr/bin/env python3
"""Atlas de icones limpos do HUD (folha enviada pelo Marcelo,
lume_hud_png_3_ttri.zip, 05_hud_icones_limpos_atualizados.png).

Os icones foram recortados da folha RGB por flood-fill (fundo
escuro removido) na analise em previa; este script monta o
atlas final a partir dos recortes e deriva os dois icones que
a folha nao tinha distintos:
- atacar: espada + arcos de golpe dourados (distinto da troca
  de arma Espada, que usa a espada sozinha);
- cancelar: seta de voltar dourada (distinto de Fechar, X em
  moldura de metal). Direcional do joystick separado em base + miolo movel.
Saida: materiais/texturas/icones_hud_atlas.b64.txt (PNG base64,
entra no export Android pelo include_filter="*.b64.txt").
Grade 8 colunas, celula 128 px, icone util ate 112 px.
"""
import base64
import io
import math
import os
import sys

from PIL import Image, ImageDraw

RECORTES = os.path.expanduser(
    "~/workspace/godot/hud-zip2-previa/icones-recortados")
DIRECIONAL_LIMPO = os.path.expanduser(
    "~/workspace/godot/icones-individuais-previa/limpos/"
    "23_direcional.png")
SAIDA = os.path.join(os.path.dirname(__file__), "..",
                     "materiais", "texturas",
                     "icones_hud_atlas.b64.txt")
# Ordem fixa: ui/icones_hud_dados.gd espelha esta lista.
ICONES = ["vida", "energia", "moedas", "dia", "noite", "espada",
          "arco", "atirar", "atacar", "escudo", "esquiva",
          "pescar", "respirar", "fechar", "cancelar", "falar",
          "alvo", "nivel", "mochila", "config", "foto", "coletar",
          "loja", "direcional", "direcional_miolo"]
COLUNAS = 8
CELULA = 128
UTIL = 112


def _encaixar(img):
    img = img.copy()
    img.thumbnail((UTIL, UTIL), Image.LANCZOS)
    return img


def _atacar():
    base = Image.open(os.path.join(RECORTES, "espada.png")).convert("RGBA")
    tela = Image.new("RGBA", (UTIL, UTIL), (0, 0, 0, 0))
    esp = _encaixar(base)
    esp = esp.resize((int(esp.width * 0.86), int(esp.height * 0.86)),
                     Image.LANCZOS)
    tela.alpha_composite(esp, (2, UTIL - esp.height - 2))
    d = ImageDraw.Draw(tela)
    # Arcos de golpe no canto superior direito, dourado da folha.
    for raio, largura in [(46, 9), (32, 8)]:
        d.arc([UTIL - 8 - raio, 2, UTIL - 8 + raio, 2 + 2 * raio],
              start=95, end=205, fill=(240, 178, 74, 255),
              width=largura)
    # Estrela de impacto.
    cx, cy = UTIL - 16, 14
    for ang in range(0, 360, 45):
        x = cx + 13 * math.cos(math.radians(ang))
        y = cy + 13 * math.sin(math.radians(ang))
        d.line([cx, cy, x, y], fill=(255, 214, 110, 255), width=5)
    d.ellipse([cx - 5, cy - 5, cx + 5, cy + 5],
              fill=(255, 236, 170, 255))
    return tela


def _cancelar():
    tela = Image.new("RGBA", (UTIL, UTIL), (0, 0, 0, 0))
    d = ImageDraw.Draw(tela)
    # Seta de voltar: arco grosso dourado com ponta, contorno
    # marrom escuro como os demais icones da folha.
    caixa = [16, 22, 100, 106]
    d.arc(caixa, start=300, end=160, fill=(84, 52, 26, 255), width=24)
    d.arc(caixa, start=300, end=160, fill=(240, 178, 74, 255), width=15)
    # Ponta da seta no fim do arco (esquerda, apontando p/ tras).
    d.polygon([(8, 58), (40, 34), (42, 76)], fill=(84, 52, 26, 255))
    d.polygon([(15, 58), (38, 41), (39, 71)], fill=(240, 178, 74, 255))
    return tela


def _direcional_fonte():
    # Arte limpa quadrada do ZIP individual; o recorte da
    # folha vinha achatado (96x85), por isso nao serve aqui.
    img = Image.open(DIRECIONAL_LIMPO).convert("RGBA")
    return _encaixar(img)


def _direcional_base():
    # Base do joystick: mesma arte sem o miolo dourado fixo;
    # soquete escuro no centro para o miolo movel assentar.
    base = _direcional_fonte()
    tela = Image.new("RGBA", (UTIL, UTIL), (0, 0, 0, 0))
    tela.alpha_composite(base, ((UTIL - base.width) // 2,
                                (UTIL - base.height) // 2))
    cx, cy, r = UTIL / 2, UTIL / 2 + 1.5, 22
    d = ImageDraw.Draw(tela)
    d.ellipse([cx - r, cy - r, cx + r, cy + r],
              fill=(38, 48, 58, 255),
              outline=(20, 24, 30, 255), width=3)
    d.line([cx - r, cy, cx + r, cy], fill=(24, 32, 40, 255),
           width=2)
    d.line([cx, cy - r, cx, cy + r], fill=(24, 32, 40, 255),
           width=2)
    return tela


def _direcional_miolo():
    # Miolo movel: circulo dourado central recortado e
    # ampliado para ler como manopla (96 px na celula).
    fonte = _direcional_fonte()
    tela = Image.new("RGBA", (UTIL, UTIL), (0, 0, 0, 0))
    tela.alpha_composite(fonte, ((UTIL - fonte.width) // 2,
                                 (UTIL - fonte.height) // 2))
    cx, cy, r = UTIL / 2, UTIL / 2 + 1.5, 22
    recorte = tela.crop((int(cx - r), int(cy - r),
                         int(cx + r), int(cy + r)))
    mascara = Image.new("L", recorte.size, 0)
    ImageDraw.Draw(mascara).ellipse(
        [1, 1, recorte.width - 2, recorte.height - 2], fill=255)
    recorte.putalpha(mascara)
    recorte = recorte.resize((96, 96), Image.LANCZOS)
    saida = Image.new("RGBA", (UTIL, UTIL), (0, 0, 0, 0))
    saida.alpha_composite(recorte, ((UTIL - 96) // 2,
                                    (UTIL - 96) // 2))
    return saida


def main():
    if not os.path.isdir(RECORTES):
        sys.exit("recortes nao encontrados: " + RECORTES)
    linhas = math.ceil(len(ICONES) / COLUNAS)
    atlas = Image.new("RGBA", (COLUNAS * CELULA, linhas * CELULA),
                      (0, 0, 0, 0))
    for i, nome in enumerate(ICONES):
        if nome == "atacar":
            icone = _atacar()
        elif nome == "cancelar":
            icone = _cancelar()
        elif nome == "direcional":
            icone = _direcional_base()
        elif nome == "direcional_miolo":
            icone = _direcional_miolo()
        else:
            icone = _encaixar(Image.open(
                os.path.join(RECORTES, nome + ".png")).convert("RGBA"))
        x = (i % COLUNAS) * CELULA + (CELULA - icone.width) // 2
        y = (i // COLUNAS) * CELULA + (CELULA - icone.height) // 2
        atlas.alpha_composite(icone, (x, y))
    buf = io.BytesIO()
    atlas.quantize(colors=256, method=Image.FASTOCTREE).save(
        buf, "PNG", optimize=True)
    png = buf.getvalue()
    b64 = base64.b64encode(png).decode()
    with open(SAIDA, "w") as f:
        for i in range(0, len(b64), 76):
            f.write(b64[i:i + 76] + "\n")
    print("atlas %dx%d, %d icones, PNG %d KB -> %s" % (
        atlas.width, atlas.height, len(ICONES),
        len(png) // 1024, os.path.normpath(SAIDA)))


if __name__ == "__main__":
    main()
