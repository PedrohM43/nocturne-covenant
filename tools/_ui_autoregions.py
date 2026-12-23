#!/usr/bin/env python3
# Detecta as cartas de unidade e as cartas da mao por contraste com o palco.
# O leque e a fileira mudam de lugar quando o layout muda; medir o PNG evita
# coordenada chumbada que envelhece na primeira calibragem.
from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image

LUMA_CARD = 0.155  # cartas ficam abaixo disso; palco/chrome acima
MIN_W = 80


def luma(r: int, g: int, b: int) -> float:
	return (0.2126 * r + 0.7152 * g + 0.0722 * b) / 255.0


def dark_runs(img: Image.Image, y0: int, y1: int) -> list[tuple[int, int]]:
	w, _h = img.size
	px = img.load()
	runs: list[tuple[int, int]] = []
	start = -1
	for x in range(w):
		dark = 0
		total = 0
		for y in range(y0, y1, 3):
			r, g, b, a = px[x, y]
			if a < 128:
				continue
			total += 1
			if luma(r, g, b) < LUMA_CARD:
				dark += 1
		is_dark = total > 0 and dark / total > 0.72
		if is_dark and start < 0:
			start = x
		elif not is_dark and start >= 0:
			if x - start >= MIN_W:
				runs.append((start, x))
			start = -1
	if start >= 0 and w - start >= MIN_W:
		runs.append((start, w))
	return runs


def vertical_extent(img: Image.Image, x0: int, x1: int, y0: int, y1: int) -> tuple[int, int]:
	px = img.load()
	top = None
	bottom = None
	for y in range(y0, y1):
		dark = 0
		total = 0
		for x in range(x0, x1, 2):
			r, g, b, a = px[x, y]
			if a < 128:
				continue
			total += 1
			if luma(r, g, b) < LUMA_CARD:
				dark += 1
		if total and dark / total > 0.55:
			top = y if top is None else top
			bottom = y
	return (top if top is not None else y0, (bottom + 1) if bottom is not None else y1)


def main() -> int:
	img = Image.open(sys.argv[1]).convert("RGBA")
	out = Path(sys.argv[2] if len(sys.argv) > 2 else "tools/ui_regions_after.json")

	mid_runs = dark_runs(img, 176, 460)
	hand_runs = dark_runs(img, 505, 712)

	units = []
	for x0, x1 in mid_runs:
		y0, y1 = vertical_extent(img, x0, x1, 160, 480)
		units.append([x0, y0, x1, y1])
	print("mid runs:", units)

	hand = []
	for x0, x1 in hand_runs:
		y0, y1 = vertical_extent(img, x0, x1, 495, 719)
		hand.append([x0, y0, x1, y1])
	print("hand runs:", hand)

	old = json.loads(out.read_text(encoding="utf-8")) if out.exists() else {}
	reg = old.get("regions", {})
	ally = [u for u in units if u[0] < 700]
	enemy = [u for u in units if u[0] >= 700]
	old["units"] = {"ally": ally, "enemy": enemy}
	old["hand_cards"] = hand
	old["regions"] = reg
	out.write_text(json.dumps(old, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
	print("escrito", out)
	return 0


if __name__ == "__main__":
	sys.exit(main())
