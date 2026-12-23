#!/usr/bin/env python3
# Converte a linha UIDUMP numa captura em tools/ui_regions_after.json.
# Cartas e unidades vem da geometria do layout. As caixas de texto sao
# encaixadas no glifo realmente desenhado no PNG: uma caixa larga dilui o texto
# no decil do auditor e derruba o contraste sem a tela ter piorado.
from __future__ import annotations

import json
import sys
from pathlib import Path

from PIL import Image

PANEL_DY = -58
ALPHA_MIN = 128


def luma(r: float, g: float, b: float) -> float:
	return 0.2126 * r + 0.7152 * g + 0.0722 * b


def snap_to_glyph(img: Image.Image, rect: list[int], pad: int = 2) -> list[int]:
	"""Encolhe a caixa ate o texto visivel, mantendo a mesma area de busca."""
	w, h = img.size
	x0 = max(0, min(w - 1, rect[0]))
	y0 = max(0, min(h - 1, rect[1]))
	x1 = max(x0 + 1, min(w, rect[2]))
	y1 = max(y0 + 1, min(h, rect[3]))
	px = img.load()
	amostras = []
	for y in range(y0, y1):
		for x in range(x0, x1):
			r, g, b, a = px[x, y]
			if a < ALPHA_MIN:
				continue
			amostras.append((luma(r / 255.0, g / 255.0, b / 255.0), x, y))
	if len(amostras) < 16:
		return rect
	amostras.sort(key=lambda t: t[0])
	bg = amostras[len(amostras) // 2][0]
	topo = amostras[int(len(amostras) * 0.98)][0]
	if topo - bg < 0.06:
		return rect
	thr = bg + max(0.08, (topo - bg) * 0.5)
	pts = [(x, y) for l, x, y in amostras if l >= thr]
	if len(pts) < 8:
		return rect
	# Densidade por linha: linha de texto tem muitos pixels acesos; sujeira de
	# arte tem dois ou tres. Sem o filtro a caixa cresce e o fundo entra na
	# mediana, derrubando o contraste medido sem a tela ter piorado.
	total_por_linha: dict[int, int] = {}
	for _x, y in pts:
		total_por_linha[y] = total_por_linha.get(y, 0) + 1
	pico = max(total_por_linha.values())
	linhas = [y for y, n in total_por_linha.items() if n >= max(3, int(pico * 0.25))]
	if linhas:
		ys = linhas
	else:
		ys = [p[1] for p in pts]
	xs = [p[0] for p in pts if p[1] in set(ys)]
	out = [min(xs) - pad, min(ys) - pad, max(xs) + 1 + pad, max(ys) + 1 + pad]
	# Um glifo minusculo nao deve virar uma caixa de 2 px: o auditor precisa de
	# amostra para tirar mediana e decil.
	if out[2] - out[0] < 8:
		cx = (out[0] + out[2]) // 2
		out[0], out[2] = cx - 4, cx + 4
	if out[3] - out[1] < 8:
		cy = (out[1] + out[3]) // 2
		out[1], out[3] = cy - 4, cy + 4
	return out


def parse(line: str) -> dict:
	out: dict = {"units": {"ally": [], "enemy": []}, "hand": [], "panels": {}, "labels": {}, "focus": None}
	for parte in line.split("|"):
		bits = parte.split()
		if len(bits) != 5:
			continue
		key = bits[0]
		x, y, w, h = (float(v) for v in bits[1:])
		rect = [round(x), round(y), round(x + w), round(y + h)]
		if key in ("ally", "enemy"):
			out["units"][key].append(rect)
		elif key == "hand":
			out["hand"].append(rect)
		elif key == "focus":
			out["focus"] = rect
		elif key in ("hand_area", "rail", "end_turn", "stage"):
			if key != "stage":
				rect[1] += PANEL_DY
				rect[3] += PANEL_DY
			out["panels"][key] = rect
		else:
			out["labels"][key] = rect
	return out


def inset(rect: list[int], pad: int) -> list[int]:
	return [rect[0] + pad, rect[1] + pad, rect[2] - pad, rect[3] - pad]


def main() -> int:
	linha = Path(sys.argv[1]).read_text(encoding="utf-8").strip()
	out = Path(sys.argv[2] if len(sys.argv) > 2 else "tools/ui_regions_after.json")
	img = Image.open(sys.argv[3]).convert("RGBA") if len(sys.argv) > 3 else None

	d = parse(linha)
	hand = d["hand"]
	regions = {
		"top_bar": [0, 0, 1280, 58],
		"comitiva": [16, 68, 556, 140],
		"turn_panel": [560, 68, 1060, 140],
		"supremas": d["panels"].get("rail", [16, 152, 172, 367]),
		"stage": d["panels"].get("stage", [110, 110, 1328, 532]),
		"hand_rail": d["panels"].get("hand_area", [150, 497, 1099, 713]),
		"end_turn": d["panels"].get("end_turn", [1112, 497, 1264, 713]),
	}
	text_pairs = {}
	for key, nome in (("nome_aliado", "nome_aliado"), ("estresse", "estresse_meta"),
					  ("hp_inimigo", "hp_inimigo"), ("pa", "pa_energia"), ("turno", "titulo_turno")):
		if key in d["labels"]:
			kind = "critico" if key in ("hp_inimigo", "pa") else "corpo"
			text_pairs[nome] = {"rect": inset(d["labels"][key], 4), "kind": kind}
	if hand:
		c0 = hand[0]
		text_pairs["custo_carta"] = {"rect": [c0[0] + 12, c0[1] + 11, c0[0] + 33, c0[1] + 33], "kind": "critico"}
	if len(hand) > 1:
		# A descricao mora na faixa inferior da carta, nao no meio da arte.
		c1 = hand[1]
		text_pairs["descricao_carta"] = {
			"rect": [c1[0] + 8, c1[3] - 76, c1[2] - 8, c1[3] - 8],
			"kind": "corpo",
		}

	if img is not None:
		for spec in text_pairs.values():
			spec["rect"] = snap_to_glyph(img, spec["rect"])

	dados = {
		"_comment": "Gerado por tools/_ui_dump_to_regions.py: unidades pelo layout, caixas de texto encaixadas no glifo do PNG.",
		"regions": regions,
		"units": d["units"],
		"hand_cards": hand,
		"focus": d["focus"],
		"text_pairs": text_pairs,
	}
	out.write_text(json.dumps(dados, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
	print("escrito", out)
	for k, v in text_pairs.items():
		print(" ", k, v["rect"], v["kind"])
	return 0


if __name__ == "__main__":
	sys.exit(main())
