#!/usr/bin/env python3
# Sem carta: o painel do heroi fica transparente (sem fundo, sem fio). O que
# separa a figura do cenario e a sombra de contato e a fita de texto.
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")

old = '''	# Vidro fumê: o cenario atravessa a carta. O busto e a cama do rodape (nome,
	# barra, estresse) seguram a leitura; antes a carta era um retangulo de carvao.
	var edge := UITokens.HP_ENEMY if broken else UITokens.with_alpha(UITokens.TEXT_3, 0.35)
	panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_CARD, 0.55),
		edge, UITokens.RADIUS, UITokens.BORDER))'''

new = '''	# Sem carta: o painel existe so como caixa de layout. Nenhum fundo, nenhum
	# fio. Colapso se le no nome vermelho e na barra cheia, nao numa moldura.
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())'''

if old in s:
	s = s.replace(old, new, 1)
	print("painel do heroi transparente")
else:
	print("FALTA estilo do heroi")

# Nome em vermelho no colapso: sem moldura, essa e a unica marca de estado.
old_name = '''		(hb["name_lbl"] as Label).text = ch_info["short"]'''
new_name = '''		(hb["name_lbl"] as Label).text = ch_info["short"]
		(hb["name_lbl"] as Label).add_theme_color_override(
			"font_color", UITokens.HP_ENEMY if bd else UITokens.TEXT)'''

if old_name in s:
	s = s.replace(old_name, new_name, 1)
	print("nome vermelho no colapso")
else:
	print("FALTA nome do heroi")

p.write_text(s, encoding="utf-8")
