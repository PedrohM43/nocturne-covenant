# GDScript | scripts/ui/CardLayeredArt.gd | Fase 5.15 Living Cards
# Compositor multicamadas em passe unico (shader card_living515):
# blends reais alpha/additive/screen/multiply/emission, mascaras de
# luz/emissao/profundidade aplicadas, parallax por camada + profundidade
# interna, pulsos com fases independentes por elemento.
# Niveis 5.18: 0 fora da tela/suspenso, 1 repouso economico, 2 mao visivel,
# 3 hover/selecao, 4 inspecao (maxima), 5 ativacao especial.
# Cache LRU compartilhado; sequencias sob demanda; fallback pintura base.
class_name CardLayeredArt
extends Control

static var _cache: Dictionary = {}
static var _cache_order: Array = []
const CACHE_CAP := 160
# 5.19: orcamento estimado de texturas do cache (bytes VRAM aprox.
# w*h, BPTC/ASTC ~1B/px + mipmaps). Evita os ~230 MB observados na
# 5.18 apos sinergias sem perder qualidade na mao/inspecao.
const CACHE_BYTE_BUDGET := 96 * 1024 * 1024
static var _cache_bytes := 0
static var _cache_sizes: Dictionary = {}
const SHADER_PATH := "res://assets/fx/card_living515.gdshader"
const MAX_LAYERS := 11

var card_id := ""
var quality := 2
var tilt := Vector2.ZERO
var activation := 0.0
var reduced := false
var built := false
var layer_count := 0
var masks_loaded := 0
var blends_used: Array = []
var _t := 0.0
var _rect: TextureRect
var _mat: ShaderMaterial
var _seqs: Array = []
var _phase_seed := 0.0
var _pers_freq := 1.0
var _pers_amp := 1.0
var _pers_inten := 1.0
static var _placeholder: Texture2D

static func tex(path: String) -> Texture2D:
	if path == "":
		return null
	if _cache.has(path):
		_cache_order.erase(path)
		_cache_order.append(path)
		return _cache[path]
	if not ResourceLoader.exists(path):
		return null
	var t: Texture2D = load(path)
	if t == null:
		return null
	_cache[path] = t
	_cache_order.append(path)
	var est := int(t.get_width() * t.get_height() * 1.34)
	_cache_sizes[path] = est
	_cache_bytes += est
	while _cache_order.size() > CACHE_CAP or (_cache_bytes > CACHE_BYTE_BUDGET and _cache_order.size() > 24):
		var old_path: String = _cache_order.pop_front()
		_cache.erase(old_path)
		_cache_bytes -= int(_cache_sizes.get(old_path, 0))
		_cache_sizes.erase(old_path)
	return t

static func cache_size() -> int:
	return _cache.size()

static func cache_bytes_est() -> int:
	return _cache_bytes

# 5.18: pre-carregamento seletivo (mao/inspecao) sem estourar o LRU.
static func preload_card(p_card_id: String) -> int:
	if not CardLayerProfile.is_layered(p_card_id):
		return 0
	var prof := CardLayerProfile.profile(p_card_id)
	var n := 0
	for cfg in prof["layers"]:
		if int(cfg["seq_frames"]) > 0:
			for i in range(1, int(cfg["seq_frames"]) + 1):
				if tex("%s/frame_%02d.webp" % [String(cfg["seq_dir"]), i]) != null:
					n += 1
		elif tex(String(cfg["file"])) != null:
			n += 1
	for key in ["light_mask", "emission_mask", "depth_map"]:
		if tex(String(prof[key])) != null:
			n += 1
	return n

static func blend_id(blend: String) -> float:
	match blend:
		"add": return 1.0
		"screen": return 2.0
		"multiply": return 3.0
		"emission": return 4.0
	return 0.0

static func curve_id(curve: String) -> float:
	match curve:
		"flame": return 1.0
		"pulse": return 2.0
		"rise": return 3.0
	return 0.0

static func _empty_tex() -> Texture2D:
	if _placeholder == null:
		var img := Image.create(1, 1, false, Image.FORMAT_RGBA8)
		img.set_pixel(0, 0, Color(0, 0, 0, 0))
		_placeholder = ImageTexture.create_from_image(img)
	return _placeholder

# Inventario/validacao de um perfil (testes 5.15 e relatorio de assets).
static func validate_profile(p_card_id: String) -> Dictionary:
	var prof := CardLayerProfile.profile(p_card_id)
	var out := {"card_id": p_card_id, "layers": 0, "frames": 0, "masks": 0,
		"missing": [], "blends": {}}
	for cfg in prof["layers"]:
		out["layers"] = int(out["layers"]) + 1
		var b := String(cfg["blend"])
		out["blends"][b] = int(out["blends"].get(b, 0)) + 1
		if int(cfg["seq_frames"]) > 0:
			for i in range(1, int(cfg["seq_frames"]) + 1):
				var p := "%s/frame_%02d.webp" % [String(cfg["seq_dir"]), i]
				if ResourceLoader.exists(p) and load(p) != null:
					out["frames"] = int(out["frames"]) + 1
				else:
					out["missing"].append(p)
		else:
			var p2 := String(cfg["file"])
			if not (ResourceLoader.exists(p2) and load(p2) != null):
				out["missing"].append(p2)
	for key in ["light_mask", "emission_mask", "depth_map"]:
		var mp := String(prof[key])
		if ResourceLoader.exists(mp) and load(mp) != null:
			out["masks"] = int(out["masks"]) + 1
		else:
			out["missing"].append(mp)
	return out

func setup(p_card_id: String, p_reduced: bool = false) -> bool:
	card_id = p_card_id
	reduced = p_reduced
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip_contents = true
	if not CardLayerProfile.is_layered(card_id):
		return false
	var prof := CardLayerProfile.profile(card_id)
	_phase_seed = float(abs(hash(card_id)) % 628) / 100.0
	var pers := CardLayerProfile.motion_personality(card_id)
	_pers_freq = float(pers["freq"])
	_pers_amp = float(pers["amp"])
	_pers_inten = float(pers["intensity"])
	var shader: Shader = load(SHADER_PATH)
	if shader == null:
		return false
	_mat = ShaderMaterial.new()
	_mat.shader = shader
	var layers: Array = prof["layers"]
	var slot := 0
	for cfg in layers:
		if slot >= MAX_LAYERS:
			break
		var t: Texture2D = null
		if int(cfg["seq_frames"]) > 0:
			var seq_texs: Array = []
			for i in range(1, int(cfg["seq_frames"]) + 1):
				seq_texs.append(tex("%s/frame_%02d.webp" % [String(cfg["seq_dir"]), i]))
			seq_texs = seq_texs.filter(func(x): return x != null)
			if not seq_texs.is_empty():
				t = seq_texs[0]
				_seqs.append({"slot": slot, "texs": seq_texs,
					"fps": float(cfg["seq_fps"]) * _pers_freq, "phase": float(cfg["phase"]) + _phase_seed})
		else:
			t = tex(String(cfg["file"]))
		if t == null:
			t = _empty_tex()
		else:
			layer_count += 1
		var blend := String(cfg["blend"])
		if blend not in blends_used:
			blends_used.append(blend)
		_mat.set_shader_parameter("layer%d" % slot, t)
		_mat.set_shader_parameter("p%da" % slot, Vector4(blend_id(blend),
			float(cfg["opacity"]), float(cfg["depth"]), float(cfg["parallax"])))
		# Intensidade < 1 em camada alpha escureceria a pintura (na 5.14 o
		# campo era ignorado); so boosts > 1 valem para alpha/multiply.
		var inten := float(cfg["intensity"])
		if blend in ["alpha", "multiply"]:
			inten = clampf(inten, 1.0, 1.3)
		elif inten <= 0.0:
			inten = 1.0
		_mat.set_shader_parameter("p%db" % slot, Vector4(float(cfg["speed"]) * _pers_freq,
			float(cfg["phase"]) + _phase_seed, curve_id(String(cfg["curve"])), inten * _pers_inten))
		slot += 1
	for i in range(slot, MAX_LAYERS):
		_mat.set_shader_parameter("layer%d" % i, _empty_tex())
		_mat.set_shader_parameter("p%da" % i, Vector4.ZERO)
		_mat.set_shader_parameter("p%db" % i, Vector4.ZERO)
	for key in ["light_mask", "emission_mask", "depth_map"]:
		var mt := tex(String(prof[key]))
		if mt != null:
			masks_loaded += 1
		_mat.set_shader_parameter(key, mt if mt != null else _empty_tex())
	_mat.set_shader_parameter("layer_count", float(mini(layers.size(), MAX_LAYERS)))
	_mat.set_shader_parameter("light_color", prof.get("light_color", Color(0.62, 0.35, 1.0)))
	_mat.set_shader_parameter("light_strength", float(prof.get("light_strength", 0.5)) * _pers_inten)
	_mat.set_shader_parameter("emission_strength", float(prof.get("emission_strength", 0.45)) * _pers_inten)
	_mat.set_shader_parameter("light_origin", prof["origin"])
	_mat.set_shader_parameter("reduced", 1.0 if reduced else 0.0)
	_rect = TextureRect.new()
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_rect.stretch_mode = TextureRect.STRETCH_SCALE
	_rect.texture = _empty_tex()
	_rect.material = _mat
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_rect)
	built = layer_count >= 4 and masks_loaded == 3
	visible = built
	set_process(built and not reduced and quality > 0)
	_apply()
	return built

func set_state(p_quality: int, p_tilt: Vector2, p_activation: float = 0.0) -> void:
	quality = p_quality
	tilt = p_tilt
	activation = clampf(p_activation, 0.0, 1.0)
	if not built:
		return
	set_process(not reduced and quality > 0)
	_apply()

var _rest_acc := 0.0
func _process(delta: float) -> void:
	if quality <= 0 or not is_visible_in_tree():
		return
	_t += delta
	# 5.18 niveis: L1 ~15 Hz, L2 ~30 Hz, L3+ todo frame. Movimento
	# interno lento nao perde perceptibilidade; hover/inspecao fluidos.
	if quality <= 2 and not reduced:
		_rest_acc += delta
		var interval := 0.066 if quality <= 1 else 0.033
		if _rest_acc < interval:
			return
		_rest_acc = 0.0
	_apply()

func _apply() -> void:
	if _mat == null:
		return
	_mat.set_shader_parameter("u_time", _t)
	_mat.set_shader_parameter("tilt", tilt)
	_mat.set_shader_parameter("activation", activation)
	# Mapa nivel->shader (0 repouso, 1 hover, 2 inspecao, 3 ativacao).
	var shader_q: float = [0.0, 0.0, 0.0, 1.0, 2.0, 3.0][clampi(quality, 0, 5)]
	_mat.set_shader_parameter("quality", shader_q)
	for s in _seqs:
		var texs: Array = s["texs"]
		if texs.size() > 1 and not reduced:
			var fps := float(s["fps"]) * (0.5 if quality <= 1 else (0.75 if quality == 2 else 1.0)) * (1.0 + activation * 0.7)
			var idx := int(floor(_t * fps + float(s["phase"]))) % texs.size()
			_mat.set_shader_parameter("layer%d" % int(s["slot"]), texs[idx])
