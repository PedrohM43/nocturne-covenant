#!/usr/bin/env python3
# Ajusta ao grid de 4 os espacamentos introduzidos na rodada 6 (o auditor conta
# offset/separation literais) sem mudar a composicao.
from pathlib import Path

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")
trocas = [
	('ep_pips_box.add_theme_constant_override("separation", 2)',
	 'ep_pips_box.add_theme_constant_override("separation", 4)'),
	('ego_btns_box.add_theme_constant_override("separation", 6)',
	 'ego_btns_box.add_theme_constant_override("separation", 8)'),
	("\t\tport.offset_left = 18\n\t\tport.offset_right = -18\n\t\tport.offset_top = 6",
	 "\t\tport.offset_left = 20\n\t\tport.offset_right = -20\n\t\tport.offset_top = 8"),
	("\t\trim.offset_left = 18\n\t\trim.offset_right = -18\n\t\trim.offset_top = 6",
	 "\t\trim.offset_left = 20\n\t\trim.offset_right = -20\n\t\trim.offset_top = 8"),
	("\t\ttex.offset_left=10\n\t\ttex.offset_right=-10\n\t\ttex.offset_top=26",
	 "\t\ttex.offset_left=12\n\t\ttex.offset_right=-12\n\t\ttex.offset_top=24"),
	("\t\tehb.offset_top=2\n\t\tehb.offset_bottom=-2",
	 "\t\tehb.offset_top=0\n\t\tehb.offset_bottom=0"),
	("ebtn.custom_minimum_size = Vector2(0, 50)",
	 "ebtn.custom_minimum_size = Vector2(0, 48)"),
	("en_tag.custom_minimum_size = Vector2(0, 30)",
	 "en_tag.custom_minimum_size = Vector2(0, 32)"),
]
for old, new in trocas:
	if old not in s:
		print("FALTA:", old.splitlines()[0].strip()[:60])
		continue
	s = s.replace(old, new, 1)
	print("ok", old.splitlines()[0].strip()[:52])
b.write_text(s, encoding="utf-8")
