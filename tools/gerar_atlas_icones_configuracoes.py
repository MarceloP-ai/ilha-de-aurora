#!/usr/bin/env python3
"""Gera o atlas dos icones das Configuracoes V2 (Marcelo, 2026-12-19).

Fontes: os dois ZIP que o Marcelo forneceu
(lume_icones_configuracoes_3_*.zip com 16 icones e
lume_icones_extras_4_*.zip com os 2 que faltavam).
ATENCAO aos extras: os nomes dos ficheiros estao trocados em
relacao ao desenho -- 17_icones_mais_texto.png mostra o arco
de movimento e 18_reduzir_movimento.png mostra a etiqueta com
linhas de texto. O mapa abaixo segue o DESENHO, nao o nome.

Saida: atlas PNG 768x384 (6x3 celulas de 128, icone optico de
ate 112 px centrado) codificado em base64 texto, para entrar
no push/CI sem binario solto e no export Android pelo
include_filter="*.b64.txt" (ver auditar_atlas_export.gd).

Uso:
  python3 tools/gerar_atlas_icones_configuracoes.py \
      <zip_icones> <zip_extras> [saida.b64.txt]
"""
import base64
import io
import sys
import zipfile

from PIL import Image

CELULA = 128
OPTICO = 112
COLUNAS = 6

# Ordem das celulas = ORDEM em ui/icones_configuracoes_dados.gd.
# (nome no painel, zip, ficheiro dentro do zip)
MAPA = [
    ("som", 0, "01_som.png"),
    ("fps", 0, "02_exibir_fps.png"),
    ("limite", 0, "03_limite_fps.png"),
    ("gotas", 0, "04_gotas_tela.png"),
    ("hud", 0, "05_editar_hud.png"),
    ("progresso", 0, "06_progresso_pasta.png"),
    ("prova", 0, "07_dados_documento.png"),
    ("reiniciar", 0, "08_reiniciar_alerta.png"),
    ("continuar", 0, "09_continuar_check.png"),
    ("guardar", 0, "10_guardar_disquete.png"),
    ("exportar", 0, "11_exportar_dados.png"),
    ("texto", 0, "12_tamanho_texto.png"),
    ("contraste", 0, "13_alto_contraste.png"),
    ("chuva", 0, "14_chuva_suave.png"),
    ("vibracao", 0, "15_vibracao.png"),
    ("coleta", 0, "16_coleta_mao.png"),
    # Extras com nome trocado: destino pelo desenho.
    ("icones_texto", 1, "18_reduzir_movimento.png"),
    ("movimento", 1, "17_icones_mais_texto.png"),
]


def abrir_zip(caminho):
    z = zipfile.ZipFile(caminho)
    if z.testzip() is not None:
        raise SystemExit(f"ZIP corrompido: {caminho}")
    for info in z.infolist():
        nome = info.filename
        if nome.startswith("/") or ".." in nome.split("/"):
            raise SystemExit(f"caminho inseguro no ZIP: {nome}")
    return z


def normalizar(img):
    """Recorta pelo alfa e encaixa em OPTICO px, sem franja.

    Redimensiona premultiplicado para a cor dos pixeis
    transparentes nao sangrar para a borda do icone.
    """
    img = img.convert("RGBA")
    alfa = img.getchannel("A")
    caixa = alfa.point(lambda v: 255 if v > 10 else 0).getbbox()
    if caixa is None:
        raise SystemExit("icone totalmente transparente")
    img = img.crop(caixa)
    escala = min(OPTICO / img.width, OPTICO / img.height)
    novo = (max(1, round(img.width * escala)),
            max(1, round(img.height * escala)))
    prem = Image.new("RGBA", img.size)
    px = img.load()
    pp = prem.load()
    for y in range(img.height):
        for x in range(img.width):
            r, g, b, a = px[x, y]
            pp[x, y] = (r * a // 255, g * a // 255, b * a // 255, a)
    prem = prem.resize(novo, Image.LANCZOS)
    saida = Image.new("RGBA", novo)
    px = prem.load()
    pp = saida.load()
    for y in range(novo[1]):
        for x in range(novo[0]):
            r, g, b, a = px[x, y]
            if a > 0:
                pp[x, y] = (min(255, r * 255 // a),
                            min(255, g * 255 // a),
                            min(255, b * 255 // a), a)
    return saida


def main():
    if len(sys.argv) < 3:
        raise SystemExit(__doc__)
    zips = [abrir_zip(sys.argv[1]), abrir_zip(sys.argv[2])]
    saida = (sys.argv[3] if len(sys.argv) > 3 else
             "materiais/texturas/icones_configuracoes_atlas.b64.txt")
    linhas = (len(MAPA) + COLUNAS - 1) // COLUNAS
    atlas = Image.new("RGBA", (COLUNAS * CELULA, linhas * CELULA),
                      (0, 0, 0, 0))
    for i, (nome, zi, ficheiro) in enumerate(MAPA):
        bruto = zips[zi].read(ficheiro)
        icone = normalizar(Image.open(io.BytesIO(bruto)))
        x = (i % COLUNAS) * CELULA + (CELULA - icone.width) // 2
        y = (i // COLUNAS) * CELULA + (CELULA - icone.height) // 2
        atlas.alpha_composite(icone, (x, y))
        print(f"{i:2d} {nome:14s} {ficheiro} -> {icone.size}")
    buf = io.BytesIO()
    atlas.save(buf, "PNG", optimize=True)
    png = buf.getvalue()
    with open(saida, "w", encoding="ascii") as f:
        f.write(base64.b64encode(png).decode("ascii") + "\n")
    print(f"atlas {atlas.size} png={len(png)} bytes -> {saida}")


if __name__ == "__main__":
    main()
