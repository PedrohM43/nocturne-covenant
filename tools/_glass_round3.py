#!/usr/bin/env python3
# Terceira passada: o rail volta a ter um veu proprio (o cabecalho e o EP
# sumiam contra a torre do castelo) e os paineis laterais do rodape clareiam.
from pathlib import Path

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
	"""	# O rail nao tem mais fundo proprio: o cenario passa entre os chips.
	var le_st := ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_CHROME, 0.0),
		UITokens.with_alpha(UITokens.TEXT_3, 0.22))""",
	"""	# Veu leve no rail: sem ele o cabecalho e o EP sumiam contra a torre.
	var le_st := ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_CHROME, 0.70),
		UITokens.with_alpha(UITokens.TEXT_3, 0.22))""",
	"rail com veu",
)

swap(
	"""	left_bot.add_theme_stylebox_override("panel", ThemeUI.role_panel())
	ThemeUI.frost_panel(left_bot, 0.78, 2.6)""",
	"""	left_bot.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_CHROME, 0.55)))""",
	"PA translucido",
)

swap(
	"""	right_bot.add_theme_stylebox_override("panel", ThemeUI.role_panel())
	ThemeUI.frost_panel(right_bot, 0.74, 2.6)""",
	"""	right_bot.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_CHROME, 0.55)))""",
	"encerrar translucido",
)

b.write_text(s, encoding="utf-8")
