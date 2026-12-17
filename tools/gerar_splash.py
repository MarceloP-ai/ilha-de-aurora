#!/usr/bin/env python3
"""Gera ui/splash_ilha.png a partir da arte da fogueira.

A arte aprovada pelo Marcelo (2026-12-16, Nino sentado
a beira da fogueira com a cabana atras) vive em
ui/loading_fogueira.png e e o fundo da tela de loading,
sem titulo sobre a arte. O boot splash do Godot usa a
mesma imagem redimensionada para 1280x720, para a
transicao splash -> loading nao piscar nem saltar.
"""
from PIL import Image

img = Image.open("ui/loading_fogueira.png").convert("RGB")
img = img.resize((1280, 720), Image.LANCZOS)
img.save("ui/splash_ilha.png", optimize=True)
print("ui/splash_ilha.png 1280x720 (fogueira, sem titulo)")
