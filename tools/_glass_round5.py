#!/usr/bin/env python3
# Quinta passada: o veu em gradiente virou faixa visivel cortando a segunda
# linha. Cabecalho + EP vao para um chip proprio e o rail fica limpo.
from pathlib import Path

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")

old = """	var rail_fade := TextureRect.new()
	rail_fade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	rail_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rail_fade.stretch_mode = TextureRect.STRETCH_SCALE
	rail_fade.texture = ThemeUI.vertical_fade(
		UITokens.with_alpha(UITokens.PLANE_CHROME, 0.92),
		UITokens.with_alpha(UITokens.PLANE_CHROME, 0.0))
	rail_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_ego_root.add_child(rail_fade)
	mid_hb.add_child(left_ego_root)"""

new = """	mid_hb.add_child(left_ego_root)"""

if old in s:
	s = s.replace(old, new, 1)
	print("veu em gradiente removido")
else:
	print("FALTA bloco do veu")

old_head = """	var ego_hdr := Label.new()
	ego_hdr.text = "SUPREMAS"
	ego_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.apply_label(ego_hdr, "meta", UITokens.TEXT_2)
	ego_vb.add_child(ego_hdr)

	var ego_rule := ColorRect.new()
	ego_rule.custom_minimum_size = Vector2(0, 1)
	ego_rule.color = UITokens.with_alpha(UITokens.TEXT_3, 0.25)
	ego_vb.add_child(ego_rule)

	# EP em linha: numero grande + pips ao lado. Sem coluna de 32 px, o rail
	# devolve largura ao campo e o custo das Supremas fica na mesma altura.
	var ep_row := HBoxContainer.new()
	ep_row.add_theme_constant_override("separation", 8)
	ego_vb.add_child(ep_row)"""

new_head = """	# Cabecalho em chip proprio: o rail nao tem placa, mas este bloco precisa de
	# fundo para o texto nao brigar com a torre do castelo.
	var ego_head := PanelContainer.new()
	ego_head.add_theme_stylebox_override("panel", ThemeUI.role_chip())
	ego_vb.add_child(ego_head)

	var head_vb := VBoxContainer.new()
	head_vb.add_theme_constant_override("separation", 4)
	ego_head.add_child(head_vb)

	var ego_hdr := Label.new()
	ego_hdr.text = "SUPREMAS"
	ego_hdr.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.apply_label(ego_hdr, "meta", UITokens.TEXT_2)
	head_vb.add_child(ego_hdr)

	var ego_rule := ColorRect.new()
	ego_rule.custom_minimum_size = Vector2(0, 1)
	ego_rule.color = UITokens.with_alpha(UITokens.TEXT_3, 0.25)
	head_vb.add_child(ego_rule)

	# EP em linha: numero grande + pips ao lado. Sem coluna de 32 px, o rail
	# devolve largura ao campo e o custo das Supremas fica na mesma altura.
	var ep_row := HBoxContainer.new()
	ep_row.add_theme_constant_override("separation", 8)
	head_vb.add_child(ep_row)"""

if old_head in s:
	s = s.replace(old_head, new_head, 1)
	print("cabecalho em chip")
else:
	print("FALTA bloco do cabecalho")

b.write_text(s, encoding="utf-8")
