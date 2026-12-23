#!/usr/bin/env python3
# Altura do conjunto: o rotulo de estresse caia fora da cama (contraste 3.9:1).
# Carta de 300 px, cama de 112 px cobrindo nome, pips, barra e numero.
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")

pairs = [
	("\t\thcard.custom_minimum_size = Vector2(150, 288)", "\t\thcard.custom_minimum_size = Vector2(150, 300)"),
	("\t\thcard.pivot_offset = Vector2(75, 144)", "\t\thcard.pivot_offset = Vector2(75, 150)"),
	("\t\tbed.offset_top = -64", "\t\tbed.offset_top = -112"),
]

for old, new in pairs:
	if old in s:
		s = s.replace(old, new, 1)
		print("ok", old.strip().split("=")[0])
	else:
		print("FALTA", old.strip())

p.write_text(s, encoding="utf-8")
