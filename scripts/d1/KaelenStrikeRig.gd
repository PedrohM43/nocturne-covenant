extends RefCounted
## Na campanha, o rig de 28 peças segue a empunhadura de duas mãos
## nos dois golpes. As cenas antigas conservam o modo híbrido.

const HeavyStrike := preload("res://scripts/d1/KaelenOverhead.gd")
const STAGE_SCALE := 0.327844
const INV_STAGE_SCALE := 1.0 / STAGE_SCALE
const DEFAULT_GROUND := Vector2(653.0, 277.0)
const ACTION_DURATION := 1.04
const IMPACT_TIME := 0.48

# Post-surgery audited rest rig geometry (1024x1536 rig space, from joint_limits_kaelen_v2.json)
const QUADRIL_REST := Vector2(530.0, 665.0)

# Screen-LEFT REAR push-off leg (z=10..12, foreground sole y=1466.0)
const DIR_HIP_OFFSET := Vector2(-82.0, 190.0)
const DIR_L1 := 179.078
const DIR_L2 := 321.636
const DIR_TH1_REST_DEG := 102.251
const DIR_TH2_REST_DEG := 101.659
const DIR_SOLE_REST := Vector2(325.93, 1466.0)
const DIR_ANKLE_TO_SOLE := Vector2(-19.07, 121.0)
const DIR_ANKLE_TO_TOE := Vector2(18.0, 114.0)

# Screen-RIGHT FRONT leading lunge leg (z=7..9, background sole y=1403.0)
const ESQ_HIP_OFFSET := Vector2(58.0, 180.0)
const ESQ_L1 := 177.553
const ESQ_L2 := 303.209
const ESQ_TH1_REST_DEG := 80.272
const ESQ_TH2_REST_DEG := 81.656
const ESQ_SOLE_REST := Vector2(730.12, 1403.0)
const ESQ_ANKLE_TO_SOLE := Vector2(68.12, 83.0)
const ESQ_ANKLE_TO_TOE := Vector2(113.0, 78.0)

# Audited sword blade local coordinates inside j["espada"] (anchor=[3,10], rest +35.67 deg)
const SWORD_EDGE_START_LOCAL := Vector2(32.83, 29.83)
const SWORD_TIP_LOCAL := Vector2(541.0, 392.0)

# Authored execute pose blade-tip anchors in 1024x1536 rig space (for molten blade-tip glow during climax)
const EXEC_ANTIC_TIP_RIG := Vector2(185.0, 180.0)
const EXEC_LIB_TIP_RIG := Vector2(955.0, 1340.0)

# Post-surgery v2 2-island split for 21_faixa_carmesim.png (637x447, at=[-5,-275], anchor=[425,45])
# Includes extended shoulder scarf root (x=0..288, y=115..447) transferred off 23_braco_dir!
const SCARF_COLLAR_RECT := Rect2(290.0, 0.0, 347.0, 260.0)
const SCARF_TAIL_RECT := Rect2(0.0, 115.0, 288.0, 332.0)
const SCARF_COLLAR_POS_TRONCO := Vector2(-140.0, -320.0)
const SCARF_TAIL_PIVOT_REST := Vector2(-234.0, -114.0)
const SCARF_TAIL_SP_OFFSET := Vector2(-196.0, -91.0)

const TRAIL_MAX_AGE := 0.125
const TRAIL_SUBSTEPS := 4
const TRAIL_MAX_RAW := 18

const TUCK_BONES := [
	"tronco", "cabeca", "capa_tras",
	"ombro_dir", "braco_dir", "antebraco_dir",
	"ombro_esq", "braco_esq", "antebraco_esq", "mao_esq",
	"perna_dir", "bota_dir",
	"perna_esq", "bota_esq"
]

var preview_k01 := not OS.get_cmdline_user_args().has("--base-d9")
var longsword: Variant = preload("res://scripts/d1/K01Longsword.gd").new() if preview_k01 else preload("res://scripts/d1/Longsword.gd").new()
var _stage: Node2D
var _actor: Dictionary
var _bones: Dictionary
var _rest_pos: Dictionary
var _ground_pos: Vector2 = DEFAULT_GROUND
var _z_actor: int = 8
var _clock: float = 0.0

# Split crimson scarf nodes (same existing texture, zero new files)
var _scarf_anchor := SCARF_TAIL_PIVOT_REST
var _scarf_collar: Sprite2D
var _scarf_tail_pivot: Node2D
var _scarf_tail_sp: Sprite2D

# Real-time sword blade smear ribbon
var _trail_mesh_node: MeshInstance2D
var _trail_mesh: ArrayMesh
var _trail_mat: ShaderMaterial
var _vertical_mat: ShaderMaterial
var _trail_samples: Array[Dictionary] = []
var _last_sample_t := -1.0

# Dynamic molten/crimson blade-tip glow (zero runtime allocation)
var _blade_tip_glow: Sprite2D
var _glow_tex: GradientTexture2D
var _add_mat: CanvasItemMaterial

# 2nd-order damped spring states for secondary cloth & hair physics
var _springs: Dictionary = {}
var _prev_pelvis_x := 530.0
var _prev_pelvis_vx := 0.0
var _prev_torso_deg := 0.0
var _strike_initialized := false
var _active_mode := "attack"

# Live telemetry exposed via get_debug_state()
var last_mode := "idle"
var last_phase := "idle"
var last_rig_alpha := 1.0
var last_hip_pos := QUADRIL_REST
var last_sword_tip := Vector2.ZERO
var last_sword_base := Vector2.ZERO
var last_trail_points := 0
var last_scarf_tail_deg := 0.0
var last_dir_foot_world := DIR_SOLE_REST
var last_esq_foot_world := ESQ_SOLE_REST

# Peak joint travel metrics for QA verification
var _stat_ombro_dir_min := 0.0
var _stat_ombro_dir_max := 0.0
var _stat_perna_esq_max := 0.0
var _stat_perna_dir_max := 0.0
var _stat_tronco_min := 0.0
var _stat_tronco_max := 0.0


func setup(
	actor: Dictionary,
	stage_node: Node2D,
	z_actor: int = 8,
	shader_path: String = "res://assets/d1/stage/sword_trail.gdshader"
) -> void:
	_stage = stage_node
	_actor = actor
	_bones = actor.bones
	_rest_pos = actor.rest_pos
	_z_actor = z_actor
	if actor.has("root") and actor.root is Node2D:
		_ground_pos = (actor.root as Node2D).position
	else:
		_ground_pos = DEFAULT_GROUND

	_setup_scarf_split(z_actor)
	_setup_sword_trail(z_actor, shader_path)
	_setup_blade_tip_glow(z_actor)
	_init_springs()
	_reset_joint_stats()


## Backward-compatible alias for Stage.gd 5.94D.4 pilot wiring.
func attach(stage: Node2D, actor: Dictionary, z_actor: int, shader_path: String) -> void:
	setup(actor, stage, z_actor, shader_path)


func _setup_scarf_split(z_actor: int) -> void:
	if _scarf_collar != null and is_instance_valid(_scarf_collar):
		return
	if not _bones.has("faixa_carmesim") or not _bones.has("tronco"):
		return
	var scarf_bone: Node2D = _bones["faixa_carmesim"]
	var tronco_bone: Node2D = _bones["tronco"]
	var orig_sp: Sprite2D = null
	for child in scarf_bone.get_children():
		if child is Sprite2D:
			orig_sp = child as Sprite2D
			break
	if orig_sp == null or orig_sp.texture == null:
		return

	var tex := orig_sp.texture
	var filt := orig_sp.texture_filter
	orig_sp.visible = false

	# Right chest collar island locked rigidly to tronco
	_scarf_collar = Sprite2D.new()
	_scarf_collar.name = "faixa_carmesim_collar"
	_scarf_collar.texture = tex
	_scarf_collar.texture_filter = filt
	_scarf_collar.centered = false
	_scarf_collar.region_enabled = true
	_scarf_collar.region_rect = SCARF_COLLAR_RECT
	_scarf_collar.position = SCARF_COLLAR_POS_TRONCO
	if preview_k01 and _actor.has("space"):
		# O retângulo preto à esquerda da gola era parte da área de montagem.
		_scarf_collar.region_rect = Rect2(383,0,254,260)
		_scarf_collar.position += Vector2(93,0)
		_scarf_anchor = Vector2(-68,-242)
	_scarf_collar.z_index = z_actor + 21
	tronco_bone.add_child(_scarf_collar)

	# Left billowing scarf tail + extended shoulder root pivoted cleanly behind shoulder blade
	_scarf_tail_pivot = Node2D.new()
	_scarf_tail_pivot.name = "faixa_carmesim_tail_pivot"
	_scarf_tail_pivot.position = _scarf_anchor
	tronco_bone.add_child(_scarf_tail_pivot)

	_scarf_tail_sp = Sprite2D.new()
	_scarf_tail_sp.name = "faixa_carmesim_tail"
	_scarf_tail_sp.texture = tex
	_scarf_tail_sp.texture_filter = filt
	_scarf_tail_sp.centered = false
	_scarf_tail_sp.region_enabled = true
	_scarf_tail_sp.region_rect = SCARF_TAIL_RECT
	_scarf_tail_sp.position = SCARF_TAIL_SP_OFFSET
	_scarf_tail_sp.z_index = z_actor + 21
	if preview_k01 and _actor.has("space"):
		# A extremidade da faixa gira em torno do nó, por trás da gola.
		_scarf_tail_sp.position = Vector2(-282,-35)
		_scarf_tail_sp.z_index = z_actor + 2
	_scarf_tail_pivot.add_child(_scarf_tail_sp)


func _setup_sword_trail(z_actor: int, shader_path: String) -> void:
	if _trail_mesh_node != null and is_instance_valid(_trail_mesh_node):
		return
	_trail_mesh = ArrayMesh.new()
	_trail_mat = ShaderMaterial.new()
	var sh: Shader = load(shader_path)
	if sh != null:
		_trail_mat.shader = sh
	_trail_mat.set_shader_parameter("flow_time", 0.0)
	_trail_mat.set_shader_parameter("intensity", 0.0)
	_trail_mat.set_shader_parameter("impact_heat", 0.0)
	_trail_mat.set_shader_parameter("motion_scale", 1.0)

	_trail_mesh_node = MeshInstance2D.new()
	_trail_mesh_node.name = "kaelen_sword_trail"
	_trail_mesh_node.mesh = _trail_mesh
	_trail_mesh_node.material = _trail_mat
	_trail_mesh_node.z_index = z_actor + 24
	_trail_mesh_node.visible = false
	_stage.add_child(_trail_mesh_node)


func _setup_blade_tip_glow(z_actor: int) -> void:
	if _blade_tip_glow != null and is_instance_valid(_blade_tip_glow):
		return
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_glow_tex = GradientTexture2D.new()
	_glow_tex.width = 128
	_glow_tex.height = 128
	_glow_tex.fill = GradientTexture2D.FILL_RADIAL
	_glow_tex.fill_from = Vector2(0.5, 0.5)
	_glow_tex.fill_to = Vector2(1.0, 0.5)
	_glow_tex.gradient = Gradient.new()
	_glow_tex.gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.65, 1.0])
	_glow_tex.gradient.colors = PackedColorArray([
		Color(1.0, 0.96, 0.88, 1.0),
		Color(1.0, 0.52, 0.18, 0.72),
		Color(0.95, 0.14, 0.14, 0.22),
		Color(0.95, 0.14, 0.14, 0.0)
	])

	_blade_tip_glow = Sprite2D.new()
	_blade_tip_glow.name = "kaelen_blade_tip_glow"
	_blade_tip_glow.texture = _glow_tex
	_blade_tip_glow.material = _add_mat
	_blade_tip_glow.z_index = z_actor + 32
	_blade_tip_glow.visible = false
	_stage.add_child(_blade_tip_glow)


func _init_springs() -> void:
	_springs = {
		"capa_tras": {"val": 0.0, "vel": 0.0, "k": 68.0, "d": 10.2, "min": -9.8, "max": 11.8},
		"scarf_tail": {"val": 0.0, "vel": 0.0, "k": 82.0, "d": 9.5, "min": -18.0, "max": 22.0},
		"pontas_tecido": {"val": 0.0, "vel": 0.0, "k": 92.0, "d": 11.8, "min": -4.8, "max": 5.8},
		"cabelo_traseiro": {"val": 0.0, "vel": 0.0, "k": 115.0, "d": 12.8, "min": -14.5, "max": 9.8},
		"pontas_cabelo": {"val": 0.0, "vel": 0.0, "k": 98.0, "d": 11.0, "min": -17.5, "max": 5.8}
	}


func _reset_joint_stats() -> void:
	_stat_ombro_dir_min = 0.0
	_stat_ombro_dir_max = 0.0
	_stat_perna_esq_max = 0.0
	_stat_perna_dir_max = 0.0
	_stat_tronco_min = 0.0
	_stat_tronco_max = 0.0


func reset(actor: Dictionary = {}) -> void:
	if not actor.is_empty():
		_actor = actor
		if actor.has("bones"):
			_bones = actor.bones
		if actor.has("rest_pos"):
			_rest_pos = actor.rest_pos
	_strike_initialized = false
	_active_mode = "attack"
	_last_sample_t = -1.0
	_trail_samples.clear()
	last_trail_points = 0
	last_mode = "idle"
	last_phase = "idle"
	last_rig_alpha = 1.0
	last_hip_pos = QUADRIL_REST
	last_dir_foot_world = DIR_SOLE_REST
	last_esq_foot_world = ESQ_SOLE_REST
	_prev_pelvis_x = QUADRIL_REST.x
	_prev_pelvis_vx = 0.0
	_prev_torso_deg = 0.0
	_init_springs()
	_reset_joint_stats()
	restore_non_attack_state()


## Base contínua do corpo, inclusive durante a entrada e a saída do golpe.
## A cabeça compensa a rotação dos ombros para manter o olhar no inimigo.
func apply_rest_pose(clock: float, motion_s: float, brace: float = 0.0, entry_focus: float = 0.0) -> void:
	var j := _bones
	var focus := smoothstep(0.0, 1.0, maxf(entry_focus,float(_actor.get("focus_w", 0.0))))
	var recovery := float(_actor.get("follow_through", 0.0)) * sin(float(_actor.get("follow_time", 0.0)) * 12.5)
	var phase := clock * 1.75 + 1.48 + 0.14 * sin(clock * 0.59)
	var breath := (sin(phase) - 0.13 * sin(2.0 * phase)) * (1.0 - focus * 0.42)
	var arm := sin(phase - 0.43) * (1.0 - focus * 0.55)

	# Ao empunhar a espada, o peso avança e os joelhos cedem sem arrastar as botas.
	_plant_stance(focus * motion_s,brace)
	var lean := (-1.05 * breath + 0.44 * sin(clock * 0.84) + 3.7 * focus - 1.9 * recovery) * motion_s
	j.tronco.rotation_degrees = lean + 3.0 * brace
	j.tronco.scale = Vector2(1.0 + 0.004 * breath * motion_s, 1.0 + 0.014 * breath * motion_s)
	j.pescoco.rotation_degrees = -0.34 * lean
	j.cabeca.rotation_degrees = -0.58 * lean + (0.48 * sin(phase - 0.64) - 0.86 * focus) * motion_s

	# A mão firma a lâmina enquanto cotovelo e punho absorvem a respiração.
	j.ombro_dir.rotation_degrees = (1.20 * arm - 3.0 * focus + 1.4 * recovery) * motion_s
	j.braco_dir.rotation_degrees = (0.76 * arm - 4.9 * focus + 1.8 * recovery) * motion_s
	j.antebraco_dir.rotation_degrees = (-0.42 * arm - 6.3 * focus + 2.2 * recovery) * motion_s
	j.mao_dir.rotation_degrees = (0.65 * sin(phase - 0.87) - 3.1 * focus + 1.6 * recovery) * motion_s
	j.ombro_esq.rotation_degrees = (-0.86 * arm + 1.9 * focus) * motion_s
	j.braco_esq.rotation_degrees = (-1.05 * arm + 2.5 * focus) * motion_s
	j.antebraco_esq.rotation_degrees = (-1.25 * sin(phase - 0.83) + 2.4 * focus) * motion_s
	j.mao_esq.rotation_degrees = -0.9 * sin(phase - 1.12) * motion_s
	var steel_sway := (1.45 * sin(phase - 0.98) - 5.0 * focus + 3.2 * recovery) * motion_s
	if _actor.has("space"):
		longsword.rest_weapon(j,_rest_pos,deg_to_rad(steel_sway-5.0+6.5*brace))
	else:
		j.espada.rotation_degrees = steel_sway

	# Uma rajada atinge primeiro a gola, depois as pontas livres do tecido.
	var wind := clock * 1.49 + 0.32 * sin(clock * 0.71)
	var ripple := clock * 3.41 + 0.60 * sin(clock * 0.95)
	j.capa_frente.rotation_degrees = (1.21 * sin(wind) + 0.32 * sin(ripple) + 1.5 * recovery) * motion_s
	j.capa_tras.rotation_degrees = (4.5 * sin(wind - 0.38) + 1.18 * sin(ripple - 0.77) + 2.4 * focus + 5.0 * recovery) * motion_s
	j.pontas_tecido.rotation_degrees = (3.45 * sin(wind - 0.76) + 1.13 * sin(ripple - 1.46) + 2.6 * recovery) * motion_s
	j.faixa_carmesim.rotation_degrees = (6.6 * sin(wind - 0.46) + 2.18 * sin(ripple - 0.94) + 2.9 * focus + 7.2 * recovery) * motion_s
	j.cabelo_traseiro.rotation_degrees = (1.6 * sin(wind - 0.12) + 0.4 * sin(ripple) + 1.7 * recovery) * motion_s
	j.pontas_cabelo.rotation_degrees = (3.0 * sin(wind - 0.46) + 1.25 * sin(ripple - 0.76) + 3.6 * recovery) * motion_s
	j.franja.rotation_degrees = (0.92 * sin(wind - 0.18) + 0.52 * sin(ripple - 0.42)) * motion_s


# Durante a respiração os pés ficam no ponto de repouso. Na preparação usamos
# a mesma cadeia de duas articulações da ação, sem deslocar o apoio das botas.
func _plant_stance(weight: float, brace: float = 0.0) -> void:
	var pelvis := QUADRIL_REST + Vector2(7.0, 5.8) * weight + Vector2(12.0,28.0) * brace
	_bones.quadril.position = pelvis
	var blend := smoothstep(0.0, 0.18, maxf(weight,brace))
	var rear := _solve_2bone_raw(pelvis + DIR_HIP_OFFSET, DIR_SOLE_REST - DIR_ANKLE_TO_SOLE,
		DIR_L1, DIR_L2, DIR_TH1_REST_DEG, DIR_TH2_REST_DEG, 0.0, true)
	var front := _solve_2bone_raw(pelvis + ESQ_HIP_OFFSET, ESQ_SOLE_REST - ESQ_ANKLE_TO_SOLE,
		ESQ_L1, ESQ_L2, ESQ_TH1_REST_DEG, ESQ_TH2_REST_DEG, 0.0, false)
	_bones.coxa_dir.rotation_degrees = float(rear.coxa) * blend
	_bones.perna_dir.rotation_degrees = float(rear.perna) * blend
	_bones.bota_dir.rotation_degrees = float(rear.bota) * blend
	_bones.coxa_esq.rotation_degrees = float(front.coxa) * blend
	_bones.perna_esq.rotation_degrees = float(front.perna) * blend
	_bones.bota_esq.rotation_degrees = float(front.bota) * blend


func restore_non_attack_state() -> void:
	_strike_initialized = false
	_clear_trail_mesh()
	if _blade_tip_glow != null:
		_blade_tip_glow.visible = false
	for bname in TUCK_BONES:
		if _bones.has(bname) and _rest_pos.has(bname):
			(_bones[bname] as Node2D).position = _rest_pos[bname]
	if _bones.has("empunhadura") and not (preview_k01 and _actor.has("space")):
		(_bones["empunhadura"] as Node2D).rotation_degrees = 0.0
	if _scarf_tail_pivot != null:
		_scarf_tail_pivot.position = _scarf_anchor
	last_mode = "idle"
	last_rig_alpha = 1.0


func sync_idle_scarf() -> void:
	if _scarf_tail_pivot == null or not _bones.has("faixa_carmesim"):
		return
	var deg: float = clampf((_bones["faixa_carmesim"] as Node2D).rotation_degrees, -14.0, 16.0)
	_scarf_tail_pivot.position = _scarf_anchor
	_scarf_tail_pivot.rotation_degrees = deg
	last_scarf_tail_deg = deg
	if preview_k01 and _actor.has("space") and is_instance_valid(longsword._blade):
		longsword.armor.fastening()


func _clear_trail_mesh() -> void:
	if _trail_mesh != null:
		_trail_mesh.clear_surfaces()
	if _trail_mesh_node != null:
		_trail_mesh_node.visible = false
	last_trail_points = 0


func update_sword_anchors() -> void:
	if _stage == null or not _stage.is_inside_tree() or not _bones.has("espada"):
		return
	var sp_node: Node2D = _bones["espada"]
	if preview_k01 and _actor.has("space"):
		last_sword_base = _stage.to_local(sp_node.global_position)
		last_sword_tip = _stage.to_local(sp_node.to_global(longsword.BLADE))
		return
	last_sword_base = _stage.to_local(sp_node.to_global(SWORD_EDGE_START_LOCAL))
	last_sword_tip = _stage.to_local(sp_node.to_global(SWORD_TIP_LOCAL))


func get_debug_state() -> Dictionary:
	var j := _bones
	return {
		"uses_28bone_strike": true,
		"mode": last_mode,
		"phase": last_phase,
		"rig_alpha": last_rig_alpha,
		"hip_pos": last_hip_pos,
		"sword_tip": last_sword_tip,
		"sword_base": last_sword_base,
		"trail_points": last_trail_points,
		"blade_glow_visible": _blade_tip_glow != null and _blade_tip_glow.visible,
		"scarf_tail_deg": last_scarf_tail_deg,
		"rear_foot_rig": last_dir_foot_world,
		"front_foot_rig": last_esq_foot_world,
		"joint_travel": {
			"ombro_dir_min": _stat_ombro_dir_min,
			"ombro_dir_max": _stat_ombro_dir_max,
			"perna_esq_max": _stat_perna_esq_max,
			"perna_dir_max": _stat_perna_dir_max,
			"tronco_min": _stat_tronco_min,
			"tronco_max": _stat_tronco_max
		},
		"bones_live": {
			"ombro_dir": (j["ombro_dir"] as Node2D).rotation_degrees if j.has("ombro_dir") else 0.0,
			"braco_dir": (j["braco_dir"] as Node2D).rotation_degrees if j.has("braco_dir") else 0.0,
			"perna_esq": (j["perna_esq"] as Node2D).rotation_degrees if j.has("perna_esq") else 0.0,
			"perna_dir": (j["perna_dir"] as Node2D).rotation_degrees if j.has("perna_dir") else 0.0,
			"tronco": (j["tronco"] as Node2D).rotation_degrees if j.has("tronco") else 0.0
		}
	}


## Backward-compatible alias for Stage.gd 5.94D.4 pilot wiring.
func get_debug_telemetry() -> Dictionary:
	return get_debug_state()


## Backward-compatible wrapper for legacy Stage.gd call signature.
func apply_attack(
	t: float,
	actor_dt: float,
	clock: float,
	reduced: bool,
	ground_pos: Vector2,
	_holder: Node2D,
	_pivot: Node2D
) -> Dictionary:
	_ground_pos = ground_pos
	_clock = clock
	return update_attack(_actor, t, actor_dt, 0.38 if reduced else 1.0, reduced, "attack")


## Convenience entry point for Hybrid Path-B Execution ("Lamina da Execucao").
func update_execute(
	actor: Dictionary,
	t: float,
	delta: float,
	motion_s: float,
	reduced: bool,
	_vfx_refs: Dictionary = {}
) -> Dictionary:
	return update_attack(actor, t, delta, motion_s, reduced, "execute")


# ==============================================================================
# MAIN PER-FRAME SOLVER:
#   mode == "attack"  -> 100% 28-bone unlocked physical "Golpe de Ferro" (1.04s)
#   mode == "execute" -> Path-B Hybrid "Lamina da Execucao" (1.04s)
# ==============================================================================
func update_attack(
	actor: Dictionary,
	t: float,
	delta: float,
	motion_s: float,
	reduced: bool,
	mode: String = "attack"
) -> Dictionary:
	if not actor.is_empty():
		_actor = actor
		_bones = actor.bones
		_rest_pos = actor.rest_pos
	var j := _bones
	var holder: Node2D = _actor.root
	var pivot: Node2D = _actor.pivot
	var is_exec := (mode == "execute")
	var eff_motion := 0.55 if reduced else clampf(motion_s, 0.25, 1.0)
	_clock += maxf(0.0, delta)

	var idle_pose := _capture_idle_pose()

	if not _strike_initialized or _active_mode != mode or t < _last_sample_t or t <= 0.0005:
		_strike_initialized = true
		_active_mode = mode
		_last_sample_t = -1.0
		_trail_samples.clear()
		_reset_joint_stats()
		_prev_pelvis_x = QUADRIL_REST.x
		_prev_pelvis_vx = 0.0
		_prev_torso_deg = idle_pose["tronco"]
		_springs["capa_tras"].val = clampf(idle_pose["capa_tras"], -9.5, 11.5)
		_springs["capa_tras"].vel = 0.0
		_springs["scarf_tail"].val = clampf(idle_pose["faixa_carmesim"], -14.0, 16.0)
		_springs["scarf_tail"].vel = 0.0
		_springs["pontas_tecido"].val = clampf(idle_pose["pontas_tecido"], -4.5, 5.5)
		_springs["pontas_tecido"].vel = 0.0
		_springs["cabelo_traseiro"].val = clampf(idle_pose["cabelo_traseiro"], -14.0, 9.5)
		_springs["cabelo_traseiro"].vel = 0.0
		_springs["pontas_cabelo"].val = clampf(idle_pose["pontas_cabelo"], -17.0, 5.5)
		_springs["pontas_cabelo"].vel = 0.0

	last_mode = mode
	var env := smoothstep(0.0, 0.042, t) * (1.0 - smoothstep(0.955, ACTION_DURATION, t))

	if is_exec and not actor.has("space"):
		return _solve_hybrid_execute(t, delta, eff_motion, reduced, idle_pose, env, holder, pivot)
	return _solve_physical_attack(t, delta, eff_motion, reduced, idle_pose, env, holder, pivot)


# ==============================================================================
# MODE 1: UPGRADED 100% 28-BONE PHYSICAL "GOLPE DE FERRO" (UNLOCKED SURGERY!)
# ==============================================================================
func _solve_physical_attack(
	t: float,
	delta: float,
	motion_s: float,
	reduced: bool,
	idle_pose: Dictionary,
	env: float,
	holder: Node2D,
	pivot: Node2D
) -> Dictionary:
	var j := _bones

	var phase := "anticipation"
	if t < 0.22:
		phase = "anticipation"
	elif t < 0.41:
		phase = "lunge"
	elif t < 0.54:
		phase = "impact_slash"
	elif t < 0.70:
		phase = "follow_through"
	elif t < 0.94:
		phase = "recovery_step"
	else:
		phase = "settle"
	last_phase = phase
	last_rig_alpha = 1.0

	# 1. Grounded pelvis & dual-foot trajectories (deeper post-surgery crouch + explosive lunge!)
	var pelvis_w := _eval_pelvis_world(t)
	var dir_foot := _eval_rear_foot_world(t)
	var esq_foot := _eval_front_foot_world(t)
	var articulated := preview_k01 and _actor.has("space")
	var origin := _stage.transform * (_ground_pos + Vector2(520,1466)*STAGE_SCALE)
	var px_scale := STAGE_SCALE * _stage.scale.x
	var kinetic := {}
	if articulated:
		var targets: Array = _actor.meta.get("targets",[])
		var dx := float(targets[0].x)-origin.x if not targets.is_empty() else 567.0
		var reach := 392.0 if last_mode=="execute" else 390.0
		var iron: bool = not reduced and _actor.meta.get("card_id", "") == "kaelen_iron_slash"
		if iron:
			var target_y := float(targets[0].y) if not targets.is_empty() else origin.y - 265.0
			reach = px_scale * longsword.iron_reach((target_y - origin.y) / px_scale)
		var stride := clampf(dx-reach,55.0,1090.0)/px_scale
		kinetic = HeavyStrike.stance(t,last_mode=="execute",stride,int(_actor.slot)==1,reduced,iron)
		if iron:
			HeavyStrike.iron_weight(kinetic, t)
		pelvis_w = kinetic.hip
		dir_foot = kinetic.rear
		esq_foot = kinetic.front
		j.ombro_dir.position = Vector2(_rest_pos.ombro_dir)+Vector2(kinetic.near)
		j.ombro_esq.position = Vector2(_rest_pos.ombro_esq)+Vector2(kinetic.far)
	elif _actor.has("space"):
		var extra: float = longsword.stride(_actor,origin,px_scale,t,reduced)
		pelvis_w.x += extra
		dir_foot.pos.x += extra
		esq_foot.pos.x += extra

	var idle_q: Vector2 = idle_pose["quadril_pos"]
	pelvis_w = Vector2(
		lerpf(idle_q.x, pelvis_w.x, env),
		lerpf(idle_q.y, pelvis_w.y, env)
	)
	last_hip_pos = pelvis_w
	last_dir_foot_world = dir_foot.pos
	last_esq_foot_world = esq_foot.pos

	var travel_rig_x := pelvis_w.x - QUADRIL_REST.x
	var offset := Vector2(travel_rig_x * STAGE_SCALE, 0.0)
	holder.position = _ground_pos + offset
	pivot.scale = Vector2.ONE
	pivot.rotation_degrees = 0.0
	j.quadril.position = Vector2(QUADRIL_REST.x, pelvis_w.y)

	var dir_sole_local := Vector2(dir_foot.pos.x - travel_rig_x, dir_foot.pos.y)
	var esq_sole_local := Vector2(esq_foot.pos.x - travel_rig_x, esq_foot.pos.y)

	_apply_leg_ik(idle_pose, env, dir_sole_local, dir_foot, esq_sole_local, esq_foot)

	# 2. 2.5D torso twist (unlocked [-12, +16] deg) & gaze-locked head stabilization
	var torso_deg := float(kinetic.lean) if articulated else _eval_torso_deg(t)
	var torso_sx := _eval_torso_scale_x(t, motion_s)
	var torso_sy := _eval_torso_scale_y(t, motion_s)
	_apply_torso_and_head(idle_pose, env, torso_deg, torso_sx, torso_sy, t)
	if articulated:
		j.tronco.rotation_degrees = lerpf(idle_pose.tronco,torso_deg,env)
		j.cabeca.rotation_degrees = lerpf(idle_pose.cabeca,-torso_deg*0.70+float(kinetic.gaze),env)

	if articulated:
		longsword.solve(_actor,t,last_mode=="execute",origin,px_scale,reduced)
	elif _actor.has("space"):
		longsword.solve(_actor,t,last_mode=="execute",origin,px_scale)
	else:
		_pose_legacy_arm(t,reduced,idle_pose,env)

	# 5. Spring-physics cloth & hair
	_step_cloth_and_hair_springs(t, delta, _clock, pelvis_w.x, j.tronco.rotation_degrees, j.ombro_dir.rotation_degrees, idle_pose, env, motion_s)
	if articulated:
		j.capa_tras.rotation_degrees += 0.32*float(kinetic.hem)
		# A parte pintada da capa começa abaixo do pivô. Prendê-la à cintura.
		var cloak: Node2D = j.capa_tras
		# A capa fica atrás do quadril quando a guarda sobe e o peito recua.
		var back_tilt := minf(0.0,j.tronco.rotation_degrees)
		cloak.rotation_degrees -= 0.72*back_tilt*env
		var pin: Vector2 = j.tronco.to_local(j.quadril.to_global(Vector2(3,86)))
		var tether := pin - Vector2(81,280).rotated(cloak.rotation)
		cloak.position = cloak.position.lerp(tether,smoothstep(0.035,0.188,t)*(1.0-smoothstep(0.786,1.018,t)))
		_scarf_tail_pivot.rotation_degrees += float(kinetic.cloth)
		longsword.armor.fastening(kinetic.billow)
	_record_joint_stats()

	# 6. Live blade-tip sampling, Catmull-Rom crimson-steel ribbon & impact tip gleam
	update_sword_anchors()
	_update_sword_trail(t, _clock, reduced)
	_update_blade_tip_glow(t, reduced, last_mode=="execute", 1.0, offset)

	var active_vfx: Array[String] = []
	if last_trail_points > 0:
		active_vfx.append("kaelen_sword_trail")
	if _blade_tip_glow != null and _blade_tip_glow.visible:
		active_vfx.append("kaelen_blade_tip_glow")

	return {
		"mode": last_mode,
		"phase": phase,
		"offset": offset,
		"rig_alpha": 1.0,
		"pose_weights": {},
		"pivot_scale": Vector2.ONE,
		"pivot_rot": 0.0,
		"tint_mix": 0.0,
		"rear_boot_stage": _rig_to_stage(dir_sole_local, _ground_pos + offset),
		"front_boot_stage": _rig_to_stage(esq_sole_local, _ground_pos + offset),
		"blade_tip_stage": last_sword_tip,
		"blade_base_stage": last_sword_base,
		"trail_active": last_trail_points > 0,
		"trail_points": last_trail_points,
		"active_vfx": active_vfx,
		"uses_28bone_strike": true
	}


# ==============================================================================
# MODE 2: PATH-B HYBRID "LAMINA DA EXECUCAO" (1.04s, impact t=0.48s)
#   0.00-0.16s: Explosive 28-bone physical deep crouch + rear-boot launch stride
#   0.16-0.64s: High-speed blend into 03_antecipacao -> 04_liberacao two-handed climax
#   0.64-1.04s: Blend BACK into live 28-bone rig for real grounded 2-beat step-back!
# ==============================================================================
func _solve_hybrid_execute(
	t: float,
	delta: float,
	motion_s: float,
	reduced: bool,
	idle_pose: Dictionary,
	env: float,
	holder: Node2D,
	pivot: Node2D
) -> Dictionary:
	var j := _bones

	# Determine hybrid pose crossfade weights (ZERO 05_recuperacao!)
	var rig_w := 1.0
	var pose_w := {}
	var phase := "exec_crouch_launch"
	if t < 0.13:
		phase = "exec_crouch_launch"
		rig_w = 1.0
	elif t < 0.19:
		phase = "exec_anticipation"
		var cf := _crossfade_pair((t - 0.13) / 0.06)
		rig_w = cf.x
		pose_w["03_antecipacao"] = cf.y
	elif t < 0.34:
		phase = "exec_anticipation"
		rig_w = 0.0
		pose_w["03_antecipacao"] = 1.0
	elif t < 0.40:
		phase = "exec_cleave"
		var cf := _crossfade_pair((t - 0.34) / 0.06)
		rig_w = 0.0
		pose_w["03_antecipacao"] = cf.x
		pose_w["04_liberacao"] = cf.y
	elif t < 0.60:
		phase = "exec_cleave"
		rig_w = 0.0
		pose_w["04_liberacao"] = 1.0
	elif t < 0.67:
		phase = "exec_recovery_blend"
		var cf := _crossfade_pair((t - 0.60) / 0.07)
		rig_w = cf.y
		pose_w["04_liberacao"] = cf.x
	elif t < 0.94:
		phase = "exec_recovery_step"
		rig_w = 1.0
	else:
		phase = "exec_settle"
		rig_w = 1.0

	last_phase = phase
	last_rig_alpha = rig_w

	# Pelvis & grounded feet choreography for hybrid execution
	var pelvis_w := _eval_exec_pelvis_world(t)
	var dir_foot := _eval_exec_rear_foot_world(t)
	var esq_foot := _eval_exec_front_foot_world(t)

	var idle_q: Vector2 = idle_pose["quadril_pos"]
	pelvis_w = Vector2(
		lerpf(idle_q.x, pelvis_w.x, env),
		lerpf(idle_q.y, pelvis_w.y, env)
	)
	last_hip_pos = pelvis_w
	last_dir_foot_world = dir_foot.pos
	last_esq_foot_world = esq_foot.pos

	var travel_rig_x := pelvis_w.x - QUADRIL_REST.x
	var offset := Vector2(travel_rig_x * STAGE_SCALE, 0.0)
	holder.position = _ground_pos + offset

	# Dynamic pivot squash/stretch ONLY during authored climax window (0.16..0.64s);
	# strictly Vector2.ONE / 0.0 during 28-bone launch & 28-bone recovery so boots NEVER lift!
	var p_scale := Vector2.ONE
	var p_rot := 0.0
	var authored_env := 1.0 - rig_w
	if authored_env > 0.01:
		if t < 0.24:
			var u := smoothstep(0.13, 0.24, t)
			p_scale = Vector2(1.0 + 0.055 * u * motion_s * authored_env, 1.0 - 0.068 * u * motion_s * authored_env)
			p_rot = -2.2 * u * motion_s * authored_env
		elif t < 0.48:
			var u := (t - 0.24) / 0.24
			var stretch := sin(u * PI)
			p_scale = Vector2(1.0 + 0.095 * stretch * motion_s * authored_env, 1.0 - 0.058 * stretch * motion_s * authored_env)
			p_rot = 4.2 * stretch * motion_s * authored_env
		elif t < 0.65:
			var u := (t - 0.48) / 0.17
			var recoil_pop := exp(-10.0 * u) * cos(u * 18.0)
			p_scale = Vector2(1.0 + 0.065 * recoil_pop * motion_s * authored_env, 1.0 - 0.050 * recoil_pop * motion_s * authored_env)
			p_rot = 2.0 * (1.0 - u) * motion_s * authored_env

	pivot.scale = p_scale
	pivot.rotation_degrees = p_rot
	j.quadril.position = Vector2(QUADRIL_REST.x, pelvis_w.y)

	var dir_sole_local := Vector2(dir_foot.pos.x - travel_rig_x, dir_foot.pos.y)
	var esq_sole_local := Vector2(esq_foot.pos.x - travel_rig_x, esq_foot.pos.y)

	# Keep the 28-bone rig continuously solved across the entire action so BOTH transitions
	# (0.13->0.19 into 03_antecipacao AND 0.60->0.67 out of 04_liberacao) align cleanly!
	_apply_leg_ik(idle_pose, env, dir_sole_local, dir_foot, esq_sole_local, esq_foot)

	# Torso & head matched to launch crouch (0.00-0.19) and low follow-through recovery (0.60-1.04)
	var torso_deg := _eval_exec_torso_deg(t)
	var torso_sx := 1.0 + (-0.05 * _pulse(t, 0.0, 0.14, 0.24) + 0.03 * _pulse(t, 0.56, 0.65, 0.85)) * motion_s
	var torso_sy := 1.0 + (-0.02 * _pulse(t, 0.0, 0.14, 0.24) + 0.012 * _pulse(t, 0.58, 0.68, 0.86)) * motion_s
	_apply_torso_and_head(idle_pose, env, torso_deg, torso_sx, torso_sy, t)

	# Sword & off-hand arm poses matched to 03_antecipacao (overhead coil) & 04_liberacao (low diagonal follow-through)
	var arm := _eval_exec_sword_chain(t)
	j.ombro_dir.rotation_degrees = lerpf(idle_pose["ombro_dir"], arm.ombro, env)
	j.braco_dir.rotation_degrees = lerpf(idle_pose["braco_dir"], arm.braco, env)
	j.antebraco_dir.rotation_degrees = lerpf(idle_pose["antebraco_dir"], arm.antebraco, env)
	j.mao_dir.rotation_degrees = lerpf(idle_pose["mao_dir"], arm.mao, env)
	j.empunhadura.rotation_degrees = lerpf(0.0, arm.empunhadura, env)
	j.espada.rotation_degrees = lerpf(idle_pose["espada"], arm.espada, env)
	j.ombro_dir.position = _rest_pos["ombro_dir"] + _tuck_ombro_dir(j.ombro_dir.rotation_degrees) * env
	j.braco_dir.position = _rest_pos["braco_dir"] + _tuck_braco_dir(j.braco_dir.rotation_degrees) * env
	j.antebraco_dir.position = _rest_pos["antebraco_dir"] + _tuck_antebraco_dir(j.antebraco_dir.rotation_degrees) * env

	var off := _eval_exec_offhand_chain(t)
	_apply_offhand(idle_pose, env, off)

	# Live cloth & scarf springs stay active so the 28-bone recovery bursts out with real momentum!
	_step_cloth_and_hair_springs(t, delta, _clock, pelvis_w.x, j.tronco.rotation_degrees, j.ombro_dir.rotation_degrees, idle_pose, env, motion_s)
	_record_joint_stats()

	# No stale 28-bone sword trail during authored 2-handed climax (Stage renders dual molten slash!)
	_trail_samples.clear()
	_clear_trail_mesh()

	# Compute live sword tip (rig tip when rig visible, authored blade tip during climax!)
	update_sword_anchors()
	if rig_w < 0.5:
		var climax_tip_rig := EXEC_ANTIC_TIP_RIG if t < 0.37 else EXEC_LIB_TIP_RIG
		if t >= 0.34 and t < 0.42:
			climax_tip_rig = EXEC_ANTIC_TIP_RIG.lerp(EXEC_LIB_TIP_RIG, smoothstep(0.34, 0.42, t))
		last_sword_tip = _rig_to_stage(climax_tip_rig, _ground_pos + offset)
	_update_blade_tip_glow(t, reduced, true, rig_w, offset)

	var tint_mix := _pulse(t, 0.02, 0.30, 0.54) * (0.5 if reduced else 1.0)
	var active_vfx: Array[String] = []
	if _blade_tip_glow != null and _blade_tip_glow.visible:
		active_vfx.append("kaelen_exec_blade_tip_glow")

	return {
		"mode": "execute",
		"phase": phase,
		"offset": offset,
		"rig_alpha": rig_w,
		"pose_weights": pose_w,
		"pivot_scale": p_scale,
		"pivot_rot": p_rot,
		"tint_mix": tint_mix,
		"rear_boot_stage": _rig_to_stage(dir_sole_local, _ground_pos + offset),
		"front_boot_stage": _rig_to_stage(esq_sole_local, _ground_pos + offset),
		"blade_tip_stage": last_sword_tip,
		"blade_base_stage": last_sword_base,
		"trail_active": false,
		"trail_points": 0,
		"active_vfx": active_vfx,
		"uses_28bone_strike": true
	}


# ==============================================================================
# SHARED BONE APPLICATION HELPERS
# ==============================================================================
func _apply_leg_ik(
	idle_pose: Dictionary,
	env: float,
	dir_sole_local: Vector2,
	dir_foot: Dictionary,
	esq_sole_local: Vector2,
	esq_foot: Dictionary
) -> void:
	var j := _bones
	var dir_ik := _solve_leg_ik(
		true,
		j.quadril.position + DIR_HIP_OFFSET,
		dir_sole_local,
		float(dir_foot.pitch),
		bool(dir_foot.pivot_toe)
	)
	var esq_ik := _solve_leg_ik(
		false,
		j.quadril.position + ESQ_HIP_OFFSET,
		esq_sole_local,
		float(esq_foot.pitch),
		bool(esq_foot.pivot_toe)
	)

	j.coxa_dir.rotation_degrees = lerpf(idle_pose["coxa_dir"], dir_ik.coxa, env)
	j.perna_dir.rotation_degrees = lerpf(idle_pose["perna_dir"], dir_ik.perna, env)
	j.bota_dir.rotation_degrees = lerpf(idle_pose["bota_dir"], dir_ik.bota, env)
	j.perna_dir.position = _rest_pos["perna_dir"] + dir_ik.perna_tuck * env
	j.bota_dir.position = _rest_pos["bota_dir"] + dir_ik.bota_tuck * env

	j.coxa_esq.rotation_degrees = lerpf(idle_pose["coxa_esq"], esq_ik.coxa, env)
	j.perna_esq.rotation_degrees = lerpf(idle_pose["perna_esq"], esq_ik.perna, env)
	j.bota_esq.rotation_degrees = lerpf(idle_pose["bota_esq"], esq_ik.bota, env)
	j.perna_esq.position = _rest_pos["perna_esq"] + esq_ik.perna_tuck * env
	j.bota_esq.position = _rest_pos["bota_esq"] + esq_ik.bota_tuck * env


func _apply_torso_and_head(
	idle_pose: Dictionary,
	env: float,
	torso_deg: float,
	torso_sx: float,
	torso_sy: float,
	t: float
) -> void:
	var j := _bones
	var final_torso := lerpf(idle_pose["tronco"], torso_deg, env)
	j.tronco.rotation_degrees = clampf(final_torso, -12.0, 16.0)
	var rest_scale: Vector2 = idle_pose["tronco_scale"]
	j.tronco.scale = rest_scale.lerp(Vector2(torso_sx, torso_sy), env)
	j.tronco.position = _rest_pos["tronco"] + _tuck_tronco(j.tronco.rotation_degrees) * env

	var pescoco_deg := clampf(-torso_deg * 0.24, -5.0, 6.0)
	var cabeca_deg := clampf(-torso_deg * 0.78 + _pulse(t, 0.44, 0.49, 0.60) * 1.8, -14.5, 9.8)
	j.pescoco.rotation_degrees = lerpf(idle_pose["pescoco"], pescoco_deg, env)
	j.cabeca.rotation_degrees = lerpf(idle_pose["cabeca"], cabeca_deg, env)
	j.cabeca.position = _rest_pos["cabeca"] + _tuck_cabeca(j.cabeca.rotation_degrees) * env
	j.rosto_olhos.rotation_degrees = 0.0
	j.franja.rotation_degrees = clampf(lerpf(idle_pose["franja"], -torso_deg * 0.10, env), -2.0, 2.0)
	j.capa_frente.rotation_degrees = clampf(lerpf(idle_pose["capa_frente"], torso_deg * 0.10, env), -2.8, 2.8)


func _apply_offhand(idle_pose: Dictionary, env: float, off: Dictionary) -> void:
	var j := _bones
	j.ombro_esq.rotation_degrees = lerpf(idle_pose["ombro_esq"], off.ombro, env)
	j.braco_esq.rotation_degrees = lerpf(idle_pose["braco_esq"], off.braco, env)
	j.antebraco_esq.rotation_degrees = lerpf(idle_pose["antebraco_esq"], off.antebraco, env)
	j.mao_esq.rotation_degrees = lerpf(idle_pose["mao_esq"], off.mao, env)

	j.ombro_esq.position = _rest_pos["ombro_esq"] + _tuck_ombro_esq(j.ombro_esq.rotation_degrees) * env
	j.braco_esq.position = _rest_pos["braco_esq"] + _tuck_braco_esq(j.braco_esq.rotation_degrees) * env
	j.antebraco_esq.position = _rest_pos["antebraco_esq"] + _tuck_antebraco_esq(j.antebraco_esq.rotation_degrees) * env
	j.mao_esq.position = _rest_pos["mao_esq"] + _tuck_mao_esq(j.mao_esq.rotation_degrees) * env


func _record_joint_stats() -> void:
	var j := _bones
	var od: float = (j["ombro_dir"] as Node2D).rotation_degrees
	var pe: float = (j["perna_esq"] as Node2D).rotation_degrees
	var pd: float = (j["perna_dir"] as Node2D).rotation_degrees
	var tr: float = (j["tronco"] as Node2D).rotation_degrees
	_stat_ombro_dir_min = minf(_stat_ombro_dir_min, od)
	_stat_ombro_dir_max = maxf(_stat_ombro_dir_max, od)
	_stat_perna_esq_max = maxf(_stat_perna_esq_max, pe)
	_stat_perna_dir_max = maxf(_stat_perna_dir_max, pd)
	_stat_tronco_min = minf(_stat_tronco_min, tr)
	_stat_tronco_max = maxf(_stat_tronco_max, tr)


# ==============================================================================
# UPGRADED "ATTACK" BIOMECHANICAL CURVES (UNLOCKED DEEP LUNGE + -40.5 OVERHEAD!)
# ==============================================================================
func _eval_pelvis_world(t: float) -> Vector2:
	# Deep post-surgery athletic crouch (quadril +34..+46px -> perna_esq +27..+30 deg!) -> explosive grounded lunge!
	var px := QUADRIL_REST.x
	var py := QUADRIL_REST.y

	if t < 0.20:
		# Beat 1: Deep athletic 2-knee crouch & back-coil loading both planted legs (perna_esq ~ +27 deg, ZERO sink!)
		var u := _ease_in_out_cubic(t / 0.20)
		px = lerpf(530.0, 502.0, u)
		py = lerpf(665.0, 694.0, u)
	elif t < 0.43:
		# Beat 2: Explosive grounded lunge across the wet obsidian cathedral floor
		var u := (t - 0.20) / 0.23
		var u_x := _ease_in_out_cubic(u)
		px = lerpf(502.0, 1246.0, u_x)
		var glide_lift := -11.0 * sin(u * PI)
		py = lerpf(694.0, 701.0, _ease_out_cubic(u)) + glide_lift
	elif t < 0.56:
		# Beat 3: Heavy cleave impact drive — front knee bends deeply (+27..+29 deg zero seams, zero sink!)
		var u := _ease_out_cubic((t - 0.43) / 0.13)
		px = lerpf(1246.0, 1262.0, u)
		py = lerpf(701.0, 704.0, u)
	elif t < 0.68:
		# Beat 4: Follow-through braking absorption
		var u := _ease_in_out_cubic((t - 0.56) / 0.12)
		px = lerpf(1262.0, 1250.0, u)
		py = lerpf(704.0, 698.0, u)
	elif t < 0.96:
		# Beat 5: Grounded 2-beat step-back recovery onto exact rest mark
		var u := (t - 0.68) / 0.28
		var u_x := _ease_in_out_cubic(u)
		px = lerpf(1250.0, 530.0, u_x)
		var step_bob := -9.0 * sin(u * PI) + 3.8 * sin(u * TAU)
		py = lerpf(698.0, 665.0, _ease_out_cubic(u)) + step_bob * (1.0 - smoothstep(0.75, 1.0, u))
	else:
		px = 530.0
		py = 665.0

	return Vector2(px, py)


func _eval_rear_foot_world(t: float) -> Dictionary:
	var fx := DIR_SOLE_REST.x
	var fy := DIR_SOLE_REST.y
	var pitch := 0.0
	var pivot_toe := false

	if t < 0.20:
		fx = DIR_SOLE_REST.x
		fy = DIR_SOLE_REST.y
		pitch = 0.0
	elif t < 0.28:
		var u := smoothstep(0.20, 0.28, t)
		fx = DIR_SOLE_REST.x
		fy = DIR_SOLE_REST.y
		pitch = 21.0 * u
		pivot_toe = true
	elif t < 0.43:
		var u := (t - 0.28) / 0.15
		var ux := _ease_in_out_cubic(u)
		fx = lerpf(DIR_SOLE_REST.x, 962.0, ux)
		fy = DIR_SOLE_REST.y - 58.0 * sin(u * PI)
		pitch = lerpf(21.0, 9.0, u) + 5.0 * sin(u * PI)
		pivot_toe = u < 0.35 or u > 0.78
	elif t < 0.69:
		fx = 962.0
		fy = DIR_SOLE_REST.y
		var settle_heel := smoothstep(0.50, 0.66, t)
		pitch = lerpf(9.0, 3.5, settle_heel)
		pivot_toe = pitch > 1.0
	elif t < 0.85:
		var u := (t - 0.69) / 0.16
		var ux := _ease_in_out_cubic(u)
		fx = lerpf(962.0, DIR_SOLE_REST.x, ux)
		fy = DIR_SOLE_REST.y - 54.0 * sin(u * PI)
		pitch = lerpf(3.5, 0.0, u) - 8.0 * sin(u * PI)
		pivot_toe = false
	else:
		fx = DIR_SOLE_REST.x
		fy = DIR_SOLE_REST.y
		pitch = 0.0

	return {"pos": Vector2(fx, fy), "pitch": pitch, "pivot_toe": pivot_toe}


func _eval_front_foot_world(t: float) -> Dictionary:
	# Wide athletic lunge plant at 1534.0 -> paired with quadril=(1272, 712) drives perna_esq cleanly to ~+28 deg!
	var fx := ESQ_SOLE_REST.x
	var fy := ESQ_SOLE_REST.y
	var pitch := 0.0
	var pivot_toe := false

	if t < 0.20:
		fx = ESQ_SOLE_REST.x
		fy = ESQ_SOLE_REST.y
		pitch = 0.0
	elif t < 0.41:
		var u := (t - 0.20) / 0.21
		var ux := _ease_out_cubic(u)
		fx = lerpf(ESQ_SOLE_REST.x, 1534.0, ux)
		fy = ESQ_SOLE_REST.y - 44.0 * sin(u * PI)
		pitch = -8.0 * sin(u * PI)
	elif t < 0.74:
		fx = 1534.0
		fy = ESQ_SOLE_REST.y
		var push_u := smoothstep(0.68, 0.74, t)
		pitch = 11.0 * push_u
		pivot_toe = push_u > 0.1
	elif t < 0.94:
		var u := (t - 0.74) / 0.20
		var ux := _ease_in_out_cubic(u)
		fx = lerpf(1534.0, ESQ_SOLE_REST.x, ux)
		fy = ESQ_SOLE_REST.y - 42.0 * sin(u * PI)
		pitch = lerpf(11.0, 0.0, u) + 5.0 * sin(u * PI)
	else:
		fx = ESQ_SOLE_REST.x
		fy = ESQ_SOLE_REST.y
		pitch = 0.0

	return {"pos": Vector2(fx, fy), "pitch": pitch, "pivot_toe": pivot_toe}


func _eval_torso_deg(t: float) -> float:
	# Unlocked post-surgery torso safe window: [-12.0, +16.0] deg
	if t < 0.22:
		return lerpf(0.0, -11.0, _ease_in_out_cubic(t / 0.22))
	elif t < 0.44:
		return lerpf(-11.0, 15.2, _ease_in_out_quart((t - 0.22) / 0.22))
	elif t < 0.56:
		return lerpf(15.2, 13.0, _ease_out_cubic((t - 0.44) / 0.12))
	elif t < 0.72:
		return lerpf(13.0, 9.2, _ease_in_out_cubic((t - 0.56) / 0.16))
	elif t < 0.96:
		return lerpf(9.2, 0.0, _ease_in_out_cubic((t - 0.72) / 0.24))
	return 0.0


func _eval_torso_scale_x(t: float, motion_s: float) -> float:
	var dev := 0.0
	if t < 0.22:
		dev = lerpf(0.0, -0.058, _ease_in_out_cubic(t / 0.22))
	elif t < 0.46:
		dev = lerpf(-0.058, 0.040, _ease_in_out_cubic((t - 0.22) / 0.24))
	elif t < 0.68:
		dev = lerpf(0.040, 0.015, _ease_out_cubic((t - 0.46) / 0.22))
	elif t < 0.96:
		dev = lerpf(0.015, 0.0, _ease_in_out_cubic((t - 0.68) / 0.28))
	return 1.0 + dev * motion_s


func _eval_torso_scale_y(t: float, motion_s: float) -> float:
	var dev := -0.018 * _pulse(t, 0.0, 0.20, 0.34) + 0.016 * _pulse(t, 0.34, 0.46, 0.62)
	return 1.0 + dev * motion_s


func _eval_sword_chain(t: float, reduced: bool) -> Dictionary:
	# UNLOCKED POST-SURGERY 6-JOINT OVERHEAD WHIP!
	# Bounds (joint_limits_kaelen_v2.json):
	#   ombro_dir [-48, +8], braco_dir [-24, +12], antebraco_dir [-26, +12],
	#   mao_dir [-26, +20], empunhadura [-14, +14], espada [-2, +2]
	# Windup peak reaches ombro_dir = -40.5 deg -> towering vertical-overhead anime greatsword raise!
	# Follow-through stops cleanly at cumulative +14 deg (world blade ~ +50 deg -> blade tip safely above floor y=1466!).
	var ombro := _eval_joint_whip(t,
		0.0,
		-40.5,  # bold unlocked overhead raise!
		-14.5,  # extended explosive impact strike at t=0.48s
		-1.5,   # grounded low follow-through stop (blade tip stays cleanly above floor!)
		0.20, 0.28, 0.47, 0.59, 0.72, 0.96
	)
	var braco := _eval_joint_whip(t,
		0.0,
		-21.5,
		-10.5,
		1.5,
		0.22, 0.305, 0.48, 0.60, 0.73, 0.96
	)
	var antebraco := _eval_joint_whip(t,
		0.0,
		-23.5,
		-11.5,
		0.5,
		0.23, 0.33, 0.485, 0.61, 0.74, 0.97
	)
	var mao := _eval_joint_whip(t,
		0.0,
		-24.0,
		-6.5,
		2.0,
		0.24, 0.355, 0.49, 0.615, 0.74, 0.97
	)
	var empunhadura := _eval_joint_whip(t,
		0.0,
		-12.0,
		-1.0,
		1.5,
		0.25, 0.375, 0.495, 0.62, 0.74, 0.97
	)

	var espada := 0.0
	if not reduced and t >= 0.47 and t <= 0.58:
		var u_ring := (t - 0.47) / 0.11
		espada = sin(u_ring * TAU * 2.5) * exp(-4.8 * u_ring) * 1.6

	return {
		"ombro": clampf(ombro, -46.0, 8.0),
		"braco": clampf(braco, -24.0, 12.0),
		"antebraco": clampf(antebraco, -26.0, 12.0),
		"mao": clampf(mao, -26.0, 20.0),
		"empunhadura": clampf(empunhadura, -14.0, 14.0),
		"espada": clampf(espada, -2.0, 2.0)
	}


func _eval_joint_whip(
	t: float,
	v_rest: float,
	v_windup: float,
	v_impact: float,
	v_follow: float,
	t_windup_peak: float,
	t_whip_start: float,
	t_impact: float,
	t_follow_peak: float,
	t_recover_start: float,
	t_recover_end: float
) -> float:
	if t < t_windup_peak:
		return lerpf(v_rest, v_windup, _ease_in_out_cubic(t / maxf(0.001, t_windup_peak)))
	elif t < t_whip_start:
		var u := (t - t_windup_peak) / maxf(0.001, t_whip_start - t_windup_peak)
		return v_windup * (1.0 + 0.025 * sin(u * PI))
	elif t < t_impact:
		var u := (t - t_whip_start) / maxf(0.001, t_impact - t_whip_start)
		return lerpf(v_windup, v_impact, _ease_in_cubic(u))
	elif t < t_follow_peak:
		var u := (t - t_impact) / maxf(0.001, t_follow_peak - t_impact)
		return lerpf(v_impact, v_follow, _ease_out_cubic(u))
	elif t < t_recover_start:
		var u := (t - t_follow_peak) / maxf(0.001, t_recover_start - t_follow_peak)
		return lerpf(v_follow, v_follow * 0.85, _ease_in_out_cubic(u))
	elif t < t_recover_end:
		var u := (t - t_recover_start) / maxf(0.001, t_recover_end - t_recover_start)
		return lerpf(v_follow * 0.85, v_rest, _ease_in_out_cubic(u))
	return v_rest


func _eval_offhand_chain(t: float) -> Dictionary:
	var ombro := 0.0
	var braco := 0.0
	var antebraco := 0.0
	var mao := 0.0

	if t < 0.22:
		var u := _ease_in_out_cubic(t / 0.22)
		ombro = lerpf(0.0, -6.5, u)
		braco = lerpf(0.0, -6.0, u)
		antebraco = lerpf(0.0, -4.5, u)
		mao = lerpf(0.0, -16.0, u)
	elif t < 0.56:
		var u := _ease_in_out_cubic((t - 0.22) / 0.34)
		ombro = lerpf(-6.5, 34.0, u)
		braco = lerpf(-6.0, 26.0, u)
		antebraco = lerpf(-4.5, 29.0, u)
		mao = lerpf(-16.0, 26.0, u)
	elif t < 0.72:
		var u := _ease_out_cubic((t - 0.56) / 0.16)
		ombro = lerpf(34.0, 26.0, u)
		braco = lerpf(26.0, 20.0, u)
		antebraco = lerpf(29.0, 22.0, u)
		mao = lerpf(26.0, 16.0, u)
	elif t < 0.96:
		var u := _ease_in_out_cubic((t - 0.72) / 0.24)
		ombro = lerpf(26.0, 0.0, u)
		braco = lerpf(20.0, 0.0, u)
		antebraco = lerpf(22.0, 0.0, u)
		mao = lerpf(16.0, 0.0, u)

	return {
		"ombro": clampf(ombro, -8.0, 36.0),
		"braco": clampf(braco, -8.0, 28.0),
		"antebraco": clampf(antebraco, -6.0, 32.0),
		"mao": clampf(mao, -25.0, 35.0)
	}


# ==============================================================================
# HYBRID "EXECUTE" BIOMECHANICAL CURVES (28-BONE LAUNCH + CLIMAX + 28-BONE 2-BEAT RECOVERY)
# ==============================================================================
func _eval_exec_pelvis_world(t: float) -> Vector2:
	# 0.00-0.16s: Explosive deep coil crouch + launch stride start (real 28-bone!)
	# 0.16-0.64s: Authored two-handed dash to +262 stage px (rig x=1330) & molten impact
	# 0.64-1.04s: Real 28-bone grounded 2-beat step-back recovery (1330 -> 530)!
	var px := QUADRIL_REST.x
	var py := QUADRIL_REST.y

	if t < 0.11:
		var u := _ease_in_out_cubic(t / 0.11)
		px = lerpf(530.0, 446.0, u)
		py = lerpf(665.0, 708.0, u)
	elif t < 0.22:
		var u := _ease_in_cubic((t - 0.11) / 0.11)
		px = lerpf(446.0, 520.0, u)
		py = lerpf(708.0, 696.0, u)
	elif t < 0.47:
		var u := _ease_in_out_cubic((t - 0.22) / 0.25)
		px = lerpf(520.0, 1330.0, u)
		py = lerpf(696.0, 710.0, u) - 10.0 * sin(u * PI)
	elif t < 0.64:
		var u := (t - 0.47) / 0.17
		px = 1330.0 + 30.0 * sin(u * PI)
		py = lerpf(710.0, 706.0, u)
	elif t < 0.96:
		# Real physical 2-beat step-back recovery on live 28-bone rig!
		var u := (t - 0.64) / 0.32
		px = lerpf(1330.0, 530.0, _ease_in_out_cubic(u))
		var step_bob := -9.5 * sin(u * PI) + 4.2 * sin(u * TAU)
		py = lerpf(706.0, 665.0, _ease_out_cubic(u)) + step_bob * (1.0 - smoothstep(0.76, 1.0, u))
	else:
		px = 530.0
		py = 665.0

	return Vector2(px, py)


func _eval_exec_rear_foot_world(t: float) -> Dictionary:
	var fx := DIR_SOLE_REST.x
	var fy := DIR_SOLE_REST.y
	var pitch := 0.0
	var pivot_toe := false

	if t < 0.12:
		# Rear boot stays glued to stone during explosive crouch coil
		fx = DIR_SOLE_REST.x
		fy = DIR_SOLE_REST.y
		pitch = 0.0
	elif t < 0.20:
		# Explosive toe push-off launching forward!
		var u := smoothstep(0.12, 0.20, t)
		fx = DIR_SOLE_REST.x
		fy = DIR_SOLE_REST.y
		pitch = 22.0 * u
		pivot_toe = true
	elif t < 0.64:
		# Track into forward lunge anchor during authored climax so rig is 100% planted when crossfading back!
		var u := smoothstep(0.20, 0.48, t)
		fx = lerpf(DIR_SOLE_REST.x, 1020.0, u)
		fy = DIR_SOLE_REST.y
		pitch = lerpf(16.0, 4.0, u)
		pivot_toe = pitch > 1.0
	elif t < 0.83:
		# Beat A of 2-beat recovery: rear boot lifts cleanly and plants at exact rest home!
		var u := (t - 0.64) / 0.19
		fx = lerpf(1020.0, DIR_SOLE_REST.x, _ease_in_out_cubic(u))
		fy = DIR_SOLE_REST.y - 56.0 * sin(u * PI)
		pitch = lerpf(4.0, 0.0, u) - 8.5 * sin(u * PI)
		pivot_toe = false
	else:
		fx = DIR_SOLE_REST.x
		fy = DIR_SOLE_REST.y
		pitch = 0.0

	return {"pos": Vector2(fx, fy), "pitch": pitch, "pivot_toe": pivot_toe}


func _eval_exec_front_foot_world(t: float) -> Dictionary:
	var fx := ESQ_SOLE_REST.x
	var fy := ESQ_SOLE_REST.y
	var pitch := 0.0
	var pivot_toe := false

	if t < 0.10:
		fx = ESQ_SOLE_REST.x
		fy = ESQ_SOLE_REST.y
	elif t < 0.20:
		# Front boot starts aggressive forward launch stride on live 28-bone rig!
		var u := _ease_out_cubic((t - 0.10) / 0.10)
		fx = lerpf(ESQ_SOLE_REST.x, 825.0, u)
		fy = ESQ_SOLE_REST.y - 26.0 * sin(u * PI)
		pitch = -6.0 * sin(u * PI)
	elif t < 0.72:
		# Planted forward anchor matching 04_liberacao's front lunge boot for zero-pop blend back!
		var u := smoothstep(0.20, 0.45, t)
		fx = lerpf(825.0, 1590.0, u)
		fy = ESQ_SOLE_REST.y
		var push_u := smoothstep(0.65, 0.72, t)
		pitch = 11.0 * push_u
		pivot_toe = push_u > 0.1
	elif t < 0.94:
		# Beat B of 2-beat recovery: front boot pushes off stone, retracts cleanly & plants at rest home!
		var u := (t - 0.72) / 0.22
		fx = lerpf(1590.0, ESQ_SOLE_REST.x, _ease_in_out_cubic(u))
		fy = ESQ_SOLE_REST.y - 44.0 * sin(u * PI)
		pitch = lerpf(11.0, 0.0, u) + 5.5 * sin(u * PI)
	else:
		fx = ESQ_SOLE_REST.x
		fy = ESQ_SOLE_REST.y
		pitch = 0.0

	return {"pos": Vector2(fx, fy), "pitch": pitch, "pivot_toe": pivot_toe}


func _eval_exec_torso_deg(t: float) -> float:
	if t < 0.16:
		return lerpf(0.0, -10.5, _ease_in_out_cubic(t / 0.16))
	elif t < 0.58:
		return lerpf(-10.5, 14.5, smoothstep(0.20, 0.46, t))
	elif t < 0.70:
		return lerpf(14.5, 10.5, _ease_out_cubic((t - 0.58) / 0.12))
	elif t < 0.96:
		return lerpf(10.5, 0.0, _ease_in_out_cubic((t - 0.70) / 0.26))
	return 0.0


func _eval_exec_sword_chain(t: float) -> Dictionary:
	# 0.00-0.19s: explosive overhead coil matching 03_antecipacao!
	# 0.58-0.70s: low diagonal follow-through matching 04_liberacao's downward cleave!
	# 0.70-0.96s: crisp athletic return to idle guard!
	var ombro := 0.0
	var braco := 0.0
	var antebraco := 0.0
	var mao := 0.0
	var empunhadura := 0.0

	if t < 0.18:
		var u := _ease_in_out_cubic(t / 0.18)
		ombro = lerpf(0.0, -42.0, u)
		braco = lerpf(0.0, -22.0, u)
		antebraco = lerpf(0.0, -24.0, u)
		mao = lerpf(0.0, -24.0, u)
		empunhadura = lerpf(0.0, -12.0, u)
	elif t < 0.58:
		var u := smoothstep(0.32, 0.48, t)
		ombro = lerpf(-42.0, 5.5, u)
		braco = lerpf(-22.0, 5.0, u)
		antebraco = lerpf(-24.0, 3.0, u)
		mao = lerpf(-24.0, 4.0, u)
		empunhadura = lerpf(-12.0, 3.0, u)
	elif t < 0.70:
		var u := _ease_out_cubic((t - 0.58) / 0.12)
		ombro = lerpf(5.5, 4.0, u)
		braco = lerpf(5.0, 3.8, u)
		antebraco = lerpf(3.0, 2.5, u)
		mao = lerpf(4.0, 3.0, u)
		empunhadura = lerpf(3.0, 2.0, u)
	elif t < 0.96:
		var u := _ease_in_out_cubic((t - 0.70) / 0.26)
		ombro = lerpf(4.0, 0.0, u)
		braco = lerpf(3.8, 0.0, u)
		antebraco = lerpf(2.5, 0.0, u)
		mao = lerpf(3.0, 0.0, u)
		empunhadura = lerpf(2.0, 0.0, u)

	return {
		"ombro": clampf(ombro, -46.0, 8.0),
		"braco": clampf(braco, -24.0, 12.0),
		"antebraco": clampf(antebraco, -26.0, 12.0),
		"mao": clampf(mao, -26.0, 20.0),
		"empunhadura": clampf(empunhadura, -14.0, 14.0),
		"espada": 0.0
	}


func _eval_exec_offhand_chain(t: float) -> Dictionary:
	var ombro := 0.0
	var braco := 0.0
	var antebraco := 0.0
	var mao := 0.0

	if t < 0.18:
		# Off-hand reaches forward toward sword hilt matching 03_antecipacao two-hand grip!
		var u := _ease_in_out_cubic(t / 0.18)
		ombro = lerpf(0.0, -7.5, u)
		braco = lerpf(0.0, -7.0, u)
		antebraco = lerpf(0.0, -5.5, u)
		mao = lerpf(0.0, -18.0, u)
	elif t < 0.68:
		var u := smoothstep(0.56, 0.68, t)
		ombro = lerpf(24.0, 28.0, u)
		braco = lerpf(18.0, 22.0, u)
		antebraco = lerpf(20.0, 24.0, u)
		mao = lerpf(14.0, 18.0, u)
	elif t < 0.96:
		var u := _ease_in_out_cubic((t - 0.68) / 0.28)
		ombro = lerpf(28.0, 0.0, u)
		braco = lerpf(22.0, 0.0, u)
		antebraco = lerpf(24.0, 0.0, u)
		mao = lerpf(18.0, 0.0, u)

	return {
		"ombro": clampf(ombro, -8.0, 36.0),
		"braco": clampf(braco, -8.0, 28.0),
		"antebraco": clampf(antebraco, -6.0, 32.0),
		"mao": clampf(mao, -25.0, 35.0)
	}


# ==============================================================================
# ANALYTICAL 2-BONE LEG IK WITH MICRO SOCKET-TUCK PRE-COMPENSATION
# ==============================================================================
func _solve_leg_ik(
	is_dir: bool,
	hip_pos: Vector2,
	sole_target: Vector2,
	foot_pitch_deg: float,
	pivot_toe: bool
) -> Dictionary:
	var l1 := DIR_L1 if is_dir else ESQ_L1
	var l2 := DIR_L2 if is_dir else ESQ_L2
	var th1_rest := DIR_TH1_REST_DEG if is_dir else ESQ_TH1_REST_DEG
	var th2_rest := DIR_TH2_REST_DEG if is_dir else ESQ_TH2_REST_DEG
	var ankle_to_sole := DIR_ANKLE_TO_SOLE if is_dir else ESQ_ANKLE_TO_SOLE
	var ankle_to_toe := DIR_ANKLE_TO_TOE if is_dir else ESQ_ANKLE_TO_TOE

	var pitch_rad := deg_to_rad(foot_pitch_deg)
	var target_ankle: Vector2
	if pivot_toe:
		var toe_world := sole_target + (ankle_to_toe - ankle_to_sole)
		target_ankle = toe_world - ankle_to_toe.rotated(pitch_rad)
	else:
		target_ankle = sole_target - ankle_to_sole.rotated(pitch_rad)

	var sol := _solve_2bone_raw(hip_pos, target_ankle, l1, l2, th1_rest, th2_rest, foot_pitch_deg, is_dir)
	var p_tuck := _tuck_perna(is_dir, sol.perna)
	var b_tuck := _tuck_bota(is_dir, sol.bota)

	var thigh_rad := deg_to_rad(sol.coxa)
	var shin_rad := deg_to_rad(sol.coxa + sol.perna)
	var tuck_shift_rig := p_tuck.rotated(thigh_rad) + b_tuck.rotated(shin_rad)
	var comp_scale := 1.0 if is_dir else 0.72
	sol = _solve_2bone_raw(hip_pos, target_ankle - tuck_shift_rig * comp_scale, l1, l2, th1_rest, th2_rest, foot_pitch_deg, is_dir)
	sol["perna_tuck"] = _tuck_perna(is_dir, sol.perna)
	sol["bota_tuck"] = _tuck_bota(is_dir, sol.bota)
	return sol


func _solve_2bone_raw(
	hip: Vector2,
	target_ankle: Vector2,
	l1: float,
	l2: float,
	th1_rest_deg: float,
	th2_rest_deg: float,
	foot_pitch_deg: float,
	is_dir: bool
) -> Dictionary:
	var min_d := absf(l1 - l2) + 8.0
	var max_d := l1 + l2 - 0.6
	var vec := target_ankle - hip
	var d := clampf(vec.length(), min_d, max_d)
	var base := atan2(vec.y, vec.x)

	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var cos_b := clampf((l1 * l1 + l2 * l2 - d * d) / (2.0 * l1 * l2), -1.0, 1.0)
	var alpha := acos(cos_a)
	var beta := acos(cos_b)

	var thigh_w := base - alpha
	var shin_w := thigh_w + (PI - beta)

	var coxa_deg := rad_to_deg(thigh_w) - th1_rest_deg
	var perna_deg := rad_to_deg(shin_w - thigh_w) - (th2_rest_deg - th1_rest_deg)

	# Limites da passada longa. O joelho acompanha a bota ao mudar o apoio.
	if preview_k01 and _actor.has("space") and _strike_initialized and last_mode in ["attack","execute"]:
		coxa_deg = clampf(coxa_deg,-89.0,46.0)
		perna_deg = clampf(perna_deg,-15.0,118.0)
		return {"coxa":coxa_deg, "perna":perna_deg, "bota":foot_pitch_deg-coxa_deg-perna_deg}
	# Post-surgery unlocked zero-seam leg limits (joint_limits_kaelen_v2.json):
	#   perna_dir [-15, +38], perna_esq [-12, +35], bota_dir [-24, +28], bota_esq [-18, +28]
	if is_dir:
		coxa_deg = clampf(coxa_deg, -35.0, 35.0)
		perna_deg = clampf(perna_deg, -15.0, 38.0)
	else:
		coxa_deg = clampf(coxa_deg, -38.0, 35.0)
		perna_deg = clampf(perna_deg, -12.0, 35.0)

	var bota_deg := -(coxa_deg + perna_deg) + foot_pitch_deg
	if is_dir:
		bota_deg = clampf(bota_deg, -24.0, 28.0)
	else:
		bota_deg = clampf(bota_deg, -18.0, 28.0)

	return {"coxa": coxa_deg, "perna": perna_deg, "bota": bota_deg}


# ==============================================================================
# PROPORTIONAL MICRO SOCKET-TUCKS (FROM AUDITED joint_limits_kaelen_v2.json)
# ==============================================================================
func _tuck_tronco(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(4.0, 10.0) * clampf(-deg / 12.0, 0.0, 1.0)
	return Vector2(-6.0, 12.0) * clampf(deg / 16.0, 0.0, 1.0)


func _tuck_cabeca(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(4.0, 4.0) * clampf(-deg / 15.0, 0.0, 1.0)
	return Vector2.ZERO


func _tuck_ombro_dir(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-4.0, -4.0) * clampf(-deg / 42.0, 0.0, 1.0)
	return Vector2(4.0, -2.0) * clampf(deg / 8.0, 0.0, 1.0)


func _tuck_braco_dir(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-4.0, -6.0) * clampf(-deg / 24.0, 0.0, 1.0)
	return Vector2(4.0, -3.0) * clampf(deg / 12.0, 0.0, 1.0)


func _tuck_antebraco_dir(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-6.0, -6.0) * clampf(-deg / 26.0, 0.0, 1.0)
	return Vector2(4.0, -3.0) * clampf(deg / 12.0, 0.0, 1.0)


func _tuck_ombro_esq(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-10.0, 0.0) * clampf(-deg / 8.0, 0.0, 1.0)
	return Vector2.ZERO


func _tuck_braco_esq(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-6.0, 0.0) * clampf(-deg / 8.0, 0.0, 1.0)
	return Vector2.ZERO


func _tuck_antebraco_esq(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-6.0, -4.0) * clampf(-deg / 6.0, 0.0, 1.0)
	return Vector2.ZERO


func _tuck_mao_esq(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-3.0, -3.0) * clampf(-deg / 25.0, 0.0, 1.0)
	return Vector2.ZERO


func _tuck_perna(is_dir: bool, deg: float) -> Vector2:
	if deg <= 0.0:
		return Vector2.ZERO
	if is_dir:
		return Vector2(-3.0, -8.0) * clampf(deg / 38.0, 0.0, 1.0)
	return Vector2(4.0, -6.0) * clampf(deg / 35.0, 0.0, 1.0)


func _tuck_bota(is_dir: bool, deg: float) -> Vector2:
	if is_dir:
		if deg < 0.0:
			return Vector2(-2.0, -5.0) * clampf(-deg / 24.0, 0.0, 1.0)
		return Vector2(2.0, -5.0) * clampf(deg / 28.0, 0.0, 1.0)
	if deg < 0.0:
		return Vector2(-4.0, -4.0) * clampf(-deg / 18.0, 0.0, 1.0)
	return Vector2.ZERO


# ==============================================================================
# 2ND-ORDER DAMPED SPRING CLOTH & HAIR PHYSICS
# ==============================================================================
func _step_cloth_and_hair_springs(
	t: float,
	dt: float,
	clock: float,
	pelvis_x: float,
	torso_deg: float,
	ombro_dir_deg: float,
	idle_pose: Dictionary,
	env: float,
	motion_s: float
) -> void:
	var vx := 0.0
	var ax := 0.0
	var torso_omega := 0.0
	var safe_dt := clampf(dt, 0.0, 0.10)
	if safe_dt > 0.0005:
		vx = clampf((pelvis_x - _prev_pelvis_x) / safe_dt, -4800.0, 4800.0)
		ax = clampf((vx - _prev_pelvis_vx) / safe_dt, -38000.0, 38000.0)
		torso_omega = clampf((torso_deg - _prev_torso_deg) / safe_dt, -280.0, 280.0)
		_prev_pelvis_x = pelvis_x
		_prev_pelvis_vx = vx
		_prev_torso_deg = torso_deg

	var drag_n := clampf(vx / 3200.0, -1.2, 1.2)
	var brake_whip := clampf(-ax / 24000.0, -1.2, 1.3)
	var flutter := sin(clock * 14.0 + t * 10.0) * 0.65 * motion_s
	var stop_billow := _pulse(t, 0.45, 0.56, 0.78) * motion_s
	var coil_drag := _pulse(t, 0.02, 0.18, 0.30) * motion_s

	var targets := {
		"capa_tras": (6.4 * drag_n - 8.0 * stop_billow + 3.8 * coil_drag - 0.015 * torso_omega + 1.2 * flutter) * motion_s,
		"scarf_tail": (14.5 * drag_n - 16.0 * stop_billow + 8.0 * coil_drag - 0.032 * torso_omega + 2.2 * flutter) * motion_s,
		"pontas_tecido": (3.8 * drag_n - 3.6 * stop_billow + 1.8 * coil_drag + 0.55 * flutter) * motion_s,
		"cabelo_traseiro": (-8.4 * drag_n + 6.8 * stop_billow - 3.2 * coil_drag + 0.020 * torso_omega + 1.0 * flutter) * motion_s,
		"pontas_cabelo": (-12.5 * drag_n + 5.0 * stop_billow - 4.4 * coil_drag + 0.028 * torso_omega + 1.4 * flutter) * motion_s
	}

	if safe_dt > 0.0005:
		var substeps := maxi(1, ceili(safe_dt * 120.0))
		var sub_dt := safe_dt / float(substeps)
		for key in _springs:
			var sp: Dictionary = _springs[key]
			var target: float = float(targets[key]) + (brake_whip * 2.5 if key == "scarf_tail" else 0.0)
			for _s in range(substeps):
				var acc: float = sp.k * (target - sp.val) - sp.d * sp.vel
				sp.vel += acc * sub_dt
				sp.val = clampf(sp.val + sp.vel * sub_dt, sp.min, sp.max)

	var j := _bones
	j.capa_tras.rotation_degrees = clampf(lerpf(idle_pose["capa_tras"], float(_springs["capa_tras"].val), env), -10.0, 12.0)
	var arm_raise_c := clampf(-ombro_dir_deg / 42.0, 0.0, 1.0)
	j.capa_tras.position = _rest_pos["capa_tras"] + Vector2(10.0, -5.0) * arm_raise_c * env
	j.pontas_tecido.rotation_degrees = clampf(lerpf(idle_pose["pontas_tecido"], float(_springs["pontas_tecido"].val), env), -5.0, 6.0)
	j.cabelo_traseiro.rotation_degrees = clampf(lerpf(idle_pose["cabelo_traseiro"], float(_springs["cabelo_traseiro"].val), env), -15.0, 10.0)
	j.pontas_cabelo.rotation_degrees = clampf(lerpf(idle_pose["pontas_cabelo"], float(_springs["pontas_cabelo"].val), env), -18.0, 6.0)

	# Post-surgery scarf tail has its extended shoulder root baked directly into 21_faixa_carmesim!
	# Anchor smoothly behind shoulder blade on tronco (NEVER chasing rotated arm into empty air!).
	var scarf_deg := lerpf(idle_pose["faixa_carmesim"], float(_springs["scarf_tail"].val), env)
	j.faixa_carmesim.rotation_degrees = scarf_deg
	last_scarf_tail_deg = scarf_deg
	if _scarf_tail_pivot != null:
		_scarf_tail_pivot.position = _scarf_anchor + Vector2(6.0, -5.0) * arm_raise_c * env
		_scarf_tail_pivot.rotation_degrees = clampf(scarf_deg, -18.0, 22.0)


# ==============================================================================
# DYNAMIC BLADE-TIP GLOW (CRIMSON FOR ATTACK, MOLTEN GOLD-CRIMSON FOR EXECUTE)
# ==============================================================================
func _update_blade_tip_glow(
	t: float,
	reduced: bool,
	is_exec: bool,
	_rig_w: float,
	_offset: Vector2
) -> void:
	if _blade_tip_glow == null:
		return
	var glow_a := 0.0
	if is_exec:
		glow_a = _pulse(t, 0.04, 0.28, 0.64) * (0.62 if reduced else 0.96)
	else:
		glow_a = _pulse(t, 0.36, 0.48, 0.62) * (0.45 if reduced else 0.72)

	if glow_a <= 0.01:
		_blade_tip_glow.visible = false
		return

	_blade_tip_glow.visible = true
	_blade_tip_glow.position = last_sword_tip
	var pulse_s := 1.0 + 0.12 * sin(_clock * 18.0) * (0.35 if reduced else 1.0)
	var base_s := (0.95 + 0.55 * _pulse(t, 0.38, 0.48, 0.60)) if is_exec else (0.58 + 0.34 * glow_a)
	_blade_tip_glow.scale = Vector2.ONE * base_s * pulse_s
	if is_exec:
		_blade_tip_glow.modulate = Color(1.0, 0.72, 0.32, glow_a)
	else:
		_blade_tip_glow.modulate = Color(1.0, 0.32, 0.24, glow_a)


# ==============================================================================
# REAL-TIME CATMULL-ROM SMOOTHED SWORD BLADE RIBBON SMEAR
# ==============================================================================
func _update_sword_trail(t: float, clock: float, reduced: bool) -> void:
	if _trail_mesh_node == null or _trail_mesh == null:
		return

	if t < 0.355:
		_trail_samples.clear()
		_clear_trail_mesh()
		return
	var overhead := preview_k01 and last_mode=="execute" and _actor.has("space")
	var slash_env := smoothstep(0.360, 0.405, t) * (1.0 - smoothstep(0.545, 0.655, t))
	if overhead:
		slash_env = smoothstep(0.392,0.457,t)*(1.0-smoothstep(0.532,0.628,t))
	if slash_env <= 0.005:
		_trail_samples.clear()
		_clear_trail_mesh()
		return

	if t > _last_sample_t + 0.001:
		_last_sample_t = t
		var blade_dir := last_sword_tip - last_sword_base
		var tip_ext := last_sword_tip + blade_dir * 0.035
		var base_ext := last_sword_base + blade_dir * 0.08
		_trail_samples.push_front({
			"base": base_ext,
			"tip": tip_ext,
			"t": t
		})
		while _trail_samples.size() > TRAIL_MAX_RAW:
			_trail_samples.pop_back()

	while _trail_samples.size() > 2 and (t - float(_trail_samples[_trail_samples.size() - 1].t)) > TRAIL_MAX_AGE:
		_trail_samples.pop_back()

	if _trail_samples.size() < 2:
		_clear_trail_mesh()
		return

	var smooth_bases: Array[Vector2] = []
	var smooth_tips: Array[Vector2] = []
	var smooth_u: Array[float] = []
	var n := _trail_samples.size()

	for i in range(n - 1):
		var p0_b: Vector2 = _trail_samples[maxi(0, i - 1)].base
		var p1_b: Vector2 = _trail_samples[i].base
		var p2_b: Vector2 = _trail_samples[i + 1].base
		var p3_b: Vector2 = _trail_samples[mini(n - 1, i + 2)].base

		var p0_t: Vector2 = _trail_samples[maxi(0, i - 1)].tip
		var p1_t: Vector2 = _trail_samples[i].tip
		var p2_t: Vector2 = _trail_samples[i + 1].tip
		var p3_t: Vector2 = _trail_samples[mini(n - 1, i + 2)].tip

		var t1: float = float(_trail_samples[i].t)
		var t2: float = float(_trail_samples[i + 1].t)

		for s in range(TRAIL_SUBSTEPS):
			var frac := float(s) / float(TRAIL_SUBSTEPS)
			smooth_bases.append(_catmull_rom(p0_b, p1_b, p2_b, p3_b, frac))
			smooth_tips.append(_catmull_rom(p0_t, p1_t, p2_t, p3_t, frac))
			smooth_u.append(clampf((t - lerpf(t1, t2, frac)) / TRAIL_MAX_AGE, 0.0, 1.0))

	var last_s: Dictionary = _trail_samples[n - 1]
	smooth_bases.append(last_s.base)
	smooth_tips.append(last_s.tip)
	smooth_u.append(clampf((t - float(last_s.t)) / TRAIL_MAX_AGE, 0.0, 1.0))

	# Enquanto a malha se forma, a amostra mais antiga já precisa terminar
	# transparente. A idade real continua avançando na saída do golpe.
	if preview_k01 and _actor.has("space"):
		var span := maxf(smooth_u[-1],0.0001)
		for i in smooth_u.size():
			smooth_u[i] /= span
	var pts := smooth_bases.size()
	if pts < 2:
		_clear_trail_mesh()
		return

	var verts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	verts.resize((pts - 1) * 6)
	uvs.resize((pts - 1) * 6)
	cols.resize((pts - 1) * 6)

	var idx := 0
	for k in range(pts - 1):
		var b0 := smooth_bases[k]
		var t0 := smooth_tips[k]
		var b1 := smooth_bases[k + 1]
		var t1 := smooth_tips[k + 1]
		var u0 := smooth_u[k]
		var u1 := smooth_u[k + 1]

		var seg_speed := clampf(t0.distance_to(t1) / 14.0, 0.45, 1.35)
		var c0 := Color(1.0, 1.0, 1.0, clampf(slash_env * seg_speed, 0.0, 1.0))
		var c1 := Color(1.0, 1.0, 1.0, clampf(slash_env * seg_speed * (1.0 - 0.15 * u1), 0.0, 1.0))

		verts[idx] = b0
		uvs[idx] = Vector2(u0, 0.0)
		cols[idx] = c0
		idx += 1

		verts[idx] = t0
		uvs[idx] = Vector2(u0, 1.0)
		cols[idx] = c0
		idx += 1

		verts[idx] = t1
		uvs[idx] = Vector2(u1, 1.0)
		cols[idx] = c1
		idx += 1

		verts[idx] = b0
		uvs[idx] = Vector2(u0, 0.0)
		cols[idx] = c0
		idx += 1

		verts[idx] = t1
		uvs[idx] = Vector2(u1, 1.0)
		cols[idx] = c1
		idx += 1

		verts[idx] = b1
		uvs[idx] = Vector2(u1, 0.0)
		cols[idx] = c1
		idx += 1

	_trail_mesh.clear_surfaces()
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_COLOR] = cols
	_trail_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)

	var impact_heat := _pulse(t, 0.42, 0.48, 0.60)
	_trail_mat.set_shader_parameter("flow_time", clock)
	_trail_mat.set_shader_parameter("intensity", (0.86 if reduced else 1.24) * slash_env)
	_trail_mat.set_shader_parameter("impact_heat", impact_heat * (0.50 if reduced else 1.05))
	_trail_mat.set_shader_parameter("motion_scale", 0.35 if reduced else 1.0)
	if overhead:
		if not _vertical_mat:
			_vertical_mat = ShaderMaterial.new()
			_vertical_mat.shader = preload("res://assets/d10/overhead.gdshader")
			_vertical_mat.set_shader_parameter("pigment",preload("res://assets/d10/k_execucao.png"))
		_vertical_mat.set_shader_parameter("exposure",0.42 if reduced else 1.0)
		_vertical_mat.set_shader_parameter("heat",impact_heat)
		_trail_mesh_node.material = _vertical_mat
	else:
		_trail_mesh_node.material = _trail_mat
	_trail_mesh_node.visible = true
	last_trail_points = pts


# ==============================================================================
# HELPERS & EASING
# ==============================================================================
func _capture_idle_pose() -> Dictionary:
	var j := _bones
	return {
		"quadril_pos": j.quadril.position,
		"coxa_dir": j.coxa_dir.rotation_degrees,
		"perna_dir": j.perna_dir.rotation_degrees,
		"bota_dir": j.bota_dir.rotation_degrees,
		"coxa_esq": j.coxa_esq.rotation_degrees,
		"perna_esq": j.perna_esq.rotation_degrees,
		"bota_esq": j.bota_esq.rotation_degrees,
		"tronco": j.tronco.rotation_degrees,
		"tronco_scale": j.tronco.scale,
		"pescoco": j.pescoco.rotation_degrees,
		"cabeca": j.cabeca.rotation_degrees,
		"franja": j.franja.rotation_degrees,
		"capa_frente": j.capa_frente.rotation_degrees,
		"ombro_dir": j.ombro_dir.rotation_degrees,
		"braco_dir": j.braco_dir.rotation_degrees,
		"antebraco_dir": j.antebraco_dir.rotation_degrees,
		"mao_dir": j.mao_dir.rotation_degrees,
		"espada": j.espada.rotation_degrees,
		"ombro_esq": j.ombro_esq.rotation_degrees,
		"braco_esq": j.braco_esq.rotation_degrees,
		"antebraco_esq": j.antebraco_esq.rotation_degrees,
		"mao_esq": j.mao_esq.rotation_degrees,
		"capa_tras": j.capa_tras.rotation_degrees,
		"faixa_carmesim": j.faixa_carmesim.rotation_degrees,
		"pontas_tecido": j.pontas_tecido.rotation_degrees,
		"cabelo_traseiro": j.cabelo_traseiro.rotation_degrees,
		"pontas_cabelo": j.pontas_cabelo.rotation_degrees
	}


func _crossfade_pair(u: float) -> Vector2:
	var c := clampf(u, 0.0, 1.0)
	var a_in := smoothstep(0.0, 1.0, c)
	var a_out := 1.0 - a_in * a_in
	return Vector2(a_out, a_in)


func _rig_to_stage(rig_pos: Vector2, holder_pos: Vector2) -> Vector2:
	return holder_pos + rig_pos * STAGE_SCALE


func _catmull_rom(p0: Vector2, p1: Vector2, p2: Vector2, p3: Vector2, u: float) -> Vector2:
	var u2 := u * u
	var u3 := u2 * u
	return 0.5 * (
		(2.0 * p1)
		+ (-p0 + p2) * u
		+ (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2
		+ (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u3
	)


func _pulse(t: float, a: float, b: float, c: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(b, c, t))


func _ease_in_cubic(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	return c * c * c


func _ease_out_cubic(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	var inv := 1.0 - c
	return 1.0 - inv * inv * inv


func _ease_in_out_cubic(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	return 4.0 * c * c * c if c < 0.5 else 1.0 - pow(-2.0 * c + 2.0, 3.0) * 0.5


func _ease_in_out_quart(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	return 8.0 * c * c * c * c if c < 0.5 else 1.0 - pow(-2.0 * c + 2.0, 4.0) * 0.5


func _pose_legacy_arm(t: float, reduced: bool, idle_pose: Dictionary, env: float) -> void:
	var j := _bones
	# 3. Unlocked 6-joint kinematic sword whip (ombro_dir -> -40.5 deg bold overhead windup!)
	var arm := _eval_sword_chain(t, reduced)
	j.ombro_dir.rotation_degrees = lerpf(idle_pose["ombro_dir"], arm.ombro, env)
	j.braco_dir.rotation_degrees = lerpf(idle_pose["braco_dir"], arm.braco, env)
	j.antebraco_dir.rotation_degrees = lerpf(idle_pose["antebraco_dir"], arm.antebraco, env)
	j.mao_dir.rotation_degrees = lerpf(idle_pose["mao_dir"], arm.mao, env)
	j.empunhadura.rotation_degrees = lerpf(0.0, arm.empunhadura, env)
	j.espada.rotation_degrees = lerpf(idle_pose["espada"], arm.espada, env)

	j.ombro_dir.position = _rest_pos["ombro_dir"] + _tuck_ombro_dir(j.ombro_dir.rotation_degrees) * env
	j.braco_dir.position = _rest_pos["braco_dir"] + _tuck_braco_dir(j.braco_dir.rotation_degrees) * env
	j.antebraco_dir.position = _rest_pos["antebraco_dir"] + _tuck_antebraco_dir(j.antebraco_dir.rotation_degrees) * env

	# 4. Off-hand counterweight arm
	var off := _eval_offhand_chain(t)
	_apply_offhand(idle_pose, env, off)
