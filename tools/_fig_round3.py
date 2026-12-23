#!/usr/bin/env python3
# 1) A folha de idle tambem tem fundo escuro: sem borda suave o busto aparece
#    dentro de um retangulo. 0.12 dissolve a aresta sem cortar os ombros.
# 2) A fita de texto ganha cama mais alta e mais forte (o numero do estresse
#    estava a 4.3:1 sobre a neblina).
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")

old_key = '''		var key_shader := ThemeUI.load_shader_safe("res://assets/fx/luma_key.gdshader")
		if key_shader != null:
			var kmat := ShaderMaterial.new()
			kmat.shader = key_shader
			port.material = kmat'''
new_key = '''		var key_shader := ThemeUI.load_shader_safe("res://assets/fx/luma_key.gdshader")
		if key_shader != null:
			var kmat := ShaderMaterial.new()
			kmat.shader = key_shader
			# A folha de idle tambem tem fundo proprio: sem a borda suave o busto
			# aparece dentro de um retangulo escuro. 0.12 nao corta os ombros.
			kmat.set_shader_parameter("frame_fade", 0.12)
			port.material = kmat'''

if old_key in s:
	s = s.replace(old_key, new_key, 1)
	print("frame_fade no busto")
else:
	print("FALTA bloco da chave")

old_bed = '''		bed.offset_top = -52
		bed.offset_bottom = 0
		bed.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bed.stretch_mode = TextureRect.STRETCH_SCALE
		bed.texture = ThemeUI.vertical_fade(
			UITokens.with_alpha(UITokens.PLANE_VOID, 0.0),
			UITokens.with_alpha(UITokens.PLANE_VOID, 0.70))'''
new_bed = '''		bed.offset_top = -64
		bed.offset_bottom = 0
		bed.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bed.stretch_mode = TextureRect.STRETCH_SCALE
		bed.texture = ThemeUI.vertical_fade(
			UITokens.with_alpha(UITokens.PLANE_VOID, 0.0),
			UITokens.with_alpha(UITokens.PLANE_VOID, 0.86))'''

if old_bed in s:
	s = s.replace(old_bed, new_bed, 1)
	print("cama 64 / 0.86")
else:
	print("FALTA bloco da cama")

p.write_text(s, encoding="utf-8")
