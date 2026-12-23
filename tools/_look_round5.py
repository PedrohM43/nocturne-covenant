#!/usr/bin/env python3
# Rodada visual 5: luar atras do inimigo. A figura e escura e o piso e escuro;
# o halo frio separa a silhueta e da o "contra a comitiva" que o card nao tinha.
from pathlib import Path

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")

old = """		# Poco de sombra: sem carta, o bicho escuro sobre a neblina clara perde
		# a silhueta. O poco escurece o miolo e nao tem aresta."""
new = """		# Luar atras da figura: o corpo do bicho e quase preto e o piso tambem,
		# entao a separacao vem do halo frio, como silhueta contra a lua.
		var backlight := TextureRect.new()
		backlight.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		backlight.offset_left=-48
		backlight.offset_right=48
		backlight.offset_top=-40
		backlight.offset_bottom=8
		backlight.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		backlight.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		backlight.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.TEXT, 0.30))
		backlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(backlight)

		# Poco de sombra: sem carta, o bicho escuro sobre a neblina clara perde
		# a silhueta. O poco escurece o miolo e nao tem aresta."""

if old in s:
	s = s.replace(old, new, 1)
	b.write_text(s, encoding="utf-8")
	print("luar atras do inimigo")
else:
	print("FALTA ancora do poco")
