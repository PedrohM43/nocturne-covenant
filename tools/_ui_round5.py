#!/usr/bin/env python3
# Rodada 5, tres defeitos medidos no r7:
# 1. a faixa de palco so acendia em 22% da altura, entao o anel acima das cartas
#    ficava na rampa e o inimigo perdia delta de silhueta;
# 2. o rim light lia a arte sem o recorte do busto e espalhava brilho pelo card;
# 3. o nome da Suprema era cortado com reticencias (informacao escondida).
from pathlib import Path

# 1. Plato da faixa: luz cheia de 6% a 90% da altura.
t = Path("scripts/ui/ThemeUI.gd")
tt = t.read_text(encoding="utf-8")
old = "\tgrad.offsets = PackedFloat32Array([0.0, 0.22, 0.78, 1.0])"
new = "\tgrad.offsets = PackedFloat32Array([0.0, 0.06, 0.90, 1.0])"
if old in tt:
	tt = tt.replace(old, new, 1)
	t.write_text(tt, encoding="utf-8")
	print("faixa: plato 6-90%")
else:
	print("FALTA offsets da faixa")

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")

# 2. Rim com o mesmo recorte do busto.
old_rim = """		var rim := TextureRect.new()
		rim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		rim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE"""
new_rim = """		var rim := TextureRect.new()
		# Mesmo recorte do busto: sem isso o rim le a arte 3:4 inteira e o fio
		# claro cai fora da area visivel, virando sujeira no card.
		rim.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		rim.offset_left = 18
		rim.offset_right = -18
		rim.offset_top = 6
		rim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE"""
if old_rim in s:
	s = s.replace(old_rim, new_rim, 1)
	print("rim recortado")
else:
	print("FALTA rim")

# 3. Suprema: nome em duas linhas, sem reticencias.
old_row = """		var ebtn := Button.new()
		ebtn.custom_minimum_size = Vector2(0, 40)
		ebtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ebtn.disabled = not ready_ego
		ebtn.clip_text = true"""
new_row = """		var ebtn := Button.new()
		# 50 px: custo (1 linha) + nome (2 linhas) sem cortar o nome da Suprema.
		ebtn.custom_minimum_size = Vector2(0, 50)
		ebtn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ebtn.disabled = not ready_ego
		ebtn.clip_text = true"""
if old_row in s:
	s = s.replace(old_row, new_row, 1)
	print("linha da suprema 50 px")
else:
	print("FALTA ebtn")

old_ins = """		ehb.offset_left=4
		ehb.offset_right=-4
		ehb.offset_top=4
		ehb.offset_bottom=-4"""
new_ins = """		ehb.offset_left=4
		ehb.offset_right=-4
		ehb.offset_top=2
		ehb.offset_bottom=-2"""
if old_ins in s:
	s = s.replace(old_ins, new_ins, 1)
	print("insets 2")
else:
	print("FALTA insets")

old_tag = """		var en_tag := Label.new()
		en_tag.text = String(ego.get("name", "Ego"))
		en_tag.clip_text = true
		en_tag.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		ThemeUI.apply_label(en_tag, "body", UITokens.TEXT if ready_ego else UITokens.TEXT_2)"""
new_tag = """		var en_tag := Label.new()
		en_tag.text = String(ego.get("name", "Ego"))
		# Nome inteiro em duas linhas: reticencias escondem qual Suprema e.
		en_tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		en_tag.max_lines_visible = 2
		en_tag.clip_text = true
		ThemeUI.apply_label(en_tag, "meta", UITokens.TEXT if ready_ego else UITokens.TEXT_2)"""
if old_tag in s:
	s = s.replace(old_tag, new_tag, 1)
	print("nome da suprema em 2 linhas")
else:
	print("FALTA en_tag")

# Rail mais largo: o nome precisa de ~128 px.
old_rail = "left_ego_root.custom_minimum_size = Vector2(148, 0)"
if old_rail in s:
	s = s.replace(old_rail, "left_ego_root.custom_minimum_size = Vector2(172, 0)", 1)
	print("rail 172")
else:
	print("FALTA min do rail")

b.write_text(s, encoding="utf-8")
