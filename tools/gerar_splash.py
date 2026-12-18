#!/usr/bin/env python3
"""Gera ui/splash_ilha.png a partir da arte LUME.

A arte LUME aprovada pelo Marcelo (2026-12-17, cristal
azul a noite com o titulo LUME) vive embutida como JPEG
base64 em ui/loading_lume_dados.gd e e o fundo da tela
de loading. O boot splash do Godot usa a mesma imagem
1280x720, para a transicao splash -> loading nao piscar
nem saltar. O nome do ficheiro (splash_ilha.png) e
interno e fica como esta na fase visivel da renomeacao.
"""
import base64
import io
import re

from PIL import Image

fonte = open("ui/loading_lume_dados.gd").read()
bloco = fonte.split("JPEG_BASE64 := (", 1)[1].split(")", 1)[0]
b64 = "".join(re.findall(r'"([^"]+)"', bloco))
img = Image.open(io.BytesIO(base64.b64decode(b64))).convert("RGB")
assert img.size == (1280, 720), img.size
img.save("ui/splash_ilha.png", optimize=True)
print("ui/splash_ilha.png 1280x720 (LUME)")
