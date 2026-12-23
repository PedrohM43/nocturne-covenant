#!/usr/bin/env python3
# Desenha os retangulos do UIDUMP sobre a captura para conferir se a coordenada
# do dump e a mesma do PNG.
import sys
from pathlib import Path

from PIL import Image, ImageDraw

img_path = Path(sys.argv[1])
dump_line = sys.argv[2]
out_path = Path(sys.argv[3])

img = Image.open(img_path).convert("RGB")
d = ImageDraw.Draw(img)
cores = {
	"ally": (0, 255, 0),
	"enemy": (255, 60, 60),
	"hand": (80, 160, 255),
	"hand_area": (255, 255, 0),
	"rail": (255, 0, 255),
	"end_turn": (0, 255, 255),
	"stage": (255, 140, 0),
}
for parte in dump_line.split("|"):
	bits = parte.split()
	if len(bits) != 5:
		continue
	key = bits[0]
	x, y, w, h = [float(v) for v in bits[1:]]
	cor = cores.get(key, (255, 255, 255))
	d.rectangle([x, y, x + w, y + h], outline=cor)
	d.text((x + 3, y + 2), key, fill=cor)
img.save(out_path)
print("salvo", out_path)
