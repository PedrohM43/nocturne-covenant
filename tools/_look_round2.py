#!/usr/bin/env python3
# Rodada visual 2: o plato de luz estava cobrindo o cenario (parede cinza no
# meio da tela); vira veu fraco. Offsets do inimigo voltam para a grade de 4 px.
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
	"""	stage_glow = ColorRect.new()
	stage_glow.color = UITokens.PLANE_STAGE""",
	"""	stage_glow = ColorRect.new()
	stage_glow.color = UITokens.PLANE_STAGE
	# Com cenario de verdade o plato chapado virava parede cinza no meio da
	# tela: fica so como luz fraca de piso.
	stage_glow.modulate = Color(1.0, 1.0, 1.0, 0.34)""",
	"plato fraco",
)

swap(
	"""		tex.offset_left=6
		tex.offset_right=-6
		tex.offset_top=4
		tex.offset_bottom=-84""",
	"""		tex.offset_left=8
		tex.offset_right=-8
		tex.offset_top=4
		tex.offset_bottom=-84""",
	"arte na grade",
)

swap(
	"""		contact.offset_left=-58
		contact.offset_right=58
		contact.offset_top=-22
		contact.offset_bottom=-2""",
	"""		contact.offset_left=-60
		contact.offset_right=60
		contact.offset_top=-24
		contact.offset_bottom=0""",
	"sombra na grade",
)

b.write_text(s, encoding="utf-8")
