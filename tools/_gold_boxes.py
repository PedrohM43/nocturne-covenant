#!/usr/bin/env python3
# Diagnostico: onde esta o ouro que o auditor conta, e onde as caixas de texto caem.
import json
import sys
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ui_audit import gold_mask, accent_elements  # noqa: E402

img_path = Path(sys.argv[1] if len(sys.argv) > 1 else "tools/shots/dbg11.png")
out_path = Path(sys.argv[2] if len(sys.argv) > 2 else "tools/shots/gold_mask.png")

img = Image.open(img_path).convert("RGBA")
pts, _op = gold_mask(img)
print("pixels dourados:", len(pts))

base = img.convert("RGB").point(lambda v: v // 5)
px = base.load()
for x, y in pts:
	px[x, y] = (255, 0, 255)

# caixas dos pares de texto
reg = json.loads(Path("tools/ui_regions_after.json").read_text(encoding="utf-8"))
for nome, spec in reg.get("text_pairs", {}).items():
	r = spec["rect"] if isinstance(spec, dict) else spec
	x0, y0, x1, y1 = r
	for x in range(x0, x1):
		px[x, y0] = (0, 255, 0)
		px[x, y1 - 1] = (0, 255, 0)
	for y in range(y0, y1):
		px[x0, y] = (0, 255, 0)
		px[x1 - 1, y] = (0, 255, 0)
	print(f"  caixa {nome:<18} {r}")

base.save(out_path)
print("salvo", out_path)
