#!/usr/bin/env python3
# Passada minimalista: os paineis do topo perdem a caixa (ficam so texto e barra
# sobre um veu fraco), os botoes 2X/Guia ficam sem moldura e o cabecalho das
# Supremas perde o chip.
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")


def swap(old: str, new: str, tag: str) -> None:
	global s
	if old in s:
		s = s.replace(old, new, 1)
		print("ok", tag)
	else:
		print("FALTA", tag)


swap(
	"""	hp_cluster.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_CHROME, 0.62)))""",
	"""	# Veu fraco no lugar da caixa: o topo do HUD passa a flutuar sobre o cenario.
	hp_cluster.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.34), Color(0, 0, 0, 0)))""",
	"comitiva sem caixa",
)

swap(
	"""	syn_panel.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_CHROME, 0.62)))""",
	"""	syn_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.28), Color(0, 0, 0, 0)))""",
	"turno sem caixa",
)

# Botoes do topo: sem placa, so o rotulo. O hover acende o texto.
style_flat = '''	ThemeUI.role_button(speed_btn, false)'''
style_flat_new = '''	# Sem placa: o botao e o rotulo. O hover acende o texto, nao um retangulo.
	speed_btn.flat = true
	speed_btn.add_theme_color_override("font_color", UITokens.TEXT_2)
	speed_btn.add_theme_color_override("font_hover_color", UITokens.TEXT)
	speed_btn.add_theme_color_override("font_pressed_color", UITokens.TEXT)'''

swap(style_flat, style_flat_new, "botao 2X sem placa")

swap(
	'''	ThemeUI.role_button(help_btn, false)''',
	'''	help_btn.flat = true
	help_btn.add_theme_color_override("font_color", UITokens.TEXT_2)
	help_btn.add_theme_color_override("font_hover_color", UITokens.TEXT)
	help_btn.add_theme_color_override("font_pressed_color", UITokens.TEXT)''',
	"botao Guia sem placa",
)

# Cabecalho das Supremas: sai o chip, fica o rotulo e o EP direto no rail.
old_head = '''	# Cabecalho em chip proprio: o rail nao tem placa, mas este bloco precisa de
	# fundo para o texto nao brigar com a torre do castelo.
	var ego_head := PanelContainer.new()
	ego_head.add_theme_stylebox_override("panel", ThemeUI.role_chip())
	ego_vb.add_child(ego_head)

	var head_vb := VBoxContainer.new()
	head_vb.add_theme_constant_override("separation", 4)
	ego_head.add_child(head_vb)
'''
new_head = '''	var head_vb := VBoxContainer.new()
	head_vb.add_theme_constant_override("separation", 4)
	ego_vb.add_child(head_vb)
'''

swap(old_head, new_head, "cabecalho das Supremas sem chip")

p.write_text(s, encoding="utf-8")
