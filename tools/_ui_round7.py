#!/usr/bin/env python3
# Rodada 7, estado de hover:
# 1. a mira curva era o maior gasto de ouro da tela (3,5 px a 88%) e ainda
#    duplicava o acento do alvo; vira fio neutro de 2 px;
# 2. o pulso do alvo tambem era ouro: o alvo ja tem fio de acento;
# 3. a caixa da descricao da carta era chutada em c1+128 e caia na arte; passa
#    a ser a faixa inferior da carta, medida no PNG.
from pathlib import Path

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")

old_arrow = """				fx_canvas.draw_polyline(pts, UITokens.with_alpha(UITokens.ACCENT_LIGHT, 0.88), 3.5, true)
				var pulse_r := 26.0 + sin(anim_time * 7.0) * 5.0
				fx_canvas.draw_arc(p2, pulse_r, 0.0, TAU, 32, UITokens.with_alpha(UITokens.ACCENT_LIGHT, 0.90), 2.5, true)"""
new_arrow = """				# Mira neutra: o alvo ja carrega o fio de acento. Ouro aqui
				# virava um segundo acento e roubava a leitura da mesa.
				fx_canvas.draw_polyline(pts, UITokens.with_alpha(UITokens.TEXT_2, 0.50), 2.0, true)
				var pulse_r := 26.0 + sin(anim_time * 7.0) * 5.0
				fx_canvas.draw_arc(p2, pulse_r, 0.0, TAU, 32, UITokens.with_alpha(UITokens.TEXT, 0.55), 2.0, true)"""
if old_arrow in s:
	s = s.replace(old_arrow, new_arrow, 1)
	print("mira neutra")
else:
	print("FALTA mira")
b.write_text(s, encoding="utf-8")

c = Path("tools/_ui_dump_to_regions.py")
cc = c.read_text(encoding="utf-8")
old_desc = """	if len(hand) > 1:
		c1 = hand[1]
		text_pairs["descricao_carta"] = {"rect": [c1[0] + 6, c1[1] + 128, c1[2] - 6, c1[1] + 158], "kind": "corpo"}"""
new_desc = """	if len(hand) > 1:
		# A descricao mora na faixa inferior da carta, nao no meio da arte.
		c1 = hand[1]
		text_pairs["descricao_carta"] = {
			"rect": [c1[0] + 8, c1[3] - 44, c1[2] - 8, c1[3] - 8],
			"kind": "corpo",
		}"""
if old_desc in cc:
	cc = cc.replace(old_desc, new_desc, 1)
	c.write_text(cc, encoding="utf-8")
	print("caixa da descricao na faixa inferior")
else:
	print("FALTA descricao")
