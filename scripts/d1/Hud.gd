extends Control
## Interface da arena 5.94D.3. O controlador fornece o estado já resolvido.
## As cartas e o palco ficam em nós irmãos, no mesmo espaço de 1920 x 1080.

signal end_requested()
signal deck_requested()
signal requiem_requested()

const TOP := preload("res://assets/d1/hud/faixa_topo.png")
const PARTY := preload("res://assets/d1/hud/barra_vida_esquadrao.png")
const GREEN := preload("res://assets/d1/hud/barra_vida_preenchimento.png")
const ENEMY := preload("res://assets/d1/hud/moldura_inimigo.png")
const RED := preload("res://assets/d1/hud/barra_inimigo_preenchimento.png")
const DECK := preload("res://assets/d1/hud/painel_baralho.png")
const ORB := preload("res://assets/d1/hud/medalhao_pa.png")
const END_NORMAL := preload("res://assets/d1/hud/botao_fim_turno_normal.png")
const END_HOVER := preload("res://assets/d1/hud/botao_fim_turno_hover.png")
const END_DOWN := preload("res://assets/d1/hud/botao_fim_turno_pressionado.png")
const CINZEL := preload("res://assets/fonts/cinzel.ttf")
const GARAMOND := preload("res://assets/fonts/ebgaramond.ttf")
const DECK_BOX := Rect2(1630, 9, 233, 53)
const END_BOX := Rect2(1584, 862, 312, 118)
const REQUIEM_BOX := Rect2(1594, 780, 292, 68)
const EP_BOX := Rect2(50, 774, 272, 44)
const STANCE_BOX := Rect2(58, 1025, 256, 38)
const TENACITY_BOX := Rect2(1380, 724, 248, 30)
const VULN_BOX := Rect2(1638, 724, 236, 30)

const GOLD := Color("#dcba79")
const IVORY := Color("#fff1d5")
const INK := Color(0.022, 0.015, 0.03, 0.87)
const VITAL := Color("#cef9e4")
const AMETHYST := Color("#b77dff")
const AMETHYST_BRIGHT := Color("#ebd0ff")
const ROSE_STANCE := Color("#e46db4")
const ROSE_BRIGHT := Color("#ffc4eb")
const TENACITY_GOLD := Color("#ebb55a")
const TENACITY_BRIGHT := Color("#ffe5a6")
const BROKEN_CRIMSON := Color("#ff685f")
const VULN_VIOLET := Color("#e06cff")
const BRONZE_LINE := Color("#8c6f48")

var _title := FontVariation.new()
var _body := FontVariation.new()
var _deck := Button.new()
var _end := Button.new()
var _requiem := Button.new()
var _s: Dictionary = {}
var _settings: Node
var _initialized := false
var _disp_hp := 1.0
var _trail_hp := 1.0
var _disp_enemy := 1.0
var _trail_enemy := 1.0
var _disp_stress := 0.0
var _shield_pulse := 0.0
var _party_hit_pulse := 0.0
var _enemy_hit_pulse := 0.0
var _stress_pulse := 0.0
var _stress_cleanse := false
var _ep_pulse := 0.0
var _stance_pulse := 0.0
var _tenacity_pulse := 0.0
var _vuln_pulse := 0.0
var _requiem_ready_pulse := 0.0
var _clock := 0.0
var _cinematic_tuck := 0.0
var _cinematic_tuck_target := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	_settings = get_node_or_null("/root/GameState")
	var weight := TextServerManager.get_primary_interface().name_to_tag("weight")
	_title.base_font = CINZEL
	_title.variation_opentype = {weight: 650}
	_body.base_font = GARAMOND
	_body.variation_opentype = {weight: 600}
	_setup_button(_deck, "Baralho", DECK_BOX, "Ver baralho")
	_setup_button(_end, "EncerrarTurno", END_BOX, "Encerrar turno")
	_setup_button(_requiem, "RequiemSera", REQUIEM_BOX, "Réquiem do Véu Abissal")
	_deck.pressed.connect(func() -> void: deck_requested.emit())
	_end.pressed.connect(func() -> void: end_requested.emit())
	_requiem.pressed.connect(func() -> void: requiem_requested.emit())
	_sync_buttons()


func get_requiem_button_rect() -> Rect2:
	return REQUIEM_BOX


func set_cinematic_tuck(amount: float) -> void:
	_cinematic_tuck_target = clampf(amount, 0.0, 1.0)
	if _is_reduced_motion():
		_cinematic_tuck = _cinematic_tuck_target
		modulate.a = clampf(1.0 - _cinematic_tuck, 0.0, 1.0)


func get_debug_state() -> Dictionary:
	return {
		"ep": _ep(),
		"ep_max": _ep_max(),
		"requiem_cost": _requiem_cost(),
		"sera_stance": _sera_stance(),
		"stance_max": _stance_max(),
		"requiem_ready": _requiem_ready(),
		"requiem_damage_preview": _requiem_damage_preview(),
		"enemy_tenacity": _enemy_tenacity(),
		"enemy_tenacity_max": _enemy_tenacity_max(),
		"enemy_broken": _enemy_broken(),
		"enemy_vulnerable": _enemy_vulnerable(),
		"requiem_box": REQUIEM_BOX,
		"cinematic_tuck": _cinematic_tuck,
		"cinematic_tuck_target": _cinematic_tuck_target,
	}


func _ep() -> int:
	return maxi(0, int(_s.get("ep", 2)))


func _ep_max() -> int:
	return maxi(1, int(_s.get("ep_max", 7)))


func _requiem_cost() -> int:
	return maxi(1, int(_s.get("requiem_cost", 5)))


func _requiem_ready() -> bool:
	if _s.has("requiem_ready"):
		return bool(_s.get("requiem_ready", false))
	var busy := bool(_s.get("busy", false))
	return not busy and _ep() >= _requiem_cost()


func _sera_stance() -> int:
	return maxi(0, int(_s.get("sera_stance", 0)))


func _stance_max() -> int:
	return maxi(1, int(_s.get("stance_max", 4)))


func _requiem_damage_preview() -> int:
	if _s.has("requiem_damage_preview"):
		return int(_s.get("requiem_damage_preview", 25))
	return 25 + _sera_stance() * 2


func _enemy_tenacity_max() -> int:
	return maxi(1, int(_s.get("enemy_tenacity_max", 4)))


func _enemy_tenacity() -> int:
	var tmax := _enemy_tenacity_max()
	return clampi(int(_s.get("enemy_tenacity", tmax)), 0, tmax)


func _enemy_broken() -> bool:
	return bool(_s.get("enemy_broken", false))


func _enemy_vulnerable() -> int:
	return maxi(0, int(_s.get("enemy_vulnerable", 0)))


func _setup_button(btn: Button, id: String, box: Rect2, caption: String) -> void:
	btn.name = id
	btn.position = box.position
	btn.size = box.size
	btn.accessibility_name = caption
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.focus_mode = Control.FOCUS_ALL
	# Moldura, texto e foco são desenhados juntos para manter o encaixe.
	var empty := StyleBoxEmpty.new()
	for key in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		btn.add_theme_stylebox_override(key, empty)
	for changed in [btn.mouse_entered, btn.mouse_exited, btn.focus_entered, btn.focus_exited,
			btn.button_down, btn.button_up]:
		changed.connect(queue_redraw)
	add_child(btn)


func refresh(state: Dictionary) -> void:
	if _s == state:
		return
	var prev := _s
	var prev_ep := maxi(0, int(prev.get("ep", 2)))
	var prev_stance := maxi(0, int(prev.get("sera_stance", 0)))
	var prev_req_ready := bool(prev.get("requiem_ready", false))
	var prev_tmax := maxi(1, int(prev.get("enemy_tenacity_max", 4)))
	var prev_ten := clampi(int(prev.get("enemy_tenacity", prev_tmax)), 0, prev_tmax)
	var prev_broken := bool(prev.get("enemy_broken", false))
	var prev_vuln := maxi(0, int(prev.get("enemy_vulnerable", 0)))

	_s = state.duplicate()
	var hp_r := clampf(float(_s.hp) / maxf(1.0, float(_s.max_hp)), 0.0, 1.0)
	var enemy_r := clampf(float(_s.enemy_hp) / maxf(1.0, float(_s.enemy_max)), 0.0, 1.0)
	var stress_r := clampf(float(_s.stress) / 100.0, 0.0, 1.0)
	var reduced := _is_reduced_motion()
	var is_reset := not _initialized or prev.is_empty() or int(_s.turn) < int(prev.get("turn", 1)) \
		or (int(_s.turn) == 1 and int(_s.hp) == int(_s.max_hp) and int(_s.enemy_hp) == int(_s.enemy_max) \
			and (int(prev.get("enemy_hp", _s.enemy_max)) < int(_s.enemy_max) or int(prev.get("hp", _s.max_hp)) < int(_s.max_hp) \
				or prev_vuln > 0 or prev_broken))
	if is_reset or reduced:
		_initialized = true
		_disp_hp = hp_r
		_trail_hp = hp_r
		_disp_enemy = enemy_r
		_trail_enemy = enemy_r
		_disp_stress = stress_r
		_shield_pulse = 0.0
		_party_hit_pulse = 0.0
		_enemy_hit_pulse = 0.0
		_stress_pulse = 0.0
		_stress_cleanse = false
		_ep_pulse = 0.0
		_stance_pulse = 0.0
		_tenacity_pulse = 0.0
		_vuln_pulse = 0.0
		_requiem_ready_pulse = 0.0
	else:
		if int(_s.shield) > int(prev.get("shield", 0)):
			_shield_pulse = 1.0
		if int(_s.hp) < int(prev.get("hp", _s.hp)):
			_party_hit_pulse = 1.0
		if int(_s.enemy_hp) < int(prev.get("enemy_hp", _s.enemy_hp)):
			_enemy_hit_pulse = 1.0
		if int(_s.stress) != int(prev.get("stress", 0)):
			_stress_pulse = 1.0
			_stress_cleanse = int(_s.stress) < int(prev.get("stress", 0))
		if _ep() > prev_ep:
			_ep_pulse = 1.0
		if _sera_stance() > prev_stance:
			_stance_pulse = 1.0
		if _requiem_ready() and not prev_req_ready:
			_requiem_ready_pulse = 1.0
		if _enemy_tenacity() < prev_ten or (_enemy_broken() and not prev_broken):
			_tenacity_pulse = 1.0
		if _enemy_vulnerable() > prev_vuln:
			_vuln_pulse = 1.0
	_sync_buttons()
	queue_redraw()


func _is_reduced_motion() -> bool:
	if _settings == null and is_inside_tree():
		_settings = get_node_or_null("/root/GameState")
	return _settings != null and bool(_settings.get("reduced_motion"))


func _process(delta: float) -> void:
	var dt := clampf(delta, 0.0, 0.05)
	var reduced := _is_reduced_motion()

	if absf(_cinematic_tuck - _cinematic_tuck_target) > 0.0005:
		if reduced:
			_cinematic_tuck = _cinematic_tuck_target
		else:
			var tuck_k := 1.0 - exp(-11.0 * dt)
			_cinematic_tuck = _cinematic_tuck_target if absf(_cinematic_tuck - _cinematic_tuck_target) < 0.002 else lerpf(_cinematic_tuck, _cinematic_tuck_target, tuck_k)
		modulate.a = clampf(1.0 - _cinematic_tuck, 0.0, 1.0)

	if not _initialized or _s.is_empty():
		return
	var hp_r := clampf(float(_s.hp) / maxf(1.0, float(_s.max_hp)), 0.0, 1.0)
	var enemy_r := clampf(float(_s.enemy_hp) / maxf(1.0, float(_s.enemy_max)), 0.0, 1.0)
	var stress_r := clampf(float(_s.stress) / 100.0, 0.0, 1.0)
	var dirty := false
	if reduced:
		if _disp_hp != hp_r or _trail_hp != hp_r or _disp_enemy != enemy_r or _trail_enemy != enemy_r \
				or _disp_stress != stress_r or _shield_pulse > 0.0 or _party_hit_pulse > 0.0 \
				or _enemy_hit_pulse > 0.0 or _stress_pulse > 0.0 or _ep_pulse > 0.0 \
				or _stance_pulse > 0.0 or _tenacity_pulse > 0.0 or _vuln_pulse > 0.0 \
				or _requiem_ready_pulse > 0.0:
			_disp_hp = hp_r
			_trail_hp = hp_r
			_disp_enemy = enemy_r
			_trail_enemy = enemy_r
			_disp_stress = stress_r
			_shield_pulse = 0.0
			_party_hit_pulse = 0.0
			_enemy_hit_pulse = 0.0
			_stress_pulse = 0.0
			_ep_pulse = 0.0
			_stance_pulse = 0.0
			_tenacity_pulse = 0.0
			_vuln_pulse = 0.0
			_requiem_ready_pulse = 0.0
			dirty = true
	else:
		var fast := 1.0 - exp(-14.0 * dt)
		var slow := 1.0 - exp(-5.0 * dt)
		var stress_k := 1.0 - exp(-11.0 * dt)
		var next_hp := hp_r if absf(_disp_hp - hp_r) < 0.001 else lerpf(_disp_hp, hp_r, fast)
		var next_trail_hp := hp_r if _trail_hp <= next_hp + 0.001 else lerpf(_trail_hp, next_hp, slow)
		var next_enemy := enemy_r if absf(_disp_enemy - enemy_r) < 0.001 else lerpf(_disp_enemy, enemy_r, fast)
		var next_trail_enemy := enemy_r if _trail_enemy <= next_enemy + 0.001 else lerpf(_trail_enemy, next_enemy, slow)
		var next_stress := stress_r if absf(_disp_stress - stress_r) < 0.001 else lerpf(_disp_stress, stress_r, stress_k)
		var next_shield_p := maxf(0.0, _shield_pulse - 2.6 * dt)
		var next_party_p := maxf(0.0, _party_hit_pulse - 3.0 * dt)
		var next_enemy_p := maxf(0.0, _enemy_hit_pulse - 3.0 * dt)
		var next_stress_p := maxf(0.0, _stress_pulse - 2.6 * dt)
		var next_ep_p := maxf(0.0, _ep_pulse - 2.4 * dt)
		var next_stance_p := maxf(0.0, _stance_pulse - 2.4 * dt)
		var next_ten_p := maxf(0.0, _tenacity_pulse - 2.6 * dt)
		var next_vuln_p := maxf(0.0, _vuln_pulse - 2.4 * dt)
		var next_req_p := maxf(0.0, _requiem_ready_pulse - 2.0 * dt)
		var ambient_live := _requiem_ready() or _ep() >= _requiem_cost() or _enemy_broken() or _enemy_vulnerable() > 0
		if ambient_live:
			_clock = fmod(_clock + dt, TAU * 16.0)
			dirty = true
		dirty = dirty or next_hp != _disp_hp or next_trail_hp != _trail_hp \
			or next_enemy != _disp_enemy or next_trail_enemy != _trail_enemy \
			or next_stress != _disp_stress \
			or next_shield_p != _shield_pulse or next_party_p != _party_hit_pulse \
			or next_enemy_p != _enemy_hit_pulse or next_stress_p != _stress_pulse \
			or next_ep_p != _ep_pulse or next_stance_p != _stance_pulse \
			or next_ten_p != _tenacity_pulse or next_vuln_p != _vuln_pulse \
			or next_req_p != _requiem_ready_pulse
		_disp_hp = next_hp
		_trail_hp = next_trail_hp
		_disp_enemy = next_enemy
		_trail_enemy = next_trail_enemy
		_disp_stress = next_stress
		_shield_pulse = next_shield_p
		_party_hit_pulse = next_party_p
		_enemy_hit_pulse = next_enemy_p
		_stress_pulse = next_stress_p
		_ep_pulse = next_ep_p
		_stance_pulse = next_stance_p
		_tenacity_pulse = next_ten_p
		_vuln_pulse = next_vuln_p
		_requiem_ready_pulse = next_req_p
	if dirty:
		queue_redraw()


func _sync_buttons() -> void:
	var busy := _s.is_empty() or bool(_s.get("busy", false))
	for btn in [_deck, _end]:
		btn.disabled = busy
		btn.mouse_default_cursor_shape = Control.CURSOR_ARROW if busy else Control.CURSOR_POINTING_HAND
	_requiem.disabled = busy
	if busy:
		_requiem.mouse_default_cursor_shape = Control.CURSOR_ARROW
	elif _requiem_ready():
		_requiem.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	else:
		_requiem.mouse_default_cursor_shape = Control.CURSOR_FORBIDDEN


func _draw() -> void:
	if _s.is_empty() or not is_node_ready():
		return
	_draw_header()
	_draw_enemy()
	_draw_tray()


# Centro óptico calculado pelas maiúsculas, não pela altura total da fonte.
func _text(font: Font, value: String, x: float, y: float, width: float, px: int, color: Color = IVORY) -> void:
	var length := font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if length > width:
		px = maxi(12, floori(px * width / length))
	var pos := Vector2(x - width * 0.5, y + px * 0.333).round()
	draw_string_outline(font, pos + Vector2(0, 1), value, HORIZONTAL_ALIGNMENT_CENTER, width, px, 3, INK)
	draw_string(font, pos, value, HORIZONTAL_ALIGNMENT_CENTER, width, px, color)


func _frame(tex: Texture2D, box: Rect2, tint: Color = Color.WHITE) -> void:
	# A transparência externa das peças do pacote C1 mede seis pixels.
	draw_texture_rect_region(tex, box, Rect2(Vector2(6, 6), tex.get_size() - Vector2(12, 12)), tint)


func _bar(tex: Texture2D, box: Rect2, progress: float) -> void:
	var fraction := clampf(progress, 0.0, 1.0)
	if fraction > 0.0:
		var clip := Vector2(fraction, 1.0)
		draw_texture_rect_region(tex, Rect2(box.position, box.size * clip),
				Rect2(Vector2.ZERO, tex.get_size() * clip))


func _diamond(x: float, y: float, radius: float, ink: Color) -> void:
	draw_colored_polygon(PackedVector2Array([Vector2(x - radius, y), Vector2(x, y - radius * 0.74),
		Vector2(x + radius, y), Vector2(x, y + radius * 0.74)]), ink)


func _star4(x: float, y: float, radius: float, ink: Color) -> void:
	var inner := radius * 0.28
	draw_colored_polygon(PackedVector2Array([
		Vector2(x, y - radius), Vector2(x + inner, y - inner),
		Vector2(x + radius, y), Vector2(x + inner, y + inner),
		Vector2(x, y + radius), Vector2(x - inner, y + inner),
		Vector2(x - radius, y), Vector2(x - inner, y - inner),
	]), ink)


func _chamfer_points(box: Rect2, cut: float) -> PackedVector2Array:
	var x0 := box.position.x
	var y0 := box.position.y
	var x1 := box.end.x
	var y1 := box.end.y
	var c := minf(cut, minf(box.size.x, box.size.y) * 0.45)
	return PackedVector2Array([
		Vector2(x0 + c, y0), Vector2(x1 - c, y0),
		Vector2(x1, y0 + c), Vector2(x1, y1 - c),
		Vector2(x1 - c, y1), Vector2(x0 + c, y1),
		Vector2(x0, y1 - c), Vector2(x0, y0 + c),
	])


func _closed_loop(pts: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array(pts)
	if not pts.is_empty():
		out.append(pts[0])
	return out


func _gothic_plaque(box: Rect2, cut: float, top_col: Color, bot_col: Color, border_col: Color, inner_col: Color, border_w: float = 1.6) -> void:
	var pts := _chamfer_points(box, cut)
	var mid_col := top_col.lerp(bot_col, 0.5)
	draw_polygon(pts, PackedColorArray([
		top_col, top_col, mid_col, mid_col,
		bot_col, bot_col, mid_col, mid_col,
	]))
	draw_polyline(_closed_loop(pts), border_col, border_w, true)
	var inset := box.grow(-3.0)
	if inset.size.x > 8.0 and inset.size.y > 6.0:
		var inner_pts := _chamfer_points(inset, maxf(2.0, cut - 1.5))
		draw_polyline(_closed_loop(inner_pts), inner_col, 1.0, true)


func _draw_crystal_gem(center: Vector2, rx: float, ry: float, lit: bool, glow: float, accent: Color, bright: Color) -> void:
	var top := Vector2(center.x, center.y - ry)
	var right := Vector2(center.x + rx, center.y)
	var bot := Vector2(center.x, center.y + ry)
	var left := Vector2(center.x - rx, center.y)
	var poly := PackedVector2Array([top, right, bot, left])
	if lit:
		if glow > 0.01:
			draw_circle(center, maxf(rx, ry) * (1.28 + 0.34 * glow), Color(accent.r, accent.g, accent.b, 0.24 * glow))
		draw_colored_polygon(poly, accent.darkened(0.24))
		draw_colored_polygon(PackedVector2Array([top, center, left]), bright)
		draw_colored_polygon(PackedVector2Array([top, right, center]), accent.lightened(0.18))
		var core := PackedVector2Array([
			Vector2(center.x, center.y - ry * 0.42),
			Vector2(center.x + rx * 0.42, center.y),
			Vector2(center.x, center.y + ry * 0.42),
			Vector2(center.x - rx * 0.42, center.y),
		])
		draw_colored_polygon(core, IVORY.lerp(bright, 0.45))
		draw_polyline(_closed_loop(poly), bright.lerp(GOLD, 0.35), 1.2, true)
	else:
		draw_colored_polygon(poly, Color(0.055, 0.045, 0.095, 0.92))
		draw_polyline(_closed_loop(poly), Color(0.42, 0.36, 0.48, 0.72), 1.1, true)


func _ambient_wave(speed: float) -> float:
	if _is_reduced_motion():
		return 0.62
	return 0.5 + 0.5 * sin(_clock * speed)


func _draw_header() -> void:
	# Dividir a faixa entre os ornamentos mantém a coroa e os cantos proporcionais.
	draw_polygon(PackedVector2Array([Vector2(0,0), Vector2(1920,0), Vector2(1920,100), Vector2(0,100)]),
		PackedColorArray([INK, INK, Color(INK,0.0), Color(INK,0.0)]))
	var src := [6, 169, 268, 305, 535, 745, 975, 1012, 1111, 1274]
	var dst := [0, 70, 397, 414, 911, 1009, 1580, 1597, 1850, 1920]
	for i in range(src.size() - 1):
		draw_texture_rect_region(TOP, Rect2(dst[i], 0, dst[i+1] - dst[i], 70),
				Rect2(src[i], 6, src[i+1] - src[i], 192))
	_text(_title, "ATO 1 · FENDA DE OBSIDIANA", 233, 35, 318, 21)
	var party_tint := Color(1.0 + 0.22 * _party_hit_pulse, 1.0 - 0.10 * _party_hit_pulse, 1.0 - 0.10 * _party_hit_pulse)
	_frame(PARTY, Rect2(418, 13, 251, 44), party_tint)
	if _trail_hp > _disp_hp + 0.002:
		draw_rect(Rect2(443.0 + 201.0 * _disp_hp, 29.0, 201.0 * (_trail_hp - _disp_hp), 14.0), Color(1.0, 0.70, 0.66, 0.76))
	_bar(GREEN, Rect2(443, 29, 201, 14), _disp_hp)
	# Coração e escudo dispensam uma fonte de ícones do sistema.
	var jade := Color("#69dcac").lerp(Color("#ff8e84"), _party_hit_pulse * 0.65)
	draw_circle(Vector2(680, 32), 5.5, jade, true, -1, true)
	draw_circle(Vector2(689, 32), 5.5, jade, true, -1, true)
	draw_colored_polygon(PackedVector2Array([Vector2(675,34), Vector2(694,34), Vector2(684.5,45)]), jade)
	_text(_body, "%s/%s" % [_s.hp, _s.max_hp], 743, 35, 88, 25, VITAL.lerp(Color("#ffb5ad"), _party_hit_pulse * 0.55))
	var base_shield := Color("#97ddfa") if int(_s.shield) > 0 else Color("#a2b5c3")
	var shield_color := base_shield.lerp(Color("#e0f8ff"), _shield_pulse * 0.75)
	if _shield_pulse > 0.01:
		draw_circle(Vector2(816, 35), 11.0 + 5.0 * (1.0 - _shield_pulse), Color(0.62, 0.90, 1.0, 0.28 * _shield_pulse))
	draw_polyline(PackedVector2Array([Vector2(816,25), Vector2(825,28), Vector2(824,38),
		Vector2(816,45), Vector2(808,38), Vector2(807,28), Vector2(816,25)]), shield_color, 2.4 + 0.8 * _shield_pulse, true)
	_text(_body, str(_s.shield), 847, 35, 36, 25, shield_color)
	_text(_title, "TURNO %s" % _s.turn, 960, 35, 170, 27)
	_diamond(1064, 35, 5, GOLD)
	_draw_stress()
	_draw_deck()


func _draw_stress() -> void:
	var base_tone := Color("#ff958a") if int(_s.stress) >= 75 else Color("#d7b8ed")
	var pulse_target := Color("#8ee9ff") if _stress_cleanse else Color("#f4c9ff")
	var tone := base_tone.lerp(pulse_target, _stress_pulse * 0.55)
	_text(_body, "Estresse de Sera", 1205, 35, 176, 24)
	var stress := clampf(_disp_stress, 0.0, 1.0)
	draw_rect(Rect2(1304, 29, 154, 13), INK)
	draw_rect(Rect2(1305, 30, 152.0 * stress, 11), tone)
	var border_col := Color("#9d8463").lerp(pulse_target, _stress_pulse * 0.45)
	draw_rect(Rect2(1304, 29, 154, 13), border_col, false, 1.5)
	_text(_body, "%s/100" % _s.stress, 1516, 35, 84, 23, tone)


func _draw_deck() -> void:
	var hot := _deck.is_hovered() and not _deck.disabled
	_frame(DECK, DECK_BOX, Color(1.32, 1.26, 1.17) if hot else Color.WHITE)
	var fg := Color.WHITE if hot else IVORY
	for i in range(2):
		var origin := Vector2(1670 + i*5, 26 - i*3)
		draw_rect(Rect2(origin, Vector2(16, 22)), Color("#16161a"))
		draw_rect(Rect2(origin, Vector2(16, 22)), fg, false, 1.7)
	_diamond(1683, 34, 4, GOLD)
	_text(_body, "Baralho (%s)" % _s.deck, 1766, 35, 140, 24, fg)
	if _deck.has_focus() and not _deck.disabled:
		draw_line(Vector2(1670, 56),Vector2(1820, 56),GOLD, 2.5)


func _draw_enemy() -> void:
	var under := Color(0.028, 0.017, 0.035, 0.87)
	# Veladura curta atrás das letras para separar o nome das garras e reflexos.
	var fade := Color(under, 0.0)
	draw_polygon(PackedVector2Array([Vector2(1380,596), Vector2(1835,596), Vector2(1814,629),
		Vector2(1398,629)]), PackedColorArray([fade,fade,under,under]))
	draw_polygon(PackedVector2Array([Vector2(1398,629), Vector2(1814,629), Vector2(1814,653),
		Vector2(1398,653)]), PackedColorArray([under,under,under,under]))
	draw_polygon(PackedVector2Array([Vector2(1398,653), Vector2(1814,653), Vector2(1835,687),
		Vector2(1380,687)]), PackedColorArray([under,under,fade,fade]))
	for l in [0,1]:
		var inner := 1398 if l == 0 else 1814
		var outer := 1312 if l == 0 else 1900
		var corner := 1380 if l == 0 else 1835
		draw_polygon(PackedVector2Array([Vector2(corner,596), Vector2(inner,629),
			Vector2(inner,653),Vector2(corner,687),Vector2(outer,642)]),
			PackedColorArray([fade,under,under,fade,fade]))
	_text(_body, "Predador da Espiral", 1520, 641, 285, 31)
	_diamond(1667, 642, 5, GOLD)
	var rose := Color("#ffaca2")
	var intent := "Ataque %s" % _s.intent if int(_s.intent) > 0 else "Em guarda"
	if int(_s.enemy_hp) <= 0:
		intent = "Derrotado"
	_text(_body, intent, 1761, 642, 152, 25, rose)
	var enemy_tint := Color(1.0 + 0.25 * _enemy_hit_pulse, 1.0 + 0.06 * _enemy_hit_pulse, 1.0 + 0.06 * _enemy_hit_pulse)
	_frame(ENEMY, Rect2(1348, 654, 524, 67), enemy_tint)
	if _trail_enemy > _disp_enemy + 0.002:
		draw_rect(Rect2(1394.0 + 398.0 * _disp_enemy, 679.0, 398.0 * (_trail_enemy - _disp_enemy), 19.0), Color(1.0, 0.82, 0.58, 0.78))
	_bar(RED, Rect2(1394, 679, 398, 19), _disp_enemy)
	_text(_body, str(maxi(0,int(_s.enemy_hp))), 1826, 689, 55, 28)
	_draw_enemy_status()


func _draw_enemy_status() -> void:
	var ten_val := _enemy_tenacity()
	var ten_max := _enemy_tenacity_max()
	var broken := _enemy_broken()
	var vuln := _enemy_vulnerable()
	var cy := TENACITY_BOX.get_center().y

	if broken:
		var wave := _ambient_wave(4.4)
		var halo_a := 0.16 + 0.12 * wave + 0.22 * _tenacity_pulse
		draw_polyline(_closed_loop(_chamfer_points(TENACITY_BOX.grow(2.5), 7.5)),
			Color(BROKEN_CRIMSON.r, BROKEN_CRIMSON.g, BROKEN_CRIMSON.b, halo_a), 2.8, true)
		var border := BROKEN_CRIMSON.lerp(GOLD, 0.45 + 0.22 * wave)
		_gothic_plaque(TENACITY_BOX, 6.0, Color(0.31, 0.07, 0.11, 0.95), Color(0.16, 0.03, 0.07, 0.96),
			border, Color(GOLD.r, GOLD.g, GOLD.b, 0.42), 1.8)
		_diamond(1399.0, cy, 5.5, GOLD)
		_diamond(1609.0, cy, 5.5, GOLD)
		_text(_title, "QUEBRADO · 1,5×", 1504.0, cy, 196.0, 17, Color("#ffe8bc"))
	else:
		var pulse_tint := _tenacity_pulse
		var border := Color("#9d7d4b").lerp(BROKEN_CRIMSON.lerp(GOLD, 0.5), pulse_tint * 0.75)
		_gothic_plaque(TENACITY_BOX, 6.0, Color(0.085, 0.062, 0.125, 0.91), Color(0.045, 0.032, 0.072, 0.94),
			border, Color(0.75, 0.60, 0.36, 0.30), 1.4)
		_text(_body, "Tenacidade", 1431.0, cy, 88.0, 18, Color("#f2dab0"))
		var span_x := 1480.0
		var span_w := 102.0
		var gap := 4.5
		var seg_w := (span_w - gap * float(ten_max - 1)) / float(ten_max)
		var seg_h := 11.0
		for i in ten_max:
			var seg := Rect2(span_x + float(i) * (seg_w + gap), cy - seg_h * 0.5, seg_w, seg_h)
			var pts := _chamfer_points(seg, 2.6)
			if i < ten_val:
				var fill := TENACITY_GOLD.lerp(TENACITY_BRIGHT, pulse_tint * 0.35)
				draw_colored_polygon(pts, fill)
				draw_rect(Rect2(seg.position.x + 2.5, seg.position.y + 1.5, seg.size.x - 5.0, 3.0),
					Color(TENACITY_BRIGHT.r, TENACITY_BRIGHT.g, TENACITY_BRIGHT.b, 0.72))
				draw_polyline(_closed_loop(pts), TENACITY_BRIGHT, 1.0, true)
			else:
				var empty_fill := Color(0.06, 0.045, 0.09, 0.92)
				if pulse_tint > 0.01 and i == ten_val:
					empty_fill = empty_fill.lerp(BROKEN_CRIMSON, pulse_tint * 0.65)
				draw_colored_polygon(pts, empty_fill)
				draw_polyline(_closed_loop(pts), Color(0.48, 0.39, 0.28, 0.72), 1.0, true)
		_text(_body, "%d/%d" % [ten_val, ten_max], 1605.0, cy, 40.0, 18, TENACITY_BRIGHT)

	if vuln > 0:
		var vwave := _ambient_wave(3.8)
		if _vuln_pulse > 0.01:
			draw_polyline(_closed_loop(_chamfer_points(VULN_BOX.grow(2.0 + 4.5 * (1.0 - _vuln_pulse)), 8.0)),
				Color(VULN_VIOLET.r, VULN_VIOLET.g, VULN_VIOLET.b, 0.45 * _vuln_pulse), 2.4, true)
		var v_border := VULN_VIOLET.lerp(Color("#ff7eb6"), 0.35 + 0.20 * vwave)
		_gothic_plaque(VULN_BOX, 6.0, Color(0.24, 0.06, 0.31, 0.94), Color(0.13, 0.03, 0.19, 0.96),
			v_border, Color(AMETHYST_BRIGHT.r, AMETHYST_BRIGHT.g, AMETHYST_BRIGHT.b, 0.36), 1.7)
		_star4(1654.0, cy, 5.8, Color("#ff9ad0"))
		_text(_body, "VULNERÁVEL ×%d (1,5×)" % vuln, 1765.0, cy, 200.0, 18, Color("#ffe3fa"))


func _draw_tray() -> void:
	# Um pouco da pedra molhada aparece sob a bandeja. O topo fica livre para os pés.
	var head := Color(0.033, 0.034, 0.061, 0.89)
	var foot := Color(0.032, 0.024, 0.047, 0.98)
	draw_polygon(PackedVector2Array([Vector2(0,762), Vector2(1920,762), Vector2(1920,1080), Vector2(0,1080)]),
			PackedColorArray([head,head,foot,foot]))
	draw_line(Vector2(0,763),Vector2(1920,763), Color("#c29a64"), 2.0)
	draw_line(Vector2(0,767),Vector2(1920,767), Color("#695034"), 1.0)
	draw_line(Vector2(0,1074),Vector2(1920,1074), Color("#907044"), 1.5)
	for x in [29, 340, 1580, 1891]:
		_diamond(x, 764, 7, GOLD)
		_diamond(x, 1074, 5, GOLD)
	# Pequenas cantoneiras nas extremidades, sem invadir o espaço das cartas.
	for x in [0,1920]:
		var side := 1 if x == 0 else -1
		for y in [767,1074]:
			var dy := 1 if y == 767 else -1
			draw_polyline(PackedVector2Array([Vector2(x, y + 48 * dy),Vector2(x + 15 * side, y + 25 * dy),
				Vector2(x + 17 * side, y + 12 * dy), Vector2(x + 29 * side, y + 9 * dy), Vector2(x + 50 * side, y)]),
				Color("#96774c"), 1.5, true)
			_diamond(x + side*17, y + dy*12, 5, GOLD)
	_draw_ep_gauge()
	draw_texture_rect(ORB, Rect2(61,824,250,196), false)
	var energy_color := Color("#ffe5bc") if int(_s.energy) == 0 else IVORY
	_text(_body, str(_s.energy), 186, 903, 104, 63, energy_color)
	_text(_title, "PA", 186, 950, 82, 24, GOLD)
	_draw_sera_stance()
	_draw_requiem_button()
	_draw_end_turn()


func _draw_ep_gauge() -> void:
	var ep := _ep()
	var ep_max := _ep_max()
	var req_cost := _requiem_cost()
	var charged := ep >= req_cost
	var wave := _ambient_wave(3.4) if charged else 0.0
	var cy := EP_BOX.get_center().y

	if charged:
		draw_polyline(_closed_loop(_chamfer_points(EP_BOX.grow(2.5), 9.5)),
			Color(AMETHYST.r, AMETHYST.g, AMETHYST.b, 0.22 + 0.16 * wave + 0.22 * _ep_pulse), 2.8, true)

	var top_col := Color(0.14, 0.075, 0.23, 0.94) if charged else Color(0.075, 0.058, 0.118, 0.92)
	var bot_col := Color(0.08, 0.04, 0.14, 0.96) if charged else Color(0.042, 0.032, 0.072, 0.95)
	var border_col := GOLD.lerp(AMETHYST_BRIGHT, 0.35 + 0.30 * wave) if charged else BRONZE_LINE.lerp(AMETHYST, _ep_pulse * 0.55)
	var inner_col := Color(AMETHYST_BRIGHT.r, AMETHYST_BRIGHT.g, AMETHYST_BRIGHT.b, 0.34) if charged else Color(0.68, 0.54, 0.38, 0.24)
	_gothic_plaque(EP_BOX, 8.0, top_col, bot_col, border_col, inner_col, 1.8 if charged else 1.4)

	var ep_label_col := GOLD.lerp(AMETHYST_BRIGHT, 0.38 * wave) if charged else GOLD
	_text(_title, "EP", 74.0, cy, 36.0, 18, ep_label_col)

	var start_x := 104.0
	var step_x := 24.0
	for i in ep_max:
		var cx := start_x + float(i) * step_x
		var lit := i < ep
		var glow := 0.0
		if lit:
			if charged:
				glow = 0.42 + 0.32 * wave
			if _ep_pulse > 0.01 and i == ep - 1:
				glow = maxf(glow, _ep_pulse)
		var gem_accent := AMETHYST.lerp(GOLD, 0.22 * wave) if charged else AMETHYST
		_draw_crystal_gem(Vector2(cx, cy), 7.5, 10.5, lit, glow, gem_accent, AMETHYST_BRIGHT)

	# Marca sutil do limiar de 5 EP da Suprema entre o 5º e o 6º cristal.
	if req_cost > 0 and req_cost < ep_max:
		var notch_x := start_x + (float(req_cost) - 0.5) * step_x
		var notch_col := GOLD.lerp(AMETHYST_BRIGHT, 0.45 * wave) if charged else Color(0.76, 0.61, 0.39, 0.68)
		draw_line(Vector2(notch_x, cy - 11.5), Vector2(notch_x, cy + 11.5), notch_col, 1.3, true)
		_diamond(notch_x, cy - 12.2, 2.2, notch_col)
		_diamond(notch_x, cy + 12.2, 2.2, notch_col)

	var count_col := AMETHYST_BRIGHT.lerp(IVORY, 0.35) if charged else IVORY
	_text(_body, "%d/%d" % [ep, ep_max], 288.0, cy, 56.0, 21, count_col)


func _draw_sera_stance() -> void:
	var stance := _sera_stance()
	var stance_max := _stance_max()
	var has_stance := stance > 0
	var cy := STANCE_BOX.get_center().y

	var top_col := Color(0.14, 0.065, 0.17, 0.93) if has_stance else Color(0.068, 0.054, 0.105, 0.90)
	var bot_col := Color(0.075, 0.036, 0.105, 0.96) if has_stance else Color(0.04, 0.03, 0.066, 0.94)
	var border_col := ROSE_STANCE.lerp(GOLD, 0.42) if has_stance else Color("#735c46")
	border_col = border_col.lerp(ROSE_BRIGHT, _stance_pulse * 0.65)
	var inner_col := Color(ROSE_BRIGHT.r, ROSE_BRIGHT.g, ROSE_BRIGHT.b, 0.28) if has_stance else Color(0.60, 0.49, 0.36, 0.20)
	_gothic_plaque(STANCE_BOX, 7.0, top_col, bot_col, border_col, inner_col, 1.5 if has_stance else 1.25)

	var star_col := ROSE_BRIGHT if has_stance else Color("#9f86a8")
	_star4(75.0, cy, 6.2, star_col)
	_text(_body, "Postura", 123.0, cy, 78.0, 19, ROSE_BRIGHT.lerp(IVORY, 0.35) if has_stance else Color("#cfc3d8"))

	for i in stance_max:
		var px := 180.0 + float(i) * 23.0
		var lit := i < stance
		var glow := 0.28 if lit else 0.0
		if lit and _stance_pulse > 0.01 and i == stance - 1:
			glow = maxf(glow, _stance_pulse)
		_draw_crystal_gem(Vector2(px, cy), 6.4, 8.4, lit, glow, ROSE_STANCE, ROSE_BRIGHT)

	var count_col := ROSE_BRIGHT if has_stance else Color("#b8adc4")
	_text(_body, "%d/%d" % [stance, stance_max], 285.0, cy, 44.0, 19, count_col)


func _draw_requiem_button() -> void:
	var busy := _requiem.disabled
	var ready := _requiem_ready() and not busy
	var pressed := _requiem.is_pressed() and not busy
	var lit := (_requiem.is_hovered() or _requiem.has_focus()) and not busy
	var box := REQUIEM_BOX
	if pressed:
		box.position.y += 2.0

	var ep := _ep()
	var req_cost := _requiem_cost()
	var dmg_preview := _requiem_damage_preview()
	var wave := _ambient_wave(3.6) if ready else 0.0
	var cy := box.get_center().y

	if ready:
		var burst := _requiem_ready_pulse
		for ring in range(3):
			var grow := 2.0 + float(ring) * 2.6 + burst * 4.0
			var alpha := (0.20 - float(ring) * 0.055) * (0.65 + 0.35 * wave) + burst * 0.16
			var ring_col := AMETHYST.lerp(GOLD, 0.28 if ring == 0 else 0.0)
			draw_polyline(_closed_loop(_chamfer_points(box.grow(grow), 15.0 + float(ring) * 1.5)),
				Color(ring_col.r, ring_col.g, ring_col.b, clampf(alpha, 0.0, 0.55)), 2.2, true)

	var top_col: Color
	var bot_col: Color
	var border_col: Color
	var inner_col: Color
	if ready:
		top_col = Color(0.24, 0.10, 0.39, 0.97) if lit else Color(0.17, 0.075, 0.29, 0.96)
		bot_col = Color(0.11, 0.045, 0.21, 0.98) if lit else Color(0.085, 0.036, 0.16, 0.98)
		border_col = GOLD.lerp(AMETHYST_BRIGHT, 0.30 + 0.32 * wave + 0.25 * float(lit))
		inner_col = Color(AMETHYST_BRIGHT.r, AMETHYST_BRIGHT.g, AMETHYST_BRIGHT.b, 0.48 + 0.18 * wave)
	elif busy:
		top_col = Color(0.08, 0.07, 0.11, 0.90)
		bot_col = Color(0.05, 0.045, 0.08, 0.93)
		border_col = Color("#5a4d42")
		inner_col = Color(0.45, 0.38, 0.36, 0.20)
	else:
		top_col = Color(0.125, 0.092, 0.18, 0.94) if lit else Color(0.095, 0.072, 0.145, 0.94)
		bot_col = Color(0.068, 0.05, 0.108, 0.96) if lit else Color(0.052, 0.04, 0.086, 0.96)
		border_col = Color("#9b7e58") if lit else Color("#786147")
		inner_col = Color(0.62, 0.50, 0.68, 0.26)

	_gothic_plaque(box, 14.0, top_col, bot_col, border_col, inner_col, 2.2 if ready else 1.6)

	# Pontas góticas laterais e diamantes superior/inferior alinhados ao eixo de ENCERRAR TURNO.
	var tip_col := border_col
	_diamond(box.position.x + 1.0, cy, 5.5 if ready else 4.5, tip_col)
	_diamond(box.end.x - 1.0, cy, 5.5 if ready else 4.5, tip_col)
	_diamond(1740.0, box.position.y + 1.0, 5.0 if ready else 4.0, GOLD if ready else border_col)
	_diamond(1740.0, box.end.y - 1.0, 5.0 if ready else 4.0, GOLD if ready else border_col)

	# Brilho cristalino sutil quando a Suprema está pronta (estático em reduced_motion).
	if ready and not _is_reduced_motion():
		var sweep := fmod(_clock * 0.42, 1.0)
		var sx := lerpf(box.position.x + 28.0, box.end.x - 28.0, sweep)
		var sheen_a := sin(sweep * PI) * 0.16
		draw_polygon(PackedVector2Array([
			Vector2(sx - 18.0, box.position.y + 5.0),
			Vector2(sx + 6.0, box.position.y + 5.0),
			Vector2(sx - 8.0, box.end.y - 5.0),
			Vector2(sx - 32.0, box.end.y - 5.0),
		]), PackedColorArray([
			Color(AMETHYST_BRIGHT.r, AMETHYST_BRIGHT.g, AMETHYST_BRIGHT.b, sheen_a),
			Color(IVORY.r, IVORY.g, IVORY.b, sheen_a * 0.7),
			Color(AMETHYST.r, AMETHYST.g, AMETHYST.b, sheen_a * 0.5),
			Color(AMETHYST.r, AMETHYST.g, AMETHYST.b, 0.0),
		]))

	# Barra discreta de carregamento de EP no rodapé interno quando ainda faltam EP.
	if not ready:
		var prog := clampf(float(ep) / float(req_cost), 0.0, 1.0)
		var bar_x := box.position.x + 18.0
		var bar_w := box.size.x - 36.0
		var bar_y := box.end.y - 6.0
		draw_rect(Rect2(bar_x, bar_y, bar_w, 2.5), Color(0.04, 0.03, 0.07, 0.85))
		if prog > 0.0:
			draw_rect(Rect2(bar_x, bar_y, bar_w * prog, 2.5), Color(AMETHYST.r, AMETHYST.g, AMETHYST.b, 0.55 if busy else 0.78))

	# Emblema eclipse/estrela abissal à esquerda.
	var emblem_pt := Vector2(box.position.x + 31.0, cy)
	if ready:
		draw_circle(emblem_pt, 14.0 + 2.5 * wave, Color(AMETHYST.r, AMETHYST.g, AMETHYST.b, 0.28 + 0.16 * wave))
		_draw_crystal_gem(emblem_pt, 9.0, 12.0, true, 0.65 + 0.35 * wave, AMETHYST.lerp(ROSE_STANCE, 0.25), AMETHYST_BRIGHT)
		_star4(emblem_pt.x, emblem_pt.y, 11.5, IVORY.lerp(AMETHYST_BRIGHT, 0.35))
	else:
		var dim_col := Color("#6a5c78") if busy else Color("#957bb0")
		_draw_crystal_gem(emblem_pt, 8.0, 10.5, false, 0.0, dim_col, AMETHYST_BRIGHT)
		_star4(emblem_pt.x, emblem_pt.y, 8.5, dim_col)

	# Título e prévia de dano centralizados no bloco principal.
	var title_col := (Color.WHITE if lit else IVORY) if ready else (Color("#9b93a2") if busy else Color("#d3c9dc"))
	var sub_col := AMETHYST_BRIGHT.lerp(GOLD, 0.35) if ready else (Color("#7e7688") if busy else Color("#b0a1bf"))
	var sub_txt := ("PRONTO · %d DANO" % dmg_preview) if ready else ("%d DANO · Q" % dmg_preview)
	_text(_title, "RÉQUIEM", 1712.0, cy - 11.0, 146.0, 22, title_col)
	_text(_body, sub_txt, 1712.0, cy + 14.0, 148.0, 18, sub_col)

	# Divisor fino antes do selo de custo 5 EP.
	var div_col := Color(GOLD.r, GOLD.g, GOLD.b, 0.55 if ready else 0.32)
	draw_line(Vector2(1794.0, cy - 17.0), Vector2(1794.0, cy + 17.0), div_col, 1.2, true)

	# Selo de custo 5 EP à direita.
	var badge := Rect2(1802.0, box.position.y + 13.0, 68.0, 42.0)
	var b_top := Color(0.28, 0.12, 0.44, 0.96) if ready else Color(0.08, 0.06, 0.13, 0.94)
	var b_bot := Color(0.14, 0.05, 0.25, 0.98) if ready else Color(0.045, 0.035, 0.08, 0.96)
	var b_border := GOLD.lerp(AMETHYST_BRIGHT, 0.40 * wave) if ready else Color("#7d6850")
	_gothic_plaque(badge, 7.0, b_top, b_bot, b_border, Color(AMETHYST_BRIGHT.r, AMETHYST_BRIGHT.g, AMETHYST_BRIGHT.b, 0.32 if ready else 0.16), 1.5 if ready else 1.2)
	var cost_col := IVORY if ready else (Color("#8f8698") if busy else Color("#dfc9a2"))
	_text(_title, "%d EP" % req_cost, badge.get_center().x, cy, 60.0, 19, cost_col)

	if _requiem.has_focus() and not busy:
		_diamond(1740.0, box.end.y + 5.0, 5.5, GOLD)


func _draw_end_turn() -> void:
	var pressed := _end.is_pressed() and not _end.disabled
	var lit := (_end.is_hovered() or _end.has_focus()) and not _end.disabled
	var frame := END_DOWN if pressed else (END_HOVER if lit else END_NORMAL)
	var fg := Color.WHITE if lit else IVORY
	var box := END_BOX
	if pressed:
		box.position.y += 2.0
	elif _end.disabled:
		fg = Color("#b5ada1")
	_frame(frame, box, Color(0.71,0.71,0.72) if _end.disabled else Color.WHITE)
	var cy := box.get_center().y
	_text(_title, "ENCERRAR", 1740, cy - 14, 194, 25, fg)
	_text(_title, "TURNO", 1740, cy + 15, 175, 25, fg)
	if _end.has_focus() and not _end.disabled:
		_diamond(1740, box.end.y + 6, 6, GOLD)


