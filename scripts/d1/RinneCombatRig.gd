extends RefCounted
## Physical 28-bone defensive & impact-resistance combat animator for Rinne (Phase 5.94D.4 Path B).
## Features:
## - World-space grounded analytical 2-bone leg IK from audited joint_limits_rinne.json (zero floating boots)
## - Unlocked post-surgery shield chain (-35..-38 deg fortress raise, +12..+18 deg heavy recoil snap)
## - 2nd-order damped spring cloth/ribbon/hair physics driven by body inertia & shockwaves
## - Four 100% 28-bone physical actions (rig_alpha == 1.0, ZERO stiff static-pose snaps!):
##     1. "guard"        ("Guarda do Farol", 0.95s, impact t=0.38..0.40s)
##     2. "block_impact" ("Resistencia ao Impacto", 0.78s — instant lock + kinetic recoil + dominance shove!)
##     3. "calm"         ("Respiracao Serena", 0.95s — serene elevated sanctuary poise)
##     4. "hit"          (Unshielded stagger back, 0.58s — grounded foot skid + recoil + crisp recovery)

const CardMotion = preload("res://scripts/d1/RinneCardMotion.gd")
const Armor = preload("res://scripts/d1/RinneArmor.gd")
var costume := Armor.new()
const STAGE_SCALE := 0.307939
const DEFAULT_GROUND := Vector2(112.0, 293.0)

# Audited rest rig geometry (1024x1536 rig space, from joint_limits_rinne.json)
const QUADRIL_REST := Vector2(525.0, 720.0)

# Screen-LEFT REAR leg (z=12..14, foreground sole y=1466.0, stage y=744.44)
const DIR_HIP_OFFSET := Vector2(-67.0, 165.0)
const DIR_L1 := 171.977
const DIR_L2 := 296.978
const DIR_TH1_REST_DEG := 98.696
const DIR_TH2_REST_DEG := 102.445
const DIR_SOLE_REST := Vector2(347.6, 1466.0)
const DIR_ANKLE_TO_SOLE := Vector2(-20.4, 121.0)
const DIR_ANKLE_TO_TOE := Vector2(14.0, 115.0)

# Screen-RIGHT FRONT leg (z=9..11, background sole y=1420.0, stage y=730.27)
const ESQ_HIP_OFFSET := Vector2(33.0, 165.0)
const ESQ_L1 := 161.245
const ESQ_L2 := 290.689
const ESQ_TH1_REST_DEG := 82.875
const ESQ_TH2_REST_DEG := 86.055
const ESQ_SOLE_REST := Vector2(667.08, 1420.0)
const ESQ_ANKLE_TO_SOLE := Vector2(69.08, 85.0)
const ESQ_ANKLE_TO_TOE := Vector2(104.0, 78.0)

# Audited kite shield local coordinates inside j["escudo"] (anchor=[129, 261])
const ESCUDO_CENTER_LOCAL := Vector2(-14.73, -7.79)
const ESCUDO_TOP_RIM_LOCAL := Vector2(5.08, -260.0)
const ESCUDO_FRONT_FACE_LOCAL := Vector2(66.0, -32.0)

const TUCK_BONES := [
	"tronco", "cabeca",
	"ombro_dir", "braco_dir", "antebraco_dir",
	"ombro_esq", "braco_esq", "antebraco_esq",
	"perna_dir", "bota_dir",
	"perna_esq", "bota_esq"
]

var _stage: Node2D
var _actor: Dictionary
var _bones: Dictionary
var _rest_pos: Dictionary
var _ground_pos: Vector2 = DEFAULT_GROUND
var _z_actor: int = 8
var _clock: float = 0.0

# 2nd-order damped springs for cloak, tabard, ribbons & hair
var _springs: Dictionary = {}
var _prev_pelvis_x := 525.0
var _prev_pelvis_vx := 0.0
var _prev_torso_deg := 0.0
var _action_initialized := false
var _last_action_time := -1.0
var _active_action := ""
var _fx_flags: Dictionary = {}

# Reusable zero-allocation combat VFX nodes (crest flash, parry ring, parry sparks, stone skid dust)
var _add_mat: CanvasItemMaterial
var _crest_tex: GradientTexture2D
var _ring_tex: GradientTexture2D
var _spark_tex: GradientTexture2D
var _shield_crest_glow: Sprite2D
var _parry_ring: Sprite2D
var _p_parry_sparks: CPUParticles2D
var _p_boot_dust: CPUParticles2D

# Live telemetry exposed via get_debug_state()
var last_action := "idle"
var last_phase := "idle"
var last_rig_alpha := 1.0
var last_hip_pos := QUADRIL_REST
var last_dir_foot_world := DIR_SOLE_REST
var last_esq_foot_world := ESQ_SOLE_REST
var last_shield_center_stage := Vector2(212.16, 544.65)
var last_shield_face_stage := Vector2(238.0, 535.0)
var last_shield_cum_deg := 0.0
var last_offset_x := 0.0

# Peak motion metrics for QA probes
var _stat_shield_min := 0.0
var _stat_shield_max := 0.0
var _stat_perna_dir_max := 0.0
var _stat_perna_esq_max := 0.0
var _stat_quadril_drop_max := 0.0


func setup(actor: Dictionary, stage_node: Node2D, z_actor: int = 8) -> void:
	_stage = stage_node
	_actor = actor
	_bones = actor.bones
	_rest_pos = actor.rest_pos
	_z_actor = z_actor
	if actor.has("root") and actor.root is Node2D:
		_ground_pos = (actor.root as Node2D).position
	else:
		_ground_pos = DEFAULT_GROUND

	costume.setup(_bones)
	_setup_vfx(z_actor)
	_init_springs()
	_reset_stats()


func _setup_vfx(z_actor: int) -> void:
	if _shield_crest_glow != null and is_instance_valid(_shield_crest_glow):
		return
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	_crest_tex = GradientTexture2D.new()
	_crest_tex.width = 160
	_crest_tex.height = 160
	_crest_tex.fill = GradientTexture2D.FILL_RADIAL
	_crest_tex.fill_from = Vector2(0.5, 0.5)
	_crest_tex.fill_to = Vector2(1.0, 0.5)
	_crest_tex.gradient = Gradient.new()
	_crest_tex.gradient.offsets = PackedFloat32Array([0.0, 0.30, 0.68, 1.0])
	_crest_tex.gradient.colors = PackedColorArray([
		Color(1.0, 0.98, 0.88, 1.0),
		Color(1.0, 0.84, 0.42, 0.70),
		Color(0.62, 0.92, 1.0, 0.18),
		Color(0.62, 0.92, 1.0, 0.0)
	])

	_ring_tex = GradientTexture2D.new()
	_ring_tex.width = 256
	_ring_tex.height = 256
	_ring_tex.fill = GradientTexture2D.FILL_RADIAL
	_ring_tex.fill_from = Vector2(0.5, 0.5)
	_ring_tex.fill_to = Vector2(1.0, 0.5)
	_ring_tex.gradient = Gradient.new()
	_ring_tex.gradient.offsets = PackedFloat32Array([0.0, 0.78, 0.86, 0.92, 1.0])
	_ring_tex.gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 0.96, 0.82, 0.88),
		Color(1.0, 0.80, 0.42, 0.36),
		Color(1.0, 0.80, 0.42, 0.0)
	])

	_spark_tex = GradientTexture2D.new()
	_spark_tex.width = 24
	_spark_tex.height = 24
	_spark_tex.fill = GradientTexture2D.FILL_RADIAL
	_spark_tex.fill_from = Vector2(0.5, 0.5)
	_spark_tex.fill_to = Vector2(1.0, 0.5)
	_spark_tex.gradient = Gradient.new()
	_spark_tex.gradient.offsets = PackedFloat32Array([0.0, 0.40, 1.0])
	_spark_tex.gradient.colors = PackedColorArray([Color.WHITE, Color(1.0, 0.92, 0.62, 0.75), Color(1.0, 0.82, 0.35, 0.0)])

	_shield_crest_glow = Sprite2D.new()
	_shield_crest_glow.name = "rinne_shield_crest_glow"
	_shield_crest_glow.texture = _crest_tex
	_shield_crest_glow.material = _add_mat
	_shield_crest_glow.z_index = z_actor + 30
	_shield_crest_glow.visible = false
	_stage.add_child(_shield_crest_glow)

	_parry_ring = Sprite2D.new()
	_parry_ring.name = "rinne_parry_ring"
	_parry_ring.texture = _ring_tex
	_parry_ring.material = _add_mat
	_parry_ring.z_index = z_actor + 31
	_parry_ring.visible = false
	_stage.add_child(_parry_ring)

	_p_parry_sparks = CPUParticles2D.new()
	_p_parry_sparks.name = "rinne_parry_sparks"
	_p_parry_sparks.texture = _spark_tex
	_p_parry_sparks.amount = 18
	_p_parry_sparks.lifetime = 0.42
	_p_parry_sparks.preprocess = 0.045
	_p_parry_sparks.one_shot = true
	_p_parry_sparks.explosiveness = 0.76
	_p_parry_sparks.emitting = false
	_p_parry_sparks.visible = false
	_p_parry_sparks.z_index = z_actor + 32
	_p_parry_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_p_parry_sparks.emission_sphere_radius = 28.0
	_p_parry_sparks.direction = Vector2(0.85, -0.45)
	_p_parry_sparks.spread = 70.0
	_p_parry_sparks.initial_velocity_min = 190.0
	_p_parry_sparks.initial_velocity_max = 430.0
	_p_parry_sparks.gravity = Vector2(0.0, 340.0)
	_p_parry_sparks.damping_min = 65.0
	_p_parry_sparks.damping_max = 125.0
	_p_parry_sparks.scale_amount_min = 0.24
	_p_parry_sparks.scale_amount_max = 0.58
	_p_parry_sparks.material = _add_mat
	var sp_grad := Gradient.new()
	sp_grad.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	sp_grad.colors = PackedColorArray([Color(1.0, 0.98, 0.86, 0.92), Color(1.0, 0.80, 0.36, 0.65), Color(0.60, 0.92, 1.0, 0.0)])
	_p_parry_sparks.color_ramp = sp_grad
	_stage.add_child(_p_parry_sparks)

	_p_boot_dust = CPUParticles2D.new()
	_p_boot_dust.name = "rinne_boot_skid_dust"
	_p_boot_dust.texture = _spark_tex
	_p_boot_dust.amount = 10
	_p_boot_dust.lifetime = 0.44
	_p_boot_dust.preprocess = 0.05
	_p_boot_dust.one_shot = true
	_p_boot_dust.explosiveness = 0.78
	_p_boot_dust.emitting = false
	_p_boot_dust.visible = false
	_p_boot_dust.z_index = z_actor + 26
	_p_boot_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_p_boot_dust.emission_rect_extents = Vector2(26.0, 6.0)
	_p_boot_dust.direction = Vector2(-0.85, -0.45)
	_p_boot_dust.spread = 38.0
	_p_boot_dust.initial_velocity_min = 65.0
	_p_boot_dust.initial_velocity_max = 155.0
	_p_boot_dust.gravity = Vector2(0.0, 50.0)
	_p_boot_dust.damping_min = 50.0
	_p_boot_dust.damping_max = 95.0
	_p_boot_dust.scale_amount_min = 0.42
	_p_boot_dust.scale_amount_max = 0.88
	var d_grad := Gradient.new()
	d_grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	d_grad.colors = PackedColorArray([Color(0.56, 0.62, 0.74, 0.34), Color(0.46, 0.52, 0.64, 0.18), Color(0.40, 0.46, 0.58, 0.0)])
	_p_boot_dust.color_ramp = d_grad
	_stage.add_child(_p_boot_dust)


func _init_springs() -> void:
	_springs = {
		"capa_tras": {"val": 0.0, "vel": 0.0, "k": 64.0, "d": 9.8, "min": -11.8, "max": 17.8},
		"capa_frente": {"val": 0.0, "vel": 0.0, "k": 110.0, "d": 13.5, "min": -2.8, "max": 2.8},
		"pontas_tecido": {"val": 0.0, "vel": 0.0, "k": 85.0, "d": 11.2, "min": -9.8, "max": 13.8},
		"fitas_cabelo": {"val": 0.0, "vel": 0.0, "k": 92.0, "d": 10.2, "min": -11.8, "max": 21.8},
		"cabelo_traseiro": {"val": 0.0, "vel": 0.0, "k": 115.0, "d": 13.0, "min": -7.8, "max": 11.8},
		"pontas_cabelo": {"val": 0.0, "vel": 0.0, "k": 96.0, "d": 11.2, "min": -9.8, "max": 13.8}
	}


func _reset_stats() -> void:
	_stat_shield_min = 0.0
	_stat_shield_max = 0.0
	_stat_perna_dir_max = 0.0
	_stat_perna_esq_max = 0.0
	_stat_quadril_drop_max = 0.0


func reset(actor: Dictionary = {}) -> void:
	if not actor.is_empty():
		_actor = actor
		if actor.has("bones"):
			_bones = actor.bones
		if actor.has("rest_pos"):
			_rest_pos = actor.rest_pos
	_action_initialized = false
	_active_action = ""
	_fx_flags.clear()
	last_action = "idle"
	last_phase = "idle"
	last_rig_alpha = 1.0
	last_hip_pos = QUADRIL_REST
	last_dir_foot_world = DIR_SOLE_REST
	last_esq_foot_world = ESQ_SOLE_REST
	last_shield_cum_deg = 0.0
	last_offset_x = 0.0
	_prev_pelvis_x = QUADRIL_REST.x
	_prev_pelvis_vx = 0.0
	_prev_torso_deg = 0.0
	_init_springs()
	_reset_stats()
	restore_idle_state()


## Rinne respira mais devagar que Kaelen. A mão do escudo conserva a guarda
## enquanto o braço da espada e as fitas acompanham o deslocamento do tronco.
func apply_rest_pose(clock: float, motion_s: float, brace: float = 0.0, entry_focus: float = 0.0) -> void:
	var j := _bones
	var focus := smoothstep(0.0, 1.0, maxf(entry_focus,float(_actor.get("focus_w", 0.0))))
	var recovery := float(_actor.get("follow_through", 0.0)) * sin(float(_actor.get("follow_time", 0.0)) * 11.4)
	var phase := clock * 1.56 + 0.18 * sin(clock * 0.66 + 0.4)
	var breath := (sin(phase) - 0.16 * sin(phase * 2.0)) * (1.0 - 0.38 * focus)
	var arm := sin(phase - 0.32) * (1.0 - 0.48 * focus)

	_plant_stance(focus * motion_s,brace)
	var lean := (-0.90 * breath + 0.34 * sin(clock * 0.71) + 2.35 * focus - 1.55 * recovery) * motion_s
	j.tronco.rotation_degrees = lean + 1.8 * brace
	j.tronco.scale = Vector2(1.0 + 0.004 * breath * motion_s, 1.0 + 0.015 * breath * motion_s)
	j.pescoco.rotation_degrees = -0.33 * lean
	j.cabeca.rotation_degrees = -0.52 * lean + (0.49 * sin(phase - 0.72) - 0.60 * focus) * motion_s

	j.ombro_dir.rotation_degrees = (0.94 * arm - 2.1 * focus + 1.2 * recovery) * motion_s
	j.braco_dir.rotation_degrees = (0.48 * arm - 2.75 * focus + 1.5 * recovery) * motion_s
	j.antebraco_dir.rotation_degrees = (0.82 * sin(phase - 0.72) - 3.6 * focus + 2.0 * recovery) * motion_s
	j.mao_escudo_dir.rotation_degrees = (-0.54 * arm - 1.6 * focus + 1.1 * recovery) * motion_s
	j.escudo.rotation_degrees = (1.0 * sin(phase - 0.90) - 2.1 * focus + 1.45 * recovery) * motion_s
	j.ombro_esq.rotation_degrees = (-1.0 * arm - 1.4 * focus) * motion_s
	j.braco_esq.rotation_degrees = (-0.88 * arm - 2.1 * focus + 1.6 * recovery) * motion_s
	j.antebraco_esq.rotation_degrees = (0.48 * arm - 3.25 * focus + 1.9 * recovery) * motion_s
	j.mao_esq.rotation_degrees = (-0.68 * sin(phase - 0.79) - 1.8 * focus + 1.2 * recovery) * motion_s
	j.espada.rotation_degrees = (-1.26 * sin(phase - 1.16) - 4.35 * focus + 2.6 * recovery) * motion_s

	var wind := clock * 1.49 + 0.32 * sin(clock * 0.71) - 0.33
	var ripple := clock * 3.41 + 0.60 * sin(clock * 0.95) - 0.75
	j.capa_frente.rotation_degrees = (1.24 * sin(wind) + 0.46 * sin(ripple) + 1.35 * recovery) * motion_s
	# O peso da barra segue a recuperação do tronco com atraso.
	var age := maxf(0.0,float(_actor.get("follow_time",0.0))-0.078)
	var hem := float(_actor.get("follow_through",0.0)) * sin(age*12.0)
	j.capa_tras.rotation_degrees = (4.75 * sin(wind - 0.42) + 1.52 * sin(ripple - 0.84) + 1.8 * focus + 7.0 * hem + 3.6 * brace) * motion_s
	j.pontas_tecido.rotation_degrees = (4.05 * sin(wind - 0.74) + 1.5 * sin(ripple - 1.53) + 5.25 * hem + 2.0 * brace) * motion_s
	j.fitas_cabelo.rotation_degrees = (7.0 * sin(wind - 0.38) + 2.25 * sin(ripple - 1.01) + 6.8 * recovery) * motion_s
	j.franja.rotation_degrees = (0.94 * sin(wind - 0.16) + 0.54 * sin(ripple - 0.38)) * motion_s
	j.cabelo_traseiro.rotation_degrees = (1.65 * sin(wind - 0.15) + 0.38 * sin(ripple) + 1.45 * recovery) * motion_s
	j.pontas_cabelo.rotation_degrees = (3.1 * sin(wind - 0.55) + 1.15 * sin(ripple - 0.87) + 2.9 * recovery) * motion_s


# Durante a respiração os pés ficam no ponto de repouso. Na preparação usamos
# a mesma cadeia de duas articulações da ação, sem deslocar o apoio das botas.
func _plant_stance(weight: float, brace: float = 0.0) -> void:
	var pelvis := QUADRIL_REST + Vector2(5.8, 4.3) * weight + Vector2(-6.0,16.0) * brace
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


func restore_idle_state() -> void:
	_action_initialized = false
	costume.rest()
	if _shield_crest_glow != null:
		_shield_crest_glow.visible = false
	if _parry_ring != null:
		_parry_ring.visible = false
	if _p_parry_sparks != null:
		_p_parry_sparks.emitting = false
		_p_parry_sparks.visible = false
	if _p_boot_dust != null:
		_p_boot_dust.emitting = false
		_p_boot_dust.visible = false
	for bname in TUCK_BONES:
		if _bones.has(bname) and _rest_pos.has(bname):
			(_bones[bname] as Node2D).position = _rest_pos[bname]
	last_action = "idle"
	last_phase = "idle"
	last_rig_alpha = 1.0
	last_offset_x = 0.0


func update_shield_anchors() -> void:
	if _stage == null or not _stage.is_inside_tree() or not _bones.has("escudo"):
		return
	costume.fit_arms()
	var esc: Node2D = _bones["escudo"]
	last_shield_center_stage = _stage.to_local(esc.to_global(ESCUDO_CENTER_LOCAL))
	last_shield_face_stage = _stage.to_local(esc.to_global(ESCUDO_FRONT_FACE_LOCAL))


func get_debug_state() -> Dictionary:
	var j := _bones
	var active_p := 0
	if _p_parry_sparks != null and _p_parry_sparks.emitting:
		active_p += 1
	if _p_boot_dust != null and _p_boot_dust.emitting:
		active_p += 1
	return {
		"uses_28bone_guard": true,
		"action": last_action,
		"phase": last_phase,
		"rig_alpha": last_rig_alpha,
		"offset_x": last_offset_x,
		"hip_pos": last_hip_pos,
		"rear_foot_rig": last_dir_foot_world,
		"front_foot_rig": last_esq_foot_world,
		"shield_center_stage": last_shield_center_stage,
		"shield_face_stage": last_shield_face_stage,
		"shield_cumulative_deg": last_shield_cum_deg,
		"parry_ring_visible": _parry_ring != null and _parry_ring.visible,
		"crest_glow_visible": _shield_crest_glow != null and _shield_crest_glow.visible,
		"active_particles": active_p,
		"joint_travel": {
			"shield_cum_min": _stat_shield_min,
			"shield_cum_max": _stat_shield_max,
			"perna_dir_max": _stat_perna_dir_max,
			"perna_esq_max": _stat_perna_esq_max,
			"quadril_drop_max": _stat_quadril_drop_max
		},
		"bones_live": {
			"ombro_dir": (j["ombro_dir"] as Node2D).rotation_degrees if j.has("ombro_dir") else 0.0,
			"braco_dir": (j["braco_dir"] as Node2D).rotation_degrees if j.has("braco_dir") else 0.0,
			"antebraco_dir": (j["antebraco_dir"] as Node2D).rotation_degrees if j.has("antebraco_dir") else 0.0,
			"escudo": (j["escudo"] as Node2D).rotation_degrees if j.has("escudo") else 0.0,
			"perna_dir": (j["perna_dir"] as Node2D).rotation_degrees if j.has("perna_dir") else 0.0,
			"perna_esq": (j["perna_esq"] as Node2D).rotation_degrees if j.has("perna_esq") else 0.0,
			"tronco": (j["tronco"] as Node2D).rotation_degrees if j.has("tronco") else 0.0
		}
	}


# ==============================================================================
# MAIN PER-FRAME 28-BONE COMBAT ACTION SOLVER
# Supports: "guard" (0.95s), "block_impact" (0.78s), "calm" (0.95s), "hit" (0.58s)
# ==============================================================================
func update_action(
	actor: Dictionary,
	act_name: String,
	t: float,
	delta: float,
	motion_s: float,
	reduced: bool,
	meta: Dictionary = {}
) -> Dictionary:
	if not actor.is_empty():
		_actor = actor
		_bones = actor.bones
		_rest_pos = actor.rest_pos
	var holder: Node2D = _actor.root
	var pivot: Node2D = _actor.pivot
	var eff_motion := 0.50 if reduced else clampf(motion_s, 0.25, 1.0)
	_clock += maxf(0.0, delta)

	var idle_pose := _capture_idle_pose()

	var restarted := t < _last_action_time
	_last_action_time = t
	if not _action_initialized or _active_action != act_name or restarted or t <= 0.0005:
		_action_initialized = true
		_active_action = act_name
		_fx_flags.clear()
		_reset_stats()
		_prev_pelvis_x = QUADRIL_REST.x
		_prev_pelvis_vx = 0.0
		_prev_torso_deg = idle_pose["tronco"]
		for key in _springs:
			var sp: Dictionary = _springs[key]
			sp.val = clampf(float(idle_pose.get(key, 0.0)), float(sp.min), float(sp.max))
			sp.vel = 0.0
		if _shield_crest_glow != null:
			_shield_crest_glow.visible = false
		if _parry_ring != null:
			_parry_ring.visible = false

	last_action = act_name
	last_rig_alpha = 1.0
	if act_name != "guard" or reduced or not CardMotion.KEYS.has(meta.get("card_id","")):
		costume.rest()

	match act_name:
		"guard":
			var card_id := String(meta.get("card_id", ""))
			if CardMotion.KEYS.has(card_id) and not reduced:
				return _solve_card(card_id, t, delta, idle_pose, holder, pivot)
			return _solve_guard(t, delta, eff_motion, reduced, idle_pose, holder, pivot)
		"block_impact":
			return _solve_block_impact(t, delta, eff_motion, reduced, idle_pose, holder, pivot, meta)
		"calm":
			return _solve_calm(t, delta, eff_motion, reduced, idle_pose, holder, pivot)
		"hit":
			return _solve_hit(t, delta, eff_motion, reduced, idle_pose, holder, pivot)
		_:
			restore_idle_state()
			update_shield_anchors()
			return {
				"action": act_name,
				"phase": "idle",
				"offset": Vector2.ZERO,
				"rig_alpha": 1.0,
				"pose_weights": {},
				"pivot_scale": Vector2.ONE,
				"pivot_rot": 0.0,
				"tint_color": Color.WHITE,
				"tint_mix": 0.0,
				"shield_center_stage": last_shield_center_stage,
				"shield_face_stage": last_shield_face_stage,
				"rear_boot_stage": _rig_to_stage(DIR_SOLE_REST, _ground_pos),
				"front_boot_stage": _rig_to_stage(ESQ_SOLE_REST, _ground_pos),
				"active_vfx": []
			}


# Cada braço parte de uma orientação absoluta da arma. A rotação do
# tronco e do cotovelo não se soma de novo à face do escudo ou ao fio.
func _pose_arm(idle: Dictionary, env: float, pose: Vector3, shield: bool, turn: float) -> void:
	var joints := ["ombro_dir","braco_dir","antebraco_dir","mao_escudo_dir","escudo"] if shield else ["ombro_esq","braco_esq","antebraco_esq","mao_esq","espada"]
	var shoulder := pose.x - float(_bones.tronco.rotation_degrees)
	var forearm := pose.y - pose.x
	# O pulso absorve parte do giro. O cabo gira ao redor da palma
	# e a face do escudo conserva a orientação projetada.
	var wrist := clampf(pose.z - pose.y, -14.0, 14.0) if shield else clampf(0.54 * (pose.z - pose.y), -32.0, 32.0)
	var angles := [shoulder, 0.0, forearm, wrist, pose.z - pose.y - wrist]
	for i in 5:
		var joint: Node2D = _bones[joints[i]]
		joint.rotation_degrees = lerpf(idle[joints[i]], angles[i], env)
	for i in 3:
		_bones[joints[i]].position = _rest_pos[joints[i]]
	_bones[joints[0]].position.x += turn * env
	if shield:
		last_shield_cum_deg = shoulder + pose.z - pose.x


func _solve_card(id: String, t: float, dt: float, idle: Dictionary, holder: Node2D, pivot: Node2D) -> Dictionary:
	var pose := CardMotion.pose(id, t)
	last_phase = pose.phase
	var body: Vector3 = pose.body
	var env := smoothstep(0.0, 0.07, t) * (1.0 - smoothstep(0.82, 0.94, t))
	var pelvis: Vector2 = idle.quadril_pos.lerp(QUADRIL_REST + Vector2(body.x, body.y), env)
	var advance := Vector2(pelvis.x - QUADRIL_REST.x, 0.0)
	var offset := advance * STAGE_SCALE
	holder.position = _ground_pos + offset
	pivot.scale = Vector2.ONE
	pivot.rotation = 0.0
	_bones.quadril.position = pelvis - advance
	var front: Vector2 = ESQ_SOLE_REST + pose.step
	# A pelve já está interpolada. Interpolar de novo os ângulos do joelho
	# depois de resolver a cadeia deslocaria as botas no início e no retorno.
	_apply_leg_ik(idle, 1.0, DIR_SOLE_REST - advance, 0.0, false, front - advance, 0.0, false, true)
	_apply_torso_and_head(idle, env, body.z, 1.0, 1.0, -0.65 * body.z, 18.0)
	_pose_arm(idle, env, pose.shield, true, pose.turn.x)
	_pose_arm(idle, env, pose.sword, false, pose.turn.y)

	var contact := _pulse(t, 0.32, 0.38, 0.51)
	var drive := clampf(body.x / 120.0, 0.0, 1.0)
	var wind := drive + 0.30 * contact
	_step_cloth_springs(t, dt, pelvis.x, _bones.tronco.rotation_degrees, idle, env, 1.0,
		12.0 * wind, -1.9 * wind, 8.0 * wind, 14.0 * wind, 5.0 * wind, 7.0 * wind)
	var landing := _rig_to_stage(front, _ground_pos)
	# A simulação 3D já contém o atraso da capa. Não repetir o impulso
	# das molas de ação que continuam a movimentar cabelo e fitas.
	_bones.capa_tras.rotation_degrees = lerpf(idle.capa_tras, -body.z * 0.72, env)
	costume.drape(pose.cloth, env)
	if t >= pose.plant and not _fx_flags.has("guard_plant_dust"):
		_fx_flags["guard_plant_dust"] = true
		_fire_boot_dust(landing, Vector2(-0.85, -0.45), false, 7)
	update_shield_anchors()
	var glow := 0.12 * env + 0.18 * contact
	_update_crest_glow(glow, 0.68 + 0.18 * contact, Color(1.0, 0.90, 0.52, glow), false)
	_record_telemetry(pelvis, DIR_SOLE_REST, front, offset.x)
	return {
		"action": "guard", "phase": last_phase, "offset": offset,
		"rig_alpha": 1.0, "pose_weights": {}, "uses_28bone_guard": true,
		"shield_center_stage": last_shield_center_stage, "shield_face_stage": last_shield_face_stage,
		"rear_boot_stage": _rig_to_stage(DIR_SOLE_REST, _ground_pos), "front_boot_stage": landing,
		"tint_color": Color(1.06, 1.03, 0.95), "tint_mix": 0.28 * contact
	}


# ==============================================================================
# Guarda genérica para as demais cartas e ações sem carta.
# ==============================================================================
func _solve_guard(
	t: float,
	delta: float,
	motion_s: float,
	reduced: bool,
	idle_pose: Dictionary,
	holder: Node2D,
	pivot: Node2D
) -> Dictionary:
	var env := smoothstep(0.0, 0.045, t) * (1.0 - smoothstep(0.88, 0.95, t))

	var phase := "guard_raise"
	if t < 0.22:
		phase = "guard_raise"
	elif t < 0.62:
		phase = "guard_hold"
	else:
		phase = "guard_recover"
	last_phase = phase

	# Grounded forward stride (+31 px stage -> +100.7 px rig!) + deep athletic knee drop (+32 px)
	var pelvis_w := QUADRIL_REST
	var dir_pos := DIR_SOLE_REST
	var dir_pitch := 0.0
	var dir_toe := false
	var esq_pos := ESQ_SOLE_REST
	var esq_pitch := 0.0
	var esq_toe := false

	if t < 0.22:
		var u := _ease_out_cubic(t / 0.22)
		pelvis_w = Vector2(lerpf(525.0, 626.0, u), lerpf(720.0, 748.0, u))
		# Rear boot stays planted while front boot strides decisively forward & plants firmly!
		dir_pos = Vector2(lerpf(DIR_SOLE_REST.x, 424.0, smoothstep(0.08, 0.22, t)), DIR_SOLE_REST.y)
		if t >= 0.08 and t < 0.20:
			var du := (t - 0.08) / 0.12
			dir_pos.y = DIR_SOLE_REST.y - 24.0 * sin(du * PI)
		var fu := _ease_out_cubic(t / 0.20)
		esq_pos = Vector2(lerpf(ESQ_SOLE_REST.x, 804.0, fu), ESQ_SOLE_REST.y - 34.0 * sin(clampf(t / 0.20, 0.0, 1.0) * PI))
		esq_pitch = -6.0 * sin(clampf(t / 0.20, 0.0, 1.0) * PI)
	elif t < 0.62:
		# Fortress hold with subtle micro-weight settle & beacon surge at t=0.38..0.42s
		var settle := sin((t - 0.22) / 0.40 * PI)
		var beacon_lock := _pulse(t, 0.32, 0.39, 0.54)
		pelvis_w = Vector2(626.0 + 4.0 * beacon_lock, 748.0 + 4.0 * settle + 2.5 * beacon_lock)
		dir_pos = Vector2(424.0, DIR_SOLE_REST.y)
		esq_pos = Vector2(804.0, ESQ_SOLE_REST.y)
	elif t < 0.92:
		var u := _ease_in_out_cubic((t - 0.62) / 0.30)
		pelvis_w = Vector2(lerpf(626.0, 525.0, u), lerpf(748.0, 720.0, u) - 5.0 * sin(u * PI))
		# Beat A: rear boot returns (0.62..0.78), Beat B: front boot returns (0.72..0.90)
		var du := clampf((t - 0.62) / 0.16, 0.0, 1.0)
		dir_pos = Vector2(lerpf(424.0, DIR_SOLE_REST.x, _ease_in_out_cubic(du)), DIR_SOLE_REST.y - 26.0 * sin(du * PI))
		var fu := clampf((t - 0.72) / 0.18, 0.0, 1.0)
		esq_pos = Vector2(lerpf(804.0, ESQ_SOLE_REST.x, _ease_in_out_cubic(fu)), ESQ_SOLE_REST.y - 30.0 * sin(fu * PI))
		esq_pitch = 5.0 * sin(fu * PI)
	else:
		pelvis_w = QUADRIL_REST
		dir_pos = DIR_SOLE_REST
		esq_pos = ESQ_SOLE_REST

	var idle_q: Vector2 = idle_pose["quadril_pos"]
	pelvis_w = Vector2(lerpf(idle_q.x, pelvis_w.x, env), lerpf(idle_q.y, pelvis_w.y, env))

	var travel_rig_x := pelvis_w.x - QUADRIL_REST.x
	var offset := Vector2(travel_rig_x * STAGE_SCALE, 0.0)
	holder.position = _ground_pos + offset
	pivot.scale = Vector2.ONE
	pivot.rotation_degrees = 0.0
	_bones.quadril.position = Vector2(QUADRIL_REST.x, pelvis_w.y)

	var dir_sole_local := Vector2(dir_pos.x - travel_rig_x, dir_pos.y)
	var esq_sole_local := Vector2(esq_pos.x - travel_rig_x, esq_pos.y)
	_apply_leg_ik(idle_pose, env, dir_sole_local, dir_pitch, dir_toe, esq_sole_local, esq_pitch, esq_toe)

	# Solid defensive brace lean & determined forward gaze
	var hold_w := smoothstep(0.0, 0.20, t) * (1.0 - smoothstep(0.64, 0.91, t))
	var beacon_pop := _pulse(t, 0.32, 0.39, 0.54)
	var torso_deg := (5.8 * hold_w + 1.8 * beacon_pop)
	var torso_sx := 1.0 + (0.025 * hold_w + 0.015 * beacon_pop) * motion_s
	var torso_sy := 1.0 + (-0.018 * hold_w - 0.012 * beacon_pop) * motion_s
	_apply_torso_and_head(idle_pose, env, torso_deg, torso_sx, torso_sy, -torso_deg * 0.72)

	# DRAMATIC 28-BONE SHIELD LIFT (post-surgery unlocked -35..-38 deg cumulative wall!)
	# Swings arm high & forward across torso while keeping kite shield face boldly upright!
	var lift_u := smoothstep(0.0, 0.19, t) * (1.0 - smoothstep(0.64, 0.91, t))
	var settle_pulse := 1.0 + 0.06 * beacon_pop
	var sh_ombro := -19.0 * lift_u * settle_pulse
	var sh_braco := -12.8 * lift_u * settle_pulse
	var sh_antebraco := -8.2 * lift_u * settle_pulse
	var sh_mao := -3.0 * lift_u
	var sh_escudo := 3.5 * lift_u - 2.5 * beacon_pop
	_apply_shield_chain(idle_pose, env, sh_ombro, sh_braco, sh_antebraco, sh_mao, sh_escudo)

	# Left sword arm draws back poised in guard counter-balance (+deg = back-down!)
	_apply_sword_chain(
		idle_pose, env,
		17.0 * lift_u,
		14.5 * lift_u,
		18.0 * lift_u,
		6.0 * lift_u,
		5.5 * lift_u
	)

	# Radiant beacon wind whipping white cape & red ribbons dramatically upward/back!
	var wind_push := (1.0 * lift_u + 0.55 * beacon_pop) * motion_s
	_step_cloth_springs(t, delta, pelvis_w.x, _bones.tronco.rotation_degrees, idle_pose, env, motion_s,
		14.5 * wind_push,
		-2.2 * lift_u * motion_s,
		10.5 * wind_push,
		18.5 * wind_push,
		8.0 * wind_push,
		10.5 * wind_push
	)

	# Grounded front-boot plant dust puff at t=0.20s
	var front_stage := _rig_to_stage(esq_sole_local, _ground_pos + offset)
	if t >= 0.19 and not _fx_flags.has("guard_plant_dust"):
		_fx_flags["guard_plant_dust"] = true
		_fire_boot_dust(Vector2(front_stage.x, 732.0), Vector2(-0.85, -0.45), reduced, 10)

	# Golden shield-crest pulse harmonizing with Stage's beacon beam & floor runes (keeps engraved cross crisp!)
	update_shield_anchors()
	var crest_a := (0.18 * lift_u + 0.24 * beacon_pop) * (0.60 if reduced else 1.0)
	_update_crest_glow(crest_a, 0.65 + 0.26 * beacon_pop, Color(1.0, 0.90, 0.52, crest_a), reduced)
	if _parry_ring != null:
		_parry_ring.visible = false

	_record_telemetry(pelvis_w, dir_pos, esq_pos, offset.x)

	var active_vfx: Array[String] = []
	if _shield_crest_glow != null and _shield_crest_glow.visible:
		active_vfx.append("rinne_shield_crest_glow")
	if _p_boot_dust != null and _p_boot_dust.emitting:
		active_vfx.append("rinne_boot_skid_dust")

	return {
		"action": "guard",
		"phase": phase,
		"offset": offset,
		"rig_alpha": 1.0,
		"pose_weights": {},
		"pivot_scale": Vector2.ONE,
		"pivot_rot": 0.0,
		"tint_color": Color(1.06, 1.03, 0.95),
		"tint_mix": 0.35 * lift_u,
		"shield_center_stage": last_shield_center_stage,
		"shield_face_stage": last_shield_face_stage,
		"rear_boot_stage": _rig_to_stage(dir_sole_local, _ground_pos + offset),
		"front_boot_stage": front_stage,
		"active_vfx": active_vfx,
		"uses_28bone_guard": true
	}


# ==============================================================================
# ACTION 2: "block_impact" — RESISTENCIA AO IMPACTO (0.78s, 100% 28-BONE)
# Triggered when Predator strikes Rinne's shield (full OR partial block!).
#   0.00-0.08s: Instant fortress lock + heavy kinetic impact shock & rear-boot stone skid
#   0.08-0.36s: Physical resistance (controlled tension tremor + cloak blast) -> forward counter-shove!
#   0.36-0.78s: Grounded recovery step smoothly back onto idle mark!
# ==============================================================================
func _solve_block_impact(
	t: float,
	delta: float,
	motion_s: float,
	reduced: bool,
	idle_pose: Dictionary,
	holder: Node2D,
	pivot: Node2D,
	meta: Dictionary
) -> Dictionary:
	# Instant engagement at t=0.00s so hit-stop freeze captures peak shield-impact shock!
	var exit_env := 1.0 - smoothstep(0.68, 0.78, t)
	var is_partial := bool(meta.get("partial", false))
	var heaviness := 1.15 if is_partial else 1.0

	var phase := "impact_shock"
	if t < 0.08:
		phase = "impact_shock"
	elif t < 0.21:
		phase = "impact_resist"
	elif t < 0.36:
		phase = "impact_pushback"
	else:
		phase = "impact_recover"
	last_phase = phase

	# Kinetic recoil, stone skid, hold, dominance pushback, and grounded step-back recovery
	var shock := (0.78 + 0.22 * smoothstep(0.0, 0.04, t)) * (1.0 - smoothstep(0.08, 0.24, t))
	var resist := smoothstep(0.04, 0.11, t) * (1.0 - smoothstep(0.22, 0.34, t))
	var shove := _pulse(t, 0.19, 0.30, 0.46)
	var tremor := sin(t * 70.0) * (1.0 if not reduced else 0.25) * (0.65 * shock + 0.50 * resist) * motion_s

	# Grounded feet + pelvis (rear boot skids -46 rig px / -14.2 stage px digging into stone!)
	var skid_rig := 46.0 * heaviness
	var pelvis_w := QUADRIL_REST
	var dir_pos := DIR_SOLE_REST
	var dir_pitch := 0.0
	var esq_pos := ESQ_SOLE_REST
	var esq_pitch := 0.0

	if t < 0.08:
		# Heavy kinetic impact knock-skid & deep knee drop (+30..35 px rig -> perna ~ +27..30 deg, ZERO sink!)
		var u := _ease_out_cubic(t / 0.08)
		var skid_u := 0.35 + 0.65 * u
		pelvis_w = Vector2(
			lerpf(536.0, 525.0 - skid_rig * 0.72, skid_u),
			lerpf(742.0, 720.0 + 31.0 * heaviness, skid_u)
		)
		dir_pos = Vector2(DIR_SOLE_REST.x - skid_rig * skid_u, DIR_SOLE_REST.y)
		dir_pitch = -5.5 * skid_u
		esq_pos = Vector2(ESQ_SOLE_REST.x + 42.0 - 16.0 * skid_u, ESQ_SOLE_REST.y)
		esq_pitch = -4.0 * skid_u
	elif t < 0.21:
		# Holding the line against Predator's weight (feet glued to stone, muscles quivering!)
		var u := (t - 0.08) / 0.13
		pelvis_w = Vector2(
			525.0 - skid_rig * 0.72 + 5.0 * u + tremor * 2.2,
			720.0 + 31.0 * heaviness - 3.0 * u + absf(tremor) * 1.4
		)
		dir_pos = Vector2(DIR_SOLE_REST.x - skid_rig, DIR_SOLE_REST.y)
		dir_pitch = -5.5 * (1.0 - 0.3 * u)
		esq_pos = Vector2(ESQ_SOLE_REST.x + 26.0, ESQ_SOLE_REST.y)
		esq_pitch = -3.0 * (1.0 - 0.4 * u)
	elif t < 0.36:
		# Dominance counter-shove: pelvis surges UP and FORWARD asserting control!
		var u := _ease_in_out_cubic((t - 0.21) / 0.15)
		pelvis_w = Vector2(
			lerpf(525.0 - skid_rig * 0.72 + 5.0, 566.0, u),
			lerpf(720.0 + 28.0 * heaviness, 740.0, u)
		)
		dir_pos = Vector2(DIR_SOLE_REST.x - skid_rig, DIR_SOLE_REST.y)
		dir_pitch = lerpf(-3.8, 6.0, u)
		esq_pos = Vector2(lerpf(ESQ_SOLE_REST.x + 26.0, ESQ_SOLE_REST.x + 50.0, u), ESQ_SOLE_REST.y - 12.0 * sin(u * PI))
	elif t < 0.74:
		# Grounded recovery step smoothly back onto idle home mark!
		var u := _ease_in_out_cubic((t - 0.36) / 0.38)
		pelvis_w = Vector2(lerpf(566.0, 525.0, u), lerpf(740.0, 720.0, u) - 5.0 * sin(u * PI))
		# Beat A: rear boot steps forward from skidded mark to rest home (0.36..0.58)
		var du := clampf((t - 0.36) / 0.22, 0.0, 1.0)
		dir_pos = Vector2(lerpf(DIR_SOLE_REST.x - skid_rig, DIR_SOLE_REST.x, _ease_in_out_cubic(du)), DIR_SOLE_REST.y - 26.0 * sin(du * PI))
		dir_pitch = lerpf(6.0, 0.0, du)
		# Beat B: front boot steps back neatly to rest home (0.50..0.72)
		var fu := clampf((t - 0.50) / 0.22, 0.0, 1.0)
		esq_pos = Vector2(lerpf(ESQ_SOLE_REST.x + 50.0, ESQ_SOLE_REST.x, _ease_in_out_cubic(fu)), ESQ_SOLE_REST.y - 22.0 * sin(fu * PI))
	else:
		pelvis_w = QUADRIL_REST
		dir_pos = DIR_SOLE_REST
		esq_pos = ESQ_SOLE_REST

	var idle_q: Vector2 = idle_pose["quadril_pos"]
	pelvis_w = Vector2(lerpf(idle_q.x, pelvis_w.x, exit_env), lerpf(idle_q.y, pelvis_w.y, exit_env))

	var travel_rig_x := pelvis_w.x - QUADRIL_REST.x
	var offset := Vector2(travel_rig_x * STAGE_SCALE, 0.0)
	holder.position = _ground_pos + offset
	pivot.scale = Vector2.ONE
	pivot.rotation_degrees = 0.0
	_bones.quadril.position = Vector2(QUADRIL_REST.x, pelvis_w.y)

	var dir_sole_local := Vector2(dir_pos.x - travel_rig_x, dir_pos.y)
	var esq_sole_local := Vector2(esq_pos.x - travel_rig_x, esq_pos.y)
	_apply_leg_ik(idle_pose, exit_env, dir_sole_local, dir_pitch, dir_pitch > 1.5, esq_sole_local, esq_pitch, false)

	# Torso absorbs blow (-6.8 deg backward brace) -> drives forward (+6.5 deg shove!) while head stays fiercely locked!
	var torso_deg := (-6.8 * heaviness * shock - 4.2 * resist + 6.5 * shove) * exit_env + tremor * 0.7
	var torso_sx := 1.0 + (-0.032 * shock + 0.028 * shove) * motion_s * exit_env
	var torso_sy := 1.0 + (-0.035 * shock + 0.015 * shove) * motion_s * exit_env
	var head_deg := clampf(-torso_deg * 0.88 + 0.5 * shock, -10.0, 12.0)
	_apply_torso_and_head(idle_pose, exit_env, torso_deg, torso_sx, torso_sy, head_deg)

	# Shield chain: ALREADY raised high in fortress guard at t=0.00s -> jolts inward (+10..12 deg recoil snap
	# while staying UP across her chest!) -> shoves powerfully FORWARD asserting dominance!
	var hold_w := 1.0 - smoothstep(0.38, 0.72, t)
	var sh_ombro := (-17.5 * hold_w + 4.5 * heaviness * shock - 2.5 * shove) + tremor * 1.0
	var sh_braco := (-11.5 * hold_w + 3.2 * heaviness * shock - 2.2 * shove) + tremor * 0.7
	var sh_antebraco := (-7.5 * hold_w + 2.5 * heaviness * shock - 2.0 * shove) + tremor * 0.5
	var sh_mao := -2.5 * hold_w + 2.0 * shock
	var sh_escudo := (1.5 * hold_w + 9.5 * heaviness * shock - 5.5 * shove) + tremor * 1.2
	_apply_shield_chain(idle_pose, exit_env, sh_ombro, sh_braco, sh_antebraco, sh_mao, sh_escudo)

	# Sword arm braces strongly backward as counterweight during shock & shove
	_apply_sword_chain(
		idle_pose, exit_env,
		(19.0 * hold_w + 4.0 * shock),
		(16.0 * hold_w + 3.5 * shock),
		(21.0 * hold_w + 4.0 * shock),
		8.0 * hold_w,
		7.0 * hold_w
	)

	# Shockwave blast whips cape & ribbons dramatically backward!
	var blast := (1.15 * shock + 0.85 * resist + 0.45 * shove) * motion_s
	_step_cloth_springs(t, delta, pelvis_w.x, _bones.tronco.rotation_degrees, idle_pose, exit_env, motion_s,
		17.5 * blast,
		-2.6 * shock * motion_s,
		13.0 * blast,
		21.5 * blast,
		11.0 * blast,
		13.5 * blast
	)

	# Instant stone-skid dust + golden parry sparks + expanding parry shockwave ring at t=0.00s!
	update_shield_anchors()
	var rear_stage := _rig_to_stage(dir_sole_local, _ground_pos + offset)
	if not _fx_flags.has("block_impact_burst"):
		_fx_flags["block_impact_burst"] = true
		_fire_parry_sparks(last_shield_face_stage, reduced, 14 if is_partial else 18)
		_fire_boot_dust(Vector2(rear_stage.x, 744.0), Vector2(-0.92, -0.38), reduced, 10)

	# Expanding golden parry ring right on shield front face (0.00..0.34s)
	if _parry_ring != null:
		var ring_u := clampf(t / 0.34, 0.0, 1.0)
		if ring_u < 1.0:
			_parry_ring.visible = true
			_parry_ring.position = last_shield_face_stage
			var r_size := lerpf(56.0, 265.0 if not is_partial else 225.0, _ease_out_cubic(ring_u))
			_parry_ring.scale = Vector2(r_size / 256.0 * 0.72, r_size / 256.0 * 1.15)
			_parry_ring.modulate = Color(1.0, 0.90, 0.54, (1.0 - ring_u) * (0.55 if reduced else 0.92))
		else:
			_parry_ring.visible = false

	# Subtle golden crest flash on impact AND dominance counter-shove (keeps shield engraving 100% sharp!)
	var crest_a := clampf(0.36 * shock + 0.24 * shove, 0.0, 0.40) * (0.58 if reduced else 1.0)
	_update_crest_glow(crest_a, 0.65 + 0.24 * shock + 0.14 * shove, Color(1.0, 0.94, 0.64, crest_a), reduced)

	_record_telemetry(pelvis_w, dir_pos, esq_pos, offset.x)

	var active_vfx: Array[String] = []
	if _shield_crest_glow != null and _shield_crest_glow.visible:
		active_vfx.append("rinne_shield_crest_glow")
	if _parry_ring != null and _parry_ring.visible:
		active_vfx.append("rinne_parry_ring")
	if _p_parry_sparks != null and _p_parry_sparks.emitting:
		active_vfx.append("rinne_parry_sparks")
	if _p_boot_dust != null and _p_boot_dust.emitting:
		active_vfx.append("rinne_boot_skid_dust")

	return {
		"action": "block_impact",
		"phase": phase,
		"offset": offset,
		"rig_alpha": 1.0,
		"pose_weights": {},
		"pivot_scale": Vector2.ONE,
		"pivot_rot": 0.0,
		"tint_color": Color(1.22, 1.12, 0.88) if not is_partial else Color(1.22, 1.02, 0.84),
		"tint_mix": (0.48 * shock + 0.24 * shove) * (0.5 if reduced else 1.0),
		"shield_center_stage": last_shield_center_stage,
		"shield_face_stage": last_shield_face_stage,
		"rear_boot_stage": rear_stage,
		"front_boot_stage": _rig_to_stage(esq_sole_local, _ground_pos + offset),
		"active_vfx": active_vfx,
		"uses_28bone_guard": true
	}


# ==============================================================================
# ACTION 3: "calm" — RESPIRACAO SERENA (0.95s, 100% 28-BONE SANCTUARY POISE)
# ==============================================================================
func _solve_calm(
	t: float,
	delta: float,
	motion_s: float,
	reduced: bool,
	idle_pose: Dictionary,
	holder: Node2D,
	pivot: Node2D
) -> Dictionary:
	var env := smoothstep(0.0, 0.06, t) * (1.0 - smoothstep(0.86, 0.95, t))
	var inhale := _pulse(t, 0.0, 0.32, 0.68)
	var wave_env := smoothstep(0.22, 0.42, t) * (1.0 - smoothstep(0.68, 0.94, t))
	var calm_all := smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.72, 0.94, t))

	var phase := "calm_inhale"
	if t < 0.34:
		phase = "calm_inhale"
	elif t < 0.72:
		phase = "calm_wave"
	else:
		phase = "calm_settle"
	last_phase = phase

	# Graceful grounded stance: subtle knee soften on inhale -> elevated serene sanctuary poise (boots 100% planted!)
	var py := QUADRIL_REST.y + 8.0 * _pulse(t, 0.0, 0.14, 0.30) - 5.5 * (0.6 * inhale + 0.5 * wave_env)
	var px := QUADRIL_REST.x - 10.0 * calm_all
	var idle_q: Vector2 = idle_pose["quadril_pos"]
	var pelvis_w := Vector2(lerpf(idle_q.x, px, env), lerpf(idle_q.y, py, env))

	var travel_rig_x := pelvis_w.x - QUADRIL_REST.x
	var offset := Vector2(travel_rig_x * STAGE_SCALE, 0.0)
	holder.position = _ground_pos + offset
	pivot.scale = Vector2.ONE
	pivot.rotation_degrees = 0.0
	_bones.quadril.position = Vector2(QUADRIL_REST.x, pelvis_w.y)

	var dir_sole_local := Vector2(DIR_SOLE_REST.x - travel_rig_x, DIR_SOLE_REST.y)
	var esq_sole_local := Vector2(ESQ_SOLE_REST.x - travel_rig_x, ESQ_SOLE_REST.y)
	_apply_leg_ik(idle_pose, env, dir_sole_local, 0.0, false, esq_sole_local, 0.0, false)

	# Ceremonial upright chest lift & noble serene head tilt
	var torso_deg := (-5.2 * inhale - 2.4 * wave_env)
	var torso_sx := 1.0 + (0.015 * inhale + 0.008 * wave_env) * motion_s
	var torso_sy := 1.0 + (0.032 * inhale + 0.015 * wave_env) * motion_s
	var head_deg := -4.8 * inhale + 3.2 * wave_env
	_apply_torso_and_head(idle_pose, env, torso_deg, torso_sx, torso_sy, head_deg)

	# Lowered open serene shield (OPPOSITE sign to Guard's forward raise — unmistakably distinct!)
	_apply_shield_chain(
		idle_pose, env,
		6.5 * calm_all,
		4.5 * calm_all,
		4.0 * calm_all,
		2.0 * calm_all,
		5.5 * calm_all
	)

	# Poised ceremonial angled sword salute (unlocked negative = raised gracefully forward-outward!)
	_apply_sword_chain(
		idle_pose, env,
		-11.5 * calm_all - 1.5 * wave_env,
		-10.5 * calm_all - 1.5 * wave_env,
		-13.0 * calm_all - 2.0 * wave_env,
		-6.5 * calm_all,
		-8.0 * calm_all - 1.5 * wave_env
	)

	# Sweeping upward cyan-silver sanctuary breeze across cloak & ribbons
	var breeze := (calm_all + 0.35 * sin(t * 9.5) * calm_all) * motion_s
	_step_cloth_springs(t, delta, pelvis_w.x, _bones.tronco.rotation_degrees, idle_pose, env, motion_s,
		13.5 * breeze,
		-2.4 * inhale * motion_s,
		10.0 * wave_env * motion_s,
		17.5 * breeze,
		7.5 * breeze,
		10.5 * breeze
	)

	update_shield_anchors()
	var crest_a := 0.38 * calm_all * (0.6 if reduced else 1.0)
	_update_crest_glow(crest_a, 0.72 + 0.25 * wave_env, Color(0.56, 0.96, 1.0, crest_a), reduced)
	if _parry_ring != null:
		_parry_ring.visible = false

	_record_telemetry(pelvis_w, DIR_SOLE_REST, ESQ_SOLE_REST, offset.x)

	var active_vfx: Array[String] = []
	if _shield_crest_glow != null and _shield_crest_glow.visible:
		active_vfx.append("rinne_calm_crest_glow")

	return {
		"action": "calm",
		"phase": phase,
		"offset": offset,
		"rig_alpha": 1.0,
		"pose_weights": {},
		"pivot_scale": Vector2.ONE,
		"pivot_rot": 0.0,
		"tint_color": Color(0.86, 1.06, 1.16),
		"tint_mix": 0.42 * calm_all,
		"shield_center_stage": last_shield_center_stage,
		"shield_face_stage": last_shield_face_stage,
		"rear_boot_stage": _rig_to_stage(dir_sole_local, _ground_pos + offset),
		"front_boot_stage": _rig_to_stage(esq_sole_local, _ground_pos + offset),
		"active_vfx": active_vfx,
		"uses_28bone_guard": true
	}


# ==============================================================================
# ACTION 4: "hit" — UNSHIELDED DAMAGE RECOIL (0.58s, 100% 28-BONE)
# ==============================================================================
func _solve_hit(
	t: float,
	delta: float,
	motion_s: float,
	reduced: bool,
	idle_pose: Dictionary,
	holder: Node2D,
	pivot: Node2D
) -> Dictionary:
	var exit_env := 1.0 - smoothstep(0.49, 0.58, t)
	last_phase = "hit"

	# Immediate recoil at t=0.00s for crisp hit-stop registration!
	var recoil := (0.76 + 0.24 * smoothstep(0.0, 0.04, t)) * (1.0 - smoothstep(0.10, 0.52, t))
	var flash := (0.76 * (1.0 - smoothstep(0.0, 0.17, t))) * (0.35 if reduced else 1.0)
	var stagger_rig := 71.5  # -22 px stage stagger back!

	var pelvis_w := Vector2(
		QUADRIL_REST.x - stagger_rig * recoil,
		QUADRIL_REST.y + 24.0 * recoil
	)
	# Rear boot catches stagger backward on stone, front boot skids slightly back (ZERO floating!)
	var dir_pos := Vector2(DIR_SOLE_REST.x - stagger_rig * 0.92 * recoil, DIR_SOLE_REST.y)
	var esq_pos := Vector2(ESQ_SOLE_REST.x - stagger_rig * 0.65 * recoil, ESQ_SOLE_REST.y)
	if t > 0.26 and t < 0.52:
		var ru := (t - 0.26) / 0.26
		dir_pos.y = DIR_SOLE_REST.y - 18.0 * sin(ru * PI)
		esq_pos.y = ESQ_SOLE_REST.y - 14.0 * sin(ru * PI)

	var idle_q: Vector2 = idle_pose["quadril_pos"]
	pelvis_w = Vector2(lerpf(idle_q.x, pelvis_w.x, exit_env), lerpf(idle_q.y, pelvis_w.y, exit_env))

	var travel_rig_x := pelvis_w.x - QUADRIL_REST.x
	var offset := Vector2(travel_rig_x * STAGE_SCALE, 0.0)
	holder.position = _ground_pos + offset
	pivot.scale = Vector2.ONE
	pivot.rotation_degrees = 0.0
	_bones.quadril.position = Vector2(QUADRIL_REST.x, pelvis_w.y)

	var dir_sole_local := Vector2(dir_pos.x - travel_rig_x, dir_pos.y)
	var esq_sole_local := Vector2(esq_pos.x - travel_rig_x, esq_pos.y)
	_apply_leg_ik(idle_pose, exit_env, dir_sole_local, -7.0 * recoil, false, esq_sole_local, -8.0 * recoil, false)

	var torso_deg := -8.8 * recoil
	var torso_sx := 1.0 - 0.032 * recoil * motion_s
	var torso_sy := 1.0 + 0.025 * recoil * motion_s
	_apply_torso_and_head(idle_pose, exit_env, torso_deg, torso_sx, torso_sy, -6.5 * recoil)

	# Shield jolts open/back defensively while sword arm swings out for balance
	_apply_shield_chain(
		idle_pose, exit_env,
		8.5 * recoil,
		6.5 * recoil,
		5.0 * recoil,
		3.0 * recoil,
		9.5 * recoil
	)
	_apply_sword_chain(
		idle_pose, exit_env,
		-10.0 * recoil,
		-9.0 * recoil,
		-11.0 * recoil,
		-6.0 * recoil,
		-7.0 * recoil
	)

	var whip := recoil * motion_s
	_step_cloth_springs(t, delta, pelvis_w.x, _bones.tronco.rotation_degrees, idle_pose, exit_env, motion_s,
		15.5 * whip,
		-2.4 * whip,
		11.5 * whip,
		19.0 * whip,
		9.5 * whip,
		12.0 * whip
	)

	update_shield_anchors()
	var rear_stage := _rig_to_stage(dir_sole_local, _ground_pos + offset)
	if not _fx_flags.has("hit_skid_dust"):
		_fx_flags["hit_skid_dust"] = true
		_fire_boot_dust(Vector2(rear_stage.x, 744.0), Vector2(-0.90, -0.40), reduced, 10)
	if _shield_crest_glow != null:
		_shield_crest_glow.visible = false
	if _parry_ring != null:
		_parry_ring.visible = false

	_record_telemetry(pelvis_w, dir_pos, esq_pos, offset.x)

	var active_vfx: Array[String] = []
	if _p_boot_dust != null and _p_boot_dust.emitting:
		active_vfx.append("rinne_boot_skid_dust")

	return {
		"action": "hit",
		"phase": "hit",
		"offset": offset,
		"rig_alpha": 1.0,
		"pose_weights": {},
		"pivot_scale": Vector2.ONE,
		"pivot_rot": 0.0,
		"tint_color": Color(1.42, 0.72, 0.72),
		"tint_mix": flash,
		"shield_center_stage": last_shield_center_stage,
		"shield_face_stage": last_shield_face_stage,
		"rear_boot_stage": rear_stage,
		"front_boot_stage": _rig_to_stage(esq_sole_local, _ground_pos + offset),
		"active_vfx": active_vfx,
		"uses_28bone_guard": true
	}


# ==============================================================================
# SHARED KINEMATICS, SOCKET TUCKS & 2-BONE ANALYTICAL LEG IK
# ==============================================================================
func _apply_torso_and_head(
	idle_pose: Dictionary,
	env: float,
	torso_deg: float,
	torso_sx: float,
	torso_sy: float,
	head_deg: float,
	max_lean: float = 14.0
) -> void:
	var j := _bones
	j.tronco.rotation_degrees = clampf(lerpf(idle_pose["tronco"], torso_deg, env), -10.0, max_lean)
	var rest_scale: Vector2 = idle_pose["tronco_scale"]
	j.tronco.scale = rest_scale.lerp(Vector2(torso_sx, torso_sy), env)
	j.tronco.position = _rest_pos["tronco"] + _tuck_tronco(j.tronco.rotation_degrees) * env

	var neck_deg := clampf(lerpf(idle_pose["pescoco"], -torso_deg * 0.25, env), -4.0, 6.0)
	j.pescoco.rotation_degrees = neck_deg
	j.cabeca.rotation_degrees = clampf(lerpf(idle_pose["cabeca"], head_deg, env), -10.0, 12.0)
	j.cabeca.position = _rest_pos["cabeca"] + Vector2(0.0, 2.0) * clampf(absf(j.cabeca.rotation_degrees) / 12.0, 0.0, 1.0) * env
	j.rosto_olhos.rotation_degrees = 0.0
	j.franja.rotation_degrees = clampf(lerpf(idle_pose["franja"], -torso_deg * 0.12, env), -2.0, 2.0)


func _apply_shield_chain(
	idle_pose: Dictionary,
	env: float,
	ombro: float,
	braco: float,
	antebraco: float,
	mao: float,
	escudo: float
) -> void:
	var j := _bones
	var od := clampf(lerpf(idle_pose["ombro_dir"], ombro, env), -20.0, 10.0)
	var bd := clampf(lerpf(idle_pose["braco_dir"], braco, env), -14.0, 8.0)
	var ad := clampf(lerpf(idle_pose["antebraco_dir"], antebraco, env), -10.0, 8.0)
	var md := clampf(lerpf(idle_pose["mao_escudo_dir"], mao, env), -6.0, 6.0)
	var ed := clampf(lerpf(idle_pose["escudo"], escudo, env), -12.0, 12.0)

	j.ombro_dir.rotation_degrees = od
	j.braco_dir.rotation_degrees = bd
	j.antebraco_dir.rotation_degrees = ad
	j.mao_escudo_dir.rotation_degrees = md
	j.escudo.rotation_degrees = ed

	j.ombro_dir.position = _rest_pos["ombro_dir"] + _tuck_ombro_dir(od) * env
	j.braco_dir.position = _rest_pos["braco_dir"] + _tuck_braco_dir(bd) * env
	j.antebraco_dir.position = _rest_pos["antebraco_dir"] + _tuck_antebraco_dir(ad) * env

	last_shield_cum_deg = od + bd + ad + md + ed


func _apply_sword_chain(
	idle_pose: Dictionary,
	env: float,
	ombro: float,
	braco: float,
	antebraco: float,
	mao: float,
	espada: float
) -> void:
	var j := _bones
	var oe := clampf(lerpf(idle_pose["ombro_esq"], ombro, env), -14.0, 24.0)
	var be := clampf(lerpf(idle_pose["braco_esq"], braco, env), -14.0, 20.0)
	var ae := clampf(lerpf(idle_pose["antebraco_esq"], antebraco, env), -16.0, 26.0)
	var me := clampf(lerpf(idle_pose["mao_esq"], mao, env), -10.0, 12.0)
	var se := clampf(lerpf(idle_pose["espada"], espada, env), -10.0, 10.0)

	j.ombro_esq.rotation_degrees = oe
	j.braco_esq.rotation_degrees = be
	j.antebraco_esq.rotation_degrees = ae
	j.mao_esq.rotation_degrees = me
	j.espada.rotation_degrees = se

	j.ombro_esq.position = _rest_pos["ombro_esq"] + _tuck_ombro_esq(oe) * env
	j.braco_esq.position = _rest_pos["braco_esq"] + _tuck_braco_esq(be) * env
	j.antebraco_esq.position = _rest_pos["antebraco_esq"] + _tuck_antebraco_esq(ae) * env


func _apply_leg_ik(
	idle_pose: Dictionary,
	env: float,
	dir_sole_local: Vector2,
	dir_pitch: float,
	dir_toe: bool,
	esq_sole_local: Vector2,
	esq_pitch: float,
	esq_toe: bool,
	stride: bool = false
) -> void:
	var j := _bones
	var dir_ik := _solve_leg_ik(true, j.quadril.position + DIR_HIP_OFFSET, dir_sole_local, dir_pitch, dir_toe, stride)
	var esq_ik := _solve_leg_ik(false, j.quadril.position + ESQ_HIP_OFFSET, esq_sole_local, esq_pitch, esq_toe, stride)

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


func _solve_leg_ik(
	is_dir: bool,
	hip_pos: Vector2,
	sole_target: Vector2,
	foot_pitch_deg: float,
	pivot_toe: bool,
	stride: bool = false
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

	var sol := _solve_2bone_raw(hip_pos, target_ankle, l1, l2, th1_rest, th2_rest, foot_pitch_deg, is_dir, stride)
	if stride:
		# Os pivôs da passada já coincidem com as juntas. Encurtar a canela
		# após a solução arrastaria a sola no chão durante a transferência.
		sol["perna_tuck"] = Vector2.ZERO
		sol["bota_tuck"] = Vector2.ZERO
		return sol
	var p_tuck := _tuck_perna(is_dir, sol.perna)
	var b_tuck := _tuck_bota(is_dir, sol.bota)

	var thigh_rad := deg_to_rad(sol.coxa)
	var shin_rad := deg_to_rad(sol.coxa + sol.perna)
	var tuck_shift := p_tuck.rotated(thigh_rad) + b_tuck.rotated(shin_rad)
	sol = _solve_2bone_raw(hip_pos, target_ankle - tuck_shift, l1, l2, th1_rest, th2_rest, foot_pitch_deg, is_dir)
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
	is_dir: bool,
	stride: bool = false
) -> Dictionary:
	var min_d := absf(l1 - l2) + 8.0
	var max_d := l1 + l2 - 0.5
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
	if stride:
		# Na passada o joelho pode ultrapassar os 32 graus do repouso.
		coxa_deg = clampf(coxa_deg, -54.0, 40.0)
		perna_deg = clampf(perna_deg, -10.0, 60.0)
		return {"coxa": coxa_deg, "perna": perna_deg, "bota": foot_pitch_deg - coxa_deg - perna_deg}
	coxa_deg = clampf(coxa_deg, -35.0, 35.0)
	if is_dir:
		perna_deg = clampf(perna_deg, -10.0, 34.0)
	else:
		perna_deg = clampf(perna_deg, -10.0, 32.0)

	var bota_deg := -(coxa_deg + perna_deg) + foot_pitch_deg
	if is_dir:
		bota_deg = clampf(bota_deg, -18.0, 30.0)
	else:
		bota_deg = clampf(bota_deg, -16.0, 28.0)

	return {"coxa": coxa_deg, "perna": perna_deg, "bota": bota_deg}


# Proportional socket tucks from audited joint_limits_rinne.json
func _tuck_tronco(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(2.0, 6.0) * clampf(-deg / 10.0, 0.0, 1.0)
	return Vector2(-3.0, 8.0) * clampf(deg / 14.0, 0.0, 1.0)


func _tuck_ombro_dir(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-2.0, -2.0) * clampf(-deg / 20.0, 0.0, 1.0)
	return Vector2(2.0, -1.0) * clampf(deg / 10.0, 0.0, 1.0)


func _tuck_braco_dir(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-2.0, -3.0) * clampf(-deg / 14.0, 0.0, 1.0)
	return Vector2(1.5, -1.5) * clampf(deg / 8.0, 0.0, 1.0)


func _tuck_antebraco_dir(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(0.0, -2.0) * clampf(-deg / 10.0, 0.0, 1.0)
	return Vector2.ZERO


func _tuck_ombro_esq(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-3.0, 0.0) * clampf(-deg / 14.0, 0.0, 1.0)
	return Vector2.ZERO


func _tuck_braco_esq(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-2.0, -2.0) * clampf(-deg / 14.0, 0.0, 1.0)
	return Vector2.ZERO


func _tuck_antebraco_esq(deg: float) -> Vector2:
	if deg < 0.0:
		return Vector2(-2.0, -2.0) * clampf(-deg / 16.0, 0.0, 1.0)
	return Vector2.ZERO


func _tuck_perna(is_dir: bool, deg: float) -> Vector2:
	if deg <= 0.0:
		return Vector2.ZERO
	if is_dir:
		return Vector2(0.0, -4.0) * clampf(deg / 34.0, 0.0, 1.0)
	return Vector2(2.0, -4.0) * clampf(deg / 32.0, 0.0, 1.0)


func _tuck_bota(is_dir: bool, deg: float) -> Vector2:
	if is_dir:
		return Vector2(0.0, -3.0) * clampf(absf(deg) / 24.0, 0.0, 1.0)
	if deg < 0.0:
		return Vector2(-2.0, -3.0) * clampf(-deg / 16.0, 0.0, 1.0)
	return Vector2.ZERO


# ==============================================================================
# 2ND-ORDER DAMPED SPRING CLOTH, RIBBONS & HAIR PHYSICS
# ==============================================================================
func _step_cloth_springs(
	t: float,
	dt: float,
	pelvis_x: float,
	torso_deg: float,
	idle_pose: Dictionary,
	env: float,
	motion_s: float,
	t_capa_tras: float,
	t_capa_frente: float,
	t_pontas_tecido: float,
	t_fitas: float,
	t_cabelo_tras: float,
	t_pontas_cabelo: float
) -> void:
	var vx := 0.0
	var torso_omega := 0.0
	var safe_dt := clampf(dt, 0.0, 0.10)
	if safe_dt > 0.0005:
		vx = clampf((pelvis_x - _prev_pelvis_x) / safe_dt, -2600.0, 2600.0)
		torso_omega = clampf((torso_deg - _prev_torso_deg) / safe_dt, -240.0, 240.0)
		_prev_pelvis_x = pelvis_x
		_prev_pelvis_vx = vx
		_prev_torso_deg = torso_deg

	var drag_n := clampf(vx / 1400.0, -1.0, 1.0) * motion_s
	var flutter := sin(_clock * 12.5 + t * 9.0) * 0.75 * motion_s

	var targets := {
		"capa_tras": t_capa_tras + 4.5 * drag_n - 0.014 * torso_omega + 1.4 * flutter,
		"capa_frente": t_capa_frente + 0.5 * drag_n + 0.3 * flutter,
		"pontas_tecido": t_pontas_tecido + 3.5 * drag_n + 1.1 * flutter,
		"fitas_cabelo": t_fitas + 5.0 * drag_n - 0.018 * torso_omega + 2.0 * flutter,
		"cabelo_traseiro": t_cabelo_tras + 2.4 * drag_n + 0.8 * flutter,
		"pontas_cabelo": t_pontas_cabelo + 3.2 * drag_n + 1.2 * flutter
	}

	if safe_dt > 0.0005:
		var substeps := maxi(1, ceili(safe_dt * 120.0))
		var sub_dt := safe_dt / float(substeps)
		for key in _springs:
			var sp: Dictionary = _springs[key]
			var target: float = float(targets[key])
			for _s in range(substeps):
				var acc: float = sp.k * (target - sp.val) - sp.d * sp.vel
				sp.vel += acc * sub_dt
				sp.val = clampf(sp.val + sp.vel * sub_dt, sp.min, sp.max)

	var j := _bones
	j.capa_tras.rotation_degrees = clampf(lerpf(idle_pose["capa_tras"], float(_springs["capa_tras"].val), env), -12.0, 18.0)
	j.capa_frente.rotation_degrees = clampf(lerpf(idle_pose["capa_frente"], float(_springs["capa_frente"].val), env), -3.0, 3.0)
	j.pontas_tecido.rotation_degrees = clampf(lerpf(idle_pose["pontas_tecido"], float(_springs["pontas_tecido"].val), env), -10.0, 14.0)
	j.fitas_cabelo.rotation_degrees = clampf(lerpf(idle_pose["fitas_cabelo"], float(_springs["fitas_cabelo"].val), env), -12.0, 22.0)
	j.cabelo_traseiro.rotation_degrees = clampf(lerpf(idle_pose["cabelo_traseiro"], float(_springs["cabelo_traseiro"].val), env), -8.0, 12.0)
	j.pontas_cabelo.rotation_degrees = clampf(lerpf(idle_pose["pontas_cabelo"], float(_springs["pontas_cabelo"].val), env), -10.0, 14.0)


# ==============================================================================
# REUSABLE VFX TRIGGERS & TELEMETRY
# ==============================================================================
func _update_crest_glow(alpha: float, scale_v: float, col: Color, reduced: bool) -> void:
	if _shield_crest_glow == null:
		return
	if alpha <= 0.01:
		_shield_crest_glow.visible = false
		return
	var pulse := 1.0 + 0.08 * sin(_clock * 16.0) * (0.35 if reduced else 1.0)
	_shield_crest_glow.visible = true
	_shield_crest_glow.position = last_shield_center_stage
	_shield_crest_glow.scale = Vector2(scale_v * 0.85, scale_v * 1.15) * pulse
	_shield_crest_glow.modulate = col


func _fire_parry_sparks(pos: Vector2, reduced: bool, amount: int) -> void:
	if _p_parry_sparks == null:
		return
	_p_parry_sparks.visible = true
	_p_parry_sparks.position = pos
	_p_parry_sparks.amount = maxi(6, int(round(float(amount) * (0.5 if reduced else 1.0))))
	_p_parry_sparks.modulate = Color(1.0, 0.96, 0.82, 0.60 if reduced else 1.0)
	_p_parry_sparks.emitting = false
	_p_parry_sparks.restart()
	_p_parry_sparks.emitting = true


func _fire_boot_dust(pos: Vector2, dir: Vector2, reduced: bool, amount: int) -> void:
	if _p_boot_dust == null:
		return
	_p_boot_dust.visible = true
	_p_boot_dust.position = pos
	_p_boot_dust.direction = dir
	_p_boot_dust.amount = maxi(4, int(round(float(amount) * (0.5 if reduced else 1.0))))
	_p_boot_dust.modulate = Color(0.70, 0.76, 0.88, 0.45 if reduced else 0.72)
	_p_boot_dust.emitting = false
	_p_boot_dust.restart()
	_p_boot_dust.emitting = true


func _record_telemetry(pelvis_w: Vector2, dir_pos: Vector2, esq_pos: Vector2, offset_x: float) -> void:
	last_hip_pos = pelvis_w
	last_dir_foot_world = dir_pos
	last_esq_foot_world = esq_pos
	last_offset_x = offset_x
	_stat_shield_min = minf(_stat_shield_min, last_shield_cum_deg)
	_stat_shield_max = maxf(_stat_shield_max, last_shield_cum_deg)
	_stat_perna_dir_max = maxf(_stat_perna_dir_max, (_bones["perna_dir"] as Node2D).rotation_degrees)
	_stat_perna_esq_max = maxf(_stat_perna_esq_max, (_bones["perna_esq"] as Node2D).rotation_degrees)
	_stat_quadril_drop_max = maxf(_stat_quadril_drop_max, pelvis_w.y - QUADRIL_REST.y)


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
		"mao_escudo_dir": j.mao_escudo_dir.rotation_degrees,
		"escudo": j.escudo.rotation_degrees,
		"ombro_esq": j.ombro_esq.rotation_degrees,
		"braco_esq": j.braco_esq.rotation_degrees,
		"antebraco_esq": j.antebraco_esq.rotation_degrees,
		"mao_esq": j.mao_esq.rotation_degrees,
		"espada": j.espada.rotation_degrees,
		"capa_tras": j.capa_tras.rotation_degrees,
		"pontas_tecido": j.pontas_tecido.rotation_degrees,
		"fitas_cabelo": j.fitas_cabelo.rotation_degrees,
		"cabelo_traseiro": j.cabelo_traseiro.rotation_degrees,
		"pontas_cabelo": j.pontas_cabelo.rotation_degrees
	}


func _rig_to_stage(rig_pos: Vector2, holder_pos: Vector2) -> Vector2:
	return holder_pos + rig_pos * STAGE_SCALE


func _pulse(t: float, a: float, b: float, c: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(b, c, t))


func _ease_out_cubic(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	var inv := 1.0 - c
	return 1.0 - inv * inv * inv


func _ease_in_out_cubic(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	return 4.0 * c * c * c if c < 0.5 else 1.0 - pow(-2.0 * c + 2.0, 3.0) * 0.5
