class_name CityCameraController
extends RefCounted
## Câmera do mapa panorâmico: pan com inércia, zoom suave, limites que
## nunca revelam área vazia fora da ilustração, retorno à visão geral.

var world_size := CityAssetRegistry.WORLD_SIZE
var viewport_size := Vector2(1280, 720)
var center := Vector2.ZERO ## centro da vista em coordenadas do mundo
var zoom := 1.0
var target_center := Vector2.ZERO
var target_zoom := 1.0
var velocity := Vector2.ZERO
var reduced := false
## 5.22: enquadramento COVER em tela cheia — a pintura ocupa toda a
## área útil (sem letterbox, sem interface antiga nas laterais) e a
## câmera desliza apenas dentro da composição. Insets servem só para
## rótulos/foco não ficarem sob o chrome fino.
var inset_top := 58.0
var inset_bottom := 62.0
var inset_side := 10.0
var _tweening := false


func safe_size() -> Vector2:
	return Vector2(maxf(viewport_size.x - inset_side * 2.0, 200.0),
		maxf(viewport_size.y - inset_top - inset_bottom, 160.0))


func safe_center() -> Vector2:
	# Centro óptico levemente acima do meio (chrome inferior mais pesado).
	return Vector2(viewport_size.x * 0.5, viewport_size.y * 0.5 - 4.0)


func fit_zoom() -> float:
	# Cover: preenche a tela inteira preservando a proporção da pintura.
	# O excedente vira margem de deslocamento, nunca borda vazia.
	return maxf(viewport_size.x / world_size.x, viewport_size.y / world_size.y)


func min_zoom() -> float:
	return fit_zoom()


func max_zoom() -> float:
	return fit_zoom() * 2.9


func overview_center() -> Vector2:
	return Vector2(world_size.x * 0.50, world_size.y * 0.505)


func reset_overview(smooth: bool = false) -> void:
	target_zoom = fit_zoom()
	target_center = overview_center()
	velocity = Vector2.ZERO
	if not smooth or reduced:
		zoom = target_zoom
		center = target_center
		_tweening = false
	else:
		_tweening = true
	_clamp()


func set_viewport(vp: Vector2) -> void:
	viewport_size = Vector2(maxf(vp.x, 320.0), maxf(vp.y, 240.0))
	target_zoom = clampf(target_zoom, min_zoom(), max_zoom())
	zoom = clampf(zoom, min_zoom(), max_zoom())
	_clamp()


func view_rect() -> Rect2:
	var half := viewport_size * 0.5 / zoom
	return Rect2(center - half, half * 2.0)


func world_to_screen(p: Vector2) -> Vector2:
	return (p - center) * zoom + safe_center()


func screen_to_world(p: Vector2) -> Vector2:
	return (p - safe_center()) / zoom + center


func pan_by_screen_delta(delta: Vector2) -> void:
	_tweening = false
	center -= delta / zoom
	target_center = center
	velocity = -delta / zoom * 60.0
	_clamp()


func release_drag() -> void:
	if reduced:
		velocity = Vector2.ZERO


func zoom_at(screen_pos: Vector2, factor: float) -> void:
	_tweening = false
	var before := screen_to_world(screen_pos)
	target_zoom = clampf(target_zoom * factor, min_zoom(), max_zoom())
	if reduced:
		zoom = target_zoom
		center = before - (screen_pos - safe_center()) / zoom
		target_center = center
	else:
		# Mantém o ponto sob o cursor durante a interpolação.
		target_center = before - (screen_pos - safe_center()) / target_zoom
	velocity = Vector2.ZERO
	_clamp()


## Entrada cinematográfica: parte aproximado e abre para a vista geral.
func play_entry() -> void:
	reset_overview()
	if reduced:
		return
	zoom = fit_zoom() * 1.16
	center = overview_center() + Vector2(0.0, world_size.y * 0.035)
	target_zoom = fit_zoom()
	target_center = overview_center()
	_tweening = true
	_clamp()


func focus_world(p: Vector2, zoom_factor: float = 1.7) -> void:
	target_center = p
	target_zoom = clampf(fit_zoom() * zoom_factor, min_zoom(), max_zoom())
	velocity = Vector2.ZERO
	if reduced:
		center = target_center
		zoom = target_zoom
		_tweening = false
	else:
		_tweening = true
	_clamp()


func step(delta: float) -> void:
	if reduced:
		center = target_center
		zoom = target_zoom
		velocity = Vector2.ZERO
		_clamp()
		return
	if _tweening:
		var k := 1.0 - exp(-6.5 * delta)
		center = center.lerp(target_center, k)
		zoom = lerpf(zoom, target_zoom, k)
		if center.distance_to(target_center) < 1.5 and absf(zoom - target_zoom) < 0.002:
			center = target_center
			zoom = target_zoom
			_tweening = false
	else:
		if velocity.length() > 4.0:
			center += velocity * delta
			velocity = velocity.lerp(Vector2.ZERO, 1.0 - exp(-3.2 * delta))
			target_center = center
		var k2 := 1.0 - exp(-10.0 * delta)
		zoom = lerpf(zoom, target_zoom, k2)
		center = center.lerp(target_center, k2 * 0.6)
	_clamp()


func _clamp() -> void:
	zoom = clampf(zoom, min_zoom(), max_zoom())
	target_zoom = clampf(target_zoom, min_zoom(), max_zoom())
	center = _clamp_center(center, zoom)
	target_center = _clamp_center(target_center, target_zoom)


func _clamp_center(c: Vector2, z: float) -> Vector2:
	var half := viewport_size * 0.5 / z
	var out := c
	if half.x * 2.0 >= world_size.x:
		out.x = world_size.x * 0.5
	else:
		out.x = clampf(out.x, half.x, world_size.x - half.x)
	if half.y * 2.0 >= world_size.y:
		out.y = world_size.y * 0.5
	else:
		out.y = clampf(out.y, half.y, world_size.y - half.y)
	return out


## Verdadeiro se a câmera respeita os limites cover: a vista nunca
## passa das bordas da ilustração em nenhum zoom/resolução.
func inside_world() -> bool:
	var half := viewport_size * 0.5 / zoom
	var x_ok := absf(center.x - world_size.x * 0.5) <= 1.0 \
		if half.x * 2.0 >= world_size.x else \
		(center.x - half.x >= -1.0 and center.x + half.x <= world_size.x + 1.0)
	var y_ok := absf(center.y - world_size.y * 0.5) <= 1.0 \
		if half.y * 2.0 >= world_size.y else \
		(center.y - half.y >= -1.0 and center.y + half.y <= world_size.y + 1.0)
	return x_ok and y_ok
