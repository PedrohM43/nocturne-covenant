#!/usr/bin/env python3
# Rodada 8: a descricao da carta estava escrita direto sobre a arte (2,4:1 no
# auditor). Ganha veu proprio na base, na mesma lingua do veu do topo, para o
# texto sentar numa superficie unica.
from pathlib import Path

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")

anchor = """		var cvb := VBoxContainer.new()
		cvb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)"""
plate = """		# Veu da base: a descricao estava escrita sobre a arte e caia para 2,4:1.
		# Mesma lingua do veu do topo, so que subindo.
		var bottom_shade := TextureRect.new()
		bottom_shade.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		bottom_shade.offset_top=-64
		bottom_shade.offset_bottom=0
		bottom_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bottom_shade.stretch_mode = TextureRect.STRETCH_SCALE
		bottom_shade.texture = ThemeUI.vertical_fade(
			UITokens.with_alpha(UITokens.PLANE_VOID, 0.0),
			UITokens.with_alpha(UITokens.PLANE_VOID, 0.86))
		bottom_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cbtn.add_child(bottom_shade)

		var cvb := VBoxContainer.new()
		cvb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)"""

if "bottom_shade" in s:
	print("veu ja presente")
elif anchor in s:
	s = s.replace(anchor, plate, 1)
	b.write_text(s, encoding="utf-8")
	print("veu da base adicionado")
else:
	print("FALTA ancora cvb")
