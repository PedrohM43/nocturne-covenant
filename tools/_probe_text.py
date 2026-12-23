#!/usr/bin/env python3
# Localiza o glifo mais claro (topo 2%) de uma regiao e imprime o bbox e o
# contraste WCAG que o auditor mediria com essa caixa. Util para acertar as
# caixas de texto do JSON de regioes.
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ui_audit import luma, srgb_to_linear, wcag  # noqa: E402

img = Image.open(sys.argv[1]).convert("RGBA")
x0, y0, x1, y1 = [int(v) for v in sys.argv[2:6]]
px = img.load()
amostras = []
for y in range(y0, y1):
	for x in range(x0, x1):
		r, g, b, a = px[x, y]
		amostras.append((luma(r / 255.0, g / 255.0, b / 255.0), x, y, r, g, b))
amostras.sort(reverse=True)
top = amostras[: max(1, len(amostras) // 50)]
xs = [t[1] for t in top]
ys = [t[2] for t in top]
fg = tuple(int(round(sum(t[i] for t in top) / len(top))) for i in (3, 4, 5))
amostras.sort()
mid = amostras[len(amostras) // 2]
bg = (mid[3], mid[4], mid[5])
print("glifo bbox", (min(xs), min(ys), max(xs) + 1, max(ys) + 1))
print("fg", fg, "bg", bg, "wcag %.2f" % wcag(fg, bg))
