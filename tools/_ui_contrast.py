#!/usr/bin/env python3
# Ajustes de contraste e orcamento de acento no HUD de batalha.
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")

pairs = [
	# fio da bandeja: neutro
	("hand_area.draw_line(Vector2(0, 0.5), Vector2(sz.x, 0.5), UITokens.with_alpha(UITokens.ACCENT, 0.35), 1.0)",
	 "hand_area.draw_line(Vector2(0, 0.5), Vector2(sz.x, 0.5), UITokens.with_alpha(UITokens.TEXT_3, 0.25), 1.0)"),
	# CTA: moldura de ouro, texto near-white (legivel e sem duplicar acento)
	("func _style_end_turn_btn(btn: Button) -> void:\n\tThemeUI.role_button(btn, true)",
	 "func _style_end_turn_btn(btn: Button) -> void:\n"
	 "\tThemeUI.role_button(btn, true)\n"
	 "\t# O ouro fica na moldura; o texto volta para o branco quente do sistema.\n"
	 "\tbtn.add_theme_color_override(\"font_color\", UITokens.TEXT)\n"
	 "\tbtn.add_theme_color_override(\"font_hover_color\", UITokens.TEXT)\n"
	 "\tbtn.add_theme_color_override(\"font_pressed_color\", UITokens.TEXT)"),
	# valor de custo: dado critico em branco
	('ThemeUI.apply_label(cost_lbl, "num_critical", UITokens.ARCANE if can_play else UITokens.TEXT_2)',
	 'ThemeUI.apply_label(cost_lbl, "num_critical", UITokens.TEXT if can_play else UITokens.TEXT_2)'),
	# valor de PA: dado critico em branco
	('ThemeUI.apply_label(ap_center_lbl, "num_critical", UITokens.ARCANE)',
	 'ThemeUI.apply_label(ap_center_lbl, "num_critical", UITokens.TEXT)'),
	# titulo de epifania: sem ouro (o ✦ ja marca o tipo)
	('title_lbl.add_theme_color_override("font_color", UITokens.ACCENT if is_epi else (Color.WHITE if can_play else UITokens.TEXT_2))',
	 'title_lbl.add_theme_color_override("font_color", Color.WHITE if can_play else UITokens.TEXT_2)'),
	# mao mais dessaturada: campo fica com a cor
	("var desat := ThemeUI.desat_material(0.2)", "var desat := ThemeUI.desat_material(0.45)"),
	('desat.set_shader_parameter("amount", 0.0 if is_hov else 0.2)',
	 'desat.set_shader_parameter("amount", 0.0 if is_hov else 0.45)'),
	# relato de dano/estresse: texto de leitura, nao acento
	('name_lbl.add_theme_color_override("font_color", UITokens.ACCENT if is_epi else Color.WHITE)',
	 'name_lbl.add_theme_color_override("font_color", Color.WHITE)'),
]

for old, new in pairs:
	if old not in s:
		print("FALTA:", old[:70])
		continue
	s = s.replace(old, new, 1)
	print("ok", old[:56])

p.write_text(s, encoding="utf-8")

# card mais escuro que o palco: a arte acesa e que separa as unidades
u = Path("scripts/ui/UITokens.gd")
t = u.read_text(encoding="utf-8")
t = t.replace('static var PLANE_CARD := Color("#241F29")', 'static var PLANE_CARD := Color("#1B1820")')
u.write_text(t, encoding="utf-8")
print("PLANE_CARD escurecido")
