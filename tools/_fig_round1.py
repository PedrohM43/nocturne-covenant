#!/usr/bin/env python3
# Personagens como figuras soltas no palco (mesma lingua do inimigo): sem carta,
# sem veu, sem rim. Busto maior, base de contato no piso e uma fita fina embaixo
# com nome, pips, barra de estresse e o numero.
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")

start_marker = "\thero_boxes.clear()\n\tfor cid in GameState.selected_squad:"
end_marker = "\t\t})\n\n\t# Inimigos no Campo Direito"

start = s.find(start_marker)
end = s.find(end_marker)
if start < 0 or end < 0 or end <= start:
	raise SystemExit("FALTA bloco dos herois")

block = '''	hero_boxes.clear()
	for cid in GameState.selected_squad:
		var ch := TownDB.get_character(String(cid))
		# Figura solta no palco: o card deixa de existir. O que separa a unidade
		# do cenario e a sombra de contato no piso e a fita de texto, nao um
		# retangulo escuro.
		var hcard := PanelContainer.new()
		hcard.custom_minimum_size = Vector2(150, 276)
		hcard.size_flags_vertical = Control.SIZE_SHRINK_END
		hcard.pivot_offset = Vector2(75, 138)
		hcard.clip_contents = true
		_style_hero_panel(hcard, ch["accent"], false)
		heroes_row.add_child(hcard)

		var bed := TextureRect.new()
		bed.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		bed.offset_top = -52
		bed.offset_bottom = 0
		bed.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bed.stretch_mode = TextureRect.STRETCH_SCALE
		bed.texture = ThemeUI.vertical_fade(
			UITokens.with_alpha(UITokens.PLANE_VOID, 0.0),
			UITokens.with_alpha(UITokens.PLANE_VOID, 0.58))
		bed.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hcard.add_child(bed)

		var hvb := VBoxContainer.new()
		hvb.add_theme_constant_override("separation", 2)
		hcard.add_child(hvb)

		var port_wrap := Control.new()
		port_wrap.custom_minimum_size = Vector2(0, 212)
		port_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
		port_wrap.clip_contents = true
		port_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hvb.add_child(port_wrap)

		var port := TextureRect.new()
		# Sem moldura a figura ocupa a largura toda: o busto emoldurado em 20 px
		# existia para caber dentro da carta.
		port.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		port.offset_top = 4
		port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		port.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var idle_frames := ThemeUI.sheet_frames("res://assets/anim/heroes/%s_idle.webp" % String(cid), 4)
		port.texture = idle_frames[0] if not idle_frames.is_empty() else ThemeUI.load_tex_safe(ch["portrait"])
		var key_shader := ThemeUI.load_shader_safe("res://assets/fx/luma_key.gdshader")
		if key_shader != null:
			var kmat := ShaderMaterial.new()
			kmat.shader = key_shader
			port.material = kmat
		port_wrap.add_child(port)

		# Postura de ataque: recorte do topo da arte 3:4 para o painel quadrado
		# nao decapitar o personagem quando ele entra em destaque.
		var port_atk := TextureRect.new()
		port_atk.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		port_atk.offset_top = 4
		port_atk.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		port_atk.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		var atk_tex := ThemeUI.load_tex_safe("res://assets/portraits/%s_attack.webp" % String(cid))
		if atk_tex != null:
			var atlas := AtlasTexture.new()
			atlas.atlas = atk_tex
			var aw := atk_tex.get_width()
			atlas.region = Rect2(0, 0, aw, mini(int(round(aw * 0.94)), atk_tex.get_height()))
			port_atk.texture = atlas
		port_atk.modulate = UITokens.with_alpha(UITokens.TEXT, 0.0)
		port_atk.mouse_filter = Control.MOUSE_FILTER_IGNORE
		port_wrap.add_child(port_atk)

		# Sombra de contato no piso: e ela (nao a carta) que assenta a figura.
		var contact := ThemeUI.contact_shadow(104, 16)
		contact.set_anchors_preset(PRESET_CENTER_BOTTOM)
		contact.offset_left = -52
		contact.offset_right = 52
		contact.offset_top = -20
		contact.offset_bottom = -4
		contact.mouse_filter = Control.MOUSE_FILTER_IGNORE
		port_wrap.add_child(contact)

		var nlbl := Label.new()
		nlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ThemeUI.apply_label(nlbl, "unit_name")
		hvb.add_child(nlbl)

		var pips_lbl := Label.new()
		pips_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ThemeUI.apply_label(pips_lbl, "meta", UITokens.TEXT_3)
		hvb.add_child(pips_lbl)

		# Barra fina: 4 px, sem trilho pesado. O numero ao lado ja diz o valor.
		var sbar := ProgressBar.new()
		sbar.custom_minimum_size = Vector2(0, 4)
		sbar.max_value = 100
		sbar.show_percentage = false
		var sfill := StyleBoxFlat.new()
		sfill.bg_color = UITokens.HP_ENEMY
		sfill.set_corner_radius_all(2)
		var sbg := StyleBoxFlat.new()
		sbg.bg_color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.45)
		sbg.set_corner_radius_all(2)
		sbar.add_theme_stylebox_override("fill", sfill)
		sbar.add_theme_stylebox_override("background", sbg)
		hvb.add_child(sbar)

		var slbl := Label.new()
		slbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ThemeUI.apply_label(slbl, "meta", UITokens.TEXT_2)
		hvb.add_child(slbl)

		hero_boxes.append({
			"cid": String(cid),
			"panel": hcard,
			"port": port,
			"port_atk": port_atk,
			"rim": null,
			"name_lbl": nlbl,
			"pips_lbl": pips_lbl,
			"bar": sbar,
			"lbl": slbl,
			"accent": ch["accent"],
			"base_y": 0.0,
			"dash_x": 0.0,
			"glow": 0.0,
			"idle_frames": idle_frames,
			"idle_idx": 0,
			"idle_t": 0.0,
			"idle_on": false
		})
'''

s = s[:start] + block + s[end + len("\t\t})\n") :]
p.write_text(s, encoding="utf-8")
print("herois como figuras soltas")
