class_name CityPopulation
extends Control
## Habitantes de Véspera (5.21.1): sequências desenhadas do Muse
## (07_population) caminhando pelas ruas definidas, guardas, pescador
## e grupos conversando. Escala pela profundidade, fases dessincronizadas;
## sem os assets, volta às silhuetas desenhadas em código.

var quality: CityQualityManager
var registry: CityAssetRegistry
var time := 0.0
var frozen := false
var _walkers: Array = []
var _statics: Array = []

# Ruas em coordenadas normalizadas (nunca sobre água, telhados ou muralha).
const STREETS: Array = [
	# Praça dos Laços e ponte da taverna (geografia do mapa mestre).
	[Vector2(0.24, 0.54), Vector2(0.36, 0.545), Vector2(0.44, 0.555), Vector2(0.52, 0.55), Vector2(0.60, 0.545)],
	# Escadaria central (praça -> cidade alta).
	[Vector2(0.50, 0.545), Vector2(0.555, 0.46), Vector2(0.605, 0.38), Vector2(0.645, 0.315)],
	# Escadaria baixa (praça -> cais).
	[Vector2(0.475, 0.585), Vector2(0.45, 0.68), Vector2(0.425, 0.78), Vector2(0.405, 0.86)],
	# Rua do mercado noturno e cais baixo.
	[Vector2(0.11, 0.70), Vector2(0.17, 0.76), Vector2(0.24, 0.815), Vector2(0.32, 0.855), Vector2(0.40, 0.875)],
	# Jardim do Véu e enfermaria.
	[Vector2(0.66, 0.56), Vector2(0.745, 0.565), Vector2(0.83, 0.545), Vector2(0.90, 0.52)],
]


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var rng := RandomNumberGenerator.new()
	rng.seed = 90210
	for i in range(26):
		_walkers.append({
			"street": i % STREETS.size(),
			"t": rng.randf(),
			"speed": rng.randf_range(0.008, 0.020) * (1.0 if i % 2 == 0 else -1.0),
			"ph": rng.randf_range(0.0, TAU),
			"lantern": rng.randf() < 0.35,
			"tint": rng.randf_range(0.75, 1.15),
			"seq": ["merchant_walk", "guard_walk", "carrier_walk",
				"messenger_walk"][i % 4],
		})
	# Guardas nas muralhas e no portão; trabalhadores no cais; grupos.
	for p in [Vector2(0.055, 0.60), Vector2(0.085, 0.66), Vector2(0.50, 0.745),
			Vector2(0.535, 0.75), Vector2(0.315, 0.575), Vector2(0.695, 0.555)]:
		_statics.append({"p": p, "kind": "guard", "ph": rng.randf_range(0.0, TAU)})
	for p in [Vector2(0.16, 0.845), Vector2(0.21, 0.855), Vector2(0.82, 0.865), Vector2(0.87, 0.855)]:
		_statics.append({"p": p, "kind": "worker", "ph": rng.randf_range(0.0, TAU)})
	for base in [Vector2(0.47, 0.79), Vector2(0.60, 0.685), Vector2(0.33, 0.585)]:
		for k in range(3):
			_statics.append({"p": base + Vector2(float(k - 1) * 0.012, float(k % 2) * 0.006),
				"kind": "talk", "ph": rng.randf_range(0.0, TAU)})


func step(delta: float) -> void:
	if frozen:
		return
	time += delta
	queue_redraw()


func _street_point(street: Array, t: float) -> Vector2:
	var segs := street.size() - 1
	var ft := clampf(t, 0.0, 0.999) * float(segs)
	var i := int(ft)
	return (street[i] as Vector2).lerp(street[i + 1], ft - float(i))


func _figure(p: Vector2, scale_h: float, bob: float, tint: float, lantern: bool) -> void:
	var h := scale_h
	var base := p + Vector2(0, bob)
	var col := Color(0.10 * tint, 0.09 * tint, 0.12 * tint, 0.96)
	# Sombra de contato.
	var pts := PackedVector2Array()
	for i in range(16):
		var a := TAU * float(i) / 16.0
		pts.append(base + Vector2(cos(a) * h * 0.30, sin(a) * h * 0.07))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.35))
	var body := PackedVector2Array([
		base + Vector2(-h * 0.16, 0), base + Vector2(-h * 0.11, -h * 0.62),
		base + Vector2(h * 0.11, -h * 0.62), base + Vector2(h * 0.16, 0)])
	draw_colored_polygon(body, col)
	draw_circle(base + Vector2(0, -h * 0.74), h * 0.13, col)
	if lantern:
		var lp := base + Vector2(h * 0.30, -h * 0.42)
		for i in range(3, 0, -1):
			draw_circle(lp, h * 0.34 * float(i) / 3.0, Color(1.0, 0.70, 0.36, 0.10))
		draw_circle(lp, h * 0.07, Color(1.0, 0.82, 0.52, 0.95))


func _frame(seq: String, fps: float, phase: float) -> Texture2D:
	if registry == null:
		return null
	var frames := registry.load_sequence(seq)
	if frames.is_empty():
		return null
	var idx := int(fposmod(time * fps + phase * float(frames.size()),
		float(frames.size())))
	return frames[idx]


## Desenha figura desenhada com os pés em p e altura h (mundo).
func _drawn(tex: Texture2D, p: Vector2, h: float, flip: bool, alpha: float) -> void:
	var w_px := h * float(tex.get_width()) / float(maxi(tex.get_height(), 1))
	var rect := Rect2(p + Vector2(-w_px * 0.5, -h), Vector2(w_px, h))
	# Sombra de contato.
	var pts := PackedVector2Array()
	for i in range(16):
		var a := TAU * float(i) / 16.0
		pts.append(p + Vector2(cos(a) * h * 0.26, sin(a) * h * 0.06))
	draw_colored_polygon(pts, Color(0, 0, 0, 0.32))
	if flip:
		draw_set_transform(p, 0.0, Vector2(-1, 1))
		draw_texture_rect(tex, Rect2(Vector2(-w_px * 0.5, -h), Vector2(w_px, h)),
			false, Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_texture_rect(tex, rect, false, Color(1, 1, 1, alpha))


func _draw() -> void:
	var w := CityAssetRegistry.WORLD_SIZE
	var q := quality if quality != null else CityQualityManager.new()
	var n := mini(q.population_count(), _walkers.size())
	for i in range(n):
		var wk: Dictionary = _walkers[i]
		var t := fposmod(float(wk["t"]) + time * float(wk["speed"]), 1.0)
		var p := _street_point(STREETS[int(wk["street"])], t) * w
		var depth := clampf((p.y / w.y - 0.40) / 0.50, 0.0, 1.0)
		var h := lerpf(21.0, 44.0, depth)
		var tex := _frame(String(wk["seq"]), 8.0, float(wk["ph"]) / TAU)
		if tex != null:
			_drawn(tex, p, h, float(wk["speed"]) < 0.0, 0.94)
		# Sem asset desenhado não há habitante geométrico improvisado.
	var static_n := _statics.size() if q.level == "alto" else int(float(_statics.size()) * 0.7)
	for i in range(static_n):
		var s: Dictionary = _statics[i]
		var p: Vector2 = s["p"] * w
		var depth := clampf((p.y / w.y - 0.40) / 0.50, 0.0, 1.0)
		var seq := "guard_walk" if String(s["kind"]) == "guard" else \
			("fisher_work" if String(s["kind"]) == "worker" else "residents_talk")
		var tex := _frame(seq, 6.0, float(s["ph"]) / TAU)
		if tex != null:
			_drawn(tex, p, lerpf(22.0, 45.0, depth), i % 2 == 0, 0.94)
		# idem: só figuras desenhadas do Muse.
