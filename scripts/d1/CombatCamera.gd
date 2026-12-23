extends Node
## Cinematic combat camera driving WorldRig (stage + sera) in 1920x1080 space.
## HUD, cards, notices, and modals stay outside WorldRig so UI hitboxes never shift.

const VIEW_SIZE := Vector2(1920.0, 1080.0)
const HALF_VIEW := Vector2(960.0, 540.0)
const MIN_ZOOM := 1.0
const MAX_ZOOM := 1.15
const REDUCED_MAX_ZOOM := 1.02
const TRAUMA_DECAY := 2.4
const MAX_SHAKE := Vector2(18.0, 10.5)
const SHAKE_ZOOM_HEADROOM := 0.024
const FRAMING_FILL := 0.86
const MAX_PULSE_ALPHA := 0.16
const PULSE_MIN_INTERVAL := 0.36 # WCAG 2.3.1: strictly < 3 pulses/sec
const PULSE_DECAY := 3.2

const VIGNETTE_SHADER_CODE := """shader_type canvas_item;
uniform vec4 pulse_color : source_color = vec4(0.0, 0.0, 0.0, 0.0);
uniform float pulse_strength : hint_range(0.0, 0.16) = 0.0;

void fragment() {
	vec2 d = (UV - vec2(0.5)) * vec2(1.0, 0.94);
	float edge = smoothstep(0.26, 0.74, length(d));
	float alpha = clamp(pulse_strength * (0.22 + 0.78 * edge), 0.0, 0.16);
	COLOR = vec4(pulse_color.rgb, alpha);
}
"""

var trauma: float = 0.0

var _rig: Node2D
var _overlay_host: Node2D
var _overlay: ColorRect
var _overlay_mat: ShaderMaterial
var _settings: Node

var _zoom: float = 1.0
var _target_zoom: float = 1.0
var _pan: Vector2 = Vector2.ZERO
var _focus_pt: Vector2 = HALF_VIEW
var _rate: float = 5.0

var _noise_t: float = 0.0
var _shake_offset: Vector2 = Vector2.ZERO
var _clock: float = 0.0
var _last_pulse_time: float = -10.0
var _pulse_alpha: float = 0.0
var _pulse_color: Color = Color(0.0, 0.0, 0.0, 0.0)

var _hold_timer: float = 0.0
var _return_rate: float = 4.2
var _auto_reset: bool = false

var _applied_zoom: float = 1.0
var _applied_offset: Vector2 = Vector2.ZERO


func _ready() -> void:
	_settings = get_node_or_null("/root/GameState")


func _exit_tree() -> void:
	reset()


func attach(world_rig: Node2D, overlay_host: Node2D) -> void:
	_rig = world_rig
	_overlay_host = overlay_host
	if is_instance_valid(_overlay):
		_overlay.queue_free()
		_overlay = null
		_overlay_mat = null
	if is_instance_valid(_overlay_host):
		_overlay = ColorRect.new()
		_overlay.name = "ImpactVignette"
		_overlay.position = Vector2.ZERO
		_overlay.size = VIEW_SIZE
		_overlay.z_index = 15
		_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_overlay.color = Color.WHITE
		var shader := Shader.new()
		shader.code = VIGNETTE_SHADER_CODE
		_overlay_mat = ShaderMaterial.new()
		_overlay_mat.shader = shader
		_overlay_mat.set_shader_parameter("pulse_color", Color(0.0, 0.0, 0.0, 0.0))
		_overlay_mat.set_shader_parameter("pulse_strength", 0.0)
		_overlay.material = _overlay_mat
		_overlay.hide()
		_overlay_host.add_child(_overlay)
	_apply_transform(_is_reduced_motion())


func focus(world_pt: Vector2, zoom_target: float, rate: float = 6.5) -> void:
	_focus_pt = world_pt.clamp(Vector2.ZERO, VIEW_SIZE)
	_target_zoom = clampf(zoom_target, MIN_ZOOM, MAX_ZOOM)
	_rate = maxf(0.5, rate)
	_auto_reset = false
	_hold_timer = 0.0


func reset_framing(rate: float = 4.2) -> void:
	_focus_pt = HALF_VIEW
	_target_zoom = MIN_ZOOM
	_rate = maxf(0.5, rate)
	_auto_reset = false
	_hold_timer = 0.0


func add_trauma(amount: float) -> void:
	if _is_reduced_motion():
		trauma = 0.0
		_shake_offset = Vector2.ZERO
		return
	trauma = clampf(trauma + maxf(0.0, amount), 0.0, 1.0)


func feedback(tier: int, focus_pt: Vector2, tint: Color = Color(0, 0, 0, 0)) -> void:
	var level := clampi(tier, 1, 3)
	var zoom_goal := 1.055
	var zoom_rate := 7.5
	var trauma_add := 0.14
	var pulse := 0.075
	var hold := 0.28
	var ret_rate := 3.8
	if level == 2:
		zoom_goal = 1.085
		zoom_rate = 11.5
		trauma_add = 0.42
		pulse = 0.115
		hold = 0.26
		ret_rate = 3.8
	elif level == 3:
		zoom_goal = 1.125
		zoom_rate = 13.5
		trauma_add = 0.72
		pulse = 0.155
		hold = 0.36
		ret_rate = 3.2
	_focus_pt = focus_pt.clamp(Vector2.ZERO, VIEW_SIZE)
	_target_zoom = clampf(zoom_goal, MIN_ZOOM, MAX_ZOOM)
	_rate = zoom_rate
	_hold_timer = hold
	_return_rate = ret_rate
	_auto_reset = true
	if _is_reduced_motion():
		trauma = 0.0
		_shake_offset = Vector2.ZERO
		_pulse_alpha = 0.0
		_update_overlay()
		return
	add_trauma(trauma_add)
	if tint.a > 0.01:
		_trigger_pulse(tint, pulse)


func reset() -> void:
	_zoom = MIN_ZOOM
	_target_zoom = MIN_ZOOM
	_pan = Vector2.ZERO
	_focus_pt = HALF_VIEW
	_rate = 5.0
	trauma = 0.0
	_shake_offset = Vector2.ZERO
	_pulse_alpha = 0.0
	_pulse_color = Color(0.0, 0.0, 0.0, 0.0)
	_last_pulse_time = -10.0
	_hold_timer = 0.0
	_auto_reset = false
	_applied_zoom = MIN_ZOOM
	_applied_offset = Vector2.ZERO
	_update_overlay()
	_apply_transform(_is_reduced_motion())


func world_to_screen(world_pt: Vector2) -> Vector2:
	if is_instance_valid(_rig):
		return _rig.position + world_pt * _rig.scale
	return world_pt


func get_debug_state() -> Dictionary:
	return {
		"zoom": _applied_zoom,
		"target_zoom": _effective_target_zoom(_is_reduced_motion()),
		"offset": _applied_offset,
		"pan": _pan,
		"shake": _shake_offset,
		"trauma": trauma,
		"pulse_alpha": _pulse_alpha,
		"reduced_motion": _is_reduced_motion(),
		"bounds_ok": _check_bounds(),
	}


func _process(delta: float) -> void:
	var dt := clampf(delta, 0.0, 0.05)
	_clock += dt
	var reduced := _is_reduced_motion()

	if _auto_reset:
		_hold_timer -= dt
		if _hold_timer <= 0.0:
			_auto_reset = false
			_focus_pt = HALF_VIEW
			_target_zoom = MIN_ZOOM
			_rate = _return_rate

	var desired_zoom := _effective_target_zoom(reduced)
	var blend := 1.0 - exp(-_rate * dt)
	_zoom = lerpf(_zoom, desired_zoom, blend)
	if absf(_zoom - desired_zoom) < 0.00015:
		_zoom = desired_zoom

	var norm_focus := ((HALF_VIEW - _focus_pt) / HALF_VIEW).clamp(Vector2(-1.0, -1.0), Vector2.ONE)
	var base_limit := HALF_VIEW * maxf(0.0, _zoom - 1.0)
	var desired_pan := norm_focus * base_limit * FRAMING_FILL
	if desired_zoom <= MIN_ZOOM + 0.0005 and _zoom <= MIN_ZOOM + 0.0005:
		desired_pan = Vector2.ZERO
	_pan = _pan.lerp(desired_pan, blend)
	if _pan.length_squared() < 0.0004 and desired_pan == Vector2.ZERO:
		_pan = Vector2.ZERO

	if reduced:
		trauma = 0.0
		_shake_offset = Vector2.ZERO
	elif trauma > 0.0:
		trauma = maxf(0.0, trauma - TRAUMA_DECAY * dt)
		var shake := trauma * trauma
		_noise_t += dt * 34.0
		var sx := 0.65 * sin(_noise_t * 1.73 + 0.4) + 0.35 * sin(_noise_t * 3.17 + 1.9)
		var sy := 0.65 * sin(_noise_t * 2.29 + 1.1) + 0.35 * sin(_noise_t * 4.03 + 2.7)
		_shake_offset = Vector2(sx * MAX_SHAKE.x, sy * MAX_SHAKE.y) * shake
		if trauma <= 0.0:
			_shake_offset = Vector2.ZERO
	else:
		_shake_offset = Vector2.ZERO

	if reduced:
		_pulse_alpha = 0.0
	elif _pulse_alpha > 0.0:
		_pulse_alpha = maxf(0.0, _pulse_alpha - PULSE_DECAY * dt)
	_update_overlay()

	_apply_transform(reduced)


func _is_reduced_motion() -> bool:
	if _settings == null and is_inside_tree():
		_settings = get_node_or_null("/root/GameState")
	return _settings != null and bool(_settings.get("reduced_motion"))


func _effective_target_zoom(reduced: bool) -> float:
	if reduced:
		return clampf(1.0 + (_target_zoom - 1.0) * 0.14, MIN_ZOOM, REDUCED_MAX_ZOOM)
	return clampf(_target_zoom, MIN_ZOOM, MAX_ZOOM)


func _trigger_pulse(tint: Color, strength: float) -> void:
	if _clock - _last_pulse_time < PULSE_MIN_INTERVAL:
		return
	_last_pulse_time = _clock
	_pulse_color = Color(tint.r, tint.g, tint.b, 1.0)
	_pulse_alpha = clampf(strength, 0.0, MAX_PULSE_ALPHA)
	_update_overlay()


func _update_overlay() -> void:
	if not is_instance_valid(_overlay) or _overlay_mat == null:
		return
	if _pulse_alpha <= 0.001:
		_overlay.hide()
		_overlay_mat.set_shader_parameter("pulse_strength", 0.0)
		return
	_overlay_mat.set_shader_parameter("pulse_color", _pulse_color)
	_overlay_mat.set_shader_parameter("pulse_strength", clampf(_pulse_alpha, 0.0, MAX_PULSE_ALPHA))
	_overlay.show()


func _apply_transform(reduced: bool) -> void:
	var shake_zoom := 0.0 if reduced else (trauma * trauma * SHAKE_ZOOM_HEADROOM)
	var z := clampf(_zoom + shake_zoom, MIN_ZOOM, MAX_ZOOM)
	var max_offset := HALF_VIEW * maxf(0.0, z - 1.0)
	var offset := (_pan + _shake_offset).clamp(-max_offset, max_offset)
	if z <= MIN_ZOOM + 0.00001:
		z = MIN_ZOOM
		offset = Vector2.ZERO
	_applied_zoom = z
	_applied_offset = offset
	if is_instance_valid(_rig):
		_rig.scale = Vector2(z, z)
		_rig.position = -HALF_VIEW * (z - 1.0) + offset


func _check_bounds() -> bool:
	if not is_instance_valid(_rig):
		return true
	var z := _rig.scale.x
	if z < MIN_ZOOM - 0.0001 or z > MAX_ZOOM + 0.0001:
		return false
	var tl := _rig.position
	var br := _rig.position + VIEW_SIZE * z
	return tl.x <= 0.01 and tl.y <= 0.01 and br.x >= VIEW_SIZE.x - 0.01 and br.y >= VIEW_SIZE.y - 0.01
