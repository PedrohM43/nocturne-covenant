#!/usr/bin/env python3
# Chrome em vidro fumê: os painéis pretos viram superfície translúcida com o
# cenário desfocado atrás. O material age só no desenho do próprio controle.
from pathlib import Path

t = Path("scripts/ui/ThemeUI.gd")
ts = t.read_text(encoding="utf-8")

helper = '''
# Vidro fumê do chrome. O material vale só para o desenho do próprio controle:
# os filhos (texto, cartas) seguem com o material deles.
static func frost_panel(control: Control, strength: float = 0.78, blur: float = 2.4) -> void:
	if control == null:
		return
	var sh := load_shader_safe("res://assets/fx/frosted_panel.gdshader")
	if sh == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("tint", UITokens.PLANE_CHROME)
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("blur", blur)
	control.material = mat

'''

anchor = "# Painel: chrome puro, sem sombra. Nao e superficie elevada."
if anchor in ts and "func frost_panel" not in ts:
	ts = ts.replace(anchor, helper.strip("\n") + "\n\n" + anchor, 1)
	t.write_text(ts, encoding="utf-8")
	print("ThemeUI.frost_panel")
else:
	print("FALTA ancora do painel" if anchor not in ts else "frost_panel ja existe")

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")


def swap(old: str, new: str, tag: str) -> None:
	global s
	if old not in s:
		print(f"FALTA {tag}")
		return
	s = s.replace(old, new, 1)
	print(f"ok {tag}")


swap(
	"""	var le_st := ThemeUI.make_panel_style(UITokens.PLANE_CHROME, UITokens.with_alpha(UITokens.TEXT_3, 0.35))
	left_ego_root.add_theme_stylebox_override("panel", le_st)""",
	"""	var le_st := ThemeUI.make_panel_style(UITokens.PLANE_CHROME, UITokens.with_alpha(UITokens.TEXT_3, 0.35))
	left_ego_root.add_theme_stylebox_override("panel", le_st)
	ThemeUI.frost_panel(left_ego_root, 0.80, 2.6)""",
	"vidro no rail",
)

swap(
	"""	left_bot.add_theme_stylebox_override("panel", ThemeUI.role_panel())
	bot_bar_root.add_child(left_bot)""",
	"""	left_bot.add_theme_stylebox_override("panel", ThemeUI.role_panel())
	ThemeUI.frost_panel(left_bot, 0.78, 2.6)
	bot_bar_root.add_child(left_bot)""",
	"vidro no PA",
)

swap(
	"""	right_bot.add_theme_stylebox_override("panel", ThemeUI.role_panel())
	bot_bar_root.add_child(right_bot)""",
	"""	right_bot.add_theme_stylebox_override("panel", ThemeUI.role_panel())
	ThemeUI.frost_panel(right_bot, 0.74, 2.6)
	bot_bar_root.add_child(right_bot)""",
	"vidro no encerrar",
)

swap(
	"""	var sz := hand_area.size
	if sz.x < 20.0 or sz.y < 20.0:
		return
	hand_area.draw_rect(Rect2(Vector2.ZERO, sz), UITokens.with_alpha(UITokens.PLANE_CHROME, 0.85))
	hand_area.draw_line(Vector2(0, 0.5), Vector2(sz.x, 0.5), UITokens.with_alpha(UITokens.TEXT_3, 0.25), 1.0)""",
	"""	var sz := hand_area.size
	if sz.x < 20.0 or sz.y < 20.0:
		return
	# O fundo da bandeja e um ColorRect em vidro (tray_bg); aqui fica so o fio.
	hand_area.draw_line(Vector2(0, 0.5), Vector2(sz.x, 0.5), UITokens.with_alpha(UITokens.TEXT_3, 0.25), 1.0)""",
	"bandeja sem capa preta",
)

swap(
	"""	hand_area.draw.connect(_draw_hand_tray)
	hand_area.resized.connect(func(): hand_area.queue_redraw())""",
	"""	# Vidro da bandeja: fica atras do desenho da area (fio) e das cartas.
	var tray_bg := ColorRect.new()
	tray_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	tray_bg.color = Color(1.0, 1.0, 1.0, 1.0)
	tray_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray_bg.show_behind_parent = true
	ThemeUI.frost_panel(tray_bg, 0.60, 3.0)
	hand_area.add_child(tray_bg)

	hand_area.draw.connect(_draw_hand_tray)
	hand_area.resized.connect(func(): hand_area.queue_redraw())""",
	"vidro da bandeja",
)

b.write_text(s, encoding="utf-8")
