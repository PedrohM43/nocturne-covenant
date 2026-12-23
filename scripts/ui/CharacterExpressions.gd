# GDScript | scripts/ui/CharacterExpressions.gd | Configuracao centralizada de expressoes e animacoes por personagem.
class_name CharacterExpressions
extends RefCounted

const MOODS: Array[String] = [
	"neutral", "happy", "angry", "sad", "surprised", "determined", "hurt", "collapse"
]
const BLINK_ATLAS := "res://assets/portraits/hero_blinks.png"

const CONFIGS := {
	"rinne": {
		"atlas_path": "res://assets/portraits/rinne_faces.png",
		"fallback_portrait": "res://assets/portraits/rinne.webp",
		"cutout_path": "res://assets/portraits/cut/rinne.webp",
		"grid": Vector2i(4, 2),
		"inset": 3.0,
		"portrait_size": Vector2(600.0, 804.0),
		"face_origin": Vector2(282.0, 234.0),
		"face_scale": Vector2(1.06, 1.04),
		"cell_anchor": Vector2(205.0, 205.0),
		"cell_size": Vector2(443.5, 443.5),
		"face_mask_center": Vector2(282.0, 250.0),
		"face_mask_radii": Vector2(101.0, 92.0),
		"face_mask_angle": 0.0,
		"face_mask_inner": 0.77,
		"blink_cell": 2,
		"eye_center": Vector2(203.0, 198.0),
		"eye_radii": Vector2(88.0, 30.0),
		"eye_angle": -0.043633,
		"closed_eye_moods": ["happy"],
		"half_eye_moods": ["hurt"],
		"breath_period": 3.9,
		"breath_amp": 0.0048,
		"phase_seed": 0.0,
		"blink_interval": Vector2(2.8, 6.2),
		"blink_duration": 0.13,
		"double_blink_chance": 0.18,
		"transition_sec": 0.15,
		"select_sec": 0.22,
		"rest_sec": 0.34,
		"hurt_sec": 0.55,
		"fabric_a": Vector4(0.88, 0.33, 0.16, 0.15),
		"fabric_b": Vector4(0.18, 0.72, 0.24, 0.24),
		"rigid_mask": Vector4(0.49, 0.58, 0.22, 0.20),
		"restore_cloak": false,
		"lift": 0.027,
		"stage_pose": Vector4(1.58, 1.8, 6.0, -1.0),
		"height_offset": 9.0,
		"depth_offset": 0.0,
		"signature_style": "embers",
	},
	"sera": {
		"atlas_path": "res://assets/portraits/sera_faces.png",
		"fallback_portrait": "res://assets/portraits/sera.webp",
		"cutout_path": "res://assets/portraits/cut/sera.webp",
		"grid": Vector2i(4, 2),
		"inset": 3.0,
		"portrait_size": Vector2(600.0, 800.0),
		"face_origin": Vector2(270.0, 218.0),
		"face_scale": Vector2(444.0 / 420.0, 444.0 / 420.0),
		"cell_anchor": Vector2(222.0, 222.0),
		"cell_size": Vector2(444.0, 444.0),
		"face_mask_center": Vector2(262.0, 214.0),
		"face_mask_radii": Vector2(88.0, 102.0),
		"face_mask_angle": -0.502655,
		"face_mask_inner": 0.68,
		"blink_cell": 1,
		"eye_center": Vector2(208.0, 193.0),
		"eye_radii": Vector2(86.0, 29.0),
		"eye_angle": -0.488692,
		"closed_eye_moods": [],
		"half_eye_moods": ["hurt"],
		"breath_period": 4.6,
		"breath_amp": 0.0054,
		"phase_seed": 1.7,
		"blink_interval": Vector2(3.2, 6.8),
		"blink_duration": 0.15,
		"double_blink_chance": 0.14,
		"transition_sec": 0.18,
		"select_sec": 0.25,
		"rest_sec": 0.38,
		"hurt_sec": 0.48,
		"fabric_a": Vector4(0.78, 0.50, 0.18, 0.25),
		"fabric_b": Vector4(0.24, 0.38, 0.20, 0.22),
		"rigid_mask": Vector4(0.18, 0.54, 0.14, 0.16),
		"restore_cloak": true,
		"lift": 0.027,
		"stage_pose": Vector4(1.42, 3.4, 5.0, -2.0),
		"height_offset": 0.0,
		"depth_offset": 4.0,
		"signature_style": "arcane_veil",
	},
	"vex": {
		"atlas_path": "res://assets/portraits/vex_faces.png",
		"fallback_portrait": "res://assets/portraits/vex.webp",
		"cutout_path": "res://assets/portraits/cut/vex.webp",
		"grid": Vector2i(4, 2),
		"inset": 3.0,
		"portrait_size": Vector2(600.0, 800.0),
		"face_origin": Vector2(310.0, 222.0),
		"face_scale": Vector2(444.0 / 420.0, 444.0 / 420.0),
		"cell_anchor": Vector2(222.0, 222.0),
		"cell_size": Vector2(444.0, 444.0),
		"face_mask_center": Vector2(314.0, 222.0),
		"face_mask_radii": Vector2(88.0, 102.0),
		"face_mask_angle": 0.644026,
		"face_mask_inner": 0.68,
		"blink_cell": 3,
		"eye_center": Vector2(236.5, 204.5),
		"eye_radii": Vector2(82.0, 29.0),
		"eye_angle": 0.644026,
		"closed_eye_moods": [],
		"half_eye_moods": ["hurt"],
		"breath_period": 3.2,
		"breath_amp": 0.0046,
		"phase_seed": 3.4,
		"blink_interval": Vector2(2.5, 5.6),
		"blink_duration": 0.12,
		"double_blink_chance": 0.24,
		"transition_sec": 0.13,
		"select_sec": 0.19,
		"rest_sec": 0.28,
		"hurt_sec": 0.42,
		"fabric_a": Vector4(0.13, 0.26, 0.22, 0.26),
		"fabric_b": Vector4(0.75, 0.34, 0.16, 0.20),
		"rigid_mask": Vector4(0.72, 0.56, 0.18, 0.24),
		"restore_cloak": false,
		"lift": 0.027,
		"stage_pose": Vector4(1.96, 2.4, 11.0, 3.2),
		"height_offset": 0.0,
		"depth_offset": 0.0,
		"signature_style": "shadow_shards",
	},
	"kaelen": {
		"atlas_path": "res://assets/portraits/kaelen_faces.png",
		"fallback_portrait": "res://assets/portraits/kaelen.webp",
		"cutout_path": "res://assets/portraits/cut/kaelen.webp",
		"grid": Vector2i(4, 2),
		"inset": 3.0,
		"portrait_size": Vector2(600.0, 800.0),
		"face_origin": Vector2(300.0, 226.0),
		"face_scale": Vector2(444.0 / 420.0, 444.0 / 420.0),
		"cell_anchor": Vector2(222.0, 222.0),
		"cell_size": Vector2(444.0, 444.0),
		"face_mask_center": Vector2(324.0, 194.0),
		"face_mask_radii": Vector2(86.0, 98.0),
		"face_mask_angle": 0.401426,
		"face_mask_inner": 0.68,
		"blink_cell": 0,
		"eye_center": Vector2(260.0, 164.5),
		"eye_radii": Vector2(78.0, 27.0),
		"eye_angle": 0.397935,
		"closed_eye_moods": [],
		"half_eye_moods": ["hurt"],
		"breath_period": 5.2,
		"breath_amp": 0.0044,
		"phase_seed": 4.9,
		"blink_interval": Vector2(3.5, 7.0),
		"blink_duration": 0.14,
		"double_blink_chance": 0.10,
		"transition_sec": 0.17,
		"select_sec": 0.24,
		"rest_sec": 0.36,
		"hurt_sec": 0.40,
		"fabric_a": Vector4(0.10, 0.54, 0.26, 0.25),
		"fabric_b": Vector4(0.60, 0.62, 0.22, 0.22),
		"rigid_mask": Vector4(0.16, 0.48, 0.20, 0.20),
		"restore_cloak": false,
		"lift": 0.085,
		"stage_pose": Vector4(1.26, 2.0, 9.0, 2.2),
		"height_offset": 0.0,
		"depth_offset": 0.0,
		"signature_style": "eclipse_frost",
	},
}

static var _tex_cache: Dictionary = {}
static var _atlas_frame_cache: Dictionary = {}
static var _disabled_atlases: Dictionary = {}
static var _fallback_tex: Texture2D = null
static var _shader_cache: Dictionary = {}


static func has_character(cid: String) -> bool:
	return CONFIGS.has(cid)


static func get_config(cid: String) -> Dictionary:
	return CONFIGS.get(cid, {})


static func mood_index(mood: String) -> int:
	var idx := MOODS.find(mood)
	return idx if idx >= 0 else 0


# Fase 5.9: teto de quadros de sequencia em cache (LRU). Texturas em uso
# pelos nos continuam vivas por referencia; sair do cache so libera a copia
# do registro, evitando crescimento de VRAM entre categorias/personagens.
const SEQ_CACHE_LIMIT := 56
static var _seq_cache_order: Array[String] = []


static func _touch_seq_cache(path: String) -> void:
	if not path.contains("/seq/"):
		return
	_seq_cache_order.erase(path)
	_seq_cache_order.append(path)
	while _seq_cache_order.size() > SEQ_CACHE_LIMIT:
		var old: String = _seq_cache_order.pop_front()
		_tex_cache.erase(old)


static func seq_cache_size() -> int:
	return _seq_cache_order.size()


static func load_tex_safe(path: String) -> Texture2D:
	if path.is_empty():
		return null
	if _tex_cache.has(path):
		_touch_seq_cache(path)
		return _tex_cache[path] as Texture2D
	if ResourceLoader.exists(path):
		var tex := load(path) as Texture2D
		if tex != null:
			_tex_cache[path] = tex
			_touch_seq_cache(path)
			return tex
	return null


static func load_shader_safe(path: String) -> Shader:
	if path.is_empty():
		return null
	if _shader_cache.has(path):
		return _shader_cache[path] as Shader
	if ResourceLoader.exists(path):
		var sh := load(path) as Shader
		if sh != null:
			_shader_cache[path] = sh
			return sh
	return null


static func _empty_fallback_tex() -> Texture2D:
	if _fallback_tex == null:
		var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.08, 0.07, 0.10, 0.0))
		_fallback_tex = ImageTexture.create_from_image(img)
	return _fallback_tex


static func set_atlas_disabled_for_test(cid: String, disabled: bool) -> void:
	if disabled:
		_disabled_atlases[cid] = true
	else:
		_disabled_atlases.erase(cid)
	for m in MOODS:
		_atlas_frame_cache.erase("%s:%s" % [cid, m])


static func is_atlas_available(cid: String) -> bool:
	if not CONFIGS.has(cid) or bool(_disabled_atlases.get(cid, false)):
		return false
	return load_tex_safe(String(CONFIGS[cid]["atlas_path"])) != null


static func is_blink_available(cid: String) -> bool:
	if not CONFIGS.has(cid) or bool(_disabled_atlases.get(cid, false)):
		return false
	return load_tex_safe(BLINK_ATLAS) != null


static func cell_uv_rect(cid: String, mood: String) -> Vector4:
	if not CONFIGS.has(cid):
		return Vector4(0.0, 0.0, 1.0, 1.0)
	var cfg: Dictionary = CONFIGS[cid]
	var sheet := load_tex_safe(String(cfg["atlas_path"]))
	if sheet == null:
		return Vector4(0.0, 0.0, 1.0, 1.0)
	var idx := mood_index(mood)
	var grid: Vector2i = cfg["grid"]
	var sz := sheet.get_size()
	var cell := sz / Vector2(grid.x, grid.y)
	var region := Rect2(Vector2(idx % grid.x, floori(float(idx) / float(grid.x))) * cell, cell).grow(-float(cfg["inset"]))
	return Vector4(
		region.position.x / maxf(1.0, sz.x),
		region.position.y / maxf(1.0, sz.y),
		region.size.x / maxf(1.0, sz.x),
		region.size.y / maxf(1.0, sz.y)
	)


static func portrait_for(character: Dictionary, mood: String = "neutral") -> Texture2D:
	var cid := String(character.get("id", ""))
	if CONFIGS.has(cid) and not bool(_disabled_atlases.get(cid, false)) and MOODS.has(mood):
		var key := "%s:%s" % [cid, mood]
		if _atlas_frame_cache.has(key):
			return _atlas_frame_cache[key] as Texture2D
		var cfg: Dictionary = CONFIGS[cid]
		var sheet := load_tex_safe(String(cfg["atlas_path"]))
		if sheet != null:
			var idx := MOODS.find(mood)
			var grid: Vector2i = cfg["grid"]
			var cell := sheet.get_size() / Vector2(grid.x, grid.y)
			var frame := AtlasTexture.new()
			frame.atlas = sheet
			frame.region = Rect2(Vector2(idx % grid.x, floori(float(idx) / float(grid.x))) * cell, cell).grow(-float(cfg["inset"]))
			frame.filter_clip = true
			_atlas_frame_cache[key] = frame
			return frame
	var fb_path := String(character.get("portrait", ""))
	if fb_path == "" and CONFIGS.has(cid):
		fb_path = String(CONFIGS[cid].get("fallback_portrait", ""))
	var fb := load_tex_safe(fb_path)
	if fb != null:
		return fb
	return _empty_fallback_tex()


static func hero_material(cid: String, ch: Dictionary, act: int) -> ShaderMaterial:
	var fade_shader := load_shader_safe("res://assets/fx/hero_fade.gdshader")
	if fade_shader == null:
		return null
	var cfg: Dictionary = CONFIGS.get(cid, {})
	var fmat := ShaderMaterial.new()
	fmat.shader = fade_shader
	fmat.set_shader_parameter("sera_silver", cid == "sera")
	var key := UITokens.ARCANE.lightened(0.55)
	if act == 2:
		key = UITokens.STATUS_CORROSION.lightened(0.54)

	var restore_cloak := bool(cfg.get("restore_cloak", cid == "sera"))
	if restore_cloak:
		fmat.set_shader_parameter("source_art", load_tex_safe(String(ch.get("portrait", cfg.get("fallback_portrait", "")))))
	fmat.set_shader_parameter("restore_cloak", restore_cloak)

	var atlas_tex := load_tex_safe(String(cfg.get("atlas_path", ""))) if is_atlas_available(cid) else null
	var has_atlas := atlas_tex != null
	fmat.set_shader_parameter("has_face_atlas", has_atlas)
	if has_atlas:
		fmat.set_shader_parameter("face_atlas", atlas_tex)

	var blink_tex := load_tex_safe(BLINK_ATLAS) if is_blink_available(cid) else null
	var has_blink := blink_tex != null
	fmat.set_shader_parameter("has_blink_atlas", has_blink)
	if has_blink:
		fmat.set_shader_parameter("blink_atlas", blink_tex)

	fmat.set_shader_parameter("portrait_size", cfg.get("portrait_size", Vector2(600.0, 800.0)))
	fmat.set_shader_parameter("face_origin", cfg.get("face_origin", Vector2(282.0, 234.0)))
	fmat.set_shader_parameter("face_scale", cfg.get("face_scale", Vector2(1.0, 1.0)))
	fmat.set_shader_parameter("cell_anchor", cfg.get("cell_anchor", Vector2(222.0, 222.0)))
	fmat.set_shader_parameter("cell_size", cfg.get("cell_size", Vector2(444.0, 444.0)))
	fmat.set_shader_parameter("face_mask_center", cfg.get("face_mask_center", Vector2(282.0, 250.0)))
	fmat.set_shader_parameter("face_mask_radii", cfg.get("face_mask_radii", Vector2(90.0, 90.0)))
	fmat.set_shader_parameter("face_mask_angle", float(cfg.get("face_mask_angle", 0.0)))
	fmat.set_shader_parameter("face_mask_inner", float(cfg.get("face_mask_inner", 0.74)))
	fmat.set_shader_parameter("blink_cell", int(cfg.get("blink_cell", 0)))
	fmat.set_shader_parameter("eye_center", cfg.get("eye_center", Vector2(222.0, 200.0)))
	fmat.set_shader_parameter("eye_radii", cfg.get("eye_radii", Vector2(62.0, 24.0)))
	fmat.set_shader_parameter("eye_angle", float(cfg.get("eye_angle", 0.0)))
	fmat.set_shader_parameter("breath_amp", float(cfg.get("breath_amp", 0.0046)))
	fmat.set_shader_parameter("fabric", cfg.get("fabric_a", Vector4(0.5, 0.5, 0.2, 0.2)))
	fmat.set_shader_parameter("fabric_b", cfg.get("fabric_b", Vector4(0.5, 0.7, 0.2, 0.2)))
	fmat.set_shader_parameter("rigid_mask", cfg.get("rigid_mask", Vector4(-2.0, -2.0, 0.1, 0.1)))
	fmat.set_shader_parameter("light_color", key)
	fmat.set_shader_parameter("accent", ch.get("accent", UITokens.ACCENT))
	fmat.set_shader_parameter("lift", float(cfg.get("lift", 0.027)))
	fmat.set_shader_parameter("face_index", 0)
	fmat.set_shader_parameter("face_index_prev", 0)
	fmat.set_shader_parameter("face_blend", 1.0)
	fmat.set_shader_parameter("blink", 0.0)
	fmat.set_shader_parameter("motion_scale", 0.0 if GameState.reduced_motion else 1.0)
	return fmat


static func portrait_material(cid: String, mood: String = "neutral") -> ShaderMaterial:
	if not is_atlas_available(cid):
		return null
	var sh := load_shader_safe("res://assets/fx/portrait_alive.gdshader")
	if sh == null:
		return null
	var cfg: Dictionary = CONFIGS[cid]
	var mat := ShaderMaterial.new()
	mat.shader = sh
	var atlas_tex := load_tex_safe(String(cfg["atlas_path"]))
	var blink_tex := load_tex_safe(BLINK_ATLAS) if is_blink_available(cid) else null
	mat.set_shader_parameter("face_atlas", atlas_tex)
	mat.set_shader_parameter("has_blink_atlas", blink_tex != null)
	if blink_tex != null:
		mat.set_shader_parameter("blink_atlas", blink_tex)
	mat.set_shader_parameter("cell_uv_rect", cell_uv_rect(cid, mood))
	mat.set_shader_parameter("face_index", mood_index(mood))
	mat.set_shader_parameter("face_index_prev", mood_index(mood))
	mat.set_shader_parameter("face_blend", 1.0)
	mat.set_shader_parameter("grid_size", Vector2(cfg["grid"]))
	mat.set_shader_parameter("cell_size", cfg.get("cell_size", Vector2(444.0, 444.0)))
	mat.set_shader_parameter("blink_cell", int(cfg.get("blink_cell", 0)))
	mat.set_shader_parameter("eye_center", cfg.get("eye_center", Vector2(222.0, 200.0)))
	mat.set_shader_parameter("eye_radii", cfg.get("eye_radii", Vector2(62.0, 24.0)))
	mat.set_shader_parameter("eye_angle", float(cfg.get("eye_angle", 0.0)))
	mat.set_shader_parameter("breath_amp", float(cfg.get("breath_amp", 0.0046)))
	mat.set_shader_parameter("blink", 0.0)
	mat.set_shader_parameter("breath_val", 0.0)
	mat.set_shader_parameter("wind", 0.0)
	mat.set_shader_parameter("motion_scale", 0.0 if GameState.reduced_motion else 1.0)
	return mat


static func stage_pose(cid: String) -> Vector4:
	var cfg: Dictionary = CONFIGS.get(cid, {})
	return cfg.get("stage_pose", Vector4(1.5, 2.0, 7.0, 1.0))


static func hurt_duration(cid: String) -> float:
	var cfg: Dictionary = CONFIGS.get(cid, {})
	return float(cfg.get("hurt_sec", 0.45))


static func allows_blink(cid: String, mood: String) -> bool:
	if not is_blink_available(cid):
		return false
	var cfg: Dictionary = CONFIGS.get(cid, {})
	var closed: Array = cfg.get("closed_eye_moods", [])
	if closed.has(mood):
		return false
	var half: Array = cfg.get("half_eye_moods", [])
	if half.has(mood):
		return false
	return true


# Ordem de prioridade emocional em combate:
# Colapso (100) > Dano (85) > Derrota (82) > Recuperacao/Vitoria (80) >
# Acao/Selecao (75) > Surpresa/Atrito (72) > Estresse>=80 (70) > Abertura (60) > Neutra (0).
static func resolve_combat_mood(cid: String, pain: float, ready_to_act: bool, extra: Dictionary = {}) -> String:
	if GameState.is_in_breakdown(cid):
		return "collapse"
	if pain > 0.0:
		return "hurt"
	if bool(extra.get("defeat", false)):
		return "sad"
	if float(extra.get("recovery", 0.0)) > 0.0 or bool(extra.get("victory", false)):
		return "happy"
	if ready_to_act:
		return "determined"
	if float(extra.get("epiphany", 0.0)) > 0.0:
		return "surprised"
	if float(extra.get("friction", 0.0)) > 0.0:
		return "angry"
	if int(GameState.stress.get(cid, 0)) >= 80:
		return "sad"
	if float(extra.get("intro", 0.0)) > 0.0:
		return "determined"
	return "neutral"


static func resolve_formation_mood(cid: String, is_selected: bool) -> String:
	if is_selected:
		return "determined"
	if GameState.date_blessing_char == cid:
		return "happy"
	var aff := GameState.get_affection(cid)
	var riv := GameState.get_rivalry(cid)
	if riv >= 50 and riv > aff:
		return "angry"
	if aff >= 65:
		return "happy"
	return "neutral"


static func resolve_town_rest_mood(cid: String) -> String:
	var aff := GameState.get_affection(cid)
	var riv := GameState.get_rivalry(cid)
	if riv >= 65 and riv > aff:
		return "angry"
	if aff >= 75:
		return "happy"
	return "neutral"


# Configuracao centralizada das camadas articuladas e 5 poses de acao (Etapa 5.4/5.5).
# Caminhos carregados sob demanda; ausencia cai com seguranca na arte recortada atual.
# Ordem de baixo para cima validada na revisao das 28 camadas.
const MOTION_LAYERS: Array[String] = [
	"back_hair", "cloth", "torso", "arm", "accessory", "head", "bangs"
]
const ACTION_POSE_KEYS: Array[Dictionary] = [
	{"name": "01_prepare", "start": 0.0,   "end": 0.065},
	{"name": "02_drive",   "start": 0.065, "end": 0.160},
	{"name": "03_contact", "start": 0.160, "end": 0.280},
	{"name": "04_follow",  "start": 0.280, "end": 0.360},
	{"name": "05_recover", "start": 0.360, "end": 0.520},
]
const ACTION_POSE_TOTAL_DUR := 0.520
const MOTION_PIVOTS := {
	"rinne": {
		"canvas": Vector2(600, 804),
		"back_hair": Vector2(288, 260),
		"cloth": Vector2(290, 390),
		"torso": Vector2(300, 560),
		"arm": Vector2(395, 515),
		"accessory": Vector2(362, 232),
		"head": Vector2(288, 320),
		"bangs": Vector2(288, 175),
	},
	"sera": {
		"canvas": Vector2(600, 800),
		"back_hair": Vector2(276, 250),
		"cloth": Vector2(315, 390),
		"torso": Vector2(290, 540),
		"arm": Vector2(180, 445),
		"accessory": Vector2(360, 210),
		"head": Vector2(276, 300),
		"bangs": Vector2(276, 165),
	},
	"vex": {
		"canvas": Vector2(600, 800),
		"back_hair": Vector2(306, 255),
		"cloth": Vector2(300, 520),
		"torso": Vector2(306, 560),
		"arm": Vector2(440, 480),
		"accessory": Vector2(295, 360),
		"head": Vector2(306, 305),
		"bangs": Vector2(306, 215),
	},
	"kaelen": {
		"canvas": Vector2(600, 800),
		"back_hair": Vector2(316, 210),
		"cloth": Vector2(305, 520),
		"torso": Vector2(305, 560),
		"arm": Vector2(170, 460),
		"accessory": Vector2(308, 330),
		"head": Vector2(316, 290),
		"bangs": Vector2(316, 175),
	},
}
# Amplitudes e acoplamentos individuais para preservar integridade das juntas e areas reconstruidas.
const RIG_PROFILES := {
	"rinne": {
		"breath_y": 2.3, "breath_sx": 0.0055, "head_y": 1.1, "head_rot": 0.55,
		"cloth_rot": 1.15, "cloth_coupled": false, "arm_rot": 0.65, "arm_y": 0.8,
		"accessory_rot": 1.85, "bangs_rot": 0.90, "bangs_coupled": false,
		"back_hair_rot": 0.70, "wind_speed": 1.85,
	},
	"sera": {
		"breath_y": 2.0, "breath_sx": 0.0040, "head_y": 0.85, "head_rot": 0.45,
		"cloth_rot": 0.85, "cloth_coupled": false, "arm_rot": 0.95, "arm_y": 1.1,
		"accessory_rot": 0.85, "bangs_rot": 0.65, "bangs_coupled": false,
		"back_hair_rot": 0.45, "wind_speed": 1.45,
	},
	"vex": {
		# 5.19: idle era discreto demais — cabelo/tecido com atraso proprio.
		"breath_y": 2.4, "breath_sx": 0.0052, "head_y": 1.05, "head_rot": 0.90,
		"cloth_rot": 0.95, "cloth_coupled": false, "arm_rot": 0.95, "arm_y": 1.0,
		"accessory_rot": 1.05, "bangs_rot": 0.55, "bangs_coupled": false,
		"back_hair_rot": 0.90, "wind_speed": 2.45,
	},
	"kaelen": {
		# 5.19: idle era sutil demais — respiracao e presenca corporal.
		"breath_y": 2.2, "breath_sx": 0.0050, "head_y": 0.85, "head_rot": 0.50,
		"cloth_rot": 0.60, "cloth_coupled": false, "arm_rot": 0.65, "arm_y": 0.75,
		"accessory_rot": 0.90, "bangs_rot": 0.70, "bangs_coupled": false,
		"back_hair_rot": 0.55, "wind_speed": 1.55,
	},
}
# Registro sutil por pose de acao (deslocamento em px no espaco da arte e escala) para evitar saltos de torso/cabeca.
const ACTION_POSE_PROFILES := {
	"rinne": {
		"01_prepare": {"offset": Vector2(-4.0, 2.0), "scale": 1.00},
		"02_drive":   {"offset": Vector2(4.0, -10.0), "scale": 1.02},
		"03_contact": {"offset": Vector2(14.0, -6.0), "scale": 1.03},
		"04_follow":  {"offset": Vector2(8.0, -2.0), "scale": 1.01},
		"05_recover": {"offset": Vector2(0.0, 0.0), "scale": 1.00},
	},
	"sera": {
		"01_prepare": {"offset": Vector2(-2.0, 0.0), "scale": 1.00},
		"02_drive":   {"offset": Vector2(4.0, -6.0), "scale": 1.01},
		"03_contact": {"offset": Vector2(10.0, -8.0), "scale": 1.02},
		"04_follow":  {"offset": Vector2(6.0, -4.0), "scale": 1.01},
		"05_recover": {"offset": Vector2(0.0, 0.0), "scale": 1.00},
	},
	"vex": {
		"01_prepare": {"offset": Vector2(-8.0, 4.0), "scale": 1.00},
		"02_drive":   {"offset": Vector2(10.0, -4.0), "scale": 1.02},
		"03_contact": {"offset": Vector2(18.0, -6.0), "scale": 1.03},
		"04_follow":  {"offset": Vector2(8.0, 0.0), "scale": 1.01},
		"05_recover": {"offset": Vector2(0.0, 0.0), "scale": 1.00},
	},
	"kaelen": {
		"01_prepare": {"offset": Vector2(-6.0, 2.0), "scale": 1.00},
		"02_drive":   {"offset": Vector2(6.0, -4.0), "scale": 1.01},
		"03_contact": {"offset": Vector2(16.0, -4.0), "scale": 1.03},
		"04_follow":  {"offset": Vector2(8.0, 0.0), "scale": 1.01},
		"05_recover": {"offset": Vector2(0.0, 0.0), "scale": 1.00},
	},
}

static var _simulated_missing_cids: Dictionary = {}
static var _rig_exists_cache: Dictionary = {}
static var _poses_exists_cache: Dictionary = {}


static func set_simulated_missing_assets(cid: String, missing: bool) -> void:
	if missing:
		_simulated_missing_cids[cid] = true
	else:
		_simulated_missing_cids.erase(cid)
	_rig_exists_cache.erase(cid)
	_poses_exists_cache.erase(cid)


static func is_simulated_missing(cid: String) -> bool:
	return bool(_simulated_missing_cids.get(cid, false))


static func motion_canvas_size(cid: String) -> Vector2:
	var p: Dictionary = MOTION_PIVOTS.get(cid, {})
	return Vector2(p.get("canvas", Vector2(600, 800)))


static func motion_pivot(cid: String, layer: String) -> Vector2:
	var p: Dictionary = MOTION_PIVOTS.get(cid, {})
	if p.has(layer):
		return Vector2(p[layer])
	return motion_canvas_size(cid) * 0.5


static func rig_profile(cid: String) -> Dictionary:
	return RIG_PROFILES.get(cid, RIG_PROFILES["rinne"])


static func action_pose_profile(cid: String, pose_name: String) -> Dictionary:
	var by_hero: Dictionary = ACTION_POSE_PROFILES.get(cid, {})
	return by_hero.get(pose_name, {"offset": Vector2.ZERO, "scale": 1.0})


static func motion_layer_path(cid: String, layer: String) -> String:
	return "res://assets/portraits/motion/%s/%s.png" % [cid, layer]


static func action_pose_path(cid: String, pose_name: String) -> String:
	return "res://assets/portraits/motion/%s/%s.png" % [cid, pose_name]


static func has_motion_rig(cid: String) -> bool:
	if not CONFIGS.has(cid) or is_simulated_missing(cid):
		return false
	if _rig_exists_cache.has(cid):
		return bool(_rig_exists_cache[cid])
	var ok := true
	for layer in MOTION_LAYERS:
		if not ResourceLoader.exists(motion_layer_path(cid, layer)):
			ok = false
			break
	_rig_exists_cache[cid] = ok
	return ok


static func has_action_poses(cid: String) -> bool:
	if not CONFIGS.has(cid) or is_simulated_missing(cid):
		return false
	if _poses_exists_cache.has(cid):
		return bool(_poses_exists_cache[cid])
	var ok := true
	for p in ACTION_POSE_KEYS:
		if not ResourceLoader.exists(action_pose_path(cid, String(p["name"]))):
			ok = false
			break
	_poses_exists_cache[cid] = ok
	return ok


static func load_motion_layer(cid: String, layer: String) -> Texture2D:
	if is_simulated_missing(cid):
		return null
	return load_tex_safe(motion_layer_path(cid, layer))


static func load_action_pose(cid: String, pose_name: String) -> Texture2D:
	if is_simulated_missing(cid):
		return null
	return load_tex_safe(action_pose_path(cid, pose_name))


static func action_pose_for_time(cid: String, elapsed_sec: float) -> String:
	if not has_action_poses(cid):
		return ""
	var clamped := clampf(elapsed_sec, 0.0, ACTION_POSE_TOTAL_DUR)
	for p in ACTION_POSE_KEYS:
		if clamped >= float(p["start"]) and clamped <= float(p["end"]):
			return String(p["name"])
	return ""


# Curvas individuais de personalidade para acoes (Etapa 5.8):
# Rinne (firme/pesada), Kaelen (incisivo/veloz), Sera (fluida/flutuante), Vex (agil/assimetrica).
const ACTION_MOTION_CURVES := {
	"rinne":  {"prep_dx": -5.0, "prep_dy": 2.0,  "prep_rot": -0.9, "drive_dx": 8.0,  "drive_dy": -3.0, "drive_rot": 1.0, "hit_dx": 16.0, "hit_dy": -2.0, "hit_rot": 1.3, "hit_sc": 0.018, "posture_x": 1.4},
	"kaelen": {"prep_dx": -9.0, "prep_dy": 1.5,  "prep_rot": -1.8, "drive_dx": 12.0, "drive_dy": -2.0, "drive_rot": 2.0, "hit_dx": 22.0, "hit_dy": -1.5, "hit_rot": 2.4, "hit_sc": 0.024, "posture_x": 0.9},
	"sera":   {"prep_dx": -3.0, "prep_dy": -4.0, "prep_rot": -0.6, "drive_dx": 6.0,  "drive_dy": -9.0, "drive_rot": 0.8, "hit_dx": 12.0, "hit_dy": -10.0,"hit_rot": 1.1, "hit_sc": 0.016, "posture_x": 2.2},
	"vex":    {"prep_dx": -8.0, "prep_dy": 6.0,  "prep_rot": -2.2, "drive_dx": 14.0, "drive_dy": -3.0, "drive_rot": 2.2, "hit_dx": 24.0, "hit_dy": -4.0, "hit_rot": 2.8, "hit_sc": 0.022, "posture_x": 1.8},
}

# Contrato extensivel orientado por dados para futuros quadros (Etapa 5.9).
# Nao depende de arquivos inexistentes; cai automaticamente nas 5 poses existentes ou no rig.
static var _custom_sequences: Dictionary = {}


static func action_motion_curve(cid: String) -> Dictionary:
	return ACTION_MOTION_CURVES.get(cid, ACTION_MOTION_CURVES["rinne"])


static func register_action_sequence(cid: String, seq_name: String, spec: Dictionary) -> void:
	if not _custom_sequences.has(cid):
		_custom_sequences[cid] = {}
	_custom_sequences[cid][seq_name] = spec


static func unregister_action_sequence(cid: String, seq_name: String) -> void:
	if _custom_sequences.has(cid):
		(_custom_sequences[cid] as Dictionary).erase(seq_name)


static func get_action_sequence(cid: String, seq_name: String) -> Dictionary:
	if is_simulated_missing(cid) or not _custom_sequences.has(cid):
		return {}
	return (_custom_sequences[cid] as Dictionary).get(seq_name, {})


static func has_sequence(cid: String, seq_name: String) -> bool:
	return not get_action_sequence(cid, seq_name).is_empty()


static func sequence_duration(cid: String, seq_name: String) -> float:
	var spec := get_action_sequence(cid, seq_name)
	if spec.is_empty():
		return 0.0
	var total := 0.0
	for f in spec.get("frames", []):
		total += maxf(0.01, float((f as Dictionary).get("dur", 0.08)))
	return total


static func sequence_contact_time(cid: String, seq_name: String) -> float:
	var spec := get_action_sequence(cid, seq_name)
	if spec.is_empty():
		return 0.0
	var acc := 0.0
	for f in spec.get("frames", []):
		var fd := f as Dictionary
		if bool(fd.get("contact", false)):
			return acc
		acc += maxf(0.01, float(fd.get("dur", 0.08)))
	return acc


static func resolve_sequence_frame(cid: String, seq_name: String, elapsed_sec: float) -> Dictionary:
	var spec := get_action_sequence(cid, seq_name)
	if spec.is_empty():
		return {}
	var frames: Array = spec.get("frames", [])
	if frames.is_empty():
		return {}
	var total := sequence_duration(cid, seq_name)
	var t := maxf(0.0, elapsed_sec)
	if bool(spec.get("loop", false)) and total > 0.0:
		t = fmod(t, total)
	elif not bool(spec.get("hold_last", true)):
		t = minf(t, total)
	var acc := 0.0
	var chosen: Dictionary = frames.back()
	var chosen_idx := frames.size() - 1
	var frame_start := total
	for i in range(frames.size()):
		var fd := maxf(0.01, float((frames[i] as Dictionary).get("dur", 0.08)))
		if t <= acc + fd or i == frames.size() - 1:
			chosen = frames[i]
			chosen_idx = i
			frame_start = acc
			break
		acc += fd
	var path := String(chosen.get("path", ""))
	if path == "" or not ResourceLoader.exists(path):
		return {}
	var tex := load_tex_safe(path)
	if tex == null:
		return {}
	var fdur := maxf(0.01, float(chosen.get("dur", 0.08)))
	return {
		"tex": tex,
		"name": String(chosen.get("name", path.get_file().get_basename())),
		"offset": Vector2(chosen.get("offset", Vector2.ZERO)),
		"scale": float(chosen.get("scale", 1.0)),
		"pivot": Vector2(chosen.get("pivot", Vector2(0.5, 0.72))),
		"rot": float(chosen.get("rot", 0.0)),
		"phase": String(chosen.get("phase", "")),
		"contact": bool(chosen.get("contact", false)),
		"event": String(chosen.get("event", "")),
		"index": chosen_idx,
		"progress": clampf((t - frame_start) / fdur, 0.0, 1.0),
		"total_dur": total,
		"return_to_state": String(spec.get("return_to_state", "rest")),
	}


static func clear_motion_cache() -> void:
	for key in _tex_cache.keys():
		if String(key).contains("/portraits/motion/"):
			_tex_cache.erase(key)
	_seq_cache_order.clear()
