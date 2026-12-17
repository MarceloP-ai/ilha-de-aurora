"""Gera o atlas partilhado do cruzeiro (producao).

Extrai as amostras da folha com extrair_texturas.py e monta
materiais/texturas/cruzeiro_atlas.png: grelha 4x4, celula de
256 px, amostra de 192 px no miolo e gutter com wrap da
propria amostra (mipmaps nao sangram para a celula vizinha).
Destinos sem amostra sao celulas de cor solida.
Uso: python3 gerar_atlas.py
"""
import os
import subprocess
import sys

from PIL import Image

BASE = os.path.dirname(os.path.abspath(__file__))
PROJETO = os.path.abspath(os.path.join(BASE, "..", ".."))
# Ordem das celulas (coluna, linha) — espelhada em
# scripts/cruzeiro.gd (CELULAS).
CELULAS = [
    ("BoteLaranja", "bote_laranja.png"),
    ("CascoBranco", "casco_branco.png"),
    ("CascoAzul", "casco_azul.png"),
    ("MadeiraClara", "madeira_clara.png"),
    ("MetalEnferrujado", "metal_enferrujado.png"),
    ("ColeteLaranja", "colete_laranja.png"),
    ("Corda", (184, 148, 97)),
    ("InteriorEscuro", (26, 33, 41)),
    ("VigiaQuebrada", (20, 56, 77)),
    ("Musgo", (51, 87, 43)),
    ("AreiaMolhada", (158, 148, 112)),
]
CEL = 256
MIOLO = 192
MARGEM = (CEL - MIOLO) // 2


def celula(amostra):
    """Celula 256 com miolo 192 e gutter por wrap."""
    c = Image.new("RGB", (CEL, CEL))
    for dy in (-MIOLO, 0, MIOLO):
        for dx in (-MIOLO, 0, MIOLO):
            c.paste(amostra, (MARGEM + dx, MARGEM + dy))
    return c


def main():
    subprocess.run([sys.executable,
                    os.path.join(BASE, "extrair_texturas.py")],
                   check=True)
    atlas = Image.new("RGB", (CEL * 4, CEL * 4), (0, 0, 0))
    for i, (nome, fonte) in enumerate(CELULAS):
        if isinstance(fonte, tuple):
            amostra = Image.new("RGB", (MIOLO, MIOLO), fonte)
        else:
            amostra = Image.open(os.path.join(
                BASE, "texturas", fonte)).convert("RGB")
            amostra = amostra.resize((MIOLO, MIOLO),
                                     Image.NEAREST)
        atlas.paste(celula(amostra),
                    ((i % 4) * CEL, (i // 4) * CEL))
        print(nome, "celula", (i % 4, i // 4))
    saida = os.path.join(PROJETO, "materiais", "texturas",
                         "cruzeiro_atlas.png")
    atlas.save(saida)
    print(saida, atlas.size, os.path.getsize(saida), "bytes")


if __name__ == "__main__":
    main()
