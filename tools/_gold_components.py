#!/usr/bin/env python3
# Lista os componentes dourados que o auditor conta como "elemento de acento"
# (8-conexos, area >= 60). Imprime bbox e area para saber o que neutralizar.
import sys
from collections import deque
from pathlib import Path

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent))
from ui_audit import gold_mask, GOLD_MIN_AREA  # noqa: E402

img_path = Path(sys.argv[1] if len(sys.argv) > 1 else "tools/shots/dbg11.png")
img = Image.open(img_path).convert("RGBA")
pts, _ = gold_mask(img)
restante = set(pts)
comps = []
while restante:
	start = restante.pop()
	fila = deque([start])
	area = 1
	minx = maxx = start[0]
	miny = maxy = start[1]
	while fila:
		x, y = fila.popleft()
		for dx in (-1, 0, 1):
			for dy in (-1, 0, 1):
				if dx == 0 and dy == 0:
					continue
				nb = (x + dx, y + dy)
				if nb in restante:
					restante.discard(nb)
					fila.append(nb)
					area += 1
					minx = min(minx, nb[0])
					maxx = max(maxx, nb[0])
					miny = min(miny, nb[1])
					maxy = max(maxy, nb[1])
	if area >= GOLD_MIN_AREA:
		comps.append((area, minx, miny, maxx, maxy))

comps.sort(reverse=True)
print(f"elementos >= {GOLD_MIN_AREA} px: {len(comps)}")
for area, x0, y0, x1, y1 in comps:
	print(f"  area {area:6d}  bbox ({x0},{y0})-({x1},{y1})")
