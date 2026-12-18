#!/usr/bin/env python3
"""Gera os ícones do launcher a partir do splash LUME (ui/splash_ilha.png).

Recorta o cristal azul em quadrado e produz:
  icon.png             512x512  (config/icon + launcher main)
  icon_foreground.png  432x432  (adaptive icon, primeiro plano)
  icon_background.png  432x432  (adaptive icon, fundo azul-noite)

Os PNGs são gerados, não versionados (ver .gitignore): rodar antes de
exportar, localmente e no CI. Requer Pillow.
"""
import os
from PIL import Image

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
SPLASH = os.path.join(ROOT, "ui", "splash_ilha.png")

# Quadrado sobre o cristal + Nino com lanterna (splash 1280x720).
CROP = (680, 30, 1280, 630)


def main() -> None:
    splash = Image.open(SPLASH).convert("RGB")
    crop = splash.crop(CROP)
    crop.resize((512, 512), Image.LANCZOS).save(os.path.join(ROOT, "icon.png"))
    crop.resize((432, 432), Image.LANCZOS).save(
        os.path.join(ROOT, "icon_foreground.png"))
    Image.new("RGB", (432, 432), (10, 26, 54)).save(
        os.path.join(ROOT, "icon_background.png"))
    print("icon.png, icon_foreground.png, icon_background.png gerados")


if __name__ == "__main__":
    main()
