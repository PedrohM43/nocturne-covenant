#!/usr/bin/env python3
# "SUPREMAS" cai fora do veu do topo: o contorno segura a leitura sobre a torre.
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")

old = '''	ThemeUI.apply_label(ego_hdr, "meta", UITokens.TEXT_2)
	head_vb.add_child(ego_hdr)'''
new = '''	ThemeUI.apply_label(ego_hdr, "meta", UITokens.TEXT_2)
	ego_hdr.add_theme_constant_override("outline_size", 4)
	ego_hdr.add_theme_color_override(
		"font_outline_color", UITokens.with_alpha(UITokens.PLANE_VOID, 0.90))
	head_vb.add_child(ego_hdr)'''

if old in s:
	p.write_text(s.replace(old, new, 1), encoding="utf-8")
	print("contorno nas Supremas")
else:
	print("FALTA cabecalho das Supremas")
