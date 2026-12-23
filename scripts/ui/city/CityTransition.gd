class_name CityTransition
extends ColorRect
## Transição entre mapa e interior (5.21.1): véu de névoa desenhado do
## Muse (12_transitions/transition_fog_veil) com tingimento azul,
## respeitando o Movimento Reduzido (troca quase instantânea).
## Sem os assets, volta ao fade simples.

var _tween: Tween
var registry: CityAssetRegistry
var _veil: TextureRect
var _veil_frames: Array = []


func _init() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	color = Color(0.02, 0.018, 0.025, 0.0)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_veil = TextureRect.new()
	_veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_veil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.modulate = Color(1, 1, 1, 0)
	add_child(_veil)


func fade_through(reduced: bool, mid_action: Callable) -> void:
	if _tween != null:
		_tween.kill()
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	if reduced:
		color.a = 0.85
		mid_action.call()
		color.a = 0.0
		visible = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		return
	if registry != null and _veil_frames.is_empty():
		_veil_frames = registry.load_sequence("transition_fog_veil")
	color.a = 0.0
	_veil.modulate.a = 0.0
	_tween = create_tween()
	if not _veil_frames.is_empty():
		# Névoa fecha sobre a cidade, troca no auge, névoa abre no interior.
		_tween.tween_method(_set_veil, 0.0, 1.0, 0.26)
		_tween.tween_callback(mid_action)
		_tween.tween_method(_set_veil, 1.0, 0.0, 0.34)
	else:
		_tween.tween_property(self, "color:a", 0.88, 0.22)
		_tween.tween_callback(mid_action)
		_tween.tween_property(self, "color:a", 0.0, 0.30)
	_tween.tween_callback(func() -> void:
		visible = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE)


## Cancela a transição em andamento e devolve o controle limpo.
func cancel_transition() -> void:
	if _tween != null:
		_tween.kill()
		_tween = null
	color.a = 0.0
	_veil.modulate.a = 0.0
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _set_veil(k: float) -> void:
	color.a = 0.38 * k
	if _veil_frames.is_empty():
		return
	var idx := clampi(int(k * float(_veil_frames.size() - 1)), 0,
		_veil_frames.size() - 1)
	_veil.texture = _veil_frames[idx]
	_veil.modulate.a = 0.62 * sin(k * PI * 0.5) if k < 0.98 else 0.62
