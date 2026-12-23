class_name CityAtmosphere
extends Control
## Atmosfera viva de Véspera (5.21.1): sequências desenhadas do Muse
## (06_environment/11_weather) — chama e facho do Farol, fumaça,
## lanternas, bandeiras, água, barcos, névoa, chuva, brasas, pássaros.
## Sem os assets, volta às representações desenhadas em código.
## Coordenadas do mundo; a vista aplica a transformação da câmera.

var quality: CityQualityManager
var registry: CityAssetRegistry
var time := 0.0
var frozen := false
var _rng := RandomNumberGenerator.new()
var _windows: Array = []
var _lanterns: Array = []
var _chimneys: Array = []
var _flags: Array = []
var _boats: Array = []
var _rain: Array = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.seed = 521521
	var w := CityAssetRegistry.WORLD_SIZE
	for i in range(60):
		_windows.append({"p": Vector2(_rng.randf_range(0.10, 0.96) * w.x,
			_rng.randf_range(0.34, 0.86) * w.y),
			"ph": _rng.randf_range(0.0, TAU), "sp": _rng.randf_range(0.4, 1.6),
			"warm": _rng.randf() < 0.78})
	for i in range(14):
		var t := float(i) / 25.0
		_lanterns.append({"p": Vector2(lerpf(0.05, 0.96, t) * w.x,
			(0.80 - 0.10 * sin(t * PI)) * w.y), "ph": _rng.randf_range(0.0, TAU)})
	for i in range(6):
		_chimneys.append({"p": Vector2(_rng.randf_range(0.10, 0.92) * w.x,
			_rng.randf_range(0.34, 0.52) * w.y), "ph": _rng.randf_range(0.0, TAU)})
	for i in range(7):
		_flags.append({"p": Vector2(_rng.randf_range(0.06, 0.95) * w.x,
			_rng.randf_range(0.28, 0.50) * w.y), "ph": _rng.randf_range(0.0, TAU),
			"c": [Color(0.55, 0.30, 0.34), Color(0.30, 0.42, 0.55), Color(0.62, 0.52, 0.30)][i % 3]})
	for i in range(5):
		_boats.append({"x": _rng.randf_range(0.05, 0.92), "ph": _rng.randf_range(0.0, TAU),
			"sp": _rng.randf_range(0.004, 0.010)})
	for i in range(220):
		_rain.append({"p": Vector2(_rng.randf(), _rng.randf()),
			"sp": _rng.randf_range(0.55, 0.95)})


func step(delta: float) -> void:
	if frozen:
		return
	time += delta
	queue_redraw()


func _ellipse(c: Vector2, rx: float, ry: float, col: Color) -> void:
	var pts := PackedVector2Array()
	for i in range(24):
		var a := TAU * float(i) / 24.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_colored_polygon(pts, col)


func _glow(c: Vector2, r: float, col: Color) -> void:
	for i in range(4, 0, -1):
		draw_circle(c, r * float(i) / 4.0, Color(col.r, col.g, col.b, col.a / float(i)))


func _seq(name: String) -> Array:
	return registry.load_sequence(name) if registry != null else []


func _frame(name: String, fps: float, phase: float = 0.0) -> Texture2D:
	var frames := _seq(name)
	if frames.is_empty():
		return null
	var idx := int(fposmod(time * fps + phase * float(frames.size()),
		float(frames.size())))
	return frames[idx]


func _draw_tex(tex: Texture2D, center: Vector2, w_px: float, alpha: float = 1.0,
		flip: bool = false) -> void:
	if tex == null:
		return
	var h_px := w_px * float(tex.get_height()) / float(maxi(tex.get_width(), 1))
	var rect := Rect2(center - Vector2(w_px, h_px) * 0.5, Vector2(w_px, h_px))
	if flip:
		draw_set_transform(center, 0.0, Vector2(-1, 1))
		draw_texture_rect(tex, Rect2(-Vector2(w_px, h_px) * 0.5,
			Vector2(w_px, h_px)), false, Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_texture_rect(tex, rect, false, Color(1, 1, 1, alpha))


func _draw() -> void:
	var w := CityAssetRegistry.WORLD_SIZE
	var q := quality if quality != null else CityQualityManager.new()
	var t := time
	# --- Farol: chama azul, facho na névoa, reflexo na água ---
	var beacon := Vector2(0.13, 0.30) * w
	if registry != null:
		beacon = registry.district_pos("beacon_tower") * w + Vector2(0, -0.135 * w.y)
	var flick := 0.82 + 0.18 * sin(t * 2.3) + 0.08 * sin(t * 7.1)
	var beam_a := -0.32 + 0.30 * sin(t * 0.16)
	var flame_tex := _frame("beacon_flame", 8.0)
	var beam_tex := _frame("beacon_beam", 8.0)
	if beam_tex != null:
		# Facho desenhado girando devagar a partir da chama.
		var bl := 1350.0
		var bh := bl * float(beam_tex.get_height()) / float(maxi(beam_tex.get_width(), 1))
		draw_set_transform(beacon, beam_a, Vector2.ONE)
		draw_texture_rect(beam_tex, Rect2(0, -bh * 0.5, bl, bh), false,
			Color(1, 1, 1, 0.48 * flick))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		var dir := Vector2(cos(beam_a), sin(beam_a))
		var beam := PackedVector2Array([beacon,
			beacon + dir * 1500.0 + Vector2(-dir.y, dir.x) * 130.0,
			beacon + dir * 1500.0 - Vector2(-dir.y, dir.x) * 130.0])
		draw_colored_polygon(beam, Color(0.45, 0.68, 1.0, 0.055 * flick))
	_glow(beacon, 92.0 * flick, Color(0.35, 0.62, 1.0, 0.20))
	if flame_tex != null:
		_draw_tex(flame_tex, beacon + Vector2(0, -12), 68.0 * flick)
	else:
		draw_circle(beacon, 13.0 * flick, Color(0.62, 0.82, 1.0, 0.95))
		draw_circle(beacon + Vector2(0, -7), 7.0 * flick, Color(0.88, 0.95, 1.0, 0.98))
	if q.reflections_enabled():
		for i in range(7):
			var ry := 0.90 * w.y + float(i) * 13.0
			var rw := (26.0 + float(i) * 9.0) * (0.8 + 0.2 * sin(t * 1.7 + float(i)))
			draw_line(Vector2(beacon.x - rw, ry), Vector2(beacon.x + rw, ry),
				Color(0.45, 0.68, 1.0, 0.16 - float(i) * 0.018), 3.0)
	# --- Janelas: brilho desenhado (window_glow) + intensidades em código ---
	var win_tex := _frame("window_glow", 6.0)
	if win_tex != null:
		draw_texture_rect(win_tex, Rect2(Vector2.ZERO, w), false,
			Color(1, 1, 1, 0.30 + 0.08 * sin(t * 0.9)))
	var win_n := int(float(_windows.size()) * clampf(q.particle_scale() + 0.25, 0.0, 1.0)
		* (0.35 if win_tex != null else 1.0))
	for i in range(win_n):
		var win: Dictionary = _windows[i]
		var a := 0.18 + 0.22 * (0.5 + 0.5 * sin(t * float(win["sp"]) + float(win["ph"])))
		var col := Color(1.0, 0.72, 0.38, a) if bool(win["warm"]) else Color(0.62, 0.80, 1.0, a)
		draw_rect(Rect2(win["p"], Vector2(5, 8)), col)
	# --- Luz da forja ---
	var forge := Vector2(0.69, 0.52) * w
	if registry != null:
		forge = registry.district_pos("memory_forge") * w
	_glow(forge + Vector2(0, 16), 66.0 * (0.85 + 0.15 * sin(t * 3.1)),
		Color(1.0, 0.52, 0.22, 0.18))
	_draw_tex(_frame("embers", 8.0), forge + Vector2(-30, -6), 110.0, 0.65)
	_draw_tex(_frame("sparks", 10.0, 0.4), forge + Vector2(36, -18), 96.0, 0.6)
	# --- Lanternas oscilando ---
	var lantern_n := int(float(_lanterns.size()) * clampf(q.particle_scale() + 0.3, 0.0, 1.0))
	for li in range(lantern_n):
		var l: Dictionary = _lanterns[li]
		var sway := sin(t * 1.3 + float(l["ph"])) * 5.0
		var p: Vector2 = l["p"] + Vector2(sway, 0)
		var ltex := _frame("lantern_sway", 8.0, float(l["ph"]) / TAU)
		if ltex != null:
			_draw_tex(ltex, p + Vector2(0, 6), 34.0, 0.8)
		else:
			draw_line(l["p"] + Vector2(0, -16), p, Color(0.1, 0.09, 0.08, 0.7), 2.0)
			_glow(p, 17.0, Color(1.0, 0.70, 0.36, 0.34))
			draw_circle(p, 3.6, Color(1.0, 0.82, 0.52, 0.95))
	# --- Bandeiras e tecidos ---
	var flag_n := int(float(_flags.size()) * clampf(q.particle_scale() + 0.3, 0.0, 1.0))
	for fi in range(flag_n):
		var f: Dictionary = _flags[fi]
		var p: Vector2 = f["p"]
		var btex := _frame("banner_wave", 8.0, float(f["ph"]) / TAU)
		if btex != null:
			_draw_tex(btex, p + Vector2(8, -8), 62.0, 0.8)
		else:
			var wave := sin(t * 2.6 + float(f["ph"])) * 7.0
			draw_line(p + Vector2(0, -26), p + Vector2(0, 8), Color(0.12, 0.10, 0.09, 0.8), 2.5)
			var cloth := PackedVector2Array([p + Vector2(0, -26),
				p + Vector2(30, -20 + wave), p + Vector2(30, -4 + wave), p + Vector2(0, -8)])
			var c: Color = f["c"]
			draw_colored_polygon(cloth, Color(c.r, c.g, c.b, 0.55))
	# --- Fumaça das chaminés ---
	var smoke_n := int(float(_chimneys.size()) * q.particle_scale()) + 2
	for i in range(mini(smoke_n, _chimneys.size())):
		var ch: Dictionary = _chimneys[i]
		var stex := _frame("chimney_smoke", 7.0, float(ch["ph"]) / TAU)
		if stex != null:
			_draw_tex(stex, ch["p"] + Vector2(14, -44), 88.0, 0.5)
			continue
		for k in range(5):
			var ph := fposmod(t * 0.14 + float(ch["ph"]) + float(k) * 0.2, 1.0)
			var p: Vector2 = ch["p"] + Vector2(ph * 46.0 + sin(t + float(k)) * 4.0, -ph * 92.0)
			draw_circle(p, 7.0 + ph * 17.0, Color(0.72, 0.70, 0.74, 0.13 * (1.0 - ph)))
	# --- Água, ondulação e barcos (desenhados quando houver) ---
	# Água só na faixa aquática inferior (máscara por banda), ondulação
	# curta e reflexos verticais — sem anéis elípticos nem linhas longas.
	var water_tex := _frame("water_ripple", 7.0)
	if water_tex != null:
		for k in range(4):
			var wx := float(k) * w.x * 0.27 - fposmod(t * 7.0, w.x * 0.27)
			_draw_tex(water_tex, Vector2(wx + w.x * 0.14, 0.955 * w.y),
				w.x * 0.24, 0.34)
	for i in range(14):
		var y := 0.905 * w.y + float(i) * 6.5
		if y > 0.995 * w.y:
			break
		for seg in range(5):
			var sx := fposmod(float(seg) * w.x * 0.21 + sin(t * 0.8 + float(i * 3 + seg)) * 26.0, w.x)
			var len_ := 46.0 + 30.0 * (0.5 + 0.5 * sin(t * 1.1 + float(seg * 7 + i)))
			draw_line(Vector2(sx, y), Vector2(sx + len_, y),
				Color(0.55, 0.72, 0.86, 0.07), 1.6)
	for b in _boats:
		var bx := (0.26 + fposmod(float(b["x"]) - 0.26 + t * float(b["sp"]), 0.36)) * w.x
		var by := 0.905 * w.y + sin(t * 1.4 + float(b["ph"])) * 3.5
		var boat_tex := _frame("boat_bob", 7.0, float(b["ph"]) / TAU)
		if boat_tex != null:
			_draw_tex(boat_tex, Vector2(bx, by - 6), 88.0, 0.9)
			continue
		var hull := PackedVector2Array([Vector2(bx - 30, by), Vector2(bx + 30, by),
			Vector2(bx + 19, by + 11), Vector2(bx - 19, by + 11)])
		draw_colored_polygon(hull, Color(0.10, 0.09, 0.10, 0.92))
		draw_line(Vector2(bx, by), Vector2(bx, by - 30), Color(0.14, 0.12, 0.11, 0.9), 2.5)
		_glow(Vector2(bx + 16, by - 6), 13.0, Color(1.0, 0.72, 0.38, 0.4))
		draw_circle(Vector2(bx + 16, by - 6), 2.8, Color(1.0, 0.84, 0.54, 0.95))
	# --- Nuvens, pássaros distantes e poeira dourada da praça ---
	var cloud_tex := _frame("cloud_drift", 5.0)
	if cloud_tex != null:
		for k in range(2):
			var cx := fposmod(t * 6.0 + float(k) * w.x * 0.62, w.x * 1.3) - w.x * 0.15
			_draw_tex(cloud_tex, Vector2(cx, 0.10 * w.y + float(k) * 46.0),
				w.x * 0.55, 0.45)
	var birds_tex := _frame("birds_distant", 8.0)
	if birds_tex != null:
		var bx2 := fposmod(t * 26.0, w.x * 1.25) - w.x * 0.12
		_draw_tex(birds_tex, Vector2(bx2, 0.16 * w.y + sin(t * 0.7) * 14.0), 200.0, 0.55)
	var dust_tex := _frame("dust_motes", 6.0)
	if dust_tex != null and registry != null:
		_draw_tex(dust_tex, registry.district_pos("plaza_bonds") * w + Vector2(0, -30),
			260.0, 0.45)
	# --- Névoa em planos (desenhada; frente é outra camada) ---
	var fog_tex := _frame("fog_drift", 5.0)
	if fog_tex != null:
		for pl in range(q.fog_planes()):
			var fy2 := (0.62 + float(pl) * 0.10) * w.y
			var fx2 := fposmod(t * (8.0 + float(pl) * 5.0) + float(pl) * 300.0,
				w.x * 1.4) - w.x * 0.2
			_draw_tex(fog_tex, Vector2(fx2, fy2), w.x * 0.85, 0.42)
	var planes := q.fog_planes() if fog_tex == null else 0
	for pl in range(planes):
		var fy := (0.52 + float(pl) * 0.13) * w.y
		var drift := fposmod(t * (7.0 + float(pl) * 5.0), w.x * 0.7)
		for k in range(4):
			var fx := fposmod(drift + float(k) * w.x * 0.34 + float(pl) * 180.0, w.x * 1.15) - w.x * 0.08
			_ellipse(Vector2(fx, fy + sin(t * 0.4 + float(k + pl)) * 7.0),
				330.0 + float(pl) * 70.0, 30.0 + float(pl) * 8.0,
				Color(0.78, 0.80, 0.88, 0.045 + float(pl) * 0.016))
	# --- Chuva desenhada (rain_fall) ou em código ---
	if q.rain_enabled() and not frozen:
		var rain_tex := _frame("rain_fall", 12.0)
		if rain_tex != null:
			# Chuva distante e rarefeita: nunca um filtro sobre a pintura.
			for gx in range(2):
				for gy in range(2):
					draw_texture_rect(rain_tex,
						Rect2(Vector2(float(gx) * w.x * 0.5, float(gy) * w.y * 0.5),
							Vector2(w.x * 0.5, w.y * 0.5)), false, Color(1, 1, 1, 0.13))
			_draw_tex(_frame("rain_splash", 10.0), Vector2(w.x * 0.5, 0.95 * w.y),
				w.x * 0.45, 0.35)
			return
		var rain_n := int(float(_rain.size()) * q.particle_scale())
		for i in range(rain_n):
			var r: Dictionary = _rain[i]
			var p: Vector2 = r["p"]
			var y := fposmod(p.y + t * float(r["sp"]), 1.0) * w.y
			var x := p.x * w.x + y * 0.06
			draw_line(Vector2(x, y), Vector2(x - 4.0, y + 17.0),
				Color(0.72, 0.82, 0.96, 0.10), 1.2)
