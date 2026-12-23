class_name CityLighting
extends Control
## Iluminação localizada da cidade (5.21.1): overlays desenhados do
## Muse (10_lighting) — brilho do Farol, calor/emissão da cidade,
## gradiente frio — mais brilhos por distrito e destaque do cursor.

var registry: CityAssetRegistry
var quality: CityQualityManager
var hover_id := ""
var time := 0.0
var frozen := false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func step(delta: float) -> void:
	if frozen:
		return
	time += delta
	queue_redraw()


func _glow(c: Vector2, r: float, col: Color) -> void:
	for i in range(5, 0, -1):
		draw_circle(c, r * float(i) / 5.0, Color(col.r, col.g, col.b, col.a / float(i)))


func _draw() -> void:
	if registry == null:
		return
	var w := CityAssetRegistry.WORLD_SIZE
	# Overlays desenhados sobre o panorama inteiro (alpha contido).
	var warm := registry.load_named("lighting", "city_warm_glow")
	if warm != null:
		draw_texture_rect(warm, Rect2(Vector2.ZERO, w), false,
			Color(1, 1, 1, 0.20 + 0.035 * sin(time * 0.8)))
	var emission := registry.load_named("lighting", "city_emission_glow")
	if emission != null:
		draw_texture_rect(emission, Rect2(Vector2.ZERO, w), false,
			Color(1, 1, 1, 0.17))
	var cool := registry.load_named("lighting", "cool_ambient_gradient")
	if cool != null:
		draw_texture_rect(cool, Rect2(Vector2.ZERO, w), false, Color(1, 1, 1, 0.26))
	var beacon_glow := registry.load_named("lighting", "beacon_glow")
	if beacon_glow != null:
		var bp := registry.district_pos("beacon_tower") * w + Vector2(0, -0.135 * w.y)
		var pulse := 1.0 + 0.05 * sin(time * 2.3)
		var gr := 340.0 * pulse
		draw_texture_rect(beacon_glow, Rect2(bp - Vector2(gr, gr) * 0.5,
			Vector2(gr, gr)), false, Color(1, 1, 1, 0.55))
	for d in CityAssetRegistry.DISTRICTS:
		var id := String(d["id"])
		var p := registry.district_pos(id) * w
		var accent: Color = d["accent"]
		var base_a := 0.07 if int(d["tab"]) >= 0 else 0.04
		if id == hover_id:
			base_a = 0.20
		var pulse := 1.0 + 0.06 * sin(time * 1.8 + p.x * 0.01)
		_glow(p + Vector2(0, 10), 120.0 * pulse,
			Color(accent.r, accent.g, accent.b, base_a))
