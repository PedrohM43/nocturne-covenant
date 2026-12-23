extends Control
## 5.29 - Atmosfera do cenario de combate: nevoa baixa em bandas lentas e
## brasas/poeira ascendentes, com paleta por ato. So apresentacao: nao toca
## regras, nao intercepta entrada, respeita movimento reduzido e qualidade.

var act: int = 1
var _t: float = 0.0
var _accum: float = 0.0
var _seeds: Array = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var rng := RandomNumberGenerator.new()
	rng.seed = 529529
	for i in range(48):
		_seeds.append({
			"x": rng.randf(), "y": rng.randf(),
			"spd": rng.randf_range(0.008, 0.030),
			"drift": rng.randf_range(0.004, 0.016),
			"ph": rng.randf() * TAU,
			"r": rng.randf_range(1.1, 2.6),
		})

func _process(delta: float) -> void:
	if GameState.reduced_motion:
		return
	_t += delta
	_accum += delta
	if _accum >= 1.0 / 30.0:
		_accum = 0.0
		queue_redraw()

func _draw() -> void:
	var sz := size
	if sz.x < 10.0 or sz.y < 10.0:
		return
	var reduced := GameState.reduced_motion
	var quality := GameState.city_quality
	# Paleta por ato: ato 1 nevoa fria azulada; ato 2 violeta com brasa.
	var fog_col := Color(0.55, 0.62, 0.78) if act < 2 else Color(0.58, 0.48, 0.72)
	var ember_col := Color(0.85, 0.78, 0.62) if act < 2 else Color(0.95, 0.62, 0.38)
	var fog_alpha := 0.06 if reduced else 0.115
	# Bandas de nevoa baixa: elipses largas deslizando em sentidos opostos.
	var bands := 2 if quality == "baixo" else 3
	for i in range(bands):
		var fy := 0.66 + 0.11 * float(i)
		var dir := 1.0 if i % 2 == 0 else -1.0
		var fx := 0.5 + dir * 0.16 * sin(_t * (0.05 + 0.02 * float(i)) + float(i) * 2.1)
		var center := Vector2(fx * sz.x, fy * sz.y)
		var radii := Vector2(sz.x * (0.42 - 0.05 * float(i)), sz.y * 0.075)
		_draw_ellipse(center, radii, Color(fog_col, fog_alpha * (1.0 - 0.22 * float(i))))
	# Brasas/poeira ascendentes com deriva senoidal individual.
	var count := _seeds.size()
	if quality == "baixo":
		count = 16
	elif quality == "medio":
		count = 30
	var ember_alpha := 0.22 if reduced else 0.52
	for i in range(count):
		var s: Dictionary = _seeds[i]
		var yy := fposmod(float(s["y"]) - _t * float(s["spd"]), 1.0)
		var xx := float(s["x"]) + float(s["drift"]) * sin(_t * 0.6 + float(s["ph"]))
		var tw := 0.65 + 0.35 * sin(_t * 1.7 + float(s["ph"]) * 3.0)
		var pos := Vector2(xx * sz.x, (0.18 + 0.72 * yy) * sz.y)
		draw_circle(pos, float(s["r"]), Color(ember_col, ember_alpha * tw))

func _draw_ellipse(center: Vector2, radii: Vector2, col: Color) -> void:
	var pts := PackedVector2Array()
	var steps := 28
	for i in range(steps):
		var a := TAU * float(i) / float(steps)
		pts.append(center + Vector2(cos(a) * radii.x, sin(a) * radii.y))
	draw_colored_polygon(pts, col)
