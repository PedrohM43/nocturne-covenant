#!/usr/bin/env python3
# Injeta um dump de geometria no BattleView (--ui-dump) e converte o dump em
# JSON de regioes. Coordenada medida pelo proprio layout, sem chutar pixel.
from pathlib import Path

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")

hook = """
# Dump de geometria para o auditor visual: cada retangulo medido pelo proprio
# layout, sem depender de pixel do PNG. Roda uma vez, em --ui-dump.
func _dump_ui_geometry() -> void:
	var out := {}
	var allies: Array = []
	for hb in hero_boxes:
		allies.append((hb["panel"] as Control).get_global_rect())
	var foes: Array = []
	for eb in enemy_boxes:
		foes.append((eb["btn"] as Control).get_global_rect())
	var hand_rects: Array = []
	for c in card_nodes:
		if is_instance_valid(c):
			hand_rects.append((c as Control).get_global_rect())
	out["ally"] = allies
	out["enemy"] = foes
	out["hand"] = hand_rects
	out["hand_area"] = hand_area.get_global_rect() if hand_area != null else Rect2()
	out["rail"] = left_ego_root.get_global_rect() if left_ego_root != null else Rect2()
	out["end_turn"] = end_turn_btn.get_global_rect() if end_turn_btn != null else Rect2()
	out["stage"] = _stage_rect
	var pa := PackedStringArray()
	for key in ["ally", "enemy", "hand"]:
		for r in out[key]:
			pa.append("%s %.1f %.1f %.1f %.1f" % [key, r.position.x, r.position.y, r.size.x, r.size.y])
	for key2 in ["hand_area", "rail", "end_turn", "stage"]:
		var rr: Rect2 = out[key2]
		pa.append("%s %.1f %.1f %.1f %.1f" % [key2, rr.position.x + get_global_position().x, rr.position.y + get_global_position().y, rr.size.x, rr.size.y])
	print("UIDUMP " + "|".join(pa))
"""

anchor = "\n\nfunc _start_battle() -> void:"
if "_dump_ui_geometry" not in s:
	if anchor not in s:
		raise SystemExit("ancora _start_battle nao encontrada")
	s = s.replace(anchor, "\n" + hook + anchor, 1)
	print("dump injetado")
else:
	print("dump ja presente")

call = "\tif GameState.cli_hover_card >= 0 and _frame_cnt >= 6"
new_call = ("\tif OS.get_cmdline_args().has(\"--ui-dump\") and _frame_cnt == 8:\n"
			"\t\t_dump_ui_geometry()\n"
			+ call)
if "_dump_ui_geometry()" not in s.split("func _process")[1].split("func ")[0]:
	s = s.replace(call, new_call, 1)
	print("chamada no _process")
else:
	print("chamada ja presente")

b.write_text(s, encoding="utf-8")
