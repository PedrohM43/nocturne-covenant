#!/usr/bin/env python3
# Rodada 6: o palco vira luz de piso com queda nas quatro bordas (a faixa tinha
# aresta reta), o inimigo alvo perde a sombra que poluia o anel de 8 px, o nome
# da Suprema ganha altura propria e o auditor passa a ler os tokens.
from pathlib import Path

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")

# 1. palco: ColorRect + shader de quatro bordas
old_decl = "var stage_glow: TextureRect = null"
if old_decl in s:
	s = s.replace(old_decl, "var stage_glow: ColorRect = null", 1)
	print("decl stage_glow -> ColorRect")
else:
	print("FALTA decl")

old_build = """	stage_glow = TextureRect.new()
	stage_glow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stage_glow.stretch_mode = TextureRect.STRETCH_SCALE
	stage_glow.texture = ThemeUI.stage_band(UITokens.with_alpha(UITokens.PLANE_STAGE, 1.0))
	stage_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_layer.add_child(stage_glow)"""
new_build = """	stage_glow = ColorRect.new()
	stage_glow.color = UITokens.PLANE_STAGE
	stage_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Queda nas quatro bordas: o palco le como luz de piso, nao como painel.
	var stage_shader := ThemeUI.load_shader_safe("res://assets/fx/stage_light.gdshader")
	if stage_shader != null:
		var smat := ShaderMaterial.new()
		smat.shader = stage_shader
		stage_glow.material = smat
	stage_layer.add_child(stage_glow)"""
if old_build in s:
	s = s.replace(old_build, new_build, 1)
	print("palco com shader")
else:
	print("FALTA build do palco")

# 2. alvo inimigo: sem sombra (o fio de acento ja marca a selecao; a sombra
#    escurecia o anel e a unidade perdia separacao do palco).
old_target = """	elif is_target:
		normal = ThemeUI.make_panel_style(UITokens.PLANE_CARD, UITokens.ACCENT_LIGHT)
		ThemeUI.shadowize(normal)"""
new_target = """	elif is_target:
		# O fio de acento de 2 px e o sinal de alvo. Sombra aqui escurecia o
		# anel de 8 px em volta e derrubava o delta de silhueta da unidade.
		normal = ThemeUI.make_panel_style(UITokens.PLANE_CARD, UITokens.ACCENT_LIGHT, UITokens.RADIUS, UITokens.BORDER_SELECTED)"""
if old_target in s:
	s = s.replace(old_target, new_target, 1)
	print("alvo sem sombra")
else:
	print("FALTA target")

# 3. nome da Suprema: altura propria, sem clip (clip zerava a altura e o nome
#    nao aparecia).
old_tag = """		var en_tag := Label.new()
		en_tag.text = String(ego.get("name", "Ego"))
		# Nome inteiro em duas linhas: reticencias escondem qual Suprema e.
		en_tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		en_tag.max_lines_visible = 2
		en_tag.clip_text = true
		ThemeUI.apply_label(en_tag, "meta", UITokens.TEXT if ready_ego else UITokens.TEXT_2)"""
new_tag = """		var en_tag := Label.new()
		en_tag.text = String(ego.get("name", "Ego"))
		# Nome inteiro em duas linhas: reticencias escondem qual Suprema e.
		en_tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		en_tag.max_lines_visible = 2
		en_tag.custom_minimum_size = Vector2(0, 30)
		en_tag.size_flags_vertical = Control.SIZE_EXPAND_FILL
		ThemeUI.apply_label(en_tag, "meta", UITokens.TEXT if ready_ego else UITokens.TEXT_2)"""
if old_tag in s:
	s = s.replace(old_tag, new_tag, 1)
	print("nome da suprema com altura")
else:
	print("FALTA en_tag")

b.write_text(s, encoding="utf-8")

# 4. palco um degrau acima.
u = Path("scripts/ui/UITokens.gd")
uu = u.read_text(encoding="utf-8")
uu = uu.replace('static var PLANE_STAGE := Color("#625C6E")', 'static var PLANE_STAGE := Color("#6B6477")')
u.write_text(uu, encoding="utf-8")
print("PLANE_STAGE #6B6477")
