#!/usr/bin/env python3
# Fechamento da rodada visual: valores finais depois das iteracoes de captura.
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


# Figuras assentadas no selo do piso.
swap(
	"""		tex.offset_left=8
		tex.offset_right=-8
		tex.offset_top=4
		tex.offset_bottom=-84""",
	"""		# A arte quadrada tem margem embaixo: sem descer o recorte o bicho
		# flutua acima do selo do piso.
		tex.offset_left=8
		tex.offset_right=-8
		tex.offset_top=0
		tex.offset_bottom=20""",
	"arte no selo",
)

swap(
	"""			dais.offset_left=-112
			dais.offset_right=112
			dais.offset_top=-64
			dais.offset_bottom=16""",
	"""			dais.offset_left=-92
			dais.offset_right=92
			dais.offset_top=-52
			dais.offset_bottom=12""",
	"selo menor",
)

swap(
	"""			dais.modulate = UITokens.with_alpha(UITokens.TEXT, 0.42)""",
	"""			dais.modulate = UITokens.with_alpha(UITokens.TEXT, 0.52)""",
	"selo mais forte",
)

swap(
	"""		pool.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.PLANE_VOID, 0.62))""",
	"""		pool.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.PLANE_VOID, 0.74))""",
	"poco mais fundo",
)

swap(
	"""		scrim.offset_top = -132""",
	"""		scrim.offset_top = -152""",
	"veu mais alto",
)

swap(
	"""			UITokens.with_alpha(UITokens.PLANE_VOID, 0.90))""",
	"""			UITokens.with_alpha(UITokens.PLANE_VOID, 0.96))""",
	"veu mais opaco",
)

swap(
	"""	shade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.18)""",
	"""	shade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.06)""",
	"veu do fundo minimo",
)

b.write_text(s, encoding="utf-8")

t = Path("scripts/ui/ThemeUI.gd")
ts = t.read_text(encoding="utf-8")
old_act = 'var path := "res://assets/backgrounds/spiral_battle.webp" if act >= 2 else "res://assets/backgrounds/obsidian_rift.webp"'
new_act = 'var path := "res://assets/backgrounds/spiral_battle.webp" if act >= 2 else "res://assets/backgrounds/town_kurogane.webp"'
if old_act in ts:
	t.write_text(ts.replace(old_act, new_act, 1), encoding="utf-8")
	print("ok cenario do ato 1 = castelo")
else:
	print("FALTA act_background")
