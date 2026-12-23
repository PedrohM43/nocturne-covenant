#!/usr/bin/env python3
# Grade de referencia sobre a arte do Vex para medir a silhueta (10% do quadro).
# Uso: python tools/grid_preview.py assets/portraits/vex.webp tools/shots/matte/vex_grid.png
from pathlib import Path
import sys

from PIL import Image, ImageDraw

entrada = Path(sys.argv[1])
saida = Path(sys.argv[2])
im = Image.open(entrada).convert("RGB")
desenho = ImageDraw.Draw(im)
w, h = im.size
for i in range(1, 10):
	x = round(w * i / 10)
	y = round(h * i / 10)
	desenho.line([(x, 0), (x, h)], fill=(255, 230, 120), width=1)
	desenho.line([(0, y), (w, y)], fill=(255, 230, 120), width=1)
	desenho.text((x + 3, 3), str(i), fill=(255, 255, 255))
	desenho.text((3, y + 1), str(i), fill=(255, 255, 255))
saida.parent.mkdir(parents=True, exist_ok=True)
im.save(saida)
print(saida)
