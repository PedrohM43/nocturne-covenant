#!/usr/bin/env python3
# Rodada visual: cenario de castelo ao fundo, inimigo como figura solta no palco.
from pathlib import Path

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")


def swap(old: str, new: str, tag: str) -> None:
	global s
	if old not in s:
		print(f"FALTA {tag}")
		return
	s = s.replace(old, new, 1)
	print(f"ok {tag}")


# --- fundo: o veu escuro some, o shader passa a desenhar o cenario ---
swap(
	"""	shade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.35)""",
	"""	# O veu chapado apagava o cenario; a profundidade agora vem do shader.
	shade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.18)""",
	"veu do fundo",
)

# --- inimigo: tamanho de figura, nao de carta ---
swap(
	"""		btn.custom_minimum_size = Vector2(232 if e["tier"] == "boss" else 192, 262)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER""",
	"""		# Figura solta no palco: mais alta que a carta de heroi e assentada na
		# mesma linha de piso, para ler como quem encara a comitiva.
		btn.custom_minimum_size = Vector2(304 if e["tier"] == "boss" else 252, 356)
		btn.size_flags_vertical = Control.SIZE_SHRINK_END""",
	"tamanho do inimigo",
)

# --- halo e sombra de contato acompanham o corpo maior ---
swap(
	"""		halo.offset_left=-24
		halo.offset_right=24
		halo.offset_top=-24
		halo.offset_bottom=24""",
	"""		halo.offset_left=-40
		halo.offset_right=40
		halo.offset_top=-32
		halo.offset_bottom=32""",
	"halo maior",
)
swap(
	"""		halo.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.HP_ENEMY, 0.18))""",
	"""		halo.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.HP_ENEMY, 0.22))""",
	"halo mais forte",
)
swap(
	"""		var contact := ThemeUI.contact_shadow(72, 12)
		contact.set_anchors_preset(PRESET_CENTER_BOTTOM)
		contact.offset_left=-36
		contact.offset_right=36
		contact.offset_top=-16
		contact.offset_bottom=-4""",
	"""		var contact := ThemeUI.contact_shadow(116, 18)
		contact.set_anchors_preset(PRESET_CENTER_BOTTOM)
		contact.offset_left=-58
		contact.offset_right=58
		contact.offset_top=-22
		contact.offset_bottom=-2""",
	"sombra de contato",
)
swap(
	"""		tex.offset_left=12
		tex.offset_right=-12
		tex.offset_top=24
		tex.offset_bottom=-72""",
	"""		tex.offset_left=6
		tex.offset_right=-6
		tex.offset_top=4
		tex.offset_bottom=-84""",
	"area da arte do inimigo",
)

# --- veu proprio do texto: sem moldura o rotulo brigaria com a arte ---
old_scrim = """		var evb := VBoxContainer.new()
		evb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		evb.offset_left=8
		evb.offset_right=-8
		evb.offset_top=8
		evb.offset_bottom=-8
		evb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		evb.add_theme_constant_override("separation", 4)
		btn.add_child(evb)"""
new_scrim = """		var evb := VBoxContainer.new()
		evb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		evb.offset_left=8
		evb.offset_right=-8
		evb.offset_top=8
		evb.offset_bottom=-8
		evb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		evb.add_theme_constant_override("separation", 4)
		btn.add_child(evb)

		# Sem moldura, nome e barras precisam de um veu proprio: o rotulo liso
		# sobre a arte perdia contraste no meio da pedra do castelo.
		var scrim := TextureRect.new()
		scrim.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		scrim.offset_top = -132
		scrim.offset_bottom = 0
		scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		scrim.stretch_mode = TextureRect.STRETCH_SCALE
		scrim.texture = ThemeUI.vertical_fade(
			UITokens.with_alpha(UITokens.PLANE_VOID, 0.0),
			UITokens.with_alpha(UITokens.PLANE_VOID, 0.90))
		scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(scrim)
		btn.move_child(scrim, 0)"""
swap(old_scrim, new_scrim, "veu do texto do inimigo")

# --- moldura do inimigo removida ---
old_style = """# Inimigo: fio vermelho no comum, acento claro e sombra no alvo, osso no quebrado.
func _style_enemy_btn(btn: Button, is_target: bool, broken: bool) -> void:
	if btn == null:
		return
	var normal: StyleBoxFlat
	if broken:
		normal = ThemeUI.make_panel_style(UITokens.PLANE_CARD, UITokens.TEXT_2)
	elif is_target:
		# O fio de acento de 2 px e o sinal de alvo. Sombra aqui escurecia o
		# anel de 8 px em volta e derrubava o delta de silhueta da unidade.
		normal = ThemeUI.make_panel_style(UITokens.PLANE_CARD, UITokens.ACCENT_LIGHT, UITokens.RADIUS, UITokens.BORDER_SELECTED)
	else:
		normal = ThemeUI.role_card(false, true)
	var hover := ThemeUI.make_panel_style(UITokens.PLANE_CARD.lightened(0.05), UITokens.ACCENT_LIGHT)
	var pressed := ThemeUI.make_panel_style(UITokens.PLANE_CARD.darkened(0.10), UITokens.ACCENT_LIGHT)
	var disabled := ThemeUI.make_panel_style(UITokens.PLANE_CHROME, UITokens.with_alpha(UITokens.TEXT_3, 0.25))
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", hover)
	btn.add_theme_stylebox_override("disabled", disabled)"""
new_style = """# Inimigo: figura no palco, sem moldura de carta. Quem marca o alvo sao os
# cantos de acento e o anel no piso; o hover so acende um fio neutro.
func _style_enemy_btn(btn: Button, is_target: bool, _broken: bool) -> void:
	if btn == null:
		return
	var none := StyleBoxEmpty.new()
	var hover := ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_CARD, 0.0),
		UITokens.with_alpha(UITokens.TEXT_3, 0.30))
	var pressed := ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_CARD, 0.0),
		UITokens.with_alpha(UITokens.ACCENT_LIGHT, 0.45))
	btn.add_theme_stylebox_override("normal", none)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", none)
	btn.add_theme_stylebox_override("disabled", none)"""
swap(old_style, new_style, "moldura removida")

b.write_text(s, encoding="utf-8")

# --- cenario de castelo ---
t = Path("scripts/ui/ThemeUI.gd")
ts = t.read_text(encoding="utf-8")
old_act = 'var path := "res://assets/backgrounds/spiral_battle.webp" if act >= 2 else "res://assets/backgrounds/obsidian_rift.webp"'
new_act = 'var path := "res://assets/backgrounds/spiral_battle.webp" if act >= 2 else "res://assets/backgrounds/town_kurogane.webp"'
if old_act in ts:
	t.write_text(ts.replace(old_act, new_act, 1), encoding="utf-8")
	print("ok cenario do ato 1 = castelo")
else:
	print("FALTA act_background")
