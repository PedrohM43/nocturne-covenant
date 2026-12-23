#!/usr/bin/env python3
# Um veu unico no topo no lugar de caixas: 176 px de gradiente escuro seguram a
# leitura do HUD sobre o castelo sem desenhar retangulos.
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")

anchor = '''	# Palco: poca de luz macia atras das unidades, sem retangulo chapado. O'''

veil = '''	# Veu do topo: o HUD fica sobre um gradiente unico, nao sobre caixas.
	var top_veil := TextureRect.new()
	top_veil.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	top_veil.offset_bottom = 176
	top_veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_veil.stretch_mode = TextureRect.STRETCH_SCALE
	top_veil.texture = ThemeUI.vertical_fade(
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.82),
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.0))
	top_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_veil)

'''

if anchor in s and "top_veil" not in s:
	s = s.replace(anchor, veil + anchor, 1)
	print("veu do topo")
else:
	print("FALTA ancora do palco")

pairs = [
	(
		'''	hp_cluster.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.34), Color(0, 0, 0, 0)))''',
		'''	hp_cluster.add_theme_stylebox_override("panel", StyleBoxEmpty.new())''',
	),
	(
		'''	syn_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.28), Color(0, 0, 0, 0)))''',
		'''	syn_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())''',
	),
]

for old, new in pairs:
	if old in s:
		s = s.replace(old, new, 1)
		print("ok painel limpo")
	else:
		print("FALTA painel")

p.write_text(s, encoding="utf-8")
