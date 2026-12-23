#!/usr/bin/env python3
# O inimigo ficou translucido demais contra a neblina (dL 17.8). Em vez de lavar
# o cenario, aprofunda o poco atras da figura e mantem o luar frio: o bicho
# escuro ganha silhueta sem virar placa.
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")

swaps = [
	(
		'pool.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.PLANE_VOID, 0.74))',
		'pool.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.PLANE_VOID, 0.84))',
	),
	(
		'backlight.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.TEXT, 0.30))',
		'backlight.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.TEXT, 0.34))',
	),
]

for old, new in swaps:
	if old in s:
		s = s.replace(old, new, 1)
		print("ok", old.split(".")[0])
	else:
		print("FALTA", old.split(".")[0])

p.write_text(s, encoding="utf-8")
