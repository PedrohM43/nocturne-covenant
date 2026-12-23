#!/usr/bin/env python3
# Rodada visual 3: poco de sombra atras do inimigo (figura escura sobre neblina
# clara perde silhueta) e plato de luz quase desligado.
from pathlib import Path

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")


def swap(old: str, new: str, tag: str) -> None:
	global s
	if old not in s:
		print(f"FALTA {tag}")
		return
	s = s.replace(old, new, 1)
	print(f"ok {tag}")


swap(
	"""	stage_glow.modulate = Color(1.0, 1.0, 1.0, 0.34)""",
	"""	stage_glow.modulate = Color(1.0, 1.0, 1.0, 0.16)""",
	"plato quase desligado",
)

swap(
	"""		var halo := TextureRect.new()
		halo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)""",
	"""		# Poco de sombra: sem carta, o bicho escuro sobre a neblina clara perde
		# a silhueta. O poco escurece o miolo e nao tem aresta.
		var pool := TextureRect.new()
		pool.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		pool.offset_left=-24
		pool.offset_right=24
		pool.offset_top=-16
		pool.offset_bottom=24
		pool.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pool.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pool.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.PLANE_VOID, 0.62))
		pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(pool)

		var halo := TextureRect.new()
		halo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)""",
	"poco de sombra",
)

b.write_text(s, encoding="utf-8")
