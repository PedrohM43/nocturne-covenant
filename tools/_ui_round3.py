#!/usr/bin/env python3
# Rodada 3: busto em moldura (o card escuro domina a area), numero critico em
# FONT_UNIT e palco um degrau acima. Mais o auditor passa a ler os tokens
# (fonte/sombra/moldura) em vez de literais, que nao existem mais.
from pathlib import Path

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")

old_port = """		var port := TextureRect.new()
		port.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		# A folha do idle e 512 px reduzida a ~140: sem mipmap o retrato serrilha.
		port.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS"""
new_port = """		var port := TextureRect.new()
		# Busto emoldurado: a arte ocupa ~60% da largura e o card escuro fica
		# com a maior area, que e o que separa a unidade do palco.
		port.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		port.offset_left = 18
		port.offset_right = -18
		port.offset_top = 6
		port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		# A folha do idle e 512 px reduzida a ~140: sem mipmap o retrato serrilha.
		port.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS"""
if old_port not in s:
	print("FALTA port")
else:
	s = s.replace(old_port, new_port, 1)
	print("busto emoldurado")

b.write_text(s, encoding="utf-8")

t = Path("scripts/ui/ThemeUI.gd")
tt = t.read_text(encoding="utf-8")
old_num = """		"num_critical":
			ls.font_size = UITokens.FONT_BODY
			ls.font_color = UITokens.TEXT"""
new_num = """		"num_critical":
			# Numero de leitura critica (HP, PA, custo) no degrau de unidade:
			# glifo grosso o bastante para sobreviver a reducao e a antialiasing.
			ls.font = title_font()
			ls.font_size = UITokens.FONT_UNIT
			ls.font_color = UITokens.TEXT"""
if old_num not in tt:
	print("FALTA num_critical")
else:
	tt = tt.replace(old_num, new_num, 1)
	print("num_critical -> FONT_UNIT")
t.write_text(tt, encoding="utf-8")

u = Path("scripts/ui/UITokens.gd")
uu = u.read_text(encoding="utf-8")
uu = uu.replace('static var PLANE_STAGE := Color("#4A4450")', 'static var PLANE_STAGE := Color("#544E5C")')
u.write_text(uu, encoding="utf-8")
print("PLANE_STAGE #544E5C")
