#!/usr/bin/env python3
# _style_hero_panel passa a receber Control (o card deixou de ser PanelContainer).
# A versao anterior ainda chamava add_theme_stylebox_override em Control, o que
# gera erro em tempo de execucao e derruba o refresh do HUD.
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")

start = s.find("func _style_hero_panel")
end = s.find("# Inimigo: figura no palco", start)
if start < 0 or end < 0:
	raise SystemExit("FALTA funcao _style_hero_panel")

new = '''func _style_hero_panel(panel: Control, _accent: Color, _broken: bool) -> void:
	if panel == null:
		return
	# Sem carta: nao ha o que estilizar. O colapso se le no nome vermelho e na
	# barra cheia, nao numa moldura. A funcao fica para o refresh nao divergir.
	panel.clip_contents = true


'''

s = s[:start] + new + s[end:]
p.write_text(s, encoding="utf-8")
print("estilo do heroi neutro (Control)")
