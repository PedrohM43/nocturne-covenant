#!/usr/bin/env python3
# Normalizador unico da camada visual: roda sobre BattleView e RunScene.
# Faz o que e mecanico (degrau de fonte, uma sombra, um raio, grade de 4 px,
# literal de cor -> token) para que o ajuste fino fique na mao.
from __future__ import annotations

import colorsys
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
FILES = [
	"scripts/ui/BattleView.gd",
	"scripts/ui/RunScene.gd",
]

STEPS = [(12, "FONT_META"), (15, "FONT_BODY"), (20, "FONT_UNIT"), (999, "FONT_TITLE")]

COLOR_RE = re.compile(
	r"Color\(\s*(-?\d*\.?\d+)\s*,\s*(-?\d*\.?\d+)\s*,\s*(-?\d*\.?\d+)\s*"
	r"(?:,\s*([^(),]+(?:\([^()]*\))?[^(),]*)\s*)?\)"
)
DERIVED_RE = re.compile(r"Color\(([\w.]+)\.r, \1\.g, \1\.b, ([^()]+(?:\([^()]*\))?)\)")
WHITE_RE = re.compile(r"Color\(1(?:\.0)?, 1(?:\.0)?, 1(?:\.0)?, ([^()]+(?:\([^()]*\))?)\)")


def step_name(n: int) -> str:
	for limit, name in STEPS:
		if n <= limit:
			return f"UITokens.{name}"
	return "UITokens.FONT_TITLE"


def split_args(text: str) -> list[str]:
	out, depth, cur = [], 0, ""
	for ch in text:
		if ch in "([{":
			depth += 1
		elif ch in ")]}":
			depth -= 1
		if ch == "," and depth == 0:
			out.append(cur)
			cur = ""
			continue
		cur += ch
	if cur.strip():
		out.append(cur)
	return [a.strip() for a in out]


def rewrite_calls(src: str, name: str, fn) -> str:
	out = ""
	i = 0
	needle = name + "("
	while True:
		j = src.find(needle, i)
		if j < 0:
			out += src[i:]
			break
		out += src[i:j]
		k = j + len(needle)
		depth = 1
		while k < len(src) and depth > 0:
			if src[k] == "(":
				depth += 1
			elif src[k] == ")":
				depth -= 1
			k += 1
		args = split_args(src[j + len(needle):k - 1])
		out += fn(args)
		i = k
	return out


def snap(value: float) -> int:
	if abs(value) < 0.5:
		return 0
	mag = max(4, int(round(abs(value) / 4.0)) * 4)
	return mag if value > 0 else -mag


def color_token(r: float, g: float, b: float) -> str:
	h, s, v = colorsys.rgb_to_hsv(r, g, b)
	deg = h * 360.0
	# Preto e quase-preto primeiro: matiz nao significa nada com valor perto de zero,
	# e um azul de 3% virava "recurso arcano" por engano.
	if v < 0.12:
		return "UITokens.PLANE_VOID"
	if v < 0.20 and s < 0.45:
		return "UITokens.PLANE_CHROME"
	if s < 0.14 and v >= 0.80:
		return "UITokens.TEXT"
	if s < 0.22 and v < 0.60:
		return "UITokens.TEXT_3"
	if deg < 18.0 or deg >= 345.0:
		return "UITokens.HP_ENEMY"
	if deg < 45.0:
		return "UITokens.ACCENT"
	if deg < 70.0:
		return "UITokens.ACCENT_LIGHT"
	if deg < 165.0:
		return "UITokens.HP_ALLY"
	if deg < 265.0:
		return "UITokens.ARCANE"
	if deg < 330.0:
		return "UITokens.STATUS_CORROSION"
	return "UITokens.HP_ENEMY"


def replace_colors(src: str) -> str:
	def sub(m: re.Match) -> str:
		token = color_token(float(m.group(1)), float(m.group(2)), float(m.group(3)))
		a = m.group(4)
		if a is None:
			return token
		return f"UITokens.with_alpha({token}, {a.strip()})"

	src = COLOR_RE.sub(sub, src)
	src = DERIVED_RE.sub(lambda m: f"UITokens.with_alpha({m.group(1)}, {m.group(2).strip()})", src)
	src = WHITE_RE.sub(lambda m: f"UITokens.with_alpha(Color.WHITE, {m.group(1).strip()})", src)
	# Tinta derivada que existe so como formula: mora no token, nao na cena.
	src = re.sub(
		r"Color\(1\.0 \+ (\w+) \* 0\.12, 1\.0 \+ \1 \* 0\.11, 1\.0 \+ \1 \* 0\.14, 1\.0\)",
		r"UITokens.glow_tint(\1)",
		src,
	)
	src = re.sub(
		r"Color\(0\.86 \+ (\w+)\.r \* 0\.14, 0\.88 \+ \1\.g \* 0\.12, 0\.95, (\w+)\)",
		r"UITokens.effect_tint(\1, \2)",
		src,
	)
	return src


def process(path: Path) -> None:
	src = path.read_text(encoding="utf-8")
	orig = src

	def font_args(args: list[str]) -> str:
		if len(args) >= 2 and args[1].isdigit():
			args[1] = step_name(int(args[1]))
		return "add_theme_font_size_override(" + ", ".join(args) + ")"

	src = rewrite_calls(src, "add_theme_font_size_override", font_args)

	for call in ("ThemeUI.header", "ThemeUI.apply_title_face"):
		def hdr(args: list[str], _c=call) -> str:
			if len(args) >= 2 and re.fullmatch(r"\d+", args[1]):
				args[1] = step_name(int(args[1]))
			return _c + "(" + ", ".join(args) + ")"
		src = rewrite_calls(src, call, hdr)

	def panel_args(args: list[str]) -> str:
		if len(args) > 2:
			args = args[:2]
		return "ThemeUI.make_panel_style(" + ", ".join(args) + ")"

	src = rewrite_calls(src, "ThemeUI.make_panel_style", panel_args)

	src = re.sub(r"set_corner_radius_all\(\s*\d+\s*\)", "set_corner_radius_all(UITokens.RADIUS)", src)
	src = re.sub(r"shadow_size\s*=\s*\d+", "shadow_size = UITokens.SHADOW_SIZE", src)
	src = re.sub(r"shadow_color\s*=\s*Color\([^)]*\)", "shadow_color = UITokens.SHADOW_COLOR", src)

	def snap_assign(m: re.Match) -> str:
		return f"{m.group(1)}{m.group(2)}{snap(float(m.group(3)))}"

	src = re.sub(
		r"((?:offset_(?:left|right|top|bottom)|content_margin_(?:left|right|top|bottom)|separation))\s*(=|\+=|-=)\s*(-?\d+)",
		snap_assign,
		src,
	)
	src = re.sub(
		r"((?:offset_(?:left|right|top|bottom)|separation))\",\s*(-?\d+)",
		lambda m: f'{m.group(1)}", {snap(float(m.group(2)))}',
		src,
	)

	alias = {
		"ThemeUI.COL_GOLD": "UITokens.ACCENT",
		"ThemeUI.COL_CYAN": "UITokens.ARCANE",
		"ThemeUI.COL_MUTED": "UITokens.TEXT_2",
		"ThemeUI.COL_TEXT": "UITokens.TEXT",
		"ThemeUI.COL_ACCENT": "UITokens.HP_ENEMY",
		"ThemeUI.COL_PANEL_DARK": "UITokens.PLANE_CHROME",
		"ThemeUI.COL_PANEL": "UITokens.PLANE_CHROME",
		"ThemeUI.COL_BG": "UITokens.PLANE_VOID",
	}
	for k, v in alias.items():
		src = src.replace(k, v)

	src = replace_colors(src)

	if src != orig:
		path.write_text(src, encoding="utf-8")
		print(f"reescrito {path.name}")
	else:
		print(f"sem mudanca {path.name}")


if __name__ == "__main__":
	for rel in FILES:
		p = ROOT / rel
		if not p.exists():
			print("faltando", rel)
			sys.exit(1)
		process(p)
