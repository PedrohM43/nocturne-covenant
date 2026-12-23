#!/usr/bin/env python3
# Rodada 11: medir a mao sem a carta em foco. A carta sob o cursor nao e chrome
# (ela e o assunto), entao a saturacao da mao tem de ser lida nas cartas em
# repouso; sem isso o preview aceso reprova a hierarquia que ele mesmo cria.
from pathlib import Path

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")
old = """	out["labels"] = labels"""
new = """	out["labels"] = labels
	# Carta em foco: o auditor desconta esse retangulo da saturacao da mao.
	if hovered_card_idx >= 0 and hovered_card_idx < card_nodes.size():
		var fc: Control = card_nodes[hovered_card_idx]
		if is_instance_valid(fc):
			out["focus"] = fc.get_global_rect()"""
if old in s and 'out["focus"]' not in s:
	s = s.replace(old, new, 1)
	b.write_text(s, encoding="utf-8")
	print("dump expoe a carta em foco")
else:
	print("FALTA ancora dos labels" if old not in s else "focus ja presente")

# O dump imprime chaves escalares; focus precisa de uma linha propria.
old_print = """	for key3 in labels.keys():
		var lr: Rect2 = labels[key3]
		pa.append("%s %.1f %.1f %.1f %.1f" % [key3, lr.position.x, lr.position.y, lr.size.x, lr.size.y])
	print("UIDUMP " + "|".join(pa))"""
new_print = """	for key3 in labels.keys():
		var lr: Rect2 = labels[key3]
		pa.append("%s %.1f %.1f %.1f %.1f" % [key3, lr.position.x, lr.position.y, lr.size.x, lr.size.y])
	if out.has("focus"):
		var fr: Rect2 = out["focus"]
		pa.append("focus %.1f %.1f %.1f %.1f" % [fr.position.x, fr.position.y, fr.size.x, fr.size.y])
	print("UIDUMP " + "|".join(pa))"""
if old_print in s:
	s = s.replace(old_print, new_print, 1)
	b.write_text(s, encoding="utf-8")
	print("dump imprime focus")
else:
	print("FALTA bloco de print")
