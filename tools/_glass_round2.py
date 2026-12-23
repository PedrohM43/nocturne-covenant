#!/usr/bin/env python3
# Segunda passada do vidro: o rail das Supremas e as linhas delas e que faziam
# a capa preta; o painel externo sobrinho nao mudava nada porque as linhas
# cobriam tudo.
from pathlib import Path

t = Path("scripts/ui/ThemeUI.gd")
ts = t.read_text(encoding="utf-8")

old_sup = """	if suprema:
		return make_panel_style(UITokens.PLANE_CHROME, Color(UITokens.TEXT_3.r, UITokens.TEXT_3.g, UITokens.TEXT_3.b, 0.30), UITokens.RADIUS, UITokens.BORDER)"""
new_sup = """	if suprema:
		# Suprema e chip solto sobre o cenario, nao caixa de carvao.
		return make_panel_style(
			UITokens.with_alpha(UITokens.PLANE_CHROME, 0.62),
			Color(UITokens.TEXT_3.r, UITokens.TEXT_3.g, UITokens.TEXT_3.b, 0.30),
			UITokens.RADIUS, UITokens.BORDER)"""

if old_sup in ts:
	ts = ts.replace(old_sup, new_sup, 1)
	t.write_text(ts, encoding="utf-8")
	print("linhas de Suprema translucidas")
else:
	print("FALTA role_card suprema")

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")


def swap(old: str, new: str, tag: str) -> None:
	global s
	if old not in s:
		print(f"FALTA {tag}")
		return
	s = s.replace(old, new, 1)
	print(f"ok {tag}")


swap(
	"""	var le_st := ThemeUI.make_panel_style(UITokens.PLANE_CHROME, UITokens.with_alpha(UITokens.TEXT_3, 0.35))
	left_ego_root.add_theme_stylebox_override("panel", le_st)
	ThemeUI.frost_panel(left_ego_root, 0.80, 2.6)""",
	"""	# O rail nao tem mais fundo proprio: o cenario passa entre os chips.
	var le_st := ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_CHROME, 0.0),
		UITokens.with_alpha(UITokens.TEXT_3, 0.22))
	left_ego_root.add_theme_stylebox_override("panel", le_st)""",
	"rail sem fundo",
)

swap(
	"""	ThemeUI.frost_panel(tray_bg, 0.60, 3.0)""",
	"""	ThemeUI.frost_panel(tray_bg, 0.45, 3.2)""",
	"bandeja mais clara",
)

b.write_text(s, encoding="utf-8")
