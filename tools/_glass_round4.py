#!/usr/bin/env python3
# Quarta passada: veu em gradiente no rail das Supremas. O topo (cabecalho + EP)
# precisa de fundo escuro para o texto; as linhas ja sao chips e dispensam placa.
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
	"""	# Veu leve no rail: sem ele o cabecalho e o EP sumiam contra a torre.
	var le_st := ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_CHROME, 0.70),
		UITokens.with_alpha(UITokens.TEXT_3, 0.22))
	left_ego_root.add_theme_stylebox_override("panel", le_st)""",
	"""	# Rail sem placa: o veu em gradiente cobre so o topo (cabecalho + EP), onde
	# sem fundo o texto sumia contra a torre do castelo.
	var le_st := ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_CHROME, 0.0),
		UITokens.with_alpha(UITokens.TEXT_3, 0.22))
	left_ego_root.add_theme_stylebox_override("panel", le_st)

	var rail_fade := TextureRect.new()
	rail_fade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	rail_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rail_fade.stretch_mode = TextureRect.STRETCH_SCALE
	rail_fade.texture = ThemeUI.vertical_fade(
		UITokens.with_alpha(UITokens.PLANE_CHROME, 0.92),
		UITokens.with_alpha(UITokens.PLANE_CHROME, 0.0))
	rail_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_ego_root.add_child(rail_fade)""",
	"veu em gradiente no rail",
)

b.write_text(s, encoding="utf-8")
