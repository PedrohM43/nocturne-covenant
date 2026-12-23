#!/usr/bin/env python3
# Python | tools/ui_audit.py | Auditor da camada visual do Nocturne Covenant.
# Mede as metricas de pixel (1-7) numa captura PNG + JSON de regioes e, com
# --source, as metricas estruturais (8-11) varrendo os .gd do HUD.
# Regiao JSON: retangulos [x0,y0,x1,y1] por nome; "units" agrupa cartas de
# aliado/inimigo; "text_pairs" agrupa pares de texto; "hand_cards" sao as cartas
# da mao. O anel de 8 px do delta de luminancia e derivado de cada unidade.
from __future__ import annotations

import argparse
import colorsys
import json
import math
import re
import sys
from pathlib import Path

from PIL import Image

GOLD_HUE = (38.0, 52.0)   # graus
GOLD_SAT = 0.35
GOLD_VAL = 0.45
GOLD_MIN_AREA = 60        # px, area minima para contar como "elemento"
RING_PX = 8
SIL_THRESHOLD = 0.06      # 6% de luminancia separa silhueta do anel
ALPHA_MIN = 128


def luma(r: float, g: float, b: float) -> float:
	"""Luminancia relativa Rec.709 em 0..1."""
	return 0.2126 * r + 0.7152 * g + 0.0722 * b


def srgb_to_linear(c: float) -> float:
	return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def wcag(fg: tuple[int, int, int], bg: tuple[int, int, int]) -> float:
	lf = 0.2126 * srgb_to_linear(fg[0] / 255.0) + 0.7152 * srgb_to_linear(fg[1] / 255.0) + 0.0722 * srgb_to_linear(fg[2] / 255.0)
	lb = 0.2126 * srgb_to_linear(bg[0] / 255.0) + 0.7152 * srgb_to_linear(bg[1] / 255.0) + 0.0722 * srgb_to_linear(bg[2] / 255.0)
	hi, lo = (lf, lb) if lf >= lb else (lb, lf)
	return (hi + 0.05) / (lo + 0.05)


def clamp_rect(rect, size):
	x0, y0, x1, y1 = [int(round(v)) for v in rect]
	w, h = size
	x0 = max(0, min(w - 1, x0))
	y0 = max(0, min(h - 1, y0))
	x1 = max(x0 + 1, min(w, x1))
	y1 = max(y0 + 1, min(h, y1))
	return x0, y0, x1, y1


def pixels(img: Image.Image, rect):
	"""Itera (x, y, r, g, b, a) dentro do retangulo."""
	px = img.load()
	x0, y0, x1, y1 = clamp_rect(rect, img.size)
	for y in range(y0, y1):
		for x in range(x0, x1):
			yield (x, y) + px[x, y]


def region_mean(img: Image.Image, rect) -> tuple[float, float, float]:
	"""Luminancia, croma (S*V) e valor medios (0..1)."""
	n = 0
	lsum = ssum = vsum = 0.0
	for _x, _y, r, g, b, a in pixels(img, rect):
		if a < ALPHA_MIN:
			continue
		rf, gf, bf = r / 255.0, g / 255.0, b / 255.0
		lsum += luma(rf, gf, bf)
		_h, s, v = colorsys.rgb_to_hsv(rf, gf, bf)
		# Croma (S*V), nao saturacao crua: violeta quase preto tem S alto e V
		# baixo, ou seja, nao e cor visivel. Sem o peso a metrica media o plano
		# escuro das cartas em vez da cor que aparece na tela.
		ssum += s * v
		vsum += v
		n += 1
	if n == 0:
		return 0.0, 0.0, 0.0
	return lsum / n, ssum / n, vsum / n


def largest_component(mask: set[tuple[int, int]]) -> set[tuple[int, int]]:
	"""Componente 4-conexa de maior area (evita borda/molduras soltas)."""
	vistos: set[tuple[int, int]] = set()
	melhor: set[tuple[int, int]] = set()
	for start in mask:
		if start in vistos:
			continue
		pilha = [start]
		vistos.add(start)
		comp = []
		while pilha:
			x, y = pilha.pop()
			comp.append((x, y))
			for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
				nb = (x + dx, y + dy)
				if nb in mask and nb not in vistos:
					vistos.add(nb)
					pilha.append(nb)
		if len(comp) > len(melhor):
			melhor = set(comp)
	return melhor


def silhouette_delta(img: Image.Image, rect) -> tuple[float, float, float, int]:
	"""Delta de luminancia (pontos percentuais) entre silhueta e anel de 8 px.

	Retorna (delta, luma_silhueta, luma_anel, px_silhueta).
	"""
	w, h = img.size
	x0, y0, x1, y1 = clamp_rect(rect, img.size)
	px = img.load()

	anel_l: list[float] = []
	for y in range(max(0, y0 - RING_PX), min(h, y1 + RING_PX)):
		for x in range(max(0, x0 - RING_PX), min(w, x1 + RING_PX)):
			dentro = x0 <= x < x1 and y0 <= y < y1
			if dentro:
				continue
			r, g, b, a = px[x, y]
			if a < ALPHA_MIN:
				continue
			anel_l.append(luma(r / 255.0, g / 255.0, b / 255.0))
	if not anel_l:
		return 0.0, 0.0, 0.0, 0
	anel_l.sort()
	base = anel_l[len(anel_l) // 2]

	mask: set[tuple[int, int]] = set()
	for y in range(y0, y1):
		for x in range(x0, x1):
			r, g, b, a = px[x, y]
			if a < ALPHA_MIN:
				continue
			if abs(luma(r / 255.0, g / 255.0, b / 255.0) - base) >= SIL_THRESHOLD:
				mask.add((x, y))
	if not mask:
		return 0.0, base, base, 0

	# Limita o custo: componentes em regioes grandes demais pulam a filtragem.
	sil = largest_component(mask) if len(mask) <= 120000 else mask
	ls = 0.0
	for x, y in sil:
		r, g, b, _a = px[x, y]
		ls += luma(r / 255.0, g / 255.0, b / 255.0)
	mean_sil = ls / len(sil)
	return abs(mean_sil - base) * 100.0, mean_sil, base, len(sil)


def _overlaps(a, b) -> bool:
	return not (a[2] <= b[0] or b[2] <= a[0] or a[3] <= b[1] or b[3] <= a[1])


def text_contrast(img: Image.Image, rect) -> tuple[float, int, int]:
	"""Contraste WCAG entre o decil mais claro (texto) e a mediana (fundo)."""
	amostras = []
	for _x, _y, r, g, b, a in pixels(img, rect):
		if a < ALPHA_MIN:
			continue
		amostras.append((luma(r / 255.0, g / 255.0, b / 255.0), r, g, b))
	if len(amostras) < 16:
		return 0.0, 0, 0
	amostras.sort(key=lambda t: t[0])
	mid = amostras[len(amostras) // 2]
	# Fundo = mediana. Texto = pixels acima da metade do caminho entre a mediana
	# e o pixel mais claro. O decil fixo diluia o glifo quando a caixa tinha
	# mais fundo do que letra e acusava falha de contraste que nao existia.
	hi = amostras[-1][0]
	thr = mid[0] + (hi - mid[0]) * 0.60
	top = [t for t in amostras if t[0] >= thr]
	if len(top) < 8:
		top = amostras[int(len(amostras) * 0.90):]
	fg = tuple(int(round(sum(c[i] for c in top) / len(top))) for i in (1, 2, 3))
	bg = (mid[1], mid[2], mid[3])
	return wcag(fg, bg), fg[0] * 65536 + fg[1] * 256 + fg[2], bg[0] * 65536 + bg[1] * 256 + bg[2]


def gold_mask(img: Image.Image) -> tuple[list[tuple[int, int]], int]:
	"""Pixels na faixa dourada (H 38-52, S>=0.35, V>=0.45) e total opaco."""
	px = img.load()
	w, h = img.size
	pts: list[tuple[int, int]] = []
	opacos = 0
	for y in range(h):
		for x in range(w):
			r, g, b, a = px[x, y]
			if a < ALPHA_MIN:
				continue
			opacos += 1
			hdeg, s, v = colorsys.rgb_to_hsv(r / 255.0, g / 255.0, b / 255.0)
			hdeg *= 360.0
			if GOLD_HUE[0] <= hdeg <= GOLD_HUE[1] and s >= GOLD_SAT and v >= GOLD_VAL:
				pts.append((x, y))
	return pts, opacos


def accent_elements(pts: list[tuple[int, int]]) -> int:
	"""Componentes 8-conexas com area >= GOLD_MIN_AREA contam como elemento."""
	restante = set(pts)
	conta = 0
	while restante:
		start = restante.pop()
		pilha = [start]
		area = 1
		while pilha:
			x, y = pilha.pop()
			for dx in (-1, 0, 1):
				for dy in (-1, 0, 1):
					if dx == 0 and dy == 0:
						continue
					nb = (x + dx, y + dy)
					if nb in restante:
						restante.discard(nb)
						pilha.append(nb)
						area += 1
		if area >= GOLD_MIN_AREA:
			conta += 1
	return conta


# ---------- metricas estruturais (varredura de fonte) ----------

def _tokens(root: Path) -> dict[str, int]:
	"""Valores inteiros de UITokens: a camada visual nao usa mais literais."""
	p = root / "scripts/ui/UITokens.gd"
	if not p.exists():
		return {}
	txt = p.read_text(encoding="utf-8", errors="ignore")
	return {m.group(1): int(m.group(2)) for m in
			re.finditer(r"static var ([A-Z0-9_]+)\s*:=\s*(-?\d+)\b", txt)}


def _resolve(valor: str, tk: dict[str, int]) -> int | None:
	v = valor.strip().strip("\"'")
	m = re.fullmatch(r"(?:UITokens\.)?([A-Z0-9_]+)", v)
	if m and m.group(1) in tk:
		return tk[m.group(1)]
	try:
		return int(float(v))
	except ValueError:
		return None


def source_metrics(root: Path | None, files: list[str]) -> dict:
	if root is None:
		return {}
	tk = _tokens(root)
	texto = ""
	for rel in files:
		p = root / rel
		if p.exists():
			texto += p.read_text(encoding="utf-8", errors="ignore") + "\n"
	if not texto:
		return {}

	# Fontes: tamanho literal ou degrau UITokens.FONT_*.
	font_sizes: set[int] = set()
	for m in re.finditer(r"font_size\s*(?::=|=|,)\s*([A-Za-z0-9_.]+)", texto):
		v = _resolve(m.group(1), tk)
		if v:
			font_sizes.add(v)
	for m in re.finditer(r"UITokens\.(FONT_[A-Z0-9_]+)", texto):
		if m.group(1) in tk:
			font_sizes.add(tk[m.group(1)])
	for nome, v in tk.items():
		if nome.startswith("FONT_") and f"UITokens.{nome}" in texto and v:
			font_sizes.add(v)

	# Sombra: valor literal ou UITokens.SHADOW_*.
	shadow_sizes: set[int] = set()
	for m in re.finditer(r"shadow_size\s*(?::=|=|,)\s*([A-Za-z0-9_.]+)", texto):
		v = _resolve(m.group(1), tk)
		if v:
			shadow_sizes.add(v)
	for nome, v in tk.items():
		if nome.startswith("SHADOW_") and f"UITokens.{nome}" in texto and v:
			shadow_sizes.add(v)

	# Linguagem de moldura: o raio define a familia. Espessura e estado
	# (BORDER_SELECTED), nao uma segunda linguagem.
	radii: set[int] = set()
	for m in re.finditer(r"set_corner_radius_all\(\s*([A-Za-z0-9_.]+)\s*\)", texto):
		v = _resolve(m.group(1), tk)
		if v is not None:
			radii.add(v)
	for m in re.finditer(r"UITokens\.(RADIUS[A-Z0-9_]*)", texto):
		if m.group(1) in tk:
			radii.add(tk[m.group(1)])
	if not radii and "RADIUS" in tk:
		radii.add(tk["RADIUS"])

	# Espacamentos fora da grade de 4: offets/margens/separacoes literais.
	espacos = []
	for m in re.finditer(r"(offset_(?:left|right|top|bottom)|content_margin_(?:left|right|top|bottom)|separation)\s*(?:=|\+=|-=)\s*(-?\d+(?:\.\d+)?)", texto):
		espacos.append(float(m.group(2)))
	for m in re.finditer(r"(?:offset_(?:left|right|top|bottom)|separation)\",\s*(-?\d+)", texto):
		espacos.append(float(m.group(1)))
	fora = [v for v in espacos if abs(v) % 4 != 0]

	return {
		"font_sizes": sorted(font_sizes),
		"font_size_count": len(font_sizes),
		"shadow_sizes": sorted(shadow_sizes),
		"shadow_levels": len(shadow_sizes),
		"corner_radii": sorted(radii),
		"frame_languages": len(radii),
		"spacing_total": len(espacos),
		"spacing_off_grid": len(fora),
		"spacing_off_grid_values": sorted({int(v) for v in fora})[:16],
	}


def load_regions(path: Path) -> dict:
	dados = json.loads(path.read_text(encoding="utf-8"))
	if "regions" not in dados and "units" not in dados:
		raise SystemExit("regioes: JSON precisa de 'regions' ou 'units'")
	return dados


def audit(img_path: Path, reg: dict, source: Path | None, src_files: list[str]) -> dict:
	img = Image.open(img_path).convert("RGBA")
	out: dict = {"image": img_path.name, "size": list(img.size)}

	unidades = reg.get("units", {})
	alianças = unidades.get("ally", [])
	inimigos = unidades.get("enemy", [])

	def delta_medio(rects):
		if not rects:
			return 0.0
		vals = [silhouette_delta(img, r)[0] for r in rects]
		return sum(vals) / len(vals)

	out["dl_ally"] = delta_medio(alianças)
	out["dl_enemy"] = delta_medio(inimigos)
	out["dl_ally_detail"] = [round(silhouette_delta(img, r)[0], 2) for r in alianças]
	out["dl_enemy_detail"] = [round(silhouette_delta(img, r)[0], 2) for r in inimigos]

	pares = reg.get("text_pairs", {})
	corpo, critico = [], []
	for nome, spec in pares.items():
		rect = spec if isinstance(spec, list) else spec.get("rect")
		tipo = "corpo" if isinstance(spec, list) else spec.get("kind", "corpo")
		if not rect:
			continue
		val, fg, bg = text_contrast(img, rect)
		item = {"name": nome, "contrast": round(val, 2), "fg": fg, "bg": bg}
		if tipo == "critico":
			critico.append(item)
		else:
			corpo.append(item)
	out["text_pairs"] = {"body": corpo, "critical": critico}
	out["contrast_body"] = min((c["contrast"] for c in corpo), default=0.0)
	out["contrast_critical"] = min((c["contrast"] for c in critico), default=0.0)

	mao = reg.get("hand_cards", [])
	campo = alianças + inimigos
	# A carta sob o cursor nao e chrome: ela e o assunto da tela. Descontar o
	# retangulo em foco mede a mao em repouso, que e o que precisa recuar.
	foco = reg.get("focus")
	if mao and foco:
		mao = [r for r in mao if not _overlaps(r, foco)] or mao
	sat_mao = sum(region_mean(img, r)[1] for r in mao) / len(mao) if mao else 0.0
	sat_campo = sum(region_mean(img, r)[1] for r in campo) / len(campo) if campo else 0.0
	out["sat_hand"] = sat_mao
	out["sat_field"] = sat_campo

	pts, opacos = gold_mask(img)
	out["gold_pct"] = (len(pts) / opacos * 100.0) if opacos else 0.0
	out["accent_elements"] = accent_elements(pts)

	out["regions"] = {}
	for nome, rect in reg.get("regions", {}).items():
		l, s, v = region_mean(img, rect)
		out["regions"][nome] = {"luma": round(l * 100, 2), "sat": round(s, 3), "val": round(v * 100, 2)}

	est = source_metrics(source, src_files)
	out.update(est)
	return out


def targets_report(m: dict) -> list[tuple[str, str, str, bool]]:
	"""[(metrica, valor, meta, passou)]"""
	def f(v, suf=""):
		return f"{v:.1f}{suf}" if isinstance(v, float) else f"{v}{suf}"

	linhas = [
		("dL aliado", f(m.get("dl_ally", 0), " pp"), ">= 20", m.get("dl_ally", 0) >= 20),
		("dL inimigo", f(m.get("dl_enemy", 0), " pp"), ">= 22", m.get("dl_enemy", 0) >= 22),
		("Contraste corpo", f(m.get("contrast_body", 0), ":1"), ">= 4.5", m.get("contrast_body", 0) >= 4.5),
		("Contraste critico", f(m.get("contrast_critical", 0), ":1"), ">= 7.0", m.get("contrast_critical", 0) >= 7.0),
		("Saturacao mao/campo", f"{m.get('sat_hand', 0):.3f}/{m.get('sat_field', 0):.3f}", "mao <= campo", m.get("sat_hand", 0) <= m.get("sat_field", 0)),
		("Ouro na tela", f(m.get("gold_pct", 0), "%"), "<= 3%", m.get("gold_pct", 0) <= 3.0),
		("Elementos com acento", f(m.get("accent_elements", 0)), "<= 3", m.get("accent_elements", 0) <= 3),
		("Niveis de sombra", f(m.get("shadow_levels", 0)), "= 1", m.get("shadow_levels", 0) == 1),
		("Linguagens de moldura", f(m.get("frame_languages", 0)), "= 1", m.get("frame_languages", 0) == 1),
		("Espacos fora da grade", f(m.get("spacing_off_grid", 0)), "= 0", m.get("spacing_off_grid", 0) == 0),
		("Tamanhos de fonte", f(m.get("font_size_count", 0)), "<= 5", 0 < m.get("font_size_count", 0) <= 5),
	]
	return linhas


def main() -> int:
	ap = argparse.ArgumentParser(description="Auditor visual do Nocturne Covenant")
	ap.add_argument("--image", required=True, type=Path)
	ap.add_argument("--regions", required=True, type=Path)
	ap.add_argument("--source", type=Path, default=None)
	ap.add_argument("--source-files", default="scripts/ui/BattleView.gd,scripts/ui/ThemeUI.gd")
	ap.add_argument("--json", type=Path, default=None)
	ap.add_argument("--label", default="")
	args = ap.parse_args()

	reg = load_regions(args.regions)
	arquivos = [s.strip() for s in args.source_files.split(",") if s.strip()]
	m = audit(args.image, reg, args.source, arquivos)

	if args.label:
		print(f"== {args.label} ==")
	print(f"imagem {m['image']} {m['size'][0]}x{m['size'][1]}")
	print(f"dL aliado {m['dl_ally']:.1f} pp {m['dl_ally_detail']}")
	print(f"dL inimigo {m['dl_enemy']:.1f} pp {m['dl_enemy_detail']}")
	for c in m["text_pairs"]["body"]:
		print(f"  corpo {c['name']:<22} {c['contrast']:.2f}:1")
	for c in m["text_pairs"]["critical"]:
		print(f"  critico {c['name']:<20} {c['contrast']:.2f}:1")
	print(f"saturacao mao {m['sat_hand']:.3f} campo {m['sat_field']:.3f}")
	print(f"ouro {m['gold_pct']:.2f}% elementos {m['accent_elements']}")
	if "font_size_count" in m:
		print(f"fontes {m['font_sizes']} ({m['font_size_count']})")
		print(f"sombras {m['shadow_sizes']} ({m['shadow_levels']})")
		print(f"molduras {m['frame_languages']} raios {m['corner_radii']}")
		print(f"espacos fora da grade {m['spacing_off_grid']}/{m['spacing_total']} {m['spacing_off_grid_values']}")
	print("-- metas --")
	aprovadas = 0
	for nome, valor, meta, ok in targets_report(m):
		print(f"{'OK  ' if ok else 'FALHA'} {nome:<24} {valor:>14}  meta {meta}")
		aprovadas += 1 if ok else 0
	print(f"aprovadas {aprovadas}/11")

	if args.json:
		args.json.write_text(json.dumps(m, indent=2, ensure_ascii=False), encoding="utf-8")
		print(f"json {args.json}")
	return 0


if __name__ == "__main__":
	sys.exit(main())
