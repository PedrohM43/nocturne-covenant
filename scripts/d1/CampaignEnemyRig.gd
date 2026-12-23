extends Node2D
## Presença animada unificada de TODOS os 15 inimigos da campanha (Fase 5.94D.5).
## - "predador_da_espiral" / "abissal_predador_da_espiral": rig ósseo real 13 ossos / 7 patas (PredatorCombatRig).
## - Demais 13 inimigos: shader orgânico campaign_enemy.gdshader com recorte limpo de fundo preto,
##   respiração torácica, ondulação de mantos/tentáculos, pulso arcano, sombra de contato, reflexo
##   no piso úmido, auras de chefes (Arauto / Soberano do Eclipse) e coreografia completa de ações.

const STAGE_ROOT := "res://assets/d1/stage/"
const ENEMIES_ROOT := "res://assets/enemies/"
const SERA_ROOT := "res://assets/sera594b/"
const REQ_ROOT := "res://assets/d1/requiem/"

const PredatorCombatRig := preload("res://scripts/d1/PredatorCombatRig.gd")
const ENEMY_SHADER := preload("res://assets/d1/stage/campaign_enemy.gdshader")
const REFL_SHADER := preload("res://assets/d1/stage/reflection.gdshader")

const TEX_CIRCLE_V := preload("res://assets/sera594b/arcane_circle_violet.png")
const TEX_CIRCLE_C := preload("res://assets/sera594b/arcane_circle_crimson.png")
const TEX_CORONA := preload("res://assets/sera594b/sigil_eclipse_corona.png")
const TEX_ECLIPSE_SIGIL := preload("res://assets/d1/requiem/sera_abyssal_eclipse_sigil.png")

const PREDATOR_GROUND := Vector2(1203.0, 263.0)
const PREDATOR_FEET_LOCAL := Vector2(975.0, 1094.0)
const PREDATOR_SCALE := 0.427
const PREDATOR_FEET_STAGE := Vector2(1203.0 + 975.0 * 0.427, 263.0 + 1094.0 * 0.427)
const PREDATOR_Z_ACTOR := 8

const ENEMY_PROFILES := {
	"horror_da_mare": {
		"scale": 0.56, "bot_y": 744.0, "impact_y": -235.0, "shadow_rx": 148.0,
		"breath_speed": 1.95, "breath_amp": 0.0095, "sway_amp": 0.0135, "sway_freq": 1.68,
		"glow": Color(1.0, 0.28, 0.16), "rim": Color(0.88, 0.34, 0.42), "key_low": 0.006, "key_high": 0.062
	},
	"sentinela_oca": {
		"scale": 0.59, "bot_y": 754.0, "impact_y": -255.0, "shadow_rx": 134.0,
		"breath_speed": 1.55, "breath_amp": 0.0075, "sway_amp": 0.0075, "sway_freq": 1.35,
		"glow": Color(1.0, 0.26, 0.18), "rim": Color(0.76, 0.42, 0.52), "key_low": 0.005, "key_high": 0.058
	},
	"eco_rastejante": {
		"scale": 0.56, "bot_y": 724.0, "impact_y": -210.0, "shadow_rx": 162.0,
		"breath_speed": 2.15, "breath_amp": 0.0090, "sway_amp": 0.0145, "sway_freq": 1.82,
		"glow": Color(1.0, 0.22, 0.34), "rim": Color(0.84, 0.36, 0.52), "key_low": 0.006, "key_high": 0.060
	},
	"cavaleiro_sem_nome": {
		"scale": 0.67, "bot_y": 754.0, "impact_y": -295.0, "shadow_rx": 168.0,
		"breath_speed": 1.50, "breath_amp": 0.0075, "sway_amp": 0.0095, "sway_freq": 1.42,
		"glow": Color(1.0, 0.18, 0.22), "rim": Color(0.95, 0.32, 0.38), "key_low": 0.005, "key_high": 0.056
	},
	"acolito_da_fenda": {
		"scale": 0.59, "bot_y": 750.0, "impact_y": -255.0, "shadow_rx": 138.0,
		"breath_speed": 1.78, "breath_amp": 0.0085, "sway_amp": 0.0125, "sway_freq": 1.62,
		"glow": Color(1.0, 0.24, 0.16), "rim": Color(0.92, 0.34, 0.30), "key_low": 0.005, "key_high": 0.058
	},
	"guardiao_do_abismo": {
		"scale": 0.69, "bot_y": 754.0, "impact_y": -305.0, "shadow_rx": 176.0,
		"breath_speed": 1.42, "breath_amp": 0.0078, "sway_amp": 0.0088, "sway_freq": 1.38,
		"glow": Color(0.32, 0.88, 1.0), "rim": Color(0.45, 0.78, 1.0), "key_low": 0.005, "key_high": 0.056
	},
	"arauto_da_mare_zero": {
		"scale": 0.77, "bot_y": 752.0, "impact_y": -335.0, "shadow_rx": 208.0,
		"breath_speed": 1.38, "breath_amp": 0.0082, "sway_amp": 0.0115, "sway_freq": 1.45,
		"glow": Color(0.76, 0.32, 1.0), "rim": Color(0.46, 0.82, 1.0), "key_low": 0.008, "key_high": 0.068
	},
	"abissal_horror_da_mare": {
		"scale": 0.58, "bot_y": 744.0, "impact_y": -240.0, "shadow_rx": 154.0,
		"breath_speed": 2.00, "breath_amp": 0.0095, "sway_amp": 0.0135, "sway_freq": 1.72,
		"glow": Color(0.30, 0.92, 1.0), "rim": Color(0.54, 0.64, 1.0), "key_low": 0.005, "key_high": 0.058
	},
	"abissal_sentinela_oca": {
		"scale": 0.61, "bot_y": 754.0, "impact_y": -265.0, "shadow_rx": 146.0,
		"breath_speed": 1.58, "breath_amp": 0.0078, "sway_amp": 0.0090, "sway_freq": 1.40,
		"glow": Color(0.28, 0.94, 1.0), "rim": Color(0.56, 0.52, 1.0), "key_low": 0.005, "key_high": 0.056
	},
	"abissal_eco_rastejante": {
		"scale": 0.58, "bot_y": 744.0, "impact_y": -235.0, "shadow_rx": 162.0,
		"breath_speed": 2.15, "breath_amp": 0.0092, "sway_amp": 0.0140, "sway_freq": 1.85,
		"glow": Color(0.34, 0.96, 1.0), "rim": Color(0.46, 0.84, 1.0), "key_low": 0.005, "key_high": 0.056
	},
	"eclipse_inquisitor": {
		"scale": 0.68, "bot_y": 754.0, "impact_y": -300.0, "shadow_rx": 158.0,
		"breath_speed": 1.60, "breath_amp": 0.0080, "sway_amp": 0.0115, "sway_freq": 1.52,
		"glow": Color(0.72, 0.34, 1.0), "rim": Color(0.76, 0.44, 1.0), "key_low": 0.005, "key_high": 0.056
	},
	"abyss_devourer": {
		"scale": 0.60, "bot_y": 748.0, "impact_y": -255.0, "shadow_rx": 164.0,
		"breath_speed": 2.05, "breath_amp": 0.0095, "sway_amp": 0.0135, "sway_freq": 1.76,
		"glow": Color(0.24, 1.0, 0.74), "rim": Color(0.34, 0.96, 0.78), "key_low": 0.005, "key_high": 0.058
	},
	"sovereign_eclipse": {
		"scale": 0.78, "bot_y": 754.0, "impact_y": -345.0, "shadow_rx": 220.0,
		"breath_speed": 1.35, "breath_amp": 0.0080, "sway_amp": 0.0112, "sway_freq": 1.40,
		"glow": Color(1.0, 0.78, 0.30), "rim": Color(1.0, 0.56, 0.34), "key_low": 0.004, "key_high": 0.048
	},
}

var tex_id: String = ""
var enemy_name: String = ""
var tier: String = "normal"
var act_number: int = 1
var slot_index: int = 0
var uses_predator_rig: bool = false

var _clock: float = 0.0
var _phase_offset: float = 0.0
var _speed_scale: float = 1.0
var _hit_stop_remaining: float = 0.0
var _scale_mult: float = 1.0

var _action: String = "idle"
var _action_time: float = 0.0
var _action_meta: Dictionary = {}
var _fx_flags: Dictionary = {}
var _dead: bool = false

var _broken: bool = false
var _broken_blend: float = 0.0
var _targeted: bool = false
var _windup: bool = false
var _windup_blend: float = 0.0
var _support_aura: bool = false
var _eclipse_mark_active: bool = false
var _eclipse_mark_target_stage: Vector2 = Vector2(540.0, 510.0)
var _broken_spark_cd: float = 0.0

# Shared procedural textures & materials
var _add_mat := CanvasItemMaterial.new()
var _orb_tex: GradientTexture2D
var _ring_tex: GradientTexture2D
var _spark_tex: GradientTexture2D

# Ground aura & shadow layers (common to all 15 enemies)
var _shadow_group: Node2D
var _target_halo_plane: Node2D
var _target_halo: Sprite2D
var _support_halo_plane: Node2D
var _support_halo: Sprite2D

# Predator skeletal rig branch
var _predator_space: Node2D
var _predator_actor: Dictionary = {}
var _predator_rig: PredatorCombatRig
var _predator_halo: Sprite2D
var _predator_halo_base_scale := Vector2.ONE
var _predator_refl_mat := ShaderMaterial.new()
var _predator_reflections: Array[Dictionary] = []
var _predator_refl_init: bool = false

# 13 shader-animated enemies branch
var _profile: Dictionary = {}
var _base_scale: float = 0.60
var _motion_pivot: Node2D
var _body_sp: Sprite2D
var _body_mat: ShaderMaterial
var _refl_sp: Sprite2D
var _refl_mat: ShaderMaterial
var _dissolve_val: float = 0.0
var _flash_val: float = 0.0
var _flash_col: Color = Color(1.0, 0.85, 0.75)

# Boss & Act 2 signature visual layers
var _boss_aura_back: Node2D
var _boss_corona_outer: Sprite2D
var _boss_corona_inner: Sprite2D
var _p_ambient: CPUParticles2D
var _eclipse_draw: Node2D

# Reusable combat action VFX
var _vfx_draw: Node2D
var _action_ring: Sprite2D
var _ward_sigil: Sprite2D
var _p_hit_sparks: CPUParticles2D
var _p_death_embers: CPUParticles2D
var _p_broken_sparks: CPUParticles2D
var _all_particles: Array[CPUParticles2D] = []
var _rng := RandomNumberGenerator.new()


static func extract_tex_id(tex_path_or_id: String) -> String:
	var s := tex_path_or_id.strip_edges()
	if s.is_empty():
		return "horror_da_mare"
	return s.get_file().get_basename().to_lower()


func _exit_tree() -> void:
	_predator_rig = null
	_predator_actor.clear()
	_predator_reflections.clear()
	_all_particles.clear()


func setup(enemy_def: Dictionary, p_slot_index: int, p_act: int, scale_mult: float = 1.0) -> void:
	slot_index = p_slot_index
	act_number = maxi(1, p_act)
	_scale_mult = clampf(scale_mult, 0.65, 1.25)
	enemy_name = String(enemy_def.get("name", "Inimigo"))
	tier = String(enemy_def.get("tier", "normal")).to_lower()
	tex_id = extract_tex_id(String(enemy_def.get("tex", "")))
	uses_predator_rig = (tex_id == "predador_da_espiral" or tex_id == "abissal_predador_da_espiral")

	_rng.seed = int(abs(hash("%s_%d_%d" % [tex_id, slot_index, act_number]))) + 0x594D5
	# Distinct phase offset per slot so twin enemies (Horror da Maré A & B) never breathe in sync!
	_phase_offset = float(slot_index) * 2.17 + float(_rng.randf_range(0.0, 1.35))

	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_build_procedural_textures()
	_build_common_floor_auras()

	if uses_predator_rig:
		_build_predator_branch()
	else:
		_build_shader_enemy_branch()

	_build_action_vfx()
	_build_boss_and_act2_auras()
	_update_visuals(0.0)


func _build_procedural_textures() -> void:
	_orb_tex = GradientTexture2D.new()
	_orb_tex.width = 192
	_orb_tex.height = 96
	_orb_tex.fill = GradientTexture2D.FILL_RADIAL
	_orb_tex.fill_from = Vector2(0.5, 0.5)
	_orb_tex.fill_to = Vector2(1.0, 0.5)
	var og := Gradient.new()
	og.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	og.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.42), Color(1.0, 1.0, 1.0, 0.0)])
	_orb_tex.gradient = og

	_ring_tex = GradientTexture2D.new()
	_ring_tex.width = 256
	_ring_tex.height = 256
	_ring_tex.fill = GradientTexture2D.FILL_RADIAL
	_ring_tex.fill_from = Vector2(0.5, 0.5)
	_ring_tex.fill_to = Vector2(1.0, 0.5)
	var rg := Gradient.new()
	rg.offsets = PackedFloat32Array([0.0, 0.62, 0.80, 0.90, 1.0])
	rg.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.92),
		Color(1.0, 1.0, 1.0, 0.45),
		Color(1.0, 1.0, 1.0, 0.0)
	])
	_ring_tex.gradient = rg

	_spark_tex = GradientTexture2D.new()
	_spark_tex.width = 24
	_spark_tex.height = 24
	_spark_tex.fill = GradientTexture2D.FILL_RADIAL
	_spark_tex.fill_from = Vector2(0.5, 0.5)
	_spark_tex.fill_to = Vector2(1.0, 0.5)
	var sg := Gradient.new()
	sg.offsets = PackedFloat32Array([0.0, 0.36, 1.0])
	sg.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.66), Color(1.0, 1.0, 1.0, 0.0)])
	_spark_tex.gradient = sg


func _make_ellipse(at: Vector2, radius: Vector2, tint: Color, layer: int, parent: Node, additive: bool = false) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _orb_tex
	sp.scale = radius * 2.0 / _orb_tex.get_size()
	sp.position = at
	sp.modulate = tint
	sp.z_index = layer
	if additive:
		sp.material = _add_mat
	parent.add_child(sp)
	return sp


func _build_common_floor_auras() -> void:
	_shadow_group = Node2D.new()
	_shadow_group.name = "ContactShadow"
	_shadow_group.z_index = 1
	add_child(_shadow_group)

	# Subtle floor targeting halo (perspective-squashed ring)
	_target_halo_plane = Node2D.new()
	_target_halo_plane.name = "TargetHaloPlane"
	_target_halo_plane.position = Vector2(0.0, 6.0)
	_target_halo_plane.scale = Vector2(1.0, 0.24)
	_target_halo_plane.z_index = 2
	add_child(_target_halo_plane)

	_target_halo = Sprite2D.new()
	_target_halo.texture = _ring_tex
	_target_halo.material = _add_mat
	_target_halo.visible = false
	_target_halo_plane.add_child(_target_halo)

	# Subtle support-enemy ward aura ring on floor (Act 2 support enemies)
	_support_halo_plane = Node2D.new()
	_support_halo_plane.name = "SupportHaloPlane"
	_support_halo_plane.position = Vector2(0.0, 4.0)
	_support_halo_plane.scale = Vector2(1.0, 0.22)
	_support_halo_plane.z_index = 2
	add_child(_support_halo_plane)

	_support_halo = Sprite2D.new()
	_support_halo.texture = TEX_CIRCLE_V
	_support_halo.material = _add_mat
	_support_halo.visible = false
	_support_halo_plane.add_child(_support_halo)


func _build_predator_branch() -> void:
	var is_abissal := (tex_id == "abissal_predador_da_espiral" or act_number >= 2)
	var base_tint := Color(1.08, 0.62, 1.32) if is_abissal else Color(0.94, 0.96, 1.03)

	_predator_refl_mat.shader = REFL_SHADER
	_predator_refl_mat.set_shader_parameter("ground_uv_y", 1.0)
	_predator_refl_mat.set_shader_parameter("fade_span", 0.39)
	_predator_refl_mat.set_shader_parameter("reflection_strength", 0.42)

	# Predator's local space shifted so feet land cleanly at CampaignEnemyRig (0, 0)
	_predator_space = Node2D.new()
	_predator_space.name = "PredatorSpace"
	_predator_space.scale = Vector2.ONE * _scale_mult
	_predator_space.position = -PREDATOR_FEET_STAGE * _scale_mult
	add_child(_predator_space)

	# Contact shadows directly at Predator's real foot spots
	var shadow_rx := 340.0 * _scale_mult
	_make_ellipse(Vector2(-12.0, 2.0), Vector2(shadow_rx, 34.0 * _scale_mult), Color(0.01, 0.006, 0.025, 0.82), 0, _shadow_group, false)
	var glow_c := Color(0.86, 0.14, 1.0, 0.28) if is_abissal else Color(0.86, 0.02, 0.05, 0.16)
	_make_ellipse(Vector2(-95.0 * _scale_mult, 2.0), Vector2(215.0 * _scale_mult, 18.0 * _scale_mult), glow_c, 1, _shadow_group, true)

	var rig_json_text := FileAccess.get_file_as_string(STAGE_ROOT + "rig.json")
	var data: Variant = JSON.parse_string(rig_json_text)
	var pieces: Array = []
	if data is Dictionary and data.has("enemy"):
		pieces = data["enemy"]

	var holder := Node2D.new()
	holder.name = "enemy"
	holder.position = PREDATOR_GROUND
	holder.scale = Vector2.ONE * PREDATOR_SCALE
	holder.modulate = base_tint
	_predator_space.add_child(holder)

	var motion_pivot := Node2D.new()
	motion_pivot.name = "motion_pivot"
	motion_pivot.position = PREDATOR_FEET_LOCAL
	holder.add_child(motion_pivot)

	var rig := Node2D.new()
	rig.name = "rig"
	rig.position = -PREDATOR_FEET_LOCAL
	motion_pivot.add_child(rig)

	var bones := {}
	var rest_pos := {}
	for part in pieces:
		var joint := Node2D.new()
		joint.name = String(part["name"])
		var p := Vector2(float(part["at"][0]), float(part["at"][1]))
		joint.position = p
		bones[joint.name] = joint
		rest_pos[joint.name] = p

	for part in pieces:
		var pname := String(part["name"])
		var joint: Node2D = bones[pname]
		var parent_name := String(part["parent"])
		var parent_node: Node2D = bones.get(parent_name, rig)
		parent_node.add_child(joint)
		var sp := Sprite2D.new()
		sp.texture = load(STAGE_ROOT + String(part["file"]))
		sp.position = -Vector2(float(part["anchor"][0]), float(part["anchor"][1]))
		sp.z_index = PREDATOR_Z_ACTOR + int(part["z"])
		sp.centered = false
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		joint.add_child(sp)
		if pname.begins_with("leg_"):
			var refl := Sprite2D.new()
			refl.texture = sp.texture
			refl.centered = false
			refl.material = _predator_refl_mat
			refl.z_index = 4
			refl.texture_filter = sp.texture_filter
			_predator_space.add_child(refl)
			_predator_reflections.append({
				"owner": holder,
				"pivot": motion_pivot,
				"group": rig,
				"image": sp,
				"mirror": refl,
				"ground_local_y": float(sp.texture.get_height() - 9),
				"floor_y": 0.0
			})

	_predator_actor = {
		"root": holder,
		"pivot": motion_pivot,
		"rig": rig,
		"bones": bones,
		"rest_pos": rest_pos,
		"poses": {},
		"base_tint": base_tint,
		"action": "idle",
		"time": 0.0,
		"meta": {},
		"fx_flags": {},
		"phase": "idle",
		"dissolve": 0.0,
		"active_vfx": []
	}

	var halo_col := Color(0.92, 0.14, 1.0) if is_abissal else Color(1.0, 0.06, 0.12)
	_predator_halo = _make_ellipse(Vector2.ZERO, Vector2(88.0, 68.0), halo_col, 32, _predator_space, true)
	_predator_halo_base_scale = _predator_halo.scale

	_predator_rig = PredatorCombatRig.new()
	_predator_rig.setup(_predator_actor, _predator_space)


func _build_shader_enemy_branch() -> void:
	_profile = ENEMY_PROFILES.get(tex_id, ENEMY_PROFILES["horror_da_mare"])
	_base_scale = float(_profile["scale"]) * _scale_mult
	var bot_y: float = float(_profile["bot_y"])
	var shadow_rx: float = float(_profile["shadow_rx"]) * _scale_mult

	# Contact shadows grounded squarely beneath base
	_make_ellipse(Vector2(0.0, 4.0), Vector2(shadow_rx, 26.0 * _scale_mult), Color(0.01, 0.006, 0.025, 0.84), 0, _shadow_group, false)
	_make_ellipse(Vector2(0.0, 6.0), Vector2(shadow_rx * 0.56, 14.0 * _scale_mult), Color(0.005, 0.003, 0.016, 0.92), 0, _shadow_group, false)
	var glow_c: Color = _profile["glow"]
	_make_ellipse(Vector2(0.0, 2.0), Vector2(shadow_rx * 0.82, 16.0 * _scale_mult), Color(glow_c.r, glow_c.g, glow_c.b, 0.16), 1, _shadow_group, true)

	var tex_path := ENEMIES_ROOT + tex_id + ".png"
	var tex: Texture2D = load(tex_path)
	if tex == null:
		tex = load(ENEMIES_ROOT + "horror_da_mare.png")

	var act_tint := Color(1.0, 0.96, 1.04, 1.0)
	if act_number >= 2:
		act_tint = Color(1.04, 0.90, 1.08, 1.0) if tex_id != "sovereign_eclipse" else Color(1.06, 0.96, 1.02, 1.0)

	# Wet-floor mirror reflection sprite using the same clean black-key alpha in reflection mode!
	_refl_mat = ShaderMaterial.new()
	_refl_mat.shader = ENEMY_SHADER
	_refl_mat.set_shader_parameter("is_reflection", true)
	_refl_mat.set_shader_parameter("phase_offset", _phase_offset)
	_refl_mat.set_shader_parameter("key_low", float(_profile["key_low"]))
	_refl_mat.set_shader_parameter("key_high", float(_profile["key_high"]))
	_refl_mat.set_shader_parameter("frame_fade", 0.035)
	_refl_mat.set_shader_parameter("act_tint", act_tint)
	_refl_mat.set_shader_parameter("reflection_strength", 0.34 if tier == "boss" else 0.30)
	_refl_mat.set_shader_parameter("reflection_fade_span", 0.44)

	_refl_sp = Sprite2D.new()
	_refl_sp.name = "FloorReflection"
	_refl_sp.texture = tex
	_refl_sp.centered = false
	_refl_sp.offset = Vector2(-384.0, -bot_y)
	_refl_sp.scale = Vector2(_base_scale, -_base_scale * 0.50)
	_refl_sp.position = Vector2(0.0, 8.0)
	_refl_sp.material = _refl_mat
	_refl_sp.z_index = 3
	_refl_sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_refl_sp)

	# Main grounded pivot (squash/stretch/tilt anchored strictly at feet y = 0!)
	_motion_pivot = Node2D.new()
	_motion_pivot.name = "MotionPivot"
	_motion_pivot.z_index = 8
	add_child(_motion_pivot)

	_body_mat = ShaderMaterial.new()
	_body_mat.shader = ENEMY_SHADER
	_body_mat.set_shader_parameter("is_reflection", false)
	_body_mat.set_shader_parameter("phase_offset", _phase_offset)
	_body_mat.set_shader_parameter("key_low", float(_profile["key_low"]))
	_body_mat.set_shader_parameter("key_high", float(_profile["key_high"]))
	_body_mat.set_shader_parameter("frame_fade", 0.030)
	_body_mat.set_shader_parameter("breath_speed", float(_profile["breath_speed"]))
	_body_mat.set_shader_parameter("breath_amp", float(_profile["breath_amp"]))
	_body_mat.set_shader_parameter("sway_amp", float(_profile["sway_amp"]))
	_body_mat.set_shader_parameter("sway_freq", float(_profile["sway_freq"]))
	_body_mat.set_shader_parameter("glow_color", glow_c)
	_body_mat.set_shader_parameter("glow_strength", 0.48 if tier == "boss" else (0.38 if tier == "elite" else 0.32))
	_body_mat.set_shader_parameter("act_tint", act_tint)
	_body_mat.set_shader_parameter("rim_color", _profile["rim"])
	_body_mat.set_shader_parameter("rim_strength", 0.30 if act_number >= 2 else 0.22)
	_body_mat.set_shader_parameter("dissolve_color", Color(1.0, 0.32, 0.56, 1.0) if act_number >= 2 else Color(1.0, 0.28, 0.22, 1.0))

	_body_sp = Sprite2D.new()
	_body_sp.name = "EnemyBody"
	_body_sp.texture = tex
	_body_sp.centered = false
	_body_sp.offset = Vector2(-384.0, -bot_y)
	_body_sp.scale = Vector2.ONE * _base_scale
	_body_sp.material = _body_mat
	_body_sp.z_index = 2
	_body_sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_motion_pivot.add_child(_body_sp)


func _build_boss_and_act2_auras() -> void:
	var needs_boss_aura := (tex_id == "arauto_da_mare_zero" or tex_id == "sovereign_eclipse")
	var needs_act2_ambient := (tex_id == "abissal_predador_da_espiral" or tex_id == "arauto_da_mare_zero" or tex_id == "sovereign_eclipse" or (act_number >= 2 and tier == "elite"))

	if needs_boss_aura:
		_boss_aura_back = Node2D.new()
		_boss_aura_back.name = "BossBackAura"
		_boss_aura_back.z_index = 5
		add_child(_boss_aura_back)

		if tex_id == "sovereign_eclipse":
			# Rotating golden-crimson Eclipse Corona behind Sovereign's head/shoulders
			_boss_aura_back.position = Vector2(0.0, -415.0 * _scale_mult)
			_boss_corona_outer = Sprite2D.new()
			_boss_corona_outer.texture = TEX_CORONA
			_boss_corona_outer.material = _add_mat
			_boss_corona_outer.scale = Vector2.ONE * (0.98 * _scale_mult)
			_boss_corona_outer.modulate = Color(1.0, 0.72, 0.28, 0.62)
			_boss_aura_back.add_child(_boss_corona_outer)

			_boss_corona_inner = Sprite2D.new()
			_boss_corona_inner.texture = TEX_ECLIPSE_SIGIL
			_boss_corona_inner.material = _add_mat
			_boss_corona_inner.scale = Vector2.ONE * (0.48 * _scale_mult)
			_boss_corona_inner.modulate = Color(1.0, 0.28, 0.34, 0.44)
			_boss_aura_back.add_child(_boss_corona_inner)

			_eclipse_draw = Node2D.new()
			_eclipse_draw.name = "SovereignEclipseMarkVfx"
			_eclipse_draw.z_index = 26
			_eclipse_draw.material = _add_mat
			_eclipse_draw.draw.connect(_draw_eclipse_mark)
			add_child(_eclipse_draw)
		else:
			# Arauto da Maré Zero — cold cyan-violet abyssal tide halo behind torso
			_boss_aura_back.position = Vector2(0.0, -345.0 * _scale_mult)
			_boss_corona_outer = Sprite2D.new()
			_boss_corona_outer.texture = TEX_CIRCLE_V
			_boss_corona_outer.material = _add_mat
			_boss_corona_outer.scale = Vector2.ONE * (1.28 * _scale_mult)
			_boss_corona_outer.modulate = Color(0.42, 0.76, 1.0, 0.42)
			_boss_aura_back.add_child(_boss_corona_outer)

			_boss_corona_inner = Sprite2D.new()
			_boss_corona_inner.texture = TEX_CIRCLE_C
			_boss_corona_inner.material = _add_mat
			_boss_corona_inner.scale = Vector2.ONE * (0.86 * _scale_mult)
			_boss_corona_inner.modulate = Color(0.76, 0.28, 0.96, 0.36)
			_boss_aura_back.add_child(_boss_corona_inner)

	if needs_act2_ambient:
		var col_a := Color(1.0, 0.76, 0.32, 0.85)
		var col_b := Color(0.95, 0.20, 0.36, 0.0)
		if tex_id == "arauto_da_mare_zero":
			col_a = Color(0.44, 0.88, 1.0, 0.82)
			col_b = Color(0.58, 0.22, 0.96, 0.0)
		elif tex_id == "abissal_predador_da_espiral" or act_number >= 2:
			if tex_id != "sovereign_eclipse":
				col_a = Color(0.84, 0.28, 1.0, 0.80)
				col_b = Color(1.0, 0.16, 0.46, 0.0)
		_p_ambient = _make_particles(18 if tier == "boss" else 12, 1.65, false, 14, Vector2(0.0, -1.0), 34.0, 28.0, 74.0, Vector2(0.0, -26.0), 0.32, 0.85, col_a, col_b, true)
		_p_ambient.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		_p_ambient.emission_rect_extents = Vector2(140.0 * _scale_mult, 180.0 * _scale_mult)
		_p_ambient.position = Vector2(0.0, -240.0 * _scale_mult)
		_p_ambient.preprocess = 0.8
		_p_ambient.visible = true
		_p_ambient.emitting = true


func _build_action_vfx() -> void:
	_action_ring = Sprite2D.new()
	_action_ring.texture = _ring_tex
	_action_ring.material = _add_mat
	_action_ring.z_index = 24
	_action_ring.visible = false
	add_child(_action_ring)

	_ward_sigil = Sprite2D.new()
	_ward_sigil.texture = TEX_CIRCLE_V
	_ward_sigil.material = _add_mat
	_ward_sigil.z_index = 22
	_ward_sigil.visible = false
	add_child(_ward_sigil)

	_vfx_draw = Node2D.new()
	_vfx_draw.name = "EnemyActionDraw"
	_vfx_draw.z_index = 25
	_vfx_draw.material = _add_mat
	_vfx_draw.draw.connect(_draw_action_fx)
	add_child(_vfx_draw)

	_p_hit_sparks = _make_particles(26, 0.48, true, 26, Vector2(0.85, -0.45), 55.0, 150.0, 360.0, Vector2(0.0, 260.0), 0.45, 1.15, Color(1.0, 0.92, 0.86, 1.0), Color(0.92, 0.20, 0.48, 0.0), true)
	_p_death_embers = _make_particles(36, 1.10, true, 26, Vector2(0.0, -1.0), 48.0, 55.0, 165.0, Vector2(0.0, -68.0), 0.48, 1.35, Color(1.0, 0.34, 0.48, 0.96), Color(0.54, 0.16, 0.88, 0.0), true)
	_p_death_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_p_death_embers.emission_rect_extents = Vector2(130.0 * _scale_mult, 160.0 * _scale_mult)

	_p_broken_sparks = _make_particles(10, 0.58, true, 25, Vector2(0.0, -1.0), 80.0, 42.0, 120.0, Vector2(0.0, 50.0), 0.40, 0.95, Color(1.0, 0.84, 0.36, 0.94), Color(0.68, 0.24, 1.0, 0.0), true)
	_p_broken_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_p_broken_sparks.emission_sphere_radius = 52.0


func _make_particles(
	amount: int,
	lifetime: float,
	one_shot: bool,
	layer: int,
	dir: Vector2,
	spread: float,
	vel_min: float,
	vel_max: float,
	grav: Vector2,
	scale_min: float,
	scale_max: float,
	col_a: Color,
	col_b: Color,
	additive: bool
) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = _spark_tex
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = one_shot
	p.explosiveness = 0.82 if one_shot else 0.12
	p.emitting = false
	p.visible = false
	p.z_index = layer
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.gravity = grav
	p.damping_min = 45.0
	p.damping_max = 95.0
	p.scale_amount_min = scale_min
	p.scale_amount_max = scale_max
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([col_a, col_a.lerp(col_b, 0.35), col_b])
	p.color_ramp = grad
	if additive:
		p.material = _add_mat
	add_child(p)
	_all_particles.append(p)
	return p


func _fire_particles(p: CPUParticles2D, pos: Vector2, tint: Color, amount_override: int = -1) -> void:
	if not is_instance_valid(p):
		return
	var reduced := _is_reduced_motion()
	p.visible = true
	p.position = pos
	p.modulate = Color(tint.r, tint.g, tint.b, tint.a * (0.55 if reduced else 1.0))
	if amount_override > 0:
		p.amount = maxi(4, int(round(float(amount_override) * (0.50 if reduced else 1.0))))
	p.emitting = false
	p.restart()
	p.emitting = true


# ==============================================================================
# PUBLIC API
# ==============================================================================

func set_speed_scale(spd: float) -> void:
	_speed_scale = clampf(spd, 0.5, 3.0)


func set_hit_stop(duration: float) -> void:
	if duration <= 0.0:
		_hit_stop_remaining = 0.0
		return
	_hit_stop_remaining = maxf(_hit_stop_remaining, clampf(duration, 0.0, 0.16))


func set_broken(is_broken: bool) -> void:
	_broken = is_broken
	if uses_predator_rig and _predator_rig != null:
		_predator_rig.set_broken(is_broken)


func set_targeted(is_targeted: bool) -> void:
	_targeted = is_targeted


func set_windup(is_windup: bool) -> void:
	_windup = is_windup


func set_support_aura(is_support: bool) -> void:
	_support_aura = is_support


func set_eclipse_mark(active: bool, target_stage_pos: Vector2 = Vector2.ZERO) -> void:
	_eclipse_mark_active = active and not _dead
	if target_stage_pos != Vector2.ZERO:
		_eclipse_mark_target_stage = target_stage_pos


func is_dead() -> bool:
	return _dead


func get_ground_anchor() -> Vector2:
	return position


func get_impact_anchor() -> Vector2:
	if uses_predator_rig:
		if is_instance_valid(_predator_space) and _predator_actor.has("bones"):
			var bones: Dictionary = _predator_actor["bones"]
			if bones.has("eye_spiral"):
				var eye_n: Node2D = bones["eye_spiral"] as Node2D
				if is_instance_valid(eye_n) and eye_n.is_inside_tree() and get_parent() is Node2D:
					return (get_parent() as Node2D).to_local(eye_n.global_position)
		return position + Vector2(-95.0 * _scale_mult, -238.0 * _scale_mult)
	var iy: float = float(_profile.get("impact_y", -250.0)) * _scale_mult
	return position + Vector2(0.0, iy)


func act(action: String, meta: Dictionary = {}) -> void:
	var key := action.strip_edges().to_lower()
	if _dead and key != "idle":
		return
	if key == "death":
		_dead = true
		_targeted = false
		_windup = false
		_eclipse_mark_active = false
	elif key == "idle":
		_dead = false
		_dissolve_val = 0.0
		_flash_val = 0.0
		_fx_flags.clear()
		if uses_predator_rig and _predator_rig != null:
			_predator_rig.reset(_predator_actor)

	_action = key
	_action_time = 0.0
	_action_meta = meta.duplicate()
	_fx_flags.clear()

	if uses_predator_rig:
		var mapped := key
		if key in ["multi", "stress", "eclipse"]:
			mapped = "attack"
		elif key in ["defend", "defend_buff"]:
			mapped = "idle"
		_predator_actor["action"] = mapped
		_predator_actor["time"] = 0.0
		_predator_actor["meta"] = meta.duplicate()
		_predator_actor["fx_flags"] = {}
	else:
		if key == "hit" or key == "hit_heavy":
			_flash_col = _resolve_source_color(String(meta.get("source", "")), bool(meta.get("broke", false)))
			_flash_val = 0.85 if key == "hit_heavy" else 0.62

	_update_visuals(0.0)


func get_debug_state() -> Dictionary:
	var emitting := 0
	for p in _all_particles:
		if is_instance_valid(p) and p.emitting:
			emitting += 1
	var out := {
		"tex_id": tex_id,
		"name": enemy_name,
		"tier": tier,
		"act": act_number,
		"slot_index": slot_index,
		"uses_predator_rig": uses_predator_rig,
		"action": _action,
		"action_time": _action_time,
		"broken": _broken,
		"targeted": _targeted,
		"windup": _windup,
		"support_aura": _support_aura,
		"eclipse_mark_active": _eclipse_mark_active,
		"dead": _dead,
		"dissolve": _dissolve_val,
		"impact_anchor": get_impact_anchor(),
		"active_particles": emitting
	}
	if uses_predator_rig and _predator_rig != null:
		out["predator"] = _predator_rig.get_debug_state()
	return out


# ==============================================================================
# PER-FRAME UPDATE
# ==============================================================================

func _process(delta: float) -> void:
	var dt := clampf(delta, 0.0, 0.05)
	_update_visuals(dt)


func _action_duration(act_key: String) -> float:
	match act_key:
		"idle", "death":
			return -1.0
		"attack":
			return 1.05 if uses_predator_rig else 0.92
		"multi":
			return 1.08
		"stress":
			return 0.98
		"eclipse":
			return 1.12
		"defend":
			return 0.85
		"defend_buff":
			return 0.95
		"hit":
			return 0.54 if uses_predator_rig else 0.48
		"hit_heavy":
			return 0.70 if uses_predator_rig else 0.66
	return 0.90


func _update_visuals(delta: float) -> void:
	var reduced := _is_reduced_motion()
	var motion_s := 0.30 if reduced else 1.0

	var eff_dt := delta * _speed_scale
	if _hit_stop_remaining > 0.0 and delta > 0.0:
		_hit_stop_remaining = maxf(0.0, _hit_stop_remaining - delta)
		eff_dt = 0.0

	_clock += eff_dt
	_action_time += eff_dt

	var dur := _action_duration(_action)
	if dur > 0.0 and _action_time >= dur:
		_action = "idle"
		_action_time = 0.0
		_action_meta = {}
		_fx_flags.clear()
		if uses_predator_rig:
			_predator_actor["action"] = "idle"
			_predator_actor["time"] = 0.0
			_predator_actor["meta"] = {}
			_predator_actor["fx_flags"] = {}

	# Smoothly blend continuous states
	var b_target := 1.0 if (_broken and not _dead) else 0.0
	var w_target := 1.0 if (_windup and not _dead and not _broken) else 0.0
	if delta > 0.0:
		_broken_blend = lerpf(_broken_blend, b_target, 1.0 - exp(-10.0 * delta))
		_windup_blend = lerpf(_windup_blend, w_target, 1.0 - exp(-9.0 * delta))
	else:
		_broken_blend = b_target
		_windup_blend = w_target

	# Floor targeting & support halos
	_update_floor_halos(reduced, motion_s)

	# Boss coronas & Act 2 ambient embers
	_update_boss_auras(reduced, motion_s)

	if uses_predator_rig:
		_update_predator_branch(eff_dt, reduced, motion_s)
	else:
		_update_shader_enemy_branch(eff_dt, reduced, motion_s)

	_update_action_overlays(reduced)


func _update_floor_halos(reduced: bool, motion_s: float) -> void:
	var halo_r := (340.0 if uses_predator_rig else float(_profile.get("shadow_rx", 150.0)) * 2.15) * _scale_mult
	if _targeted and not _dead:
		_target_halo.visible = true
		var pulse := 1.0 if reduced else (0.94 + 0.06 * sin(_clock * 4.4))
		_target_halo.scale = Vector2.ONE * (halo_r / 256.0) * pulse
		_target_halo.modulate = Color(1.0, 0.72, 0.34, 0.44 if _windup else 0.34)
	else:
		_target_halo.visible = false

	if _support_aura and not _dead:
		_support_halo.visible = true
		var sp_pulse := 1.0 if reduced else (0.92 + 0.08 * sin(_clock * 3.1 + _phase_offset))
		_support_halo.scale = Vector2.ONE * (halo_r * 0.92 / maxf(float(TEX_CIRCLE_V.get_width()), 1.0)) * sp_pulse
		_support_halo.rotation = 0.0 if reduced else _clock * 0.55
		_support_halo.modulate = Color(0.42, 0.88, 1.0, 0.46)
	else:
		_support_halo.visible = false


func _update_boss_auras(reduced: bool, motion_s: float) -> void:
	if is_instance_valid(_boss_aura_back):
		var aura_alpha := 1.0 - _dissolve_val
		_boss_aura_back.visible = aura_alpha > 0.02
		_boss_aura_back.modulate.a = aura_alpha
		if is_instance_valid(_boss_corona_outer):
			_boss_corona_outer.rotation = 0.0 if reduced else _clock * (0.28 if tex_id == "sovereign_eclipse" else -0.22)
			var sc := (0.98 if tex_id == "sovereign_eclipse" else 1.28) * _scale_mult
			var boost := 1.0 + 0.12 * _windup_blend + (0.04 * sin(_clock * 2.6) * motion_s)
			if _action == "eclipse":
				boost += 0.28 * _pulse(_action_time, 0.05, 0.45, 1.05)
			_boss_corona_outer.scale = Vector2.ONE * sc * boost
		if is_instance_valid(_boss_corona_inner):
			_boss_corona_inner.rotation = 0.0 if reduced else -_clock * 0.46
	if is_instance_valid(_p_ambient):
		_p_ambient.emitting = not _dead and _dissolve_val < 0.35
		_p_ambient.speed_scale = 0.35 if reduced else 1.0
	if is_instance_valid(_eclipse_draw):
		_eclipse_draw.visible = _eclipse_mark_active and not _dead
		if _eclipse_draw.visible:
			_eclipse_draw.queue_redraw()


func _update_predator_branch(eff_dt: float, reduced: bool, motion_s: float) -> void:
	if _predator_rig == null:
		return
	_predator_refl_mat.set_shader_parameter("ripple_speed", 0.0 if reduced else 1.35)
	_predator_refl_mat.set_shader_parameter("ripple_amp", 0.0035 if reduced else 0.0085)

	_predator_actor["time"] = _action_time
	var res: Dictionary = _predator_rig.update_predator(_predator_actor, eff_dt, _clock + _phase_offset, motion_s, reduced)
	_dissolve_val = float(_predator_actor.get("dissolve", 0.0))

	if is_instance_valid(_predator_halo):
		_predator_halo.position = res.get("halo_pos", Vector2.ZERO)
		_predator_halo.modulate.a = clampf(float(res.get("halo_alpha", 0.0)), 0.0, 1.0)
		var hs: Vector2 = res.get("halo_scale", Vector2.ONE)
		_predator_halo.scale = _predator_halo_base_scale * hs
		_predator_halo.visible = _predator_halo.modulate.a > 0.005

	var holder: Node2D = _predator_actor["root"] as Node2D
	if is_instance_valid(holder):
		_shadow_group.position.x = (holder.position.x - PREDATOR_GROUND.x) * _scale_mult
		_shadow_group.modulate.a = holder.modulate.a

	_sync_predator_reflections()


func _sync_predator_reflections() -> void:
	for item in _predator_reflections:
		var src: Sprite2D = item["image"]
		var mirror: Sprite2D = item["mirror"]
		var owner: Node2D = item["owner"]
		var group: CanvasItem = item["group"]
		var alpha: float = owner.modulate.a * group.modulate.a
		var show_m := src.is_visible_in_tree() and alpha > 0.015
		mirror.visible = show_m
		if not show_m:
			continue
		var tex_size: Vector2 = src.texture.get_size()
		var ground_local_y: float = float(item["ground_local_y"])
		var bc_local := Vector2(tex_size.x * 0.5, ground_local_y)
		var src_bc := _predator_space.to_local(src.to_global(bc_local))
		if not _predator_refl_init:
			item["floor_y"] = src_bc.y
		var pivot: Node2D = item["pivot"]
		var sc: Vector2 = owner.scale * pivot.scale
		var src_rot: float = src.global_rotation - _predator_space.global_rotation
		var floor_y: float = float(item["floor_y"])
		var lift := maxf(0.0, floor_y - src_bc.y)
		var lift_fade := clampf(1.0 - lift / 145.0, 0.14, 1.0)
		var mirror_bc := Vector2(src_bc.x, src_bc.y + lift * 1.18)
		mirror.modulate = Color(1.0, 1.0, 1.0, alpha * lift_fade)
		mirror.scale = Vector2(sc.x, -0.59 * sc.y)
		mirror.rotation = -src_rot
		var offset_vec := Vector2(bc_local.x * mirror.scale.x, bc_local.y * mirror.scale.y).rotated(mirror.rotation)
		mirror.position = mirror_bc - offset_vec
	if not _predator_refl_init:
		_predator_refl_init = true


func _update_shader_enemy_branch(eff_dt: float, reduced: bool, motion_s: float) -> void:
	if not is_instance_valid(_motion_pivot) or _body_mat == null:
		return

	var off := Vector2.ZERO
	var sc := Vector2.ONE
	var rot_deg := 0.0
	var alpha := 1.0
	var t := _action_time

	# Base living hover/breathing subtle motion
	var idle_w := (_clock + _phase_offset) * float(_profile.get("breath_speed", 1.8))
	var breath := sin(idle_w)
	sc = Vector2(1.0 + 0.012 * breath * motion_s, 1.0 - 0.010 * breath * motion_s)
	rot_deg = 0.65 * sin(idle_w * 0.65) * motion_s

	# Broken stagger slump
	if _broken_blend > 0.005 and not _dead:
		var pant := sin(_clock * 6.5 + _phase_offset)
		off.y += (16.0 + 3.0 * pant * motion_s) * _broken_blend
		rot_deg += (-4.8 + 0.9 * pant * motion_s) * _broken_blend
		sc.x += 0.045 * _broken_blend
		sc.y -= 0.068 * _broken_blend
		if eff_dt > 0.0 and _action == "idle":
			_broken_spark_cd -= eff_dt
			if _broken_spark_cd <= 0.0:
				_broken_spark_cd = 0.70 if reduced else 0.38
				var imp_local := Vector2(0.0, float(_profile.get("impact_y", -250.0)) * _scale_mult)
				_fire_particles(_p_broken_sparks, imp_local, Color.WHITE, 9)

	# Windup tense coil when action_cd == 1
	if _windup_blend > 0.005 and _action == "idle":
		var wp := 0.5 + 0.5 * sin(_clock * 5.2 + _phase_offset)
		off.x += 10.0 * _windup_blend
		off.y += 6.0 * _windup_blend
		rot_deg -= 2.2 * _windup_blend
		sc.x += 0.025 * _windup_blend * (0.7 + 0.3 * wp)
		sc.y -= 0.032 * _windup_blend * (0.7 + 0.3 * wp)

	# Action choreography
	match _action:
		"attack":
			var lunge_dist := -210.0 if tier == "boss" else (-185.0 if tier == "elite" else -165.0)
			if t < 0.24:
				var u := _ease_out_cubic(t / 0.24)
				off.x += 44.0 * u
				sc = Vector2(1.0 + 0.055 * u * motion_s, 1.0 - 0.065 * u * motion_s)
				rot_deg += 5.5 * u * motion_s
			elif t < 0.48:
				var u := _ease_in_out_cubic((t - 0.24) / 0.24)
				off.x += lerpf(44.0, lunge_dist, u)
				off.y -= 18.0 * sin(u * PI) * motion_s
				sc = Vector2(1.0 - 0.05 * sin(u * PI) * motion_s, 1.0 + 0.06 * sin(u * PI) * motion_s)
				rot_deg += lerpf(5.5, -8.5, u) * motion_s
			else:
				var u := _ease_in_out_cubic(clampf((t - 0.48) / 0.44, 0.0, 1.0))
				off.x += lerpf(lunge_dist, 0.0, u)
				rot_deg += lerpf(-8.5, 0.0, u) * motion_s
		"multi":
			# Staccato 3-pulse slashing assault
			var strike_env := smoothstep(0.0, 0.14, t) * (1.0 - smoothstep(0.76, 1.08, t))
			var count := maxi(1,int(_action_meta.get("count",3)))
			var jab := 0.0
			for n in range(count):
				var beat := 0.26+0.44*n/maxi(1,count-1)
				jab = maxf(jab,_pulse(t,beat-0.11,beat,beat+0.11))
			off.x += (-125.0 * strike_env - 70.0 * jab * strike_env)
			off.y -= 12.0 * jab * strike_env * motion_s
			rot_deg += (-5.5 * strike_env - 4.0 * jab * strike_env) * motion_s
			sc = Vector2(1.0 + 0.04 * jab * motion_s, 1.0 - 0.03 * jab * motion_s)
		"stress", "eclipse":
			# Ominous levitation + dread pulse radiating toward squad
			var surge := _pulse(t, 0.0, 0.42, 0.96 if _action == "stress" else 1.10)
			off.y -= (28.0 if _action == "eclipse" else 20.0) * surge * motion_s
			off.x -= 28.0 * surge
			sc = Vector2(1.0 + 0.045 * surge * motion_s, 1.0 + 0.055 * surge * motion_s)
			rot_deg += -3.0 * surge * motion_s
		"defend", "defend_buff":
			var brace := _pulse(t, 0.0, 0.30, 0.85 if _action == "defend" else 0.95)
			off.x += 18.0 * brace
			off.y += 10.0 * brace
			sc = Vector2(1.0 + 0.065 * brace * motion_s, 1.0 - 0.055 * brace * motion_s)
			rot_deg += 2.5 * brace * motion_s
		"hit", "hit_heavy":
			var is_heavy := (_action == "hit_heavy")
			var d := 0.66 if is_heavy else 0.48
			var rec := _damped_recoil(t, d)
			var kb := 78.0 if is_heavy else 46.0
			off.x += kb * rec
			off.y -= (14.0 if is_heavy else 6.0) * _pulse(t, 0.0, 0.08, 0.32) * motion_s
			rot_deg += (10.5 if is_heavy else 6.0) * rec * motion_s
			sc = Vector2(1.0 - (0.065 if is_heavy else 0.04) * rec * motion_s, 1.0 + (0.065 if is_heavy else 0.04) * rec * motion_s)
			_flash_val = (0.85 if is_heavy else 0.60) * (1.0 - smoothstep(0.0, 0.24 if is_heavy else 0.16, t)) * (0.45 if reduced else 1.0)
			if not _fx_flags.has("hit_sparks"):
				_fx_flags["hit_sparks"] = true
				var imp_local := Vector2(off.x, float(_profile.get("impact_y", -250.0)) * _scale_mult)
				_fire_particles(_p_hit_sparks, imp_local, _flash_col, 26 if is_heavy else 16)
		"death":
			var recoil_d := _pulse(t, 0.0, 0.16, 0.44)
			var collapse := smoothstep(0.18, 0.90, t)
			_dissolve_val = smoothstep(0.26, 1.12, t)
			off.x += 48.0 * recoil_d + 22.0 * collapse
			off.y += 38.0 * collapse
			rot_deg += (9.0 * recoil_d + 11.5 * collapse) * motion_s
			sc = Vector2(1.0 + 0.08 * collapse, 1.0 - 0.14 * collapse)
			alpha = 1.0 - smoothstep(0.82, 1.14, t)
			_flash_val = 0.55 * (1.0 - smoothstep(0.0, 0.22, t)) * (0.45 if reduced else 1.0)
			if t >= 0.06 and not _fx_flags.has("death_embers"):
				_fx_flags["death_embers"] = true
				var c_local := Vector2(0.0, float(_profile.get("impact_y", -250.0)) * _scale_mult)
				var dc := Color(1.0, 0.34, 0.58) if act_number >= 2 else Color(1.0, 0.30, 0.24)
				_fire_particles(_p_death_embers, c_local, dc, 36)

	if _action != "hit" and _action != "hit_heavy" and _action != "death":
		_flash_val = move_toward(_flash_val, 0.0, eff_dt * 5.0)

	_motion_pivot.position = off
	_motion_pivot.scale = sc
	_motion_pivot.rotation_degrees = rot_deg
	_motion_pivot.modulate.a = clampf(alpha, 0.0, 1.0)

	if is_instance_valid(_refl_sp):
		_refl_sp.position = Vector2(off.x, 8.0 + maxf(0.0, -off.y) * 0.45)
		_refl_sp.scale = Vector2(_base_scale * sc.x, -_base_scale * 0.50 * sc.y)
		_refl_sp.rotation_degrees = -rot_deg * 0.45
		_refl_sp.modulate.a = clampf(alpha * (1.0 - _dissolve_val), 0.0, 1.0)

	_shadow_group.position.x = off.x
	_shadow_group.modulate.a = clampf(alpha * (1.0 - _dissolve_val), 0.0, 1.0)

	if is_instance_valid(_boss_aura_back):
		_boss_aura_back.position.x = off.x

	# Push shader uniforms
	var base_rim_col: Color = _profile.get("rim", Color(0.62, 0.72, 1.0))
	var rim_col := base_rim_col
	var rim_str := 0.30 if act_number >= 2 else 0.22
	if _windup_blend > 0.05:
		rim_col = rim_col.lerp(Color(1.0, 0.30, 0.24), _windup_blend * 0.85)
		rim_str += 0.42 * _windup_blend
	elif _targeted and not _dead:
		rim_col = rim_col.lerp(Color(1.0, 0.78, 0.40), 0.45)
		rim_str += 0.18
	elif _support_aura and not _dead:
		rim_col = rim_col.lerp(Color(0.36, 0.90, 1.0), 0.55)
		rim_str += 0.22

	_body_mat.set_shader_parameter("flow_time", _clock)
	_body_mat.set_shader_parameter("motion_scale", 0.20 if reduced else 1.0)
	_body_mat.set_shader_parameter("windup_amount", _windup_blend)
	_body_mat.set_shader_parameter("broken_amount", _broken_blend)
	_body_mat.set_shader_parameter("flash_color", _flash_col)
	_body_mat.set_shader_parameter("flash_amount", _flash_val*0.52)
	_body_mat.set_shader_parameter("dissolve_amount", _dissolve_val)
	_body_mat.set_shader_parameter("rim_color", rim_col)
	_body_mat.set_shader_parameter("rim_strength", rim_str)

	if _refl_mat != null:
		_refl_mat.set_shader_parameter("flow_time", _clock)
		_refl_mat.set_shader_parameter("motion_scale", 0.0 if reduced else 1.0)
		_refl_mat.set_shader_parameter("dissolve_amount", _dissolve_val)


func _update_action_overlays(reduced: bool) -> void:
	_action_ring.visible = false
	_ward_sigil.visible = false
	var rm := 0.55 if reduced else 1.0
	var imp_local := Vector2(0.0, (-240.0 if uses_predator_rig else float(_profile.get("impact_y", -250.0))) * _scale_mult)

	if _action == "defend" or _action == "defend_buff":
		var u := clampf(_action_time / 0.85, 0.0, 1.0)
		var wa := sin(u * PI) * 0.78 * rm
		_ward_sigil.visible = wa > 0.01
		_ward_sigil.position = imp_local + Vector2(-46.0 * _scale_mult, 12.0)
		_ward_sigil.rotation = 0.0 if reduced else _action_time * 1.4
		_ward_sigil.scale = Vector2(0.58, 0.92) * _scale_mult * lerpf(0.75, 1.15, _ease_out_cubic(u))
		_ward_sigil.modulate = Color(0.52, 0.90, 1.0, wa) if _action == "defend" else Color(1.0, 0.76, 0.36, wa)
	elif _action == "stress" or _action == "eclipse":
		var u := clampf((_action_time - 0.14) / 0.68, 0.0, 1.0)
		if _action_time >= 0.14 and u < 1.0:
			_action_ring.visible = true
			_action_ring.position = imp_local
			var sz := lerpf(60.0, 440.0, _ease_out_cubic(u))
			_action_ring.scale = Vector2.ONE * (sz / 256.0)
			var col := Color(1.0, 0.66, 0.24) if _action == "eclipse" else Color(0.84, 0.22, 1.0)
			_action_ring.modulate = Color(col.r, col.g, col.b, (1.0 - u) * 0.78 * rm)
	elif _action == "hit_heavy" and not uses_predator_rig:
		var u := clampf(_action_time / 0.38, 0.0, 1.0)
		if u < 1.0:
			_action_ring.visible = true
			_action_ring.position = imp_local
			var sz := lerpf(55.0, 340.0, _ease_out_cubic(u))
			_action_ring.scale = Vector2.ONE * (sz / 256.0)
			_action_ring.modulate = Color(_flash_col.r, _flash_col.g, _flash_col.b, (1.0 - u) * 0.76 * rm)

	_vfx_draw.queue_redraw()


func _draw_action_fx() -> void:
	if uses_predator_rig or _dead:
		return
	var rm := 0.55 if _is_reduced_motion() else 1.0
	var imp_local := Vector2(0.0, float(_profile.get("impact_y", -250.0)) * _scale_mult)

	if _action == "attack" and _action_time >= 0.32 and _action_time <= 0.60:
		var u := clampf((_action_time - 0.32) / 0.28, 0.0, 1.0)
		var a := sin(u * PI) * rm
		var c := imp_local + Vector2(-175.0 * _scale_mult, 12.0)
		var col: Color = _profile.get("glow", Color(1.0, 0.24, 0.26))
		_vfx_draw.draw_arc(c, 125.0 * _scale_mult, 1.75, 4.15, 24, Color(col.r, col.g, col.b, a * 0.65), 18.0 * (1.0 - u * 0.5), true)
		_vfx_draw.draw_arc(c, 120.0 * _scale_mult, 1.85, 4.05, 24, Color(1.0, 0.92, 0.90, a * 0.90), 4.5 * (1.0 - u * 0.5), true)
	elif _action == "multi" and _action_time >= 0.16 and _action_time <= 0.86:
		var col: Color = _profile.get("glow", Color(1.0, 0.24, 0.32))
		var count := maxi(1,int(_action_meta.get("count",3)))
		for k in range(count):
			var st := 0.14 + float(k)*0.44/maxi(1,count-1)
			var lu := clampf((_action_time - st) / 0.24, 0.0, 1.0)
			if _action_time >= st and lu < 1.0:
				var a := sin(lu * PI) * rm
				var c := imp_local + Vector2(-160.0 * _scale_mult, float(k - 1) * 48.0)
				var p0 := c + Vector2(65.0, -75.0 if k % 2 == 0 else 75.0)
				var p1 := c + Vector2(-95.0, 75.0 if k % 2 == 0 else -75.0)
				_vfx_draw.draw_line(p0, p0.lerp(p1, _ease_out_cubic(minf(lu * 2.0, 1.0))), Color(col.r, col.g, col.b, a * 0.70), 14.0, true)
				_vfx_draw.draw_line(p0, p0.lerp(p1, _ease_out_cubic(minf(lu * 2.0, 1.0))), Color(1.0, 0.94, 0.92, a * 0.92), 3.2, true)
	elif _action == "eclipse" and _action_time >= 0.22 and _action_time <= 0.98:
		var u := clampf((_action_time - 0.22) / 0.76, 0.0, 1.0)
		var a := sin(u * PI) * rm
		var local_target: Vector2 = Vector2(_action_meta.get("target_pos",_eclipse_mark_target_stage)) - position
		var start_p := Vector2(0.0, -400.0 * _scale_mult)
		_vfx_draw.draw_line(start_p, local_target, Color(1.0, 0.32, 0.24, a * 0.52), 20.0, true)
		_vfx_draw.draw_line(start_p, local_target, Color(1.0, 0.88, 0.48, a * 0.92), 5.0, true)
		_vfx_draw.draw_arc(local_target, lerpf(32.0, 118.0, _ease_out_cubic(u)), 0.0, TAU, 36, Color(1.0, 0.74, 0.32, a * 0.85), 4.0, true)


func _draw_eclipse_mark() -> void:
	if not _eclipse_mark_active or _dead:
		return
	var reduced := _is_reduced_motion()
	var pulse := 0.85 if reduced else (0.72 + 0.28 * sin(_clock * 4.2))
	var crown := Vector2(0.0, -415.0 * _scale_mult)
	var target_local := _eclipse_mark_target_stage - position

	# Subtle pulsing crimson-gold Eclipse Mark tether + halo cleanly crowning ABOVE the condemned hero
	var r := 42.0 + (0.0 if reduced else 3.5 * sin(_clock * 3.8))
	var mark_pos := target_local + Vector2(0.0, -215.0)
	_eclipse_draw.draw_line(crown, mark_pos, Color(1.0, 0.30, 0.22, 0.13 * pulse), 5.0, true)
	_eclipse_draw.draw_line(crown, mark_pos, Color(1.0, 0.82, 0.38, 0.26 * pulse), 1.5, true)
	_eclipse_draw.draw_arc(mark_pos, r, 0.0, TAU, 36, Color(1.0, 0.24, 0.22, 0.48 * pulse), 4.5, true)
	_eclipse_draw.draw_arc(mark_pos, r * 0.76, 0.0, TAU, 32, Color(1.0, 0.84, 0.42, 0.78 * pulse), 2.0, true)
	# Eclipse crescent accent inside the hovering mark
	_eclipse_draw.draw_arc(mark_pos + Vector2(-4.0, 0.0), r * 0.44, -0.9, 0.9, 16, Color(1.0, 0.90, 0.56, 0.85 * pulse), 3.0, true)


func _resolve_source_color(source: String, broke: bool) -> Color:
	if broke:
		return Color(1.0, 0.82, 0.30)
	match source.to_lower():
		"sera", "requiem":
			return Color(0.84, 0.28, 1.0)
		"vex":
			return Color(1.0, 0.28, 0.78)
		"rinne":
			return Color(0.48, 0.92, 1.0)
		_:
			return Color(1.0, 0.30, 0.24)


func _is_reduced_motion() -> bool:
	var tree := get_tree()
	if tree == null or tree.root == null:
		return false
	var gs := tree.root.get_node_or_null("/root/GameState")
	return gs != null and bool(gs.get("reduced_motion"))


func _damped_recoil(t: float, dur: float) -> float:
	var u := clampf(t / maxf(dur, 0.01), 0.0, 1.0)
	var onset := 0.75 + 0.25 * smoothstep(0.0, 0.12, u)
	var decay := exp(-4.8 * u) * cos(u * PI * 1.45)
	return clampf(onset * decay * (1.0 - smoothstep(0.82, 1.0, u)), -0.22, 1.0)


func _pulse(t: float, a: float, b: float, c: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(b, c, t))


func _ease_out_cubic(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)


func _ease_in_out_cubic(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 4.0 * c * c * c if c < 0.5 else 1.0 - pow(-2.0 * c + 2.0, 3.0) * 0.5
