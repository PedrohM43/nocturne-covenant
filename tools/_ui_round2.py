#!/usr/bin/env python3
# Rodada 2 de calibragem: separa as cartas (o anel de 8 px volta a ser palco,
# nao a carta vizinha), sobe o palco para o campo ser a superficie clara e
# dessatura mais a mao.
import json
from pathlib import Path

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")
s = s.replace(
	'heroes_row.add_theme_constant_override("separation", 8)',
	'heroes_row.add_theme_constant_override("separation", 24)',
	1,
)
s = s.replace(
	'enemies_row.add_theme_constant_override("separation", 8)',
	'enemies_row.add_theme_constant_override("separation", 24)',
	1,
)
s = s.replace("var desat := ThemeUI.desat_material(0.45)", "var desat := ThemeUI.desat_material(0.62)", 1)
s = s.replace('desat.set_shader_parameter("amount", 0.0 if is_hov else 0.45)',
			  'desat.set_shader_parameter("amount", 0.0 if is_hov else 0.62)', 1)
b.write_text(s, encoding="utf-8")
print("BattleView: separacao 24, mao dessaturada 0.62")

u = Path("scripts/ui/UITokens.gd")
t = u.read_text(encoding="utf-8")
t = t.replace('static var PLANE_STAGE := Color("#35313C")', 'static var PLANE_STAGE := Color("#4A4450")')
t = t.replace('static var PLANE_STAGE_FAR := Color("#252129")', 'static var PLANE_STAGE_FAR := Color("#2A2630")')
u.write_text(t, encoding="utf-8")
print("PLANE_STAGE #4A4450")

r = Path("tools/ui_regions_after.json")
d = json.loads(r.read_text(encoding="utf-8"))
d["text_pairs"]["pa_energia"]["rect"] = [68, 582, 92, 606]
d["text_pairs"]["custo_carta"]["rect"] = [268, 524, 284, 546]
d["text_pairs"]["estresse_meta"]["rect"] = [250, 416, 320, 430]
r.write_text(json.dumps(d, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
print("caixas de texto apertadas no glifo")
