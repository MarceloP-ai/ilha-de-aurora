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
- agachar (2026-12-30, itens HUD 1-3): figura agachada de perfil
  + divisas douradas para baixo (distinto de Esquiva, botas+seta);
- construir: casa de estrutura de madeira em obra + martelo
  (distinto de Coletar, mao+planta, e de Loja, letreiro+cesto).
  Desenho proprio em codigo, mesma familia (contorno castanho
  grosso, dourado/creme/verde-azulado), legivel a 34 px.
Sem os recortes da folha neste VM, o script entra em modo
remendo: le o atlas .b64.txt atual e pinta so as celulas novas
(agachar/construir) nas posicoes livres da grade 8x4.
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
          "loja", "direcional", "direcional_miolo",
          "agachar", "construir"]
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



# --- icones dedicados agachar/construir (desenho proprio) ---
_OUT = (74, 44, 24, 255)
_PELE = (243, 196, 150, 255)
_CABELO = (96, 58, 32, 255)
_VERDE = (38, 116, 108, 255)
_CREME = (246, 231, 196, 255)
_MADEIRA = (128, 84, 46, 255)
_MADEIRA_E = (92, 58, 30, 255)
_DOURADO = (240, 178, 74, 255)
_DOURADO_C = (255, 214, 110, 255)
_CALCA = (84, 96, 64, 255)
_BOTA = (70, 44, 26, 255)


def _tela4():
    # Desenha a 4x e reduz: contornos suaves como a folha.
    return Image.new("RGBA", (UTIL * 4, UTIL * 4), (0, 0, 0, 0))


def _traco(d, pts, cor, larg, contorno=True):
    p = [(x * 4, y * 4) for x, y in pts]
    if contorno:
        d.line(p, fill=_OUT, width=(larg + 5) * 4, joint="curve")
        for x, y in (p[0], p[-1]):
            r = (larg + 5) * 2
            d.ellipse([x - r, y - r, x + r, y + r], fill=_OUT)
    d.line(p, fill=cor, width=larg * 4, joint="curve")
    for x, y in (p[0], p[-1]):
        r = larg * 2
        d.ellipse([x - r, y - r, x + r, y + r], fill=cor)


def _agachar():
    img = _tela4()
    d = ImageDraw.Draw(img)
    d.ellipse([56, 384, 400, 432], fill=(0, 0, 0, 70))
    _traco(d, [(52, 78), (34, 94), (20, 94)], _CALCA, 13)
    _traco(d, [(20, 94), (12, 94)], _BOTA, 11)
    _traco(d, [(56, 74), (80, 74)], _CALCA, 15)
    _traco(d, [(80, 74), (80, 94)], _CALCA, 13)
    _traco(d, [(78, 96), (96, 96)], _BOTA, 11)
    _traco(d, [(50, 76), (66, 46)], _VERDE, 24)
    _traco(d, [(54, 66), (62, 52)], _CREME, 8, False)
    _traco(d, [(64, 50), (80, 64)], _CREME, 11)
    _traco(d, [(80, 64), (87, 82)], _PELE, 9)
    d.ellipse([324, 316, 372, 364], fill=_OUT)
    d.ellipse([332, 324, 364, 356], fill=_PELE)
    d.ellipse([248, 80, 376, 208], fill=_OUT)
    d.ellipse([260, 92, 364, 196], fill=_PELE)
    d.pieslice([252, 76, 372, 196], start=175, end=350, fill=_CABELO)
    d.ellipse([328, 144, 348, 164], fill=_OUT)
    for dy in (0, 14):
        pts = [(12, 16 + dy), (26, 30 + dy), (40, 16 + dy)]
        p = [(x * 4, y * 4) for x, y in pts]
        d.line(p, fill=_OUT, width=44, joint="curve")
        d.line(p, fill=_DOURADO, width=28, joint="curve")
    return img.resize((UTIL, UTIL), Image.LANCZOS)


def _construir():
    img = _tela4()
    d = ImageDraw.Draw(img)
    d.ellipse([32, 392, 400, 436], fill=(0, 0, 0, 70))
    d.rounded_rectangle([96, 208, 328, 400], radius=16, fill=_OUT)
    d.rounded_rectangle([108, 220, 316, 388], radius=12, fill=_CREME)
    for x in (152, 272):
        d.line([x, 228, x, 380], fill=(206, 178, 128, 255), width=12)
    d.rounded_rectangle([176, 280, 248, 392], radius=24, fill=_OUT)
    d.rounded_rectangle([188, 292, 236, 388], radius=20, fill=_MADEIRA_E)
    d.ellipse([220, 336, 236, 352], fill=_DOURADO)
    _traco(d, [(24, 100), (24, 50)], _MADEIRA, 9)
    _traco(d, [(82, 100), (82, 50)], _MADEIRA, 9)
    _traco(d, [(20, 52), (86, 52)], _MADEIRA, 9)
    _traco(d, [(14, 54), (53, 18)], _MADEIRA_E, 10)
    _traco(d, [(53, 18), (92, 54)], _MADEIRA_E, 10)
    for x1, y1, x2, y2 in [(28, 40, 44, 56), (42, 28, 58, 44)]:
        d.line([x1 * 4, y1 * 4, x2 * 4, y2 * 4],
               fill=_DOURADO, width=20)
    _traco(d, [(70, 100), (90, 80)], _MADEIRA, 8)
    d.rounded_rectangle([320, 248, 424, 320], radius=20, fill=_OUT)
    d.rounded_rectangle([332, 260, 412, 308], radius=16, fill=_DOURADO)
    d.rectangle([332, 260, 356, 308], fill=_DOURADO_C)
    return img.resize((UTIL, UTIL), Image.LANCZOS)


def _remendar():
    # Sem recortes: pinta so agachar/construir no atlas atual.
    with open(SAIDA) as f:
        atual = Image.open(io.BytesIO(
            base64.b64decode(f.read()))).convert("RGBA")
    linhas = math.ceil(len(ICONES) / COLUNAS)
    atlas = Image.new("RGBA", (COLUNAS * CELULA, linhas * CELULA),
                      (0, 0, 0, 0))
    atlas.alpha_composite(atual, (0, 0))
    for nome, fn in [("agachar", _agachar), ("construir", _construir)]:
        i = ICONES.index(nome)
        x = (i % COLUNAS) * CELULA + (CELULA - UTIL) // 2
        y = (i // COLUNAS) * CELULA + (CELULA - UTIL) // 2
        celula = Image.new("RGBA", (CELULA, CELULA), (0, 0, 0, 0))
        atlas.paste(celula, ((i % COLUNAS) * CELULA,
                             (i // COLUNAS) * CELULA))
        atlas.alpha_composite(fn(), (x, y))
    return atlas


def main():
    if not os.path.isdir(RECORTES):
        atlas = _remendar()
        buf = io.BytesIO()
        atlas.quantize(colors=256, method=Image.FASTOCTREE).save(
            buf, "PNG", optimize=True)
        png = buf.getvalue()
        b64 = base64.b64encode(png).decode()
        with open(SAIDA, "w") as f:
            for i in range(0, len(b64), 76):
                f.write(b64[i:i + 76] + "\n")
        print("atlas remendado %dx%d, %d icones, PNG %d KB -> %s" % (
            atlas.width, atlas.height, len(ICONES),
            len(png) // 1024, os.path.normpath(SAIDA)))
        return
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
        elif nome == "agachar":
            icone = _agachar()
        elif nome == "construir":
            icone = _construir()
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
