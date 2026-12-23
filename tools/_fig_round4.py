#!/usr/bin/env python3
# O PanelContainer esticava os filhos diretos (a cama e o VBox) para o card
# inteiro — era isso que desenhava o retangulo escuro sobre o busto. A unidade
# passa a ser um Control: a cama fica ancorada no rodape e o VBox ocupa o resto.
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")

old_card = '''		var hcard := PanelContainer.new()
		hcard.custom_minimum_size = Vector2(150, 276)
		hcard.size_flags_vertical = Control.SIZE_SHRINK_END
		hcard.pivot_offset = Vector2(75, 138)
		hcard.clip_contents = true
		_style_hero_panel(hcard, ch["accent"], false)
		heroes_row.add_child(hcard)'''

new_card = '''		var hcard := Control.new()
		hcard.custom_minimum_size = Vector2(150, 288)
		hcard.size_flags_vertical = Control.SIZE_SHRINK_END
		hcard.pivot_offset = Vector2(75, 144)
		hcard.clip_contents = true
		hcard.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heroes_row.add_child(hcard)'''

if old_card in s:
	s = s.replace(old_card, new_card, 1)
	print("card virou Control")
else:
	print("FALTA bloco do card")

old_vb = '''		var hvb := VBoxContainer.new()
		hvb.add_theme_constant_override("separation", 4)
		hcard.add_child(hvb)'''

new_vb = '''		var hvb := VBoxContainer.new()
		hvb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		hvb.add_theme_constant_override("separation", 4)
		hvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hcard.add_child(hvb)'''

if old_vb in s:
	s = s.replace(old_vb, new_vb, 1)
	print("VBox ancorado")
else:
	print("FALTA VBox")

# Busto e um retrato de meio corpo: sombra de piso embaixo dele fica errada.
import re

start = s.find("\t\t# Sombra de contato no piso: e ela (nao a carta) que assenta a figura.")
end = s.find("\t\tport_wrap.add_child(contact)", start)
if start > 0 and end > start:
	end += len("\t\tport_wrap.add_child(contact)\n")
	s = s[:start] + s[end:]
	print("sombra de contato removida")
else:
	print("FALTA bloco da sombra")

old_style = '''func _style_hero_panel(panel: PanelContainer, _accent: Color, broken: bool) -> void:
	if panel == null:
		return
	# Sem carta: o painel existe so como caixa de layout. Nenhum fundo, nenhum
	# fio. Colapso se le no nome vermelho e na barra cheia, nao numa moldura.
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())'''

new_style = '''func _style_hero_panel(panel: Control, _accent: Color, _broken: bool) -> void:
	if panel == null:
		return
	# Sem carta: nao ha o que estilizar. O colapso se le no nome vermelho e na
	# barra cheia, nao numa moldura. A funcao fica para o refresh nao divergir.
	panel.clip_contents = true'''

if old_style in s:
	s = s.replace(old_style, new_style, 1)
	print("estilo do heroi neutro")
else:
	print("FALTA estilo do heroi")

old_cast = '\t\t_style_hero_panel(hb["panel"] as PanelContainer, border_col, bd)'
new_cast = '\t\t_style_hero_panel(hb["panel"] as Control, border_col, bd)'

if old_cast in s:
	s = s.replace(old_cast, new_cast, 1)
	print("refresh do heroi ajustado")
else:
	print("FALTA cast do refresh")

p.write_text(s, encoding="utf-8")
