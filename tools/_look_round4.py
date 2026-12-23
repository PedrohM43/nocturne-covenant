#!/usr/bin/env python3
# Rodada visual 4: o selo do inimigo estava esticado no card inteiro e virava
# um anel vermelho em volta do bicho. Vira circulo no piso, sob os pes.
from pathlib import Path

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")

old = """		if enemy_dais_tex != null:
			var dais := TextureRect.new()
			dais.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			dais.offset_left=-12
			dais.offset_right=12
			dais.offset_top=-8
			dais.offset_bottom=16
			dais.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			dais.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			dais.texture = enemy_dais_tex
			dais.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var dmat := CanvasItemMaterial.new()
			dmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			dais.material = dmat
			dais.modulate = UITokens.with_alpha(UITokens.TEXT, 0.60)
			stage.add_child(dais)"""

new = """		if enemy_dais_tex != null:
			# Selo no piso, achatado em elipse: esticado no card inteiro ele
			# virava um anel vermelho em volta do bicho e comia a silhueta.
			var dais := TextureRect.new()
			dais.set_anchors_preset(PRESET_CENTER_BOTTOM)
			dais.offset_left=-112
			dais.offset_right=112
			dais.offset_top=-64
			dais.offset_bottom=16
			dais.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			dais.stretch_mode = TextureRect.STRETCH_SCALE
			dais.texture = enemy_dais_tex
			dais.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var dmat := CanvasItemMaterial.new()
			dmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			dais.material = dmat
			dais.modulate = UITokens.with_alpha(UITokens.TEXT, 0.42)
			stage.add_child(dais)"""

if old in s:
	s = s.replace(old, new, 1)
	b.write_text(s, encoding="utf-8")
	print("selo no piso")
else:
	print("FALTA bloco do selo")
