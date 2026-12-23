class_name CityLayerManager
extends Control
## Pilha de camadas do panorama com parallax (5.21.1): céu/nuvens,
## fundo(s) com deslocamento por profundidade, atmosfera desenhada,
## população desenhada, iluminação, hotspots poligonais e névoa da
## frente com bancos de névoa do Muse. Sem assets, usa o background
## existente como camada principal.

var registry: CityAssetRegistry
var quality: CityQualityManager
var sky: Control
var pano: Control
var atmosphere: CityAtmosphere
var population: CityPopulation
var lighting: CityLighting
var hotspot_layer: Control
var front_fog: Control
var time := 0.0
var frozen := false
var using_manifest_art := false


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func build(reg: CityAssetRegistry, q: CityQualityManager) -> void:
	registry = reg
	quality = q
	sky = Control.new()
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sky.draw.connect(_draw_sky)
	add_child(sky)
	pano = Control.new()
	pano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pano)
	var layers := registry.panorama_layers()
	using_manifest_art = not layers.is_empty()
	if using_manifest_art:
		for layer in layers:
			var tr := TextureRect.new()
			tr.texture = ThemeUI.load_tex_safe(String(layer["file"]))
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_SCALE
			tr.size = CityAssetRegistry.WORLD_SIZE
			tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tr.set_meta("depth", float(layer["depth"]))
			# Margem para o parallax não revelar bordas vazias.
			tr.scale = Vector2.ONE * 1.025
			tr.position = -CityAssetRegistry.WORLD_SIZE * 0.0125
			tr.set_meta("base_pos", tr.position)
			pano.add_child(tr)
	else:
		var tr := TextureRect.new()
		tr.texture = ThemeUI.load_tex_safe(CityAssetRegistry.FALLBACK_PANORAMA)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		tr.size = CityAssetRegistry.WORLD_SIZE
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr.set_meta("depth", 1.0)
		pano.add_child(tr)
	atmosphere = CityAtmosphere.new()
	atmosphere.quality = quality
	atmosphere.registry = registry
	add_child(atmosphere)
	population = CityPopulation.new()
	population.quality = quality
	population.registry = registry
	add_child(population)
	lighting = CityLighting.new()
	lighting.registry = registry
	lighting.quality = quality
	add_child(lighting)
	hotspot_layer = Control.new()
	hotspot_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hotspot_layer)
	front_fog = Control.new()
	front_fog.mouse_filter = Control.MOUSE_FILTER_IGNORE
	front_fog.draw.connect(_draw_front_fog)
	add_child(front_fog)


func step(delta: float) -> void:
	if frozen:
		return
	time += delta
	atmosphere.step(delta)
	population.step(delta)
	lighting.step(delta)
	sky.queue_redraw()
	front_fog.queue_redraw()


func set_frozen(v: bool) -> void:
	frozen = v
	atmosphere.frozen = v
	population.frozen = v
	lighting.frozen = v
	if v:
		atmosphere.queue_redraw()
		population.queue_redraw()
		lighting.queue_redraw()
		sky.queue_redraw()
		front_fog.queue_redraw()


## Aplica a câmera: camada principal em coordenadas do mundo; céu e névoa
## da frente em espaço de tela com deslocamento proporcional (parallax).
func apply_camera(cam: CityCameraController) -> void:
	var vp := cam.viewport_size
	var origin := cam.safe_center() - cam.center * cam.zoom
	for layer in [pano, atmosphere, population, lighting, hotspot_layer]:
		layer.position = origin
		layer.scale = Vector2.ONE * cam.zoom
	# Parallax real por profundidade: camadas distantes acompanham menos
	# a câmera; hotspots/atmosfera/população ficam no plano da arte (1.0),
	# alinhados aos polígonos UV sob zoom e arraste.
	var par := 0.20 if quality != null and quality.parallax_enabled() else 0.0
	var delta := cam.center - CityAssetRegistry.WORLD_SIZE * 0.5
	for tr in pano.get_children():
		var depth := float(tr.get_meta("depth", 1.0))
		var base: Vector2 = tr.get_meta("base_pos", Vector2.ZERO)
		(tr as Control).position = base + delta * (1.0 - depth) * par
	sky.size = vp
	front_fog.size = vp
	sky.queue_redraw()
	front_fog.queue_redraw()


func _draw_sky() -> void:
	var vp := size
	if vp.x < 10.0:
		return
	# Gradiente noturno sobre o topo + nuvens lentas + brilho do Farol.
	for i in range(10):
		var t := float(i) / 10.0
		sky.draw_rect(Rect2(0, vp.y * 0.30 * t, vp.x, vp.y * 0.032),
			Color(0.05, 0.07, 0.13, 0.30 * (1.0 - t)))
	var drift := fposmod(time * 6.0, vp.x * 0.6)
	for k in range(5):
		var cx := fposmod(drift + float(k) * vp.x * 0.30, vp.x * 1.2) - vp.x * 0.1
		var cy := vp.y * (0.06 + 0.035 * float(k % 3))
		for i in range(16):
			var a := TAU * float(i) / 16.0
			pass
		var pts := PackedVector2Array()
		for i in range(20):
			var a := TAU * float(i) / 20.0
			pts.append(Vector2(cx + cos(a) * vp.x * 0.16, cy + sin(a) * vp.y * 0.035))
		sky.draw_colored_polygon(pts, Color(0.62, 0.68, 0.82, 0.035))


func _draw_front_fog() -> void:
	var vp := size
	if vp.x < 10.0 or quality == null:
		return
	if quality.level == "baixo" or quality.level == "reduzido":
		return
	# Bancos de névoa desenhados do Muse (11_weather) à frente da cidade.
	if registry != null:
		var banks := [registry.load_named("weather", "fog_bank_01"),
			registry.load_named("weather", "fog_bank_02")]
		if banks[0] != null:
			for k in range(3):
				var tex: Texture2D = banks[k % 2]
				var bw := vp.x * 0.85
				var bh := bw * float(tex.get_height()) / float(maxi(tex.get_width(), 1))
				var fx := fposmod(time * (10.0 + float(k) * 6.0) +
					float(k) * vp.x * 0.55, vp.x * 1.6) - vp.x * 0.45
				var fy := vp.y * (0.78 + 0.07 * float(k))
				front_fog.draw_texture_rect(tex, Rect2(fx, fy, bw, bh), false,
					Color(1, 1, 1, 0.24))
			return
	var drift := fposmod(time * 16.0, vp.x * 0.8)
	for k in range(3):
		var cx := fposmod(drift + float(k) * vp.x * 0.45, vp.x * 1.3) - vp.x * 0.15
		var cy := vp.y * (0.86 + 0.05 * float(k))
		var pts := PackedVector2Array()
		for i in range(20):
			var a := TAU * float(i) / 20.0
			pts.append(Vector2(cx + cos(a) * vp.x * 0.30, cy + sin(a) * vp.y * 0.055))
		front_fog.draw_colored_polygon(pts, Color(0.80, 0.82, 0.90, 0.03))
