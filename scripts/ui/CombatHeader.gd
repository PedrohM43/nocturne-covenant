extends Control
## Faixa da campanha. O tabuleiro e a faixa recebem o mesmo estado de BattleView.

const TOP := preload("res://assets/d1/hud/faixa_topo.png")
const LIFE := preload("res://assets/d1/hud/barra_vida_esquadrao.png")
const FILL := preload("res://assets/d1/hud/barra_vida_preenchimento.png")
const DECK_FRAME := preload("res://assets/d1/hud/painel_baralho.png")
const BASE_WIDTH := 1280.0
const HEIGHT := 42.0
const IVORY := Color("#fff1d6")
const GOLD := Color("#d9b47c")
const JADE := Color("#80dba8")
const ICE := Color("#a6deef")
const INK := Color("#100e13")

var deck := Button.new()
var sound := Button.new()
var retreat := Button.new()
var supplies := Button.new()
var _title := FontVariation.new()
var _body := FontVariation.new()
var _turn := 1
var _shield := 0
var _hp := -1


func _ready() -> void:
	name = "CombatHeader"
	custom_minimum_size.y = HEIGHT
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	var weight := TextServerManager.get_primary_interface().name_to_tag("weight")
	_title.base_font = preload("res://assets/fonts/cinzel.ttf")
	_title.variation_opentype = {weight: 650}
	_body.base_font = preload("res://assets/fonts/ebgaramond.ttf")
	_body.variation_opentype = {weight: 600}
	_add_control(supplies, "Expedicao", "", 817, 112)
	_add_control(sound, "Som", "", 937, 54)
	_add_control(retreat, "Recuar", "Confirmar recuo para a cidade", 1000, 73)
	_add_control(deck, "Baralho", "Ver baralho do esquadrão", 1080, 174)
	retreat.text = "Recuar"
	deck.add_theme_font_size_override("font_size", 18)
	deck.add_theme_color_override("font_color", IVORY)
	deck.mouse_entered.connect(queue_redraw)
	deck.mouse_exited.connect(queue_redraw)
	update_sound()


func _add_control(button: Button, id: String, hint: String, x: float, width: float) -> void:
	button.name = id
	button.tooltip_text = hint
	button.flat = true
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.add_theme_font_override("font", _body)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color("#eadcc4"))
	button.add_theme_color_override("font_hover_color", Color("#ffda94"))
	button.add_theme_color_override("font_focus_color", IVORY)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_constant_override("outline_size", 2)
	button.add_theme_color_override("font_outline_color", INK)
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		var st := StyleBoxEmpty.new()
		if button == deck:
			st.content_margin_left = 20.0
		button.add_theme_stylebox_override(state, st)
	button.add_theme_stylebox_override("focus", ThemeUI.focus_ring())
	add_child(button)
	# A âncora esquerda é limitada pela direita atual. Defina o fim primeiro.
	button.set_anchor_and_offset(SIDE_RIGHT, (x + width) / BASE_WIDTH, 0.0)
	button.set_anchor_and_offset(SIDE_LEFT, x / BASE_WIDTH, 0.0)
	button.set_anchor_and_offset(SIDE_BOTTOM, 1.0, 0.0)


func update_sound() -> void:
	sound.text = "Mudo" if AudioManager.muted else "Som"
	sound.tooltip_text = "Ativar som" if AudioManager.muted else "Silenciar"


func refresh(turn: int, shield: int, hp: int = -1) -> void:
	_hp = hp
	_turn = turn
	_shield = shield
	deck.text = "Baralho (%d)" % GameState.run_deck.size()
	if GameState.save_error.is_empty():
		supplies.text = "Andar %d/%d" % [maxi(1, GameState.current_floor), MapGenerator.TOTAL_FLOORS]
		supplies.tooltip_text = "%d Estilhaços  ·  %d Cinzas  ·  %d Relíquias\nVer detalhes da expedição" % [
			GameState.shards, GameState.memory_ash, GameState.relics.size()]
		supplies.add_theme_color_override("font_color", Color("#eadcc4"))
	else:
		supplies.text = "Tentar gravar"
		supplies.tooltip_text = GameState.save_error
		supplies.add_theme_color_override("font_color", Color("#ff917e"))
	update_sound()
	queue_redraw()


func _text(font: Font, value: String, x: float, width: float, px: int, tone := IVORY) -> void:
	var length := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if length > width:
		px = maxi(11, floori(px * width / length))
	var pos := Vector2(x - width * 0.5, HEIGHT * 0.5 + px * 0.333).round()
	draw_string_outline(font, pos, value, HORIZONTAL_ALIGNMENT_CENTER, width, px, 3, INK)
	draw_string(font, pos, value, HORIZONTAL_ALIGNMENT_CENTER, width, px, tone)


func _diamond(x: float, scale_px: float) -> void:
	var c := Vector2(x, HEIGHT * 0.5)
	draw_colored_polygon(PackedVector2Array([c + Vector2.LEFT * scale_px, c + Vector2.UP * scale_px,
			c + Vector2.RIGHT * scale_px, c + Vector2.DOWN * scale_px]), GOLD)


func _draw() -> void:
	if not is_node_ready() or size.x <= 0.0:
		return
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(size.x / BASE_WIDTH, 1.0))
	draw_rect(Rect2(0, 0, BASE_WIDTH, HEIGHT), INK)
	# Fatias dos ornamentos C1, com a coroa alinhada ao turno.
	var src := [6, 169, 268, 305, 535, 745, 975, 1012, 1111, 1274]
	var dst := [0, 48, 302, 317, 699, 767, 1072, 1085, 1237, 1280]
	for i in range(src.size() - 1):
		draw_texture_rect_region(TOP, Rect2(dst[i], -5, dst[i + 1] - dst[i], 52),
				Rect2(src[i], 6, src[i + 1] - src[i], 192))
	var place := "FENDA DE OBSIDIANA" if GameState.current_act == 1 else "ABISMO DO ECLIPSE"
	_text(_title, "ATO %d · %s" % [GameState.current_act, place], 172, 249, 16)

	var current_hp := GameState.squad_hp if _hp<0 else _hp
	var ratio := clampf(float(current_hp) / maxi(1, GameState.squad_max_hp), 0.0, 1.0)
	draw_texture_rect_region(LIFE, Rect2(319, 6, 185, 30), Rect2(Vector2(6, 6), LIFE.get_size() - Vector2(12, 12)))
	if ratio > 0.0:
		draw_texture_rect_region(FILL, Rect2(338, 16, 147 * ratio, 10),
			Rect2(Vector2.ZERO, FILL.get_size() * Vector2(ratio, 1.0)))
	draw_circle(Vector2(510, 19), 4.3, JADE, true, -1, true)
	draw_circle(Vector2(517, 19), 4.3, JADE, true, -1, true)
	draw_colored_polygon(PackedVector2Array([Vector2(506, 20), Vector2(521, 20), Vector2(513.5, 28)]), JADE)
	_text(_body, "%d/%d" % [current_hp, GameState.squad_max_hp], 559, 71, 19, IVORY)
	var tint := ICE if _shield > 0 else Color("#a6b3bb")
	draw_polyline(PackedVector2Array([Vector2(607, 14), Vector2(614, 16), Vector2(613, 23),
		Vector2(607, 29), Vector2(601, 23), Vector2(600, 16), Vector2(607, 14)]), tint, 1.5, true)
	_text(_body, str(_shield), 632, 32, 18, tint)
	_diamond(660, 3.5)
	_text(_title, "TURNO %d" % _turn, 733, 129, 20)
	_diamond(806, 3.5)
	_diamond(933, 2.0)
	_diamond(995, 2.0)

	var glow := Color(1.34, 1.26, 1.14) if deck.is_hovered() else Color.WHITE
	draw_texture_rect_region(DECK_FRAME, Rect2(1080, 3, 174, 36),
		Rect2(Vector2(6, 6), DECK_FRAME.get_size() - Vector2(12, 12)), glow)
	for i in range(2):
		var card := Rect2(1104 + 4*i, 16 - 3*i, 11, 14)
		draw_rect(card, INK)
		draw_rect(card, IVORY, false, 1.2)
	_diamond(1113.5, 2.2)
