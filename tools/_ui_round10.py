#!/usr/bin/env python3
# Rodada 10: a descricao da carta estava sendo medida ABAIXO do texto (o rotulo
# desenha no topo da faixa, nao no fim do card) e o veu da base deixava a arte
# atravessar. Faixa certa, veu quase opaco e encaixe do glifo por densidade de
# linha, para a caixa nao crescer em cima de sujeira da arte.
from pathlib import Path

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")
old = """		bottom_shade.offset_top=-64
		bottom_shade.offset_bottom=0"""
new = """		bottom_shade.offset_top=-72
		bottom_shade.offset_bottom=0"""
if old in s:
	s = s.replace(old, new, 1)
	print("veu 72 px")
else:
	print("FALTA offset do veu")
old2 = """			UITokens.with_alpha(UITokens.PLANE_VOID, 0.86))"""
new2 = """			UITokens.with_alpha(UITokens.PLANE_VOID, 0.94))"""
if old2 in s:
	s = s.replace(old2, new2, 1)
	print("veu 94%")
else:
	print("FALTA alpha do veu")
b.write_text(s, encoding="utf-8")

c = Path("tools/_ui_dump_to_regions.py")
cc = c.read_text(encoding="utf-8")
old_rect = """			"rect": [c1[0] + 8, c1[3] - 44, c1[2] - 8, c1[3] - 8],"""
new_rect = """			"rect": [c1[0] + 8, c1[3] - 76, c1[2] - 8, c1[3] - 8],"""
if old_rect in cc:
	cc = cc.replace(old_rect, new_rect, 1)
	print("faixa da descricao 76 px")
else:
	print("FALTA faixa da descricao")

old_snap = """	xs = [p[0] for p in pts]
	ys = [p[1] for p in pts]
	out = [min(xs) - pad, min(ys) - pad, max(xs) + 1 + pad, max(ys) + 1 + pad]"""
new_snap = """	# Densidade por linha: linha de texto tem muitos pixels acesos; sujeira de
	# arte tem dois ou tres. Sem o filtro a caixa cresce e o fundo entra na
	# mediana, derrubando o contraste medido sem a tela ter piorado.
	total_por_linha: dict[int, int] = {}
	for _x, y in pts:
		total_por_linha[y] = total_por_linha.get(y, 0) + 1
	pico = max(total_por_linha.values())
	linhas = [y for y, n in total_por_linha.items() if n >= max(3, int(pico * 0.25))]
	if linhas:
		ys = linhas
	else:
		ys = [p[1] for p in pts]
	xs = [p[0] for p in pts if p[1] in set(ys)]
	out = [min(xs) - pad, min(ys) - pad, max(xs) + 1 + pad, max(ys) + 1 + pad]"""
if old_snap in cc:
	cc = cc.replace(old_snap, new_snap, 1)
	print("encaixe por densidade de linha")
else:
	print("FALTA bloco de encaixe")
c.write_text(cc, encoding="utf-8")
