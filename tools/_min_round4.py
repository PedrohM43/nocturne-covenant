#!/usr/bin/env python3
# Barra do topo quase sem chapa (0.22) e rotulos com contorno: o que segura a
# leitura e o contorno, nao a faixa preta. PA perde a caixa pelo mesmo motivo.
from pathlib import Path

r = Path("scripts/ui/RunScene.gd")
rs = r.read_text(encoding="utf-8")

old_bar = """	# Barra do topo em vidro: o cenario aparece atras e a faixa preta de 56 px
	# deixa de cortar a cena. Os rotulos tem outline proprio para segurar a leitura.
	bar_st.bg_color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.58)"""
new_bar = """	# Barra do topo quase sem chapa: quem segura a leitura e o contorno dos
	# rotulos, nao uma faixa preta de 56 px cortando o cenario.
	bar_st.bg_color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.22)"""

if old_bar in rs:
	rs = rs.replace(old_bar, new_bar, 1)
	print("barra 0.22")
else:
	print("FALTA barra")

outline = [
	("floor_lbl", "UITokens.TEXT"),
	("hp_lbl", "UITokens.HP_ENEMY"),
	("shards_lbl", "UITokens.TEXT_2"),
	("ash_lbl", "UITokens.TEXT_2"),
]

for name, col in outline:
	anchor = f'\t{name}.add_theme_color_override("font_color", {col})'
	add = (
		f'\t{name}.add_theme_constant_override("outline_size", 3)\n'
		f'\t{name}.add_theme_color_override("font_outline_color", '
		f"UITokens.with_alpha(UITokens.PLANE_VOID, 0.85))"
	)
	if anchor in rs and "outline_size" not in rs.split(anchor)[1][:120]:
		rs = rs.replace(anchor, anchor + "\n" + add, 1)
		print("contorno", name)
	else:
		print("pulado", name)

r.write_text(rs, encoding="utf-8")

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")

old_pa = '''	left_bot.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_CHROME, 0.55)))'''
new_pa = '''	# PA sem caixa: o numero grande e o custo ja se sustentam no cenario.
	left_bot.add_theme_stylebox_override("panel", StyleBoxEmpty.new())'''

if old_pa in s:
	s = s.replace(old_pa, new_pa, 1)
	print("PA sem caixa")
else:
	print("FALTA PA")

b.write_text(s, encoding="utf-8")
