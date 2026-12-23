#!/usr/bin/env python3
# Topo minimalista: sem emoji de velocidade (virava quadrado azul fora da placa),
# rotulo curto e legivel, e o rail das Supremas perde o fio de 1 px.
import re
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")

before = s
s = re.sub(
	r'speed_btn\.text = "[^"]*" if GameState\.battle_speed > 1\.2 else "[^"]*"',
	'speed_btn.text = "2x" if GameState.battle_speed > 1.2 else "1x"',
	s,
)
print("velocidade sem emoji" if s != before else "FALTA texto da velocidade")

old_help = 'help_btn.text = "? Guia"'
new_help = 'help_btn.text = "Guia"'
if old_help in s:
	s = s.replace(old_help, new_help, 1)
	print("guia sem interrogação")
else:
	print("FALTA texto do guia")

for name in ("speed_btn", "help_btn"):
	old = f'\t{name}.add_theme_color_override("font_color", UITokens.TEXT_2)'
	new = f'\t{name}.add_theme_color_override("font_color", UITokens.TEXT)'
	if old in s:
		s = s.replace(old, new, 1)
		print(f"{name} claro")
	else:
		print(f"FALTA cor do {name}")

old_rail = '''	var le_st := ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_CHROME, 0.0),
		UITokens.with_alpha(UITokens.TEXT_3, 0.22))'''
new_rail = '''	# Rail sem placa e sem fio: e uma lista de chips, nao uma caixa.
	var le_st := ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_CHROME, 0.0),
		UITokens.with_alpha(UITokens.TEXT_3, 0.0))'''

if old_rail in s:
	s = s.replace(old_rail, new_rail, 1)
	print("rail sem fio")
else:
	print("FALTA estilo do rail")

p.write_text(s, encoding="utf-8")
