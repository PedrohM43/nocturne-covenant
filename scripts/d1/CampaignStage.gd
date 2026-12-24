extends Node2D
## Palco de campanha, 1920 × 1080. Apresentação de personagens 5.94D.7.
## Reutilizável para QUALQUER encontro da campanha (Ato 1 Fenda de Obsidiana e Ato 2 Abismo do Eclipse),
## qualquer combinação/ordem de 3 heróis (Kaelen, Rinne, Sera, Vex), todos os 15 inimigos (1 ou 2 slots),
## CombatCamera cinematográfica e todas as 4 Supremas (RequiemCinematic + HeroSupremaCutin).

# A faixa de Kaelen, Rinne e Vex informa o contato também ao HUD da luta.
signal hero_suprema_impact

const ImpactArt := preload("res://scripts/d1/ImpactArt.gd")
var _strokes := ImpactArt.new()
var _cast_tracks: Dictionary = {}
var _replies: Array[Dictionary] = []
var _swing: Dictionary = {}
var _gap := 0.0

const MuseCombat := preload("res://scripts/d1/MuseCombat.gd")
const STAGE_ROOT := "res://assets/d1/stage/"
const SERA_ROOT := "res://assets/sera594b/"
const VEX_RIG_JSON := "res://assets/d1/stage/vex_rig.json"
const VEX_RIG_SCRIPT_PATH := "res://scripts/d1/VexCombatRig.gd"

const KaelenStrikeRig := preload("res://scripts/d1/KaelenStrikeRig.gd")
const RinneCombatRig := preload("res://scripts/d1/RinneCombatRig.gd")
const RinneMotion = RinneCombatRig.CardMotion
const SeraScript := preload("res://scripts/d1/Sera.gd")
const CombatCamera := preload("res://scripts/d1/CombatCamera.gd")
const RequiemCinematic := preload("res://scripts/d1/RequiemCinematic.gd")
const HeroSupremaCutin := preload("res://scripts/d1/HeroSupremaCutin.gd")
const CampaignEnemyRig := preload("res://scripts/d1/CampaignEnemyRig.gd")
const HeraldArena := preload("res://scripts/d1/HeraldArena.gd")

const REFL_SHADER := preload("res://assets/d1/stage/reflection.gdshader")
const TEX_CORONA := preload("res://assets/sera594b/sigil_eclipse_corona.png")
const TEX_ORB_V := preload("res://assets/sera594b/orb_violet.png")
const TEX_ORB_C := preload("res://assets/sera594b/orb_crimson.png")
const TEX_CIRCLE_V := preload("res://assets/sera594b/arcane_circle_violet.png")

const STAGE_SIZE := Vector2(1920.0, 1080.0)
const SKY_CENTER := Vector2(960.0, 540.0)
const ACT2_MOON_POS := Vector2(1408.4, 140.1)
const Z_ACTOR := 8
const POSE_GROUND_Y := 1464.0

# Default slot anchors in 1920x1080 stage coordinates
const DEFAULT_HERO_FEET: Array[Vector2] = [
	Vector2(260.0, 574.0),
	Vector2(485.0, 546.0),
	Vector2(710.0, 580.0),
]
const DEFAULT_ENEMY_SOLO := Vector2(1500.0, 526.0)
const DEFAULT_ENEMY_DUAL: Array[Vector2] = [
	Vector2(1220.0, 525.0),
	Vector2(1650.0, 506.0),
]

# Native Stage.gd rest geometry for exact foot-aligned slot wrappers (zero changes to Kaelen/Rinne/Sera scripts!)
const KAELEN_GROUND := Vector2(653.0, 277.0)
const KAELEN_FEET_LOCAL := Vector2(520.0, 1466.0)
const KAELEN_SCALE := 0.327844
const KAELEN_STAGE_FEET := Vector2(653.0 + 520.0 * 0.327844, 277.0 + 1466.0 * 0.327844)

const RINNE_GROUND := Vector2(112.0, 293.0)
const RINNE_FEET_LOCAL := Vector2(525.0, 1466.0)
const RINNE_SCALE := 0.307939
const RINNE_STAGE_FEET := Vector2(112.0 + 525.0 * 0.307939, 293.0 + 1466.0 * 0.307939)

const SERA_FEET := Vector2(564.0, 737.0)

const BASE_TINT := {
	"rinne": Color(1.08, 1.07, 1.09),
	"kaelen": Color(1.09, 1.07, 1.08),
	"vex": Color(1.07, 1.05, 1.09),
}

const POSE_KEYS: Array[String] = [
	"02_prontidao",
	"03_antecipacao",
	"04_liberacao",
	"05_recuperacao",
	"06_defesa",
	"07_dano",
	"08_vitoria",
]

# Viewport cover transform state
var _view_size: Vector2 = STAGE_SIZE
var _stage_scale: float = 1.0
var _stage_offset: Vector2 = Vector2.ZERO

# Core encounter state
var _initialized: bool = false
var _act: int = 1
var _room_type: String = "combat"
var _herald: HeraldArena
var _squad_ids: Array[String] = []
var _clock: float = 0.0
var _hit_stop_remaining: float = 0.0
var _focused_hero: String = ""
var _suprema_hero: String = ""
var _rng := RandomNumberGenerator.new()

# Core scene hierarchy
var _world_rig: Node2D
var _backdrop_layer: Node2D
var _actors_root: Node2D
var _vfx_layer: Node2D
var _camera: CombatCamera
var _requiem: RequiemCinematic
var _hero_suprema: HeroSupremaCutin

# 6-layer parallax cathedral backdrop + Act 2 Eclipse elements
var _sky: Sprite2D
var _eclipse_group: Node2D
var _eclipse_disc: Sprite2D
var _eclipse_corona: Sprite2D
var _eclipse_glow: Sprite2D
var _clouds: Sprite2D
var _lights: Sprite2D
var _floor_sp: Sprite2D
var _floor_act2_pool: Sprite2D
var _fog: Sprite2D
var _ruins: Sprite2D
var _act2_embers: CPUParticles2D

# Shared materials & procedural textures
var _add_mat := CanvasItemMaterial.new()
var _finish := preload("res://scripts/d1/HeroFinish.gd").new()
var _pose_refl_mat := ShaderMaterial.new()
var _orb_tex: GradientTexture2D
var _ring_tex: GradientTexture2D
var _spark_tex: GradientTexture2D
var _disc_tex: GradientTexture2D
var _rig_json_cache: Dictionary = {}

# Dynamic squad & enemies
var _heroes: Dictionary = {} # hero_id -> Dictionary (never holds RefCounted rigs to prevent ref-cycles!)
var _hero_rigs: Dictionary = {} # hero_id -> RefCounted (KaelenStrikeRig / RinneCombatRig / VexCombatRig)
var _hero_order: Array[String] = []
var _hero_slot_feet: Array[Vector2] = [DEFAULT_HERO_FEET[0], DEFAULT_HERO_FEET[1], DEFAULT_HERO_FEET[2]]
var _enemies: Array[CampaignEnemyRig] = []
var _enemy_slot_feet: Array[Vector2] = []

# Shared stage combat VFX (Kaelen / Rinne / Sera / Vex card impacts)
var _arc: Sprite2D
var _exec_slash_a: Sprite2D
var _exec_slash_b: Sprite2D
var _embers: Sprite2D
var _kaelen_focus_glow: Sprite2D
var _kaelen_ring: Sprite2D
var _kaelen_ring_outer: Sprite2D
var _shield: Sprite2D
var _beacon_beam: Sprite2D
var _rune_plane: Node2D
var _rune: Sprite2D
var _rinne_focus_glow: Sprite2D
var _calm_wave: Sprite2D
var _rinne_ring: Sprite2D
var _p_kaelen_embers: CPUParticles2D
var _p_kaelen_dust: CPUParticles2D
var _p_rinne_guard: CPUParticles2D
var _p_rinne_calm: CPUParticles2D
var _p_arcane_burst: CPUParticles2D
var _transient_fx: Array[Dictionary] = []
var _all_particles: Array[CPUParticles2D] = []


func _ready() -> void:
	_ensure_initialized()


func _exit_tree() -> void:
	stop_suprema()
	if _initialized:
		_clear_encounter()
	_hero_rigs.clear()
	_all_particles.clear()
	_camera = null


func _ensure_initialized() -> void:
	if _initialized:
		return
	_initialized = true
	_rng.seed = 0x594D5_C1

	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_build_procedural_textures()

	_pose_refl_mat.shader = REFL_SHADER
	_pose_refl_mat.set_shader_parameter("ground_uv_y", POSE_GROUND_Y / 1536.0)
	_pose_refl_mat.set_shader_parameter("fade_span", 0.23)
	_pose_refl_mat.set_shader_parameter("reflection_strength", 0.38)

	var rig_text := FileAccess.get_file_as_string(STAGE_ROOT + "rig.json")
	var parsed: Variant = JSON.parse_string(rig_text)
	if parsed is Dictionary:
		_rig_json_cache = parsed

	# Reservar 25 camadas a mais ao avanço corpo a corpo sem cobrir a HUD.
	_world_rig = Node2D.new()
	_world_rig.name = "WorldRig"
	_world_rig.z_index = -70
	add_child(_world_rig)

	_backdrop_layer = Node2D.new()
	_backdrop_layer.name = "BackdropLayer"
	_world_rig.add_child(_backdrop_layer)

	_actors_root = Node2D.new()
	_actors_root.name = "ActorsRoot"
	_world_rig.add_child(_actors_root)

	_vfx_layer = Node2D.new()
	_vfx_layer.name = "StageVfxLayer"
	_world_rig.add_child(_vfx_layer)

	_build_backdrop()
	_build_stage_vfx()
	_vfx_layer.add_child(_strokes)

	_camera = CombatCamera.new()
	_camera.name = "CombatCamera"
	add_child(_camera)
	_camera.attach(_world_rig, self)

	_requiem = RequiemCinematic.new()
	_requiem.name = "RequiemCinematic"
	_requiem.z_index = 45
	add_child(_requiem)
	_requiem.phase_changed.connect(_on_requiem_phase)
	_requiem.impact_reached.connect(_on_requiem_impact)
	_requiem.finished.connect(_on_suprema_finished)

	_hero_suprema = HeroSupremaCutin.new()
	_hero_suprema.name = "HeroSupremaCutin"
	_hero_suprema.stage_sound = herald_sound
	_hero_suprema.z_index = 45
	add_child(_hero_suprema)
	_hero_suprema.phase_changed.connect(_on_hero_suprema_phase)
	_hero_suprema.impact_reached.connect(_on_hero_suprema_impact)
	_hero_suprema.finished.connect(_on_suprema_finished)

	_apply_act_palette(1)


func _build_procedural_textures() -> void:
	_orb_tex = GradientTexture2D.new()
	_orb_tex.width = 192
	_orb_tex.height = 96
	_orb_tex.fill = GradientTexture2D.FILL_RADIAL
	_orb_tex.fill_from = Vector2(0.5, 0.5)
	_orb_tex.fill_to = Vector2(1.0, 0.5)
	var og := Gradient.new()
	og.offsets = PackedFloat32Array([0.0, 0.40, 1.0])
	og.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.43), Color(1.0, 1.0, 1.0, 0.0)])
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
	sg.offsets = PackedFloat32Array([0.0, 0.38, 1.0])
	sg.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.65), Color(1.0, 1.0, 1.0, 0.0)])
	_spark_tex.gradient = sg

	_disc_tex = GradientTexture2D.new()
	_disc_tex.width = 256
	_disc_tex.height = 256
	_disc_tex.fill = GradientTexture2D.FILL_RADIAL
	_disc_tex.fill_from = Vector2(0.5, 0.5)
	_disc_tex.fill_to = Vector2(1.0, 0.5)
	var dg := Gradient.new()
	dg.offsets = PackedFloat32Array([0.0, 0.66, 0.72, 0.80, 1.0])
	dg.colors = PackedColorArray([
		Color(0.015, 0.004, 0.025, 0.98),
		Color(0.022, 0.006, 0.036, 0.96),
		Color(0.95, 0.24, 0.32, 0.86),
		Color(0.72, 0.14, 0.44, 0.22),
		Color(0.45, 0.08, 0.38, 0.0)
	])
	_disc_tex.gradient = dg


func _sprite(file: String, where: Vector2, layer: int, holder: Node) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load(STAGE_ROOT + file)
	sp.position = where
	sp.z_index = layer
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	holder.add_child(sp)
	return sp


func _light(file: String, layer: int, holder: Node) -> Sprite2D:
	var sp := _sprite(file, Vector2.ZERO, layer, holder)
	sp.material = _add_mat
	sp.visible = false
	return sp


func _ellipse(at: Vector2, radius: Vector2, tint: Color, layer: int, holder: Node, additive: bool = false) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _orb_tex
	sp.scale = radius * 2.0 / _orb_tex.get_size()
	sp.position = at
	sp.modulate = tint
	sp.z_index = layer
	if additive:
		sp.material = _add_mat
	holder.add_child(sp)
	return sp


func _build_backdrop() -> void:
	_sky = _sprite("env_sky_cathedral.webp", SKY_CENTER, 0, _backdrop_layer)
	_sky.scale = Vector2.ONE * 0.951

	# Dedicated Act 2 Abyssal Eclipse aligning directly over the cathedral's moon disc!
	_eclipse_group = Node2D.new()
	_eclipse_group.name = "Act2EclipseMoon"
	_eclipse_group.position = ACT2_MOON_POS
	_eclipse_group.z_index = 1
	_eclipse_group.visible = false
	_backdrop_layer.add_child(_eclipse_group)

	_eclipse_glow = Sprite2D.new()
	_eclipse_glow.texture = TEX_ORB_C
	_eclipse_glow.material = _add_mat
	_eclipse_glow.scale = Vector2(2.45, 2.05)
	_eclipse_glow.modulate = Color(0.88, 0.16, 0.42, 0.44)
	_eclipse_group.add_child(_eclipse_glow)

	_eclipse_corona = Sprite2D.new()
	_eclipse_corona.texture = TEX_CORONA
	_eclipse_corona.material = _add_mat
	_eclipse_corona.scale = Vector2.ONE * 0.74
	_eclipse_corona.modulate = Color(1.0, 0.62, 0.30, 0.62)
	_eclipse_group.add_child(_eclipse_corona)

	_eclipse_disc = Sprite2D.new()
	_eclipse_disc.texture = _disc_tex
	_eclipse_disc.scale = Vector2.ONE * 0.96
	_eclipse_group.add_child(_eclipse_disc)

	_clouds = _sprite("env_clouds_tile.png", Vector2(960.0, 210.0), 1, _backdrop_layer)
	_clouds.scale = Vector2(2.36, 1.1)
	_clouds.modulate.a = 0.45

	_lights = _sprite("env_emission_tint.png", SKY_CENTER, 2, _backdrop_layer)
	_lights.scale = _sky.scale * 2.0
	_lights.material = _add_mat

	_floor_sp = _sprite("env_battle_floor.webp", SKY_CENTER - Vector2(0, 23), 3, _backdrop_layer)
	_floor_sp.scale = Vector2.ONE * 0.9375

	_floor_act2_pool = _ellipse(Vector2(960.0, 564.0), Vector2(680.0, 62.0), Color(0.76, 0.14, 0.44, 0.20), 4, _backdrop_layer, true)
	_floor_act2_pool.visible = false

	_fog = _sprite("env_fog_tile.png", Vector2(960.0, 450.0), 4, _backdrop_layer)
	_fog.scale = Vector2(2.36, 0.59)
	_fog.modulate = Color(0.77, 0.87, 1.0, 0.33)

	# Act 2 drifting crimson-gold abyssal embers
	_act2_embers = _make_particles(
		30, 3.2, false, 5, Vector2(0.15, -1.0), 34.0, 18.0, 52.0, Vector2(8.0, -14.0),
		0.30, 0.86, Color(1.0, 0.42, 0.34, 0.78), Color(0.76, 0.18, 0.72, 0.0), true, _backdrop_layer
	)
	_act2_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_act2_embers.emission_rect_extents = Vector2(940.0, 360.0)
	_act2_embers.position = Vector2(960.0, 620.0)
	_act2_embers.preprocess = 1.6

	_ruins = _sprite("env_fg_ruins.webp", SKY_CENTER, 37, _backdrop_layer)
	_ruins.scale = _sky.scale


func _build_stage_vfx() -> void:
	_kaelen_focus_glow = _ellipse(Vector2(780.0, 520.0), Vector2(72.0, 58.0), Color(1.0, 0.20, 0.16, 0.0), 34, _vfx_layer, true)
	_kaelen_focus_glow.visible = false

	_rinne_focus_glow = _ellipse(Vector2(280.0, 520.0), Vector2(86.0, 96.0), Color(0.95, 0.85, 0.48, 0.0), 34, _vfx_layer, true)
	_rinne_focus_glow.visible = false

	_calm_wave = _ellipse(Vector2(300.0, 540.0), Vector2(180.0, 120.0), Color(0.56, 0.94, 1.0, 0.0), 35, _vfx_layer, true)
	_calm_wave.visible = false

	_arc = _light("kaelen_arco_carmesim.png", 38, _vfx_layer)
	_exec_slash_a = _light("kaelen_corte_execucao.png", 39, _vfx_layer)
	_exec_slash_b = _light("kaelen_corte_execucao.png", 39, _vfx_layer)
	_exec_slash_b.flip_h = true
	_embers = _light("kaelen_brasas_impacto.png", 38, _vfx_layer)

	_shield = _light("rinne_escudo_aura.png", 38, _vfx_layer)
	_beacon_beam = _light("rinne_farol_feixe.png", Z_ACTOR + 22, _vfx_layer)

	_rune_plane = Node2D.new()
	_rune_plane.position = Vector2(276.0, 738.0)
	_rune_plane.scale = Vector2(1.0, 0.20)
	_rune_plane.z_index = 7
	_vfx_layer.add_child(_rune_plane)
	_rune = _sprite("rinne_runas_ciano_ouro.png", Vector2.ZERO, 0, _rune_plane)
	_rune.material = _add_mat
	_rune.visible = false

	_kaelen_ring = _make_ring(39)
	_kaelen_ring_outer = _make_ring(39)
	_rinne_ring = _make_ring(38)

	_p_kaelen_embers = _make_particles(28, 0.54, true, 39, Vector2(1.0, -0.35), 42.0, 190.0, 420.0, Vector2(0.0, 260.0), 0.72, 1.35, Color(1.0, 0.34, 0.18, 1.0), Color(1.0, 0.82, 0.36, 0.0), true, _vfx_layer)
	_p_kaelen_dust = _make_particles(10, 0.44, true, 35, Vector2(-0.85, -0.55), 32.0, 55.0, 130.0, Vector2(0.0, 60.0), 0.9, 1.75, Color(0.66, 0.70, 0.82, 0.38), Color(0.55, 0.60, 0.72, 0.0), false, _vfx_layer)
	_p_rinne_guard = _make_particles(22, 0.68, true, 39, Vector2(0.0, -1.0), 38.0, 75.0, 185.0, Vector2(0.0, -45.0), 0.55, 1.15, Color(1.0, 0.90, 0.52, 0.95), Color(0.58, 0.92, 1.0, 0.0), true, _vfx_layer)
	_p_rinne_guard.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_p_rinne_guard.emission_rect_extents = Vector2(72.0, 95.0)
	_p_rinne_calm = _make_particles(26, 0.95, true, 36, Vector2(0.85, -0.52), 28.0, 70.0, 175.0, Vector2(30.0, -35.0), 0.55, 1.25, Color(0.62, 0.96, 1.0, 0.92), Color(0.86, 0.98, 1.0, 0.0), true, _vfx_layer)
	_p_rinne_calm.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_p_rinne_calm.emission_rect_extents = Vector2(270.0, 88.0)
	_p_arcane_burst = _make_particles(24, 0.52, true, 39, Vector2(0.0, -1.0), 180.0, 140.0, 360.0, Vector2(0.0, 120.0), 0.45, 1.15, Color(0.95, 0.44, 1.0, 0.96), Color(0.65, 0.16, 0.96, 0.0), true, _vfx_layer)


func _make_ring(layer: int) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _ring_tex
	sp.material = _add_mat
	sp.z_index = layer
	sp.visible = false
	_vfx_layer.add_child(sp)
	return sp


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
	additive: bool,
	holder: Node
) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = _spark_tex
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = one_shot
	p.explosiveness = 0.78 if one_shot else 0.12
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
	holder.add_child(p)
	_all_particles.append(p)
	return p


func _fire_particles(p: CPUParticles2D, pos: Vector2, tint: Color = Color.WHITE, amount_override: int = -1) -> void:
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


func _apply_act_palette(act_num: int) -> void:
	_act = maxi(1, act_num)
	var is_act2 := (_act >= 2)
	if is_act2:
		# Ato 2 — Abismo do Eclipse: céu carmesim-violeta, lua/corona de eclipse, névoa abissal e brasas
		_sky.modulate = Color(0.96, 0.44, 0.62, 1.0)
		_clouds.modulate = Color(0.84, 0.34, 0.56, 0.52)
		_lights.modulate = Color(1.0, 0.44, 0.54, 0.40)
		_floor_sp.modulate = Color(0.86, 0.72, 0.86, 1.0)
		_fog.modulate = Color(0.56, 0.22, 0.48, 0.44)
		_ruins.modulate = Color(0.76, 0.52, 0.68, 1.0)
		_eclipse_group.visible = true
		_floor_act2_pool.visible = true
		_act2_embers.visible = true
		_act2_embers.emitting = true
	else:
		# Ato 1 — Fenda de Obsidiana: paleta lunar gótica clássica da D.4
		_sky.modulate = Color.WHITE
		_clouds.modulate = Color(1.0, 1.0, 1.0, 0.45)
		_lights.modulate = Color(1.0, 1.0, 1.0, 0.27)
		_floor_sp.modulate = Color.WHITE
		_fog.modulate = Color(0.77, 0.87, 1.0, 0.33)
		_ruins.modulate = Color.WHITE
		_eclipse_group.visible = false
		_floor_act2_pool.visible = false
		_act2_embers.emitting = false
		_act2_embers.visible = false


# ==============================================================================
# PUBLIC CONTRACT
# ==============================================================================

func setup_encounter(act_num: int, room_type: String, squad_ids: Array, enemy_defs: Array) -> void:
	_ensure_initialized()
	stop_suprema()
	_clear_encounter()

	_room_type = room_type.strip_edges().to_lower()
	_apply_act_palette(act_num)
	var in_vault := _room_type=="boss" and _act==1
	for backdrop in [_sky,_clouds,_lights,_floor_sp,_ruins]:
		backdrop.visible = not in_vault
	if in_vault:
		_fog.modulate = Color(0.56,0.84,0.98,0.18)
		_herald = HeraldArena.new()
		_backdrop_layer.add_child(_herald)
	_camera.reset()
	_set_strike_frame(Transform2D.IDENTITY)
	_hit_stop_remaining = 0.0
	_focused_hero = ""

	# Build 3 dynamic heroes in exact requested order
	_hero_slot_feet = [DEFAULT_HERO_FEET[0], DEFAULT_HERO_FEET[1], DEFAULT_HERO_FEET[2]]
	_squad_ids.clear()
	_hero_order.clear()
	for idx in range(mini(squad_ids.size(), 3)):
		var cid := String(squad_ids[idx]).strip_edges().to_lower()
		if cid.is_empty() or _heroes.has(cid):
			continue
		_squad_ids.append(cid)
		_hero_order.append(cid)
		_spawn_hero(cid, idx, _hero_slot_feet[idx])

	# Build 1 or 2 dynamic campaign enemies on the right
	var count := enemy_defs.size()
	_enemy_slot_feet.clear()
	for ei in range(count):
		var edef: Dictionary = enemy_defs[ei] if enemy_defs[ei] is Dictionary else {}
		var ground_pos := DEFAULT_ENEMY_SOLO
		var sc_mult := 0.77 if String(edef.get("tier", "normal")) == "boss" else 0.92
		var z_slot := 16
		if count >= 2:
			ground_pos = DEFAULT_ENEMY_DUAL[mini(ei, DEFAULT_ENEMY_DUAL.size() - 1)]
			sc_mult = 0.90 if String(edef.get("tier", "normal")) != "boss" else 1.0
			# Front enemy stays slightly lower than the second enemy.
			z_slot = 22 if ei == 0 else 12
		_enemy_slot_feet.append(ground_pos)
		var erig := CampaignEnemyRig.new()
		erig.name = "EnemyRig_%d" % ei
		erig.position = ground_pos
		erig.z_index = z_slot
		_actors_root.add_child(erig)
		erig.setup(edef, ei, _act, sc_mult)
		erig.set_speed_scale(_battle_speed())
		_enemies.append(erig)

	_update_stage(0.0)


func set_viewport_size(view_size: Vector2) -> void:
	_ensure_initialized()
	if view_size.x <= 1.0 or view_size.y <= 1.0:
		return
	_view_size = view_size
	var sx := view_size.x / STAGE_SIZE.x
	var sy := view_size.y / STAGE_SIZE.y
	var cover := maxf(sx, sy)
	_stage_scale = cover
	_stage_offset = (view_size - STAGE_SIZE * cover) * 0.5
	scale = Vector2(cover, cover)
	position = _stage_offset


func stage_to_view(stage_pt: Vector2) -> Vector2:
	var screen_pt := stage_pt
	if is_instance_valid(_camera):
		screen_pt = _camera.world_to_screen(_actors_root.transform * stage_pt)
	return _stage_offset + screen_pt * _stage_scale


func view_to_stage(view_pt: Vector2) -> Vector2:
	var safe_s := maxf(_stage_scale, 0.0001)
	return (view_pt - _stage_offset) / safe_s


func sync_anchors(hero_view_xs: Array, enemy_view_xs: Array) -> void:
	_ensure_initialized()
	# Hero horizontal safe bands (preserve clean spacing & full silhouettes on 1280x720 and 1920x1080)
	var hero_mins: Array[float] = [165.0, 420.0, 680.0]
	var hero_maxs: Array[float] = [385.0, 665.0, 935.0]
	var desired_h: Array[float] = []
	for i in range(mini(_hero_order.size(), hero_view_xs.size())):
		var vx := float(hero_view_xs[i])
		var sx := view_to_stage(Vector2(vx, 0.0)).x
		sx = clampf(sx, hero_mins[mini(i, 2)], hero_maxs[mini(i, 2)])
		desired_h.append(sx)
	# Enforce minimum horizontal separation between adjacent heroes
	for i in range(1, desired_h.size()):
		if desired_h[i] - desired_h[i - 1] < 205.0:
			desired_h[i] = minf(hero_maxs[mini(i, 2)], desired_h[i - 1] + 205.0)
	for i in range(desired_h.size()):
		var cid := _hero_order[i]
		var prev_feet: Vector2 = _hero_slot_feet[i]
		var new_x := lerpf(prev_feet.x, desired_h[i], 0.35)
		if absf(new_x - desired_h[i]) < 1.5:
			new_x = desired_h[i]
		_hero_slot_feet[i] = Vector2(new_x, prev_feet.y)
		_reposition_hero_slot(cid, _hero_slot_feet[i])

	# Enemy horizontal safe bands
	var e_count := _enemies.size()
	if e_count == 1 and enemy_view_xs.size() >= 1:
		var ex := clampf(view_to_stage(Vector2(float(enemy_view_xs[0]), 0.0)).x, 1300.0, 1615.0)
		var prev_e: Vector2 = _enemy_slot_feet[0]
		var nx := lerpf(prev_e.x, ex, 0.35)
		if absf(nx - ex) < 1.5:
			nx = ex
		_enemy_slot_feet[0] = Vector2(nx, prev_e.y)
		_enemies[0].position = _enemy_slot_feet[0]
	elif e_count >= 2 and enemy_view_xs.size() >= 2:
		var ex0 := clampf(view_to_stage(Vector2(float(enemy_view_xs[0]), 0.0)).x, 1175.0, 1415.0)
		var ex1 := clampf(view_to_stage(Vector2(float(enemy_view_xs[1]), 0.0)).x, 1495.0, 1745.0)
		if ex1 - ex0 < 265.0:
			ex1 = minf(1745.0, ex0 + 265.0)
		var targets_e := [ex0, ex1]
		for i in range(2):
			var prev_e: Vector2 = _enemy_slot_feet[i]
			var nx := lerpf(prev_e.x, float(targets_e[i]), 0.35)
			if absf(nx - float(targets_e[i])) < 1.5:
				nx = float(targets_e[i])
			_enemy_slot_feet[i] = Vector2(nx, prev_e.y)
			_enemies[i].position = _enemy_slot_feet[i]


func set_hero_focus(hero_id: String) -> void:
	_ensure_initialized()
	var next := hero_id.strip_edges().to_lower()
	if next == _focused_hero:
		return
	var prev := _focused_hero
	_focused_hero = next

	if not prev.is_empty() and _heroes.has(prev):
		_set_hero_focus_state(prev, false)
	if not next.is_empty() and _heroes.has(next):
		_set_hero_focus_state(next, true)
		if not is_suprema_playing():
			_camera.focus(_hero_caster_stage_anchor(next), 1.035, 5.2)
	elif not is_suprema_playing():
		_camera.reset_framing(4.2)


func play_card_action(hero_id: String, card_def: Dictionary, target_indices: Array, flight: Dictionary = {}) -> void:
	_ensure_initialized()
	var cid := hero_id.strip_edges().to_lower()
	var card_id := String(card_def.get("id", "")).to_lower()
	var card_type := String(card_def.get("type", "")).to_lower()
	var dmg := int(flight.get("planned_damage", card_def.get("damage", 0)))
	var hits := int(flight.get("planned_cuts",card_def.get("hits", 1)))
	var corrosion := int(card_def.get("corrosion", 0))
	var stress_all := int(card_def.get("stress_all", 0))
	var is_aoe := bool(card_def.get("aoe", false))

	var target_pts := _resolve_target_points(target_indices)
	var primary_target := target_pts[0] if not target_pts.is_empty() else Vector2(1460.0, 480.0)

	if not _heroes.has(cid):
		# Neutral / Trauma curse ripple across squad
		if card_type == "curse":
			_camera.feedback(1, Vector2(540.0, 520.0), Color(0.66, 0.16, 0.88))
		return

	var h: Dictionary = _heroes[cid]
	if _is_reduced_motion():
		# A carta já comunica o resultado no clique. Sem avanço ou lançamento longo.
		if cid=="sera" and is_instance_valid(h.sera_node):
			h.sera_node.call("set_expression","casting",0.26)
		return
	var tracked := not flight.is_empty()
	if cid=="sera":
		h["sera_skill_timer"] = 0.0
	match cid:
		"kaelen":
			var is_exec := card_id in ["kaelen_execution", "kaelen_final_verdict", "syn_anchored_blade"]
			var is_skill := (dmg <= 0 and card_type == "skill")
			if is_skill:
				_hero_act("kaelen", "focus", {"targets": target_pts})
				_spawn_transient_ring(_hero_caster_stage_anchor("kaelen"), Color(0.76, 0.88, 1.0), 55.0, 210.0, 0.44)
				_camera.feedback(1, _hero_caster_stage_anchor("kaelen"), Color(0.72, 0.86, 1.0))
			else:
				_hero_act("kaelen", "execute" if is_exec else "attack", {"targets": target_pts, "aoe": is_aoe, "card_id": card_id})
				if (is_exec or card_id == "kaelen_iron_slash") and _hero_rigs.kaelen.preview_k01:
					# Evita que o fundo avance enquanto o plano dos atores se abre.
					_camera.reset_framing(8.0)
				else:
					_camera.focus(primary_target.lerp(_hero_caster_stage_anchor("kaelen"), 0.35), 1.095 if is_exec else 1.07, 6.8)
		"rinne":
			var is_calm := (card_id in ["rinne_calm_breath", "rinne_anchor_pulse", "rinne_immortal_aegis", "syn_ash_oath"]) or (stress_all < 0 and dmg <= 0)
			if is_calm:
				_hero_act("rinne", "calm", {"targets": target_pts, "card_id": card_id})
				_camera.focus(Vector2(540.0, 520.0), 1.045, 5.2)
				if _heroes.has("sera"):
					var s_node: Node2D = _heroes["sera"]["sera_node"]
					if is_instance_valid(s_node) and s_node.has_method("set_expression"):
						s_node.call("set_expression", "calm", 1.1)
			else:
				_hero_act("rinne", "guard", {"targets": target_pts, "damage": dmg, "card_id": card_id})
				_camera.focus(_hero_caster_stage_anchor("rinne") + Vector2(60.0, -15.0), 1.055, 6.0)
		"sera":
			var s_node: Node2D = h["sera_node"]
			if is_instance_valid(s_node):
				if dmg > 0:
					if s_node.has_method("set_expression"):
						s_node.call("set_expression", "casting")
					s_node.call("cast",s_node.to_local(_actors_root.to_global(primary_target)))
					_camera.focus(primary_target.lerp(_hero_caster_stage_anchor("sera"), 0.45), 1.07, 5.5)
				else:
					if s_node.has_method("play_requiem_pose"):
						s_node.call("play_requiem_pose", "darken")
					h["sera_skill_timer"] = 0.56 / _battle_speed()
					_spawn_transient_sigil(_hero_caster_stage_anchor("sera"), Color(0.76, 0.32, 1.0), 0.0, 0.54)
					_camera.feedback(1, _hero_caster_stage_anchor("sera"), Color(0.72, 0.28, 0.98))
		"vex":
			var v_action := "attack"
			if card_id == "vex_shadow_dance" or (dmg <= 0 and card_type == "skill"):
				v_action = "guard"
			elif hits >= 2 or card_id in ["vex_zero_edge", "vex_thousand_fangs"]:
				v_action = "flurry" if hits>=2 else "attack"
			elif corrosion > 0 or card_id in ["vex_toxic_smile", "vex_venom_fan", "syn_double_eclipse"]:
				v_action = "toxic"
			_hero_act("vex", v_action, {"card_id": card_id, "cuts": hits, "targets": target_pts, "target_world": primary_target,
				"aoe": is_aoe, "fangs": card_id == "vex_thousand_fangs"})
			if v_action == "guard":
				_camera.feedback(1, _hero_caster_stage_anchor("vex"), Color(0.86, 0.34, 0.98))
			else:
				_camera.focus(primary_target.lerp(_hero_caster_stage_anchor("vex"), 0.38), 1.075, 6.6)
	if not tracked:
		return
	# O tempo da carta é a referência única até o contato. Depois o personagem
	# retoma a recuperação em seu tempo local, incluindo a pausa de impacto.
	var act := String(h.get("action",""))
	var beat := 0.48
	var travel := 0.265
	match cid:
		"kaelen":
			if act == "execute":
				travel = 0.325
				flight["dur"] = float(flight.dur) + 0.105
			elif act == "focus":
				beat = 0.34
		"rinne":
			beat = 0.38 if act == "guard" else 0.42
			travel = 0.225
		"vex":
			beat = {"flurry":0.66,"toxic":0.44,"guard":0.29}.get(act,0.40)
			travel = 0.31 if act == "flurry" else 0.215
		"sera":
			if dmg > 0:
				act = "cast"
				var sera: Node2D = h["sera_node"]
				flight["dur"] = maxf(float(flight.dur),lerpf(0.44,0.31,clampf(float(sera.get("_pose"))/SeraScript.PREVIEW,0.0,1.0)))
				travel = SeraScript.FLIGHT
				beat = float(flight.dur)+travel
				sera.call("follow_card",float(flight.dur))
			else:
				act = "support"
				travel = 0.22
				h["sera_skill_timer"] = (float(flight.dur)+travel+0.12)/_battle_speed()
	if h.has("muse") and MuseCombat.CARDS.has(card_id):
		h.meta["muse_beat"] = beat
	flight["flight_dur"] = travel
	var cue := {"owner":cid,"action":act,"targets":target_pts if not target_indices.is_empty() else [],"elapsed":0.0,
		"duration":float(flight.dur)+travel,"beat":beat,"arrived":false,"swept":false}
	if cid == "vex" and card_id == "vex_thousand_fangs" and act in ["attack","flurry"] and _hero_rigs.get(cid) != null:
		cue["vex_impact"] = true
	if cid == "rinne" and act == "guard" and RinneMotion.KEYS.has(card_id) and _hero_rigs.get(cid) != null:
		cue["rinne_card"] = card_id
	if flight.has("cue"):
		flight.cue.merge(cue,true)
	else:
		flight["cue"] = cue
	_cast_tracks[cid] = flight.cue


func _rinne_blade_tip() -> Vector2:
	var blade: Node2D = _heroes.rinne.bones.espada
	return _actors_root.to_local(blade.to_global(RinneCombatRig.Armor.TIP))


func _card_origin(cue: Dictionary) -> Vector2:
	if cue.get("rinne_card","") == RinneMotion.COUNTER and _heroes.has("rinne"):
		return _rinne_blade_tip()
	return _hero_caster_stage_anchor(cue.owner)


func sample_card(cue: Dictionary, dt: float) -> void:
	if cue.is_empty():
		return
	var cid := String(cue.owner)
	var total := float(cue.duration)
	cue.elapsed = minf(total,float(cue.elapsed)+dt)
	# Leitura da mesma curva do botão. A ponta, o som e a reação usam o mesmo alvo.
	var sweep_time := 0.105 if cue.get("rinne_card","") == RinneMotion.COUNTER else 0.155
	if not cue.swept and float(cue.elapsed) >= total-sweep_time and not _is_reduced_motion():
		cue.swept = true
		if is_instance_valid(_herald) and not cue.targets.is_empty():
			_herald.sound.sweep(cid)
		var origin := _card_origin(cue)
		var tone := _owner_tint(cid,false)
		if cid == "rinne":
			tone = Color("ff5368") if cue.get("rinne_card","") == RinneMotion.COUNTER else Color("ffcd72")
		var life := maxf(0.035,total-float(cue.elapsed))
		for i in range(cue.targets.size()):
			var pt: Vector2 = cue.targets[i]
			if i > 0 or (cid != "sera" and not (cid in ["kaelen","vex"] and cue.action in ["attack","execute","flurry"])):
				_strokes.add("arc",origin,pt,tone,life,0.88 if i==0 else 0.55)
				if cue.has("rinne_card"):
					_strokes.strokes.back()["rinne_card"] = cue.rinne_card
		if cid=="rinne" and cue.action=="guard" and cue.get("rinne_card","") != RinneMotion.COUNTER:
			_strokes.add("brace",origin,origin,ImpactArt.GOLD,life)


func card_contact(cue: Dictionary) -> void:
	if cue.is_empty():
		return
	var cid := String(cue.owner)
	cue.elapsed = cue.duration
	cue.arrived = true
	if _is_reduced_motion():
		return
	var origin := _card_origin(cue)
	var tone := _owner_tint(cid,false)
	if cue.get("rinne_card","") == RinneMotion.COUNTER:
		tone = Color("ff5368")
	elif cid=="rinne" and cue.action=="guard":
		_strokes.add("guard",origin,origin,ImpactArt.GOLD,0.34)
	for i in range(cue.targets.size()):
		var pt: Vector2 = cue.targets[i]
		if i>0:
			_spawn_transient_ring(pt,tone,32.0,180.0,0.32)
		if cid!="sera" or i>0:
			_strokes.add("hit",origin,pt,tone,0.245,1.2 if cue.action=="execute" else 0.84)


func trigger_enemy_hit(enemy_idx: int, damage: int, heavy: bool, broke: bool, lethal: bool, source_owner: String) -> void:
	_ensure_initialized()
	if enemy_idx < 0 or enemy_idx >= _enemies.size():
		return
	var erig := _enemies[enemy_idx]
	if not is_instance_valid(erig):
		return
	var src := source_owner.strip_edges().to_lower()
	var tint := _owner_tint(src, broke)
	if is_instance_valid(_herald) and enemy_idx==0:
		_herald.hit(heavy or broke or lethal)
		if damage>0:
			_herald.sound.impact(src,heavy or broke or lethal)
	var act_key := "death" if lethal else ("hit_heavy" if (heavy or broke) else "hit")
	erig.act(act_key, {"tint": tint, "source": src, "damage": damage, "broke": broke})

	var imp_pt := erig.get_impact_anchor()
	if not is_suprema_playing():
		if lethal or heavy or broke:
			_camera.feedback(3, imp_pt, tint)
			_apply_hit_stop(0.068)
		else:
			_camera.feedback(2, imp_pt, tint)
			_apply_hit_stop(0.042)

	if broke:
		_spawn_transient_ring(imp_pt, Color(1.0, 0.82, 0.34), 60.0, 330.0, 0.48)
		_fire_particles(_p_arcane_burst, imp_pt, Color(1.0, 0.86, 0.40), 22)


# Os valores já foram resolvidos no BattleView. A fila só distribui a apresentação.
func queue_reply(enemy_idx: int, kind: String, target: String, hits: Array, report: Callable, wait_card: Dictionary) -> void:
	_replies.append({"enemy":enemy_idx,"kind":kind,"target":target,"hits":hits,
		"report":report,"wait":wait_card,"delay":0.17 if not wait_card.is_empty() else 0.0,
		"time":0.0,"next":0,"arc":false})


func _clear_replies() -> void:
	_swing = {}
	_replies.clear()
	_gap = 0.0


func _protecting_hero(target: String, guarding: bool) -> String:
	if guarding and _heroes.has("rinne"):
		return "rinne"
	if _heroes.has(target):
		return target
	return _hero_order.back() if not _hero_order.is_empty() else ""


func _hit_time(kind: String, n: int, count: int, predator: bool) -> float:
	if kind=="multi":
		if predator:
			return 0.48+0.16*n
		return 0.26+0.44*n/maxi(1,count-1)
	if predator:
		return 0.48
	return {"eclipse":0.57,"stress":0.42,"defend_buff":0.32}.get(kind,0.48)


func _advance_replies(dt: float, reduced: bool) -> void:
	if _swing.is_empty() and _replies.is_empty():
		return
	if is_suprema_playing():
		return
	if _swing.is_empty():
		var job: Dictionary = _replies.front()
		if not job.wait.is_empty() and not job.wait.arrived:
			return
		_gap = maxf(0.0,_gap-dt)
		job.delay = maxf(0.0,float(job.delay)-dt)
		if not reduced and (_gap>0.0 or job.delay>0.0):
			return
		_swing = _replies.pop_front()
		var ei := int(_swing.enemy)
		if ei<0 or ei>=_enemies.size() or _enemies[ei].is_dead():
			# Em entradas rápidas a criatura pode já ter caído. Não a ressuscitar.
			for h in _swing.hits:
				_swing.report.call(h,"",true)
			_swing = {}
			return
		_begin_enemy_action(ei,_swing.kind,_swing.target,_swing.hits.size())
		if _swing.hits.is_empty():
			_gap = 0.26
			_swing = {}
			return
	var erig := _enemies[int(_swing.enemy)]
	_swing.time += dt
	while int(_swing.next)<_swing.hits.size():
		var n := int(_swing.next)
		var contact := _hit_time(_swing.kind,n,_swing.hits.size(),erig.uses_predator_rig)
		var hit: Dictionary = _swing.hits[n]
		var block := int(hit.absorbed)>0 or int(hit.loss)==0
		var who := _protecting_hero(_swing.target,block)
		var end := _hero_caster_stage_anchor(who)
		if _heroes.has(who) and not (block and who=="rinne"):
			end = _hero_slot_feet[int(_heroes[who].slot)]+Vector2(0,-225)
		var origin := erig.get_impact_anchor()+Vector2(-110,0)
		var tone := Color("ff4389") if _swing.kind in ["stress","eclipse"] else ImpactArt.BLOOD
		var instant := reduced or erig.is_dead()
		if not instant and not _swing.arc and float(_swing.time)>=contact-0.16:
			_swing.arc = true
			var remaining := maxf(0.03,contact-float(_swing.time))
			_strokes.add("arc",origin,end,tone,remaining,1.10)
			if block:
				_strokes.add("brace",end,end,ImpactArt.GOLD,remaining)
		if not instant and float(_swing.time)+0.00001<contact:
			return
		if not instant:
			if block:
				_strokes.add("guard",end,end,ImpactArt.GOLD,0.33)
			_strokes.add("hit",origin,end,ImpactArt.GOLD if block else tone,0.30)
			_react_to_contact(_swing.kind,_swing.target,block,hit.loss>0)
		_swing.report.call(hit,who,erig.is_dead())
		_swing.next += 1
		_swing.arc = false
	_swing = {}
	_gap = 0.13


func trigger_enemy_action(enemy_idx: int, intent_kind: String, target_hero_id: String, blocked: bool, hp_loss: bool) -> void:
	# Caminho imediato para movimento reduzido e chamadas avulsas.
	_begin_enemy_action(enemy_idx,intent_kind,target_hero_id,1)
	_react_to_contact(intent_kind,target_hero_id,blocked,hp_loss)


func _begin_enemy_action(enemy_idx: int, intent_kind: String, target_hero_id: String, count: int) -> void:
	_ensure_initialized()
	var kind := intent_kind.strip_edges().to_lower()
	if kind.is_empty():
		kind = "attack"
	var target_cid := target_hero_id.strip_edges().to_lower()
	var target_pt := _hero_caster_stage_anchor(target_cid) if _heroes.has(target_cid) else Vector2(548.0, 515.0)

	if enemy_idx >= 0 and enemy_idx < _enemies.size() and is_instance_valid(_enemies[enemy_idx]):
		var erig := _enemies[enemy_idx]
		erig.act(kind, {"target_pos": target_pt,"count":count})
		if not is_suprema_playing():
			_camera.focus(erig.get_impact_anchor() + Vector2(-90.0, 15.0), 1.055, 5.5)


func _react_to_contact(kind: String, target_cid: String, blocked: bool, hp_loss: bool) -> void:
	if kind == "defend":
		return
	var target_pt := _hero_caster_stage_anchor(target_cid)
	# Hero kinetic reaction (block_impact vs unshielded hit)
	var has_rinne := _heroes.has("rinne")
	if blocked and not hp_loss:
		if has_rinne and not _cast_tracks.has("rinne"):
			_hero_act("rinne", "block_impact", {"partial": false})
		if not is_suprema_playing():
			_camera.feedback(1, _hero_caster_stage_anchor("rinne") if has_rinne else Vector2(540.0, 520.0), Color(0.55, 0.88, 0.96))
			_camera.add_trauma(0.14)
			_apply_hit_stop(0.042)
		return

	if kind == "eclipse" and _heroes.has(target_cid):
		_trigger_single_hero_hit(target_cid, false)
		if blocked and has_rinne and target_cid != "rinne" and not _cast_tracks.has("rinne"):
			_hero_act("rinne", "block_impact", {"partial": true})
		if not is_suprema_playing():
			_camera.feedback(2, target_pt, Color(0.95, 0.24, 0.34))
			_apply_hit_stop(0.052)
		return

	if hp_loss or kind in ["stress", "attack", "multi", "defend_buff", "eclipse"]:
		for cid in _hero_order:
			if _cast_tracks.has(cid):
				continue
			if cid == "rinne" and blocked:
				_hero_act("rinne", "block_impact", {"partial": true})
			else:
				_trigger_single_hero_hit(cid, false)
		if not is_suprema_playing():
			_camera.feedback(2, Vector2(580.0, 515.0), Color(0.76, 0.10, 0.18))
			_apply_hit_stop(0.048)


func sync_combat_state(squad_stress: Dictionary, squad_breakdown: Dictionary, enemies_state: Array, selected_target: int) -> void:
	_ensure_initialized()

	# Sync squad stress & breakdown visual cues
	for cid in _hero_order:
		if not _heroes.has(cid):
			continue
		var h: Dictionary = _heroes[cid]
		var st_val := float(squad_stress.get(cid, 0))
		var st_ratio := clampf(st_val / 100.0, 0.0, 1.0)
		var is_bd := bool(squad_breakdown.get(cid, false))
		h["stress_ratio"] = st_ratio
		h["breakdown"] = is_bd
		if cid == "sera":
			var s_node: Node2D = h["sera_node"]
			if is_instance_valid(s_node) and s_node.has_method("set_stress_ratio"):
				s_node.call("set_stress_ratio", st_ratio)
		var bd_glow: Sprite2D = h.get("breakdown_glow") as Sprite2D
		if is_instance_valid(bd_glow):
			var show_bd := is_bd or st_ratio >= 0.72
			bd_glow.visible = show_bd
			if show_bd:
				var a := 0.34 if is_bd else lerpf(0.08, 0.22, (st_ratio - 0.72) / 0.28)
				bd_glow.modulate = Color(0.95, 0.16, 0.36, a) if is_bd else Color(0.74, 0.22, 0.96, a)

	# Sync enemy states (broken, windup countdown==1, support aura, target halo, Sovereign eclipse mark)
	for i in range(mini(_enemies.size(), enemies_state.size())):
		var erig := _enemies[i]
		if not is_instance_valid(erig):
			continue
		var est: Dictionary = enemies_state[i] if enemies_state[i] is Dictionary else {}
		var hp := int(est.get("hp", 1))
		var alive := hp > 0
		if not alive and not erig.is_dead():
			erig.act("death", {"source": "lethal"})
		erig.set_broken(alive and bool(est.get("broken", false)))
		erig.set_targeted(alive and i == selected_target)
		erig.set_windup(alive and int(est.get("action_cd", 99)) == 1)
		erig.set_support_aura(alive and bool(est.get("support", false)))

		var intent: Dictionary = est.get("intent", {}) if est.get("intent") is Dictionary else {}
		var ikind := String(intent.get("kind", "")).to_lower()
		if alive and ikind == "eclipse":
			var marked_id := String(intent.get("target", "")).strip_edges().to_lower()
			var m_pt := _hero_caster_stage_anchor(marked_id) if _heroes.has(marked_id) else Vector2(548.0, 515.0)
			erig.set_eclipse_mark(true, m_pt)
		else:
			erig.set_eclipse_mark(false)


func play_suprema(hero_id: String, target_indices: Array, skill_name: String, damage_preview: int = 0) -> float:
	_ensure_initialized()
	stop_suprema()

	var cid := hero_id.strip_edges().to_lower()
	var spd := _battle_speed()
	var reduced := _is_reduced_motion()
	_suprema_hero = cid

	if cid == "sera":
		var target_pts := _resolve_target_points(target_indices)
		var primary_pos := target_pts[0] if not target_pts.is_empty() else Vector2(1460.0, 480.0)
		var extras: Array = []
		for k in range(1, target_pts.size()):
			extras.append(target_pts[k])
		_requiem.set_speed_scale(spd)
		if _heroes.has("sera"):
			var s_node: Node2D = _heroes["sera"]["sera_node"]
			if is_instance_valid(s_node) and s_node.has_method("set_expression"):
				s_node.call("set_expression", "determined")
		_requiem.play(get_requiem_sera_palm(), primary_pos, skill_name, damage_preview, extras)
		var base_dur := 2.10 if reduced else 4.00
		return base_dur / spd

	var hero_anchor := _hero_caster_stage_anchor(cid)
	var target_anchor := Vector2(1460.0, 485.0)
	if cid == "rinne":
		target_anchor = Vector2(545.0, 555.0)
	else:
		var tpts := _resolve_target_points(target_indices)
		if not tpts.is_empty():
			target_anchor = tpts[0]
	_hero_suprema.play(cid, hero_anchor, target_anchor, skill_name, spd)
	return _hero_suprema.get_estimated_duration(spd)


func is_suprema_playing() -> bool:
	var r_play := is_instance_valid(_requiem) and _requiem.is_playing()
	var h_play := is_instance_valid(_hero_suprema) and _hero_suprema.is_playing()
	return r_play or h_play


func stop_suprema() -> void:
	if is_instance_valid(_requiem):
		_requiem.stop_and_reset()
	if is_instance_valid(_hero_suprema):
		_hero_suprema.stop_and_reset()
	_suprema_hero = ""
	if _heroes.has("sera"):
		var s_node: Node2D = _heroes["sera"]["sera_node"]
		if is_instance_valid(s_node) and s_node.is_inside_tree() and s_node.has_method("play_requiem_pose"):
			s_node.call("play_requiem_pose", "idle")
	if is_instance_valid(_camera) and _camera.is_inside_tree():
		_camera.reset_framing(4.0)


func herald_sound(event: String) -> bool:
	return is_instance_valid(_herald) and _herald.sound.cue(event)


func sync_herald(hp: int, capacity: int) -> void:
	if is_instance_valid(_herald):
		_herald.health(hp,capacity)


func play_victory() -> void:
	if is_instance_valid(_herald):
		_herald.victory()
	_clear_replies()
	_ensure_initialized()
	for cid in _hero_order:
		if cid == "sera":
			var s_node: Node2D = _heroes[cid]["sera_node"]
			if is_instance_valid(s_node) and s_node.has_method("set_expression"):
				s_node.call("set_expression", "victory")
		else:
			_hero_act(cid, "victory")
	_camera.reset_framing(3.2)


func play_defeat() -> void:
	_clear_replies()
	_ensure_initialized()
	for cid in _hero_order:
		if cid == "sera":
			var s_node: Node2D = _heroes[cid]["sera_node"]
			if is_instance_valid(s_node):
				if s_node.has_method("hurt"):
					s_node.call("hurt")
				if s_node.has_method("set_expression"):
					s_node.call("set_expression", "pain", 2.0)
		else:
			_hero_act(cid, "death")
	_camera.reset_framing(3.2)


func get_hero_view_anchor(hero_id: String) -> Vector2:
	return stage_to_view(_hero_caster_stage_anchor(hero_id.strip_edges().to_lower()))


# Durante a preparação, a energia da carta converge no aço em movimento.
func get_kaelen_edge_anchor() -> Vector2:
	if _heroes.has("kaelen") and _heroes.kaelen.muse.visible:
		return stage_to_view(_heroes.kaelen.muse.anchor)
	var rig: KaelenStrikeRig = _hero_rigs.get("kaelen") as KaelenStrikeRig
	if rig != null and _heroes.has("kaelen") and rig.last_sword_tip != rig.last_sword_base:
		var space: Node2D = _heroes.kaelen.space
		var edge := rig.last_sword_base.lerp(rig.last_sword_tip,0.48)
		return stage_to_view(space.transform * edge)
	return get_hero_view_anchor("kaelen")


func get_enemy_view_anchor(enemy_idx: int) -> Vector2:
	if enemy_idx >= 0 and enemy_idx < _enemies.size() and is_instance_valid(_enemies[enemy_idx]):
		return stage_to_view(_enemies[enemy_idx].get_impact_anchor())
	return stage_to_view(Vector2(1460.0, 480.0))


func get_requiem_sera_palm() -> Vector2:
	if _heroes.has("sera"):
		var h: Dictionary = _heroes["sera"]
		var s_node: Node2D = h["sera_node"]
		var space: Node2D = h["space"]
		if is_instance_valid(s_node) and is_instance_valid(space) and s_node.has_method("get_palm_point"):
			var live_p: Variant = s_node.call("get_palm_point")
			if live_p is Vector2 and live_p != Vector2.ZERO:
				return space.transform * (live_p + Vector2(22.0, -8.0))
	return Vector2(564.0, 515.0)


func get_debug_state() -> Dictionary:
	var enemies_dbg: Array = []
	for erig in _enemies:
		if is_instance_valid(erig):
			enemies_dbg.append(erig.get_debug_state())
	var heroes_dbg := {}
	for cid in _hero_order:
		if not _heroes.has(cid):
			continue
		var h: Dictionary = _heroes[cid]
		var info := {
			"slot": int(h["slot"]),
			"feet": _hero_slot_feet[int(h["slot"])],
			"action": String(h.get("action", "idle")),
			"stress_ratio": float(h.get("stress_ratio", 0.0)),
			"breakdown": bool(h.get("breakdown", false)),
		}
		if cid == "vex" and _hero_rigs.get("vex") != null:
			info["vex_rig"] = _hero_rigs["vex"].call("get_debug_state")
		elif cid == "kaelen" and _hero_rigs.get("kaelen") != null:
			info["kaelen_rig"] = (_hero_rigs["kaelen"] as KaelenStrikeRig).get_debug_state()
		elif cid == "rinne" and _hero_rigs.get("rinne") != null:
			info["rinne_rig"] = (_hero_rigs["rinne"] as RinneCombatRig).get_debug_state()
		elif cid == "sera" and is_instance_valid(h.get("sera_node")):
			info["sera"] = (h["sera_node"] as Node2D).call("get_debug_state")
		heroes_dbg[cid] = info
	return {
		"act": _act,
		"room_type": _room_type,
		"view_size": _view_size,
		"stage_scale": _stage_scale,
		"stage_offset": _stage_offset,
		"squad_ids": _squad_ids.duplicate(),
		"focused_hero": _focused_hero,
		"suprema_playing": is_suprema_playing(),
		"suprema_hero": _suprema_hero,
		"battle_speed": _battle_speed(),
		"reduced_motion": _is_reduced_motion(),
		"camera": _camera.get_debug_state() if is_instance_valid(_camera) else {},
		"requiem": _requiem.get_debug_state() if is_instance_valid(_requiem) else {},
		"hero_suprema": _hero_suprema.get_debug_state() if is_instance_valid(_hero_suprema) else {},
		"heroes": heroes_dbg,
		"enemies": enemies_dbg,
	}


# ==============================================================================
# HERO ASSEMBLY (KAELEN, RINNE, SERA, VEX — ANY SLOT 0, 1, 2)
# ==============================================================================

func _clear_encounter() -> void:
	if is_instance_valid(_herald):
		_herald.hide()
		_herald.queue_free()
		_herald = null
	_clear_replies()
	_cast_tracks.clear()
	_strokes.clear()
	_hero_rigs.clear()
	if is_instance_valid(_actors_root):
		for child in _actors_root.get_children():
			child.queue_free()
	for tfx in _transient_fx:
		var sp: Node = tfx.get("node") as Node
		if is_instance_valid(sp):
			sp.queue_free()
	_transient_fx.clear()
	_heroes.clear()
	_hero_order.clear()
	_finish.clear()
	_enemies.clear()
	_enemy_slot_feet.clear()
	_hide_stage_vfx()


func _hide_stage_vfx() -> void:
	for sp in [_arc, _exec_slash_a, _exec_slash_b, _embers, _kaelen_focus_glow, _kaelen_ring, _kaelen_ring_outer, _shield, _beacon_beam, _rune, _rinne_focus_glow, _calm_wave, _rinne_ring]:
		if is_instance_valid(sp):
			sp.visible = false
	for p in [_p_kaelen_embers, _p_kaelen_dust, _p_rinne_guard, _p_rinne_calm, _p_arcane_burst]:
		if is_instance_valid(p):
			p.emitting = false
			p.visible = false


func _spawn_hero(cid: String, slot_idx: int, slot_feet: Vector2) -> void:
	var shadow_group := Node2D.new()
	shadow_group.name = "Shadow_%s" % cid
	shadow_group.position = slot_feet
	shadow_group.z_index = 5
	_actors_root.add_child(shadow_group)
	_ellipse(Vector2(0.0, 2.0), Vector2(149.0, 21.0), Color(0.01, 0.006, 0.025, 0.66), 0, shadow_group, false)
	if cid=="sera":
		_ellipse(Vector2(-55,2),Vector2(83,9),Color(0.016,0.01,0.028,0.92),0,shadow_group,false)
		_ellipse(Vector2(0,0),Vector2(35,8),Color(0.016,0.01,0.028,0.98),0,shadow_group,false)
	var bd_glow := _ellipse(Vector2(0.0, 0.0), Vector2(138.0, 22.0), Color(0.95, 0.16, 0.36, 0.0), 1, shadow_group, true)
	bd_glow.visible = false

	match cid:
		"kaelen":
			var space := Node2D.new()
			space.name = "HeroSpace_kaelen"
			space.scale = Vector2.ONE * 0.88
			space.position = slot_feet - KAELEN_STAGE_FEET * space.scale
			_actors_root.add_child(space)
			var actor := _assemble_rig_actor("kaelen", _rig_json_cache.get("kaelen", []), KAELEN_GROUND, KAELEN_FEET_LOCAL, KAELEN_SCALE, BASE_TINT["kaelen"], space)
			var k_rig := KaelenStrikeRig.new()
			actor["slot"] = slot_idx
			actor["space"] = space
			k_rig.setup(actor, space, Z_ACTOR, STAGE_ROOT + "sword_trail.gdshader")
			actor["shadow"] = shadow_group
			actor["breakdown_glow"] = bd_glow
			actor["stress_ratio"] = 0.0
			actor["breakdown"] = false
			_hero_rigs["kaelen"] = k_rig
			_heroes["kaelen"] = actor

		"rinne":
			var space := Node2D.new()
			space.name = "HeroSpace_rinne"
			space.scale = Vector2.ONE * 0.91
			space.position = slot_feet - RINNE_STAGE_FEET * space.scale
			_actors_root.add_child(space)
			var actor := _assemble_rig_actor("rinne", _rig_json_cache.get("rinne", []), RINNE_GROUND, RINNE_FEET_LOCAL, RINNE_SCALE, BASE_TINT["rinne"], space)
			var r_rig := RinneCombatRig.new()
			r_rig.setup(actor, space, Z_ACTOR)
			actor["slot"] = slot_idx
			actor["space"] = space
			actor["shadow"] = shadow_group
			actor["breakdown_glow"] = bd_glow
			actor["stress_ratio"] = 0.0
			actor["breakdown"] = false
			_hero_rigs["rinne"] = r_rig
			_heroes["rinne"] = actor

		"sera":
			var space := Node2D.new()
			space.name = "HeroSpace_sera"
			space.scale = Vector2.ONE * 0.89
			space.position = slot_feet - SERA_FEET * space.scale
			space.z_index = Z_ACTOR + 6
			_actors_root.add_child(space)
			var s_node: Node2D = SeraScript.new()
			s_node.name = "Sera"
			space.add_child(s_node)
			_finish.mirror(_actors_root,s_node.call("body_sprite"),s_node,space,cid,"atlas",slot_feet,_act)
			_ellipse(Vector2(-10.0, -4.0), Vector2(126.0, 18.0), Color(0.55, 0.17, 0.97, 0.14), 1, shadow_group, true)
			_heroes["sera"] = {
				"slot": slot_idx,
				"space": space,
				"sera_node": s_node,
				"shadow": shadow_group,
				"breakdown_glow": bd_glow,
				"action": "idle",
				"time": 0.0,
				"sera_skill_timer": 0.0,
				"stress_ratio": 0.0,
				"breakdown": false,
			}

		"vex":
			_spawn_vex_hero(slot_idx, slot_feet, shadow_group, bd_glow)


func _spawn_vex_hero(slot_idx: int, slot_feet: Vector2, shadow_group: Node2D, bd_glow: Sprite2D) -> void:
	var has_json := FileAccess.file_exists(VEX_RIG_JSON)
	var has_script := ResourceLoader.exists(VEX_RIG_SCRIPT_PATH)

	if has_json and has_script:
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(VEX_RIG_JSON))
		var vex_script: Variant = load(VEX_RIG_SCRIPT_PATH)
		if parsed is Dictionary and parsed.has("vex") and vex_script != null:
			var feet_arr: Array = parsed.get("feet_local", [502.0, 1466.0])
			var feet_local := Vector2(float(feet_arr[0]), float(feet_arr[1]))
			var v_scale := float(parsed.get("scale", 0.308)) * 0.91
			var v_ground := slot_feet - feet_local * v_scale
			var actor := _assemble_rig_actor("vex", parsed["vex"], v_ground, feet_local, v_scale, BASE_TINT["vex"], _actors_root)
			actor["ground_pos"] = v_ground
			actor["feet_local"] = feet_local
			actor["scale_factor"] = v_scale
			actor["slot"] = slot_idx
			actor["shadow"] = shadow_group
			actor["breakdown_glow"] = bd_glow
			actor["stress_ratio"] = 0.0
			actor["breakdown"] = false

			var v_rig: RefCounted = vex_script.new()
			v_rig.call("setup", actor, _actors_root, Z_ACTOR, STAGE_ROOT + "sword_trail.gdshader")
			_hero_rigs["vex"] = v_rig
			_heroes["vex"] = actor
			return

	# Clean graceful fallback if VexCombatRig / vex_rig.json are not yet present on disk
	var holder := Node2D.new()
	holder.name = "HeroFallback_vex"
	holder.position = slot_feet
	holder.z_index = Z_ACTOR + 6
	_actors_root.add_child(holder)

	var sp := Sprite2D.new()
	sp.texture = load(STAGE_ROOT + "vex/01_repouso.png")
	sp.centered = false
	sp.offset = Vector2(-502.0, -1466.0)
	sp.scale = Vector2.ONE * 0.308
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	holder.add_child(sp)

	var refl := Sprite2D.new()
	refl.texture = sp.texture
	refl.centered = false
	refl.offset = Vector2(-502.0, -1466.0)
	refl.scale = Vector2(0.308, -0.308 * 0.56)
	refl.position = slot_feet + Vector2(0.0, 4.0)
	refl.material = _pose_refl_mat
	refl.z_index = 6
	_actors_root.add_child(refl)

	_heroes["vex"] = {
		"slot": slot_idx,
		"root": holder,
		"fallback_sprite": sp,
		"fallback_refl": refl,
		"shadow": shadow_group,
		"breakdown_glow": bd_glow,
		"action": "idle",
		"time": 0.0,
		"meta": {},
		"focus_w": 0.0,
		"stress_ratio": 0.0,
		"breakdown": false,
	}


func _assemble_rig_actor(
	id: String,
	pieces: Array,
	ground_pos: Vector2,
	feet_local: Vector2,
	factor: float,
	tint: Color,
	parent_node: Node2D
) -> Dictionary:
	var holder := Node2D.new()
	holder.name = id
	holder.position = ground_pos
	holder.scale = Vector2.ONE * factor
	holder.modulate = tint
	parent_node.add_child(holder)

	var motion_pivot := Node2D.new()
	motion_pivot.name = "motion_pivot"
	motion_pivot.position = feet_local
	holder.add_child(motion_pivot)

	var rig := Node2D.new()
	rig.name = "rig"
	rig.position = -feet_local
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
		var parent_bone: Node2D = bones.get(String(part["parent"]), rig)
		parent_bone.add_child(joint)
		var sp := _sprite(String(part["file"]), -Vector2(float(part["anchor"][0]), float(part["anchor"][1])), Z_ACTOR + int(part["z"]), joint)
		sp.centered = false
		_finish.light(sp,id,pname,_act)

	# O quadril vem depois das botas na ordem de desenho. Medir o chão somente
	# quando toda a hierarquia do esqueleto estiver conectada.
	for part in pieces:
		var pname := String(part["name"])
		if pname in ["bota_dir","bota_esq","perna_dir","perna_esq"]:
			var sp: Sprite2D = bones[pname].get_child(0)
			var patch: Sprite2D
			if pname.begins_with("bota"):
				patch=_ellipse(Vector2.ZERO,Vector2(38.0,7.0),Color(0.012,0.006,0.024,0.96),6,_actors_root)
			var feet:=_actors_root.to_local(motion_pivot.global_position)
			_finish.mirror(_actors_root,sp,rig,holder,id,pname,feet,_act,patch)

	var poses := {}
	for pose in POSE_KEYS:
		var pose_str: String = String(pose)
		var pose_path: String = STAGE_ROOT + id + "/" + pose_str + ".png"
		if not ResourceLoader.exists(pose_path):
			continue
		var sp := _sprite(id + "/" + pose_str + ".png", -feet_local, Z_ACTOR + 25, motion_pivot)
		sp.centered = false
		sp.modulate.a = 0.0
		sp.hide()
		poses[pose_str] = sp

		_finish.light(sp,id,"pose",_act)
		_finish.mirror(_actors_root,sp,sp,holder,id,"pose",_actors_root.to_local(motion_pivot.global_position),_act)

	var muse := MuseCombat.new()
	muse.z_index = Z_ACTOR + 25
	holder.add_child(muse)
	_finish.light(muse,id,"pose",_act)
	muse.prepare(id,_act)
	_finish.mirror(_actors_root,muse,muse,holder,id,"pose",_actors_root.to_local(motion_pivot.global_position),_act)
	return {
		"muse": muse,
		"root": holder,
		"pivot": motion_pivot,
		"rig": rig,
		"bones": bones,
		"rest_pos": rest_pos,
		"poses": poses,
		"base_tint": tint,
		"action": "idle",
		"time": 0.0,
		"meta": {},
		"fx_flags": {},
		"focus_w": 0.0,
		"follow_through": 0.0,
		"follow_time": 0.0,
		"phase": "idle",
		"pose_key": "rig",
		"rig_alpha": 1.0,
		"pose_alphas": {},
		"dissolve": 0.0,
		"active_vfx": [],
	}


func _reposition_hero_slot(cid: String, new_feet: Vector2) -> void:
	if not _heroes.has(cid):
		return
	var h: Dictionary = _heroes[cid]
	var shadow: Node2D = h.get("shadow") as Node2D
	if is_instance_valid(shadow):
		shadow.position = new_feet
	match cid:
		"kaelen":
			var sp_n: Node2D = h["space"]
			if is_instance_valid(sp_n):
				sp_n.position = new_feet - KAELEN_STAGE_FEET * sp_n.scale
		"rinne":
			var sp_n: Node2D = h["space"]
			if is_instance_valid(sp_n):
				sp_n.position = new_feet - RINNE_STAGE_FEET * sp_n.scale
		"sera":
			var sp_n: Node2D = h["space"]
			if is_instance_valid(sp_n):
				sp_n.position = new_feet - SERA_FEET * sp_n.scale
		"vex":
			if _hero_rigs.get("vex") != null:
				var feet_local: Vector2 = h.get("feet_local", Vector2(502.0, 1466.0))
				var v_scale: float = float(h.get("scale_factor", 0.308))
				var g_pos := new_feet - feet_local * v_scale
				h["ground_pos"] = g_pos
				if String(h.get("action", "idle")) in ["idle", "focus"]:
					(h["root"] as Node2D).position = g_pos
			else:
				var holder: Node2D = h.get("root") as Node2D
				if is_instance_valid(holder):
					holder.position = new_feet
				var refl: Node2D = h.get("fallback_refl") as Node2D
				if is_instance_valid(refl):
					refl.position = new_feet + Vector2(0.0, 4.0)


# ==============================================================================
# HERO ACTIONS & PER-FRAME STAGE UPDATE
# ==============================================================================

func _set_hero_focus_state(cid: String, is_focused: bool) -> void:
	if not _heroes.has(cid):
		return
	var h: Dictionary = _heroes[cid]
	if cid == "sera":
		var s_node: Node2D = h["sera_node"]
		if is_instance_valid(s_node):
			s_node.set("focused", is_focused)
			if s_node.has_method("set_expression"):
				if is_focused:
					s_node.call("set_expression", "focused")
				elif s_node.has_method("get_expression") and String(s_node.call("get_expression")) == "focused":
					s_node.call("set_expression", "neutral")
		return
	var cur := String(h.get("action", "idle"))
	if is_focused and cur == "idle":
		_hero_act(cid, "focus")
	elif not is_focused and cur == "focus":
		_hero_act(cid, "idle")


func _hero_act(cid: String, action: String, meta: Dictionary = {}) -> void:
	if not _heroes.has(cid) or cid == "sera":
		return
	var actor: Dictionary = _heroes[cid]
	var prev := String(actor.get("action", "idle"))
	if prev == "death" and action != "idle":
		return
	if action == "focus" and prev == "focus":
		actor["meta"] = meta.duplicate()
		return
	if action == "idle":
		if prev == "focus":
			actor["action"] = "idle"
			actor["meta"] = {}
			return
		actor["action"] = "idle"
		actor["time"] = 0.0
		actor["meta"] = {}
		actor["fx_flags"] = {}
		actor["focus_w"] = 0.0
		actor["follow_through"] = 0.0
		actor["follow_time"] = 0.0
		if cid == "kaelen" and _hero_rigs.get("kaelen") != null:
			(_hero_rigs["kaelen"] as KaelenStrikeRig).reset(actor)
		elif cid == "rinne" and _hero_rigs.get("rinne") != null:
			(_hero_rigs["rinne"] as RinneCombatRig).reset(actor)
		elif cid == "vex" and _hero_rigs.get("vex") != null:
			_hero_rigs["vex"].call("reset", actor)
		return

	actor["action"] = action
	actor["time"] = 0.0
	actor["meta"] = meta.duplicate()
	actor["fx_flags"] = {}
	if action != "focus":
		if actor.has("muse") and MuseCombat.CARDS.has(meta.get("card_id","")):
			actor.meta["entry_focus"] = float(actor.get("focus_w",0.0))
			# A fila pode liberar a próxima carta no contato, antes do retorno.
			# Continuar da posição atual sem bloquear a jogada.
			if cid in ["kaelen","vex"] and actor.muse.visible and actor.muse.travel > 0.0:
				actor.meta["takeoff"] = Vector2(actor.muse.ground.x,actor.muse.lift)
		actor["focus_w"] = 0.0


func _trigger_single_hero_hit(cid: String, _partial: bool) -> void:
	if not _heroes.has(cid) or _cast_tracks.has(cid):
		return
	if cid == "sera":
		var s_node: Node2D = _heroes["sera"]["sera_node"]
		if is_instance_valid(s_node):
			if s_node.has_method("hurt"):
				s_node.call("hurt")
			if s_node.has_method("set_expression"):
				s_node.call("set_expression", "pain", 0.65)
	else:
		_hero_act(cid, "hit")


func _hero_action_duration(cid: String, action: String) -> float:
	if action in ["idle", "focus", "victory", "death"]:
		return -1.0
	match cid:
		"rinne":
			match action:
				"guard", "calm":
					return 0.95
				"block_impact":
					return 0.78
				"hit":
					return 0.58
			return 0.95
		"vex":
			match action:
				"flurry":
					return 1.10
				"toxic":
					return 0.98
				"guard":
					return 0.90
				"hit":
					return 0.54
			return 0.92
		_:
			match action:
				"attack", "execute":
					return 1.04
				"hit":
					return 0.58
			return 1.04


func _process(delta: float) -> void:
	if not _initialized:
		return
	_update_stage(clampf(delta, 0.0, 0.05))


func _update_stage(delta: float) -> void:
	var reduced := _is_reduced_motion()
	var motion_s := 0.35 if reduced else 1.0
	var spd := _battle_speed()

	_pose_refl_mat.set_shader_parameter("ripple_speed", 0.0 if reduced else 1.20)
	_pose_refl_mat.set_shader_parameter("ripple_amp", 0.0030 if reduced else 0.0070)

	var actor_delta := delta * spd
	if _hit_stop_remaining > 0.0 and delta > 0.0:
		_hit_stop_remaining = maxf(0.0, _hit_stop_remaining - delta)
		actor_delta = 0.0

	_clock += actor_delta
	_strokes.advance(actor_delta,reduced)
	if is_instance_valid(_herald):
		_herald.advance(actor_delta,reduced)
	_advance_replies(actor_delta,reduced)

	# Parallax cathedral drift + Act 2 Eclipse animation
	var drift := Vector2(sin(0.23 * _clock), sin(0.37 * _clock)) * motion_s
	_sky.position = SKY_CENTER + drift * Vector2(3.8, 1.5)
	_lights.position = _sky.position
	var base_light_a := 0.38 if _act >= 2 else 0.27
	_lights.modulate.a = base_light_a + (0.06 * sin(_clock * 4.4) + 0.04 * sin(_clock * 8.3)) * motion_s
	_ruins.position = SKY_CENTER - drift * Vector2(6.0, 1.4)
	_clouds.position.x = 960.0 + 128.0 * sin(_clock * 0.058)
	_fog.position.x = 960.0 - 197.0 * sin(_clock * 0.091)

	if _act >= 2 and is_instance_valid(_eclipse_group):
		_eclipse_group.position = ACT2_MOON_POS + drift * Vector2(3.8, 1.5)
		_eclipse_corona.rotation = 0.0 if reduced else _clock * 0.14
		var ep := 1.0 if reduced else (0.95 + 0.05 * sin(_clock * 2.2))
		_eclipse_glow.scale = Vector2(2.45, 2.05) * ep
		_act2_embers.speed_scale = 0.35 if reduced else 1.0

	for erig in _enemies:
		if is_instance_valid(erig):
			erig.set_speed_scale(spd)

	# Update each hero
	for cid in _hero_order:
		if not _heroes.has(cid):
			continue
		var h: Dictionary = _heroes[cid]
		var cue: Dictionary = _cast_tracks.get(cid,{})
		if not cue.is_empty() and cue.arrived:
			_cast_tracks.erase(cid)
		if cid == "sera":
			if not cue.is_empty() and cue.action=="cast":
				h.sera_node.sample_spell(float(cue.elapsed),bool(cue.arrived))
			var st := float(h.get("sera_skill_timer", 0.0))
			if st > 0.0 and delta > 0.0:
				st = maxf(0.0, st - delta)
				h["sera_skill_timer"] = st
				if st <= 0.0 and not is_suprema_playing():
					var s_node: Node2D = h["sera_node"]
					if is_instance_valid(s_node) and s_node.has_method("play_requiem_pose"):
						s_node.call("play_requiem_pose", "idle")
			continue

		var step := actor_delta
		if not cue.is_empty() and cue.action == h.action:
			var sample := float(cue.beat)*float(cue.elapsed)/float(cue.duration)
			step = maxf(0.0,sample-float(h.time))
			h.time = sample
		else:
			h["time"] = float(h.get("time", 0.0)) + actor_delta
		var target_focus := 1.0 if String(h.get("action", "idle")) == "focus" else 0.0
		if delta > 0.0:
			h["focus_w"] = lerpf(float(h.get("focus_w", 0.0)), target_focus, 1.0 - exp(-11.0 * delta))
		elif target_focus > 0.5 and float(h.get("focus_w", 0.0)) < 0.05:
			h["focus_w"] = 0.15

		var ft := float(h.get("follow_through", 0.0))
		if ft > 0.001:
			var ftime := float(h.get("follow_time", 0.0)) + actor_delta
			h["follow_time"] = ftime
			ft = exp(-5.2 * ftime)
			h["follow_through"] = 0.0 if ft < 0.004 else ft

		var dur := _hero_action_duration(cid, String(h.get("action", "idle")))
		if dur > 0.0 and float(h["time"]) >= dur:
			var fin := String(h["action"])
			h["action"] = "idle"
			h["time"] = 0.0
			h["meta"] = {}
			h["fx_flags"] = {}
			if fin in ["attack", "execute", "guard", "block_impact", "calm", "flurry", "toxic", "hit"]:
				h["follow_through"] = 1.0 if fin in ["attack", "execute", "flurry"] else 0.80
				h["follow_time"] = 0.0

		# O atacante passa no primeiro plano ao cruzar um aliado ou inimigo.
		# A troca é local ao atacante e termina inclusive em interrupções.
		if cid in ["kaelen","vex"]:
			var advancing := String(h.action) in ["attack","execute","flurry"]
			var layer: Node2D = h.space if cid=="kaelen" else h.root
			layer.z_index = 25 if advancing and h.time>0.08 and h.time<1.01 else 0
		if h.has("muse") and _present_muse(h,cid,dur,reduced):
			continue
		match cid:
			"kaelen":
				_update_kaelen(h, reduced, step)
			"rinne":
				_update_rinne(h, reduced, step)
			"vex":
				_update_vex(h, reduced, step)

	# Manter as sombras, os atores e os impactos no mesmo plano, com a
	# interface e a catedral fora da abertura do enquadramento.
	var frame := Transform2D.IDENTITY
	if not reduced and _heroes.has("kaelen") and _hero_rigs.kaelen.preview_k01:
		var kaelen: Dictionary = _heroes.kaelen
		if kaelen.muse.clip.is_empty() and (kaelen.action == "execute" or (kaelen.action == "attack" and kaelen.meta.get("card_id", "") == "kaelen_iron_slash")):
			frame = KaelenStrikeRig.HeavyStrike.framing(kaelen.time, kaelen.slot)
	_set_strike_frame(frame)
	_update_transient_fx(delta * spd)
	_finish.update(_actors_root,_heroes,_clock,reduced)


func _set_strike_frame(frame: Transform2D) -> void:
	_actors_root.transform = frame
	_vfx_layer.transform = frame


# Exclusão mútua entre pose pintada e rig. O sprite pertence ao mesmo
# ator e usa o mesmo plano de luz, sombra e reflexo, inclusive no Ato 2.
func _present_muse(h: Dictionary, cid: String, duration: float, reduced: bool) -> bool:
	var muse: MuseCombat = h.muse
	var feet: Vector2 = _hero_slot_feet[int(h.slot)]
	if not muse.present(h,_actors_root,feet,duration,reduced):
		return false
	if not h.fx_flags.has("muse"):
		h.fx_flags["muse"] = true
		_hero_rigs[cid].reset(h)
		h.root.modulate = h.base_tint
		if cid == "kaelen":
			_kaelen_focus_glow.hide()
		elif cid == "rinne":
			h.space.z_index = 0
			for fx in [_rinne_focus_glow,_shield,_beacon_beam,_rune,_calm_wave,_rinne_ring]:
				fx.hide()
	var t := float(h.time)
	if not muse.visible:
		# A guarda se prepara e absorve o pouso usando a cadeia de joelhos
		# do próprio personagem. A articulação nunca aparece sobre a folha.
		var focus := float(h.meta.get("entry_focus",0.0)) * (1.0-muse.brace) if t < 0.10 else 0.0
		h.pivot.rotation = 0.0
		h.pivot.scale = Vector2.ONE
		_apply_pose_weights(h,1.0,{})
		match cid:
			"kaelen":
				h.root.position = KAELEN_GROUND
				_hero_rigs.kaelen.apply_rest_pose(_clock,1.0,muse.brace,focus)
				_hero_rigs.kaelen.sync_idle_scarf()
				_hero_rigs.kaelen.update_sword_anchors()
			"rinne":
				h.root.position = RINNE_GROUND
				_hero_rigs.rinne.apply_rest_pose(_clock,1.0,muse.brace,focus)
				_hero_rigs.rinne.update_shield_anchors()
			"vex":
				_hero_rigs.vex.apply_idle(h,_clock,false,1.0,muse.brace,focus)
	elif cid == "rinne":
		_hero_rigs.rinne.costume.follow_cast(muse,muse.cell,t,RINNE_SCALE * h.space.scale.x / MuseCombat.SCALE.baluarte)
	if cid == "kaelen":
		_embers.hide()
		_kaelen_ring.hide()
		_kaelen_ring_outer.hide()
		if muse.travel > 0.0 and not h.fx_flags.has("launch_dust"):
			h.fx_flags["launch_dust"] = true
			var start: Vector2 = h.meta.get("takeoff",feet)
			_fire_particles(_p_kaelen_dust,Vector2(start.x-54.0,feet.y),Color(0.76,0.78,0.88),10)
		var target: Vector2 = h.meta.targets[0] if not h.meta.targets.is_empty() else _first_alive_enemy_anchor()
		if t >= 0.48 - 0.00001 and not h.fx_flags.has("steel_contact"):
			h.fx_flags["steel_contact"] = target
			_fire_particles(_p_kaelen_dust,h.shadow.position + Vector2(50,-6),Color(0.80,0.82,0.92),11)
		_kaelen_contact_fx(h,t,target,h.action == "execute",false)
	elif cid == "vex" and t >= 0.502 and not h.fx_flags.has("touchdown"):
		h.fx_flags["touchdown"] = true
		_hero_rigs.vex.landing_dust(muse.ground)
	elif cid == "rinne" and muse.cell == 6 and not h.fx_flags.has("aegis"):
		h.fx_flags["aegis"] = true
		_spawn_transient_ring(muse.anchor,ImpactArt.GOLD,44.0,194.0,0.31)
	return true


func _kaelen_contact_fx(actor: Dictionary, t: float, impact_pt: Vector2, is_exec: bool, reduced: bool) -> void:
	var sparks := _pulse(t, 0.48, 0.505, 0.76)
	if sparks > 0.005:
		_embers.visible = true
		_embers.position = impact_pt
		_embers.modulate = Color(1.0, 0.88 if is_exec else 0.96, 0.72 if is_exec else 0.92, sparks)
		_embers.scale = Vector2.ONE * ((0.42 if is_exec else 0.34) + (0.94 if is_exec else 0.72) * smoothstep(0.44, 0.80, t))

	if t >= 0.48 and not actor["fx_flags"].has("impact_embers"):
		actor["fx_flags"]["impact_embers"] = true
		_fire_particles(_p_kaelen_embers, impact_pt, Color(1.0, 0.62, 0.24) if is_exec else Color(1.0, 0.30, 0.22), 28 if is_exec else 18)

	var ring_u := clampf((t - 0.48) / 0.27, 0.0, 1.0)
	if t >= 0.48 and ring_u < 1.0:
		_kaelen_ring.visible = true
		_kaelen_ring.position = impact_pt
		var rs := lerpf(42.0, 290.0 if is_exec else 215.0, _ease_out_cubic(ring_u))
		_kaelen_ring.scale = Vector2.ONE * (rs / 256.0)
		_kaelen_ring.modulate = Color(1.0, 0.84 if is_exec else 0.34, 0.54 if is_exec else 0.30, (1.0 - ring_u) * (0.76 if is_exec else 0.56) * (0.6 if reduced else 1.0))

	if is_exec:
		var outer_u := clampf((t - 0.48) / 0.36, 0.0, 1.0)
		if t >= 0.48 and outer_u < 1.0:
			_kaelen_ring_outer.visible = true
			_kaelen_ring_outer.position = impact_pt
			var or_sz := lerpf(70.0, 410.0, _ease_out_cubic(outer_u))
			_kaelen_ring_outer.scale = Vector2(or_sz / 256.0, (or_sz * 0.82) / 256.0)
			_kaelen_ring_outer.modulate = Color(1.0, 0.24, 0.12, (1.0 - outer_u) * 0.68 * (0.55 if reduced else 1.0))


func _update_kaelen(actor: Dictionary, reduced: bool, actor_dt: float) -> void:
	var holder: Node2D = actor["root"]
	var pivot: Node2D = actor["pivot"]
	var space: Node2D = actor["space"]
	var k_rig: KaelenStrikeRig = _hero_rigs.get("kaelen") as KaelenStrikeRig
	var t: float = float(actor["time"])
	var act_name: String = String(actor["action"])
	var base_tint: Color = actor["base_tint"]
	var motion_s := 0.38 if reduced else 1.0

	var focus_w := float(actor["focus_w"])
	if k_rig != null:
		k_rig.apply_rest_pose(_clock,motion_s)

	var offset := Vector2.ZERO
	var p_scale := Vector2.ONE
	var p_rot := 0.0
	var tint := base_tint
	var alpha := 1.0
	var rig_w := 1.0
	var pose_w := {}

	_arc.visible = false
	_exec_slash_a.visible = false
	_exec_slash_b.visible = false
	_embers.visible = false
	_kaelen_ring.visible = false
	_kaelen_ring_outer.visible = false

	var slot_feet: Vector2 = _hero_slot_feet[int(actor["slot"])]
	if focus_w > 0.02 and (act_name == "focus" or act_name == "idle"):
		_kaelen_focus_glow.visible = true
		_kaelen_focus_glow.position = _hero_caster_stage_anchor("kaelen")
		var pf := 0.86 + 0.14 * sin(_clock * 5.2) * motion_s
		_kaelen_focus_glow.scale = Vector2(0.72, 0.58) * (0.85 + 0.25 * focus_w) * pf
		_kaelen_focus_glow.modulate = Color(1.0, 0.20, 0.16, 0.34 * focus_w * pf)
	else:
		_kaelen_focus_glow.visible = false

	var targets_arr: Array = actor["meta"].get("targets", [])
	var impact_pt: Vector2 = targets_arr[0] if not targets_arr.is_empty() else _first_alive_enemy_anchor()

	if (act_name == "attack" or act_name == "execute") and k_rig != null:
		var is_exec := (act_name == "execute")
		var strike: Dictionary = k_rig.update_attack(actor, t, actor_dt, motion_s, reduced, act_name)
		offset = strike["offset"]
		rig_w = float(strike.get("rig_alpha", 1.0))
		pose_w = strike.get("pose_weights", {})
		p_scale = strike.get("pivot_scale", Vector2.ONE)
		p_rot = float(strike.get("pivot_rot", 0.0))

		var rear_b: Vector2 = space.transform * Vector2(strike["rear_boot_stage"])
		var front_b: Vector2 = space.transform * Vector2(strike["front_boot_stage"])
		var push_at := 0.299 if k_rig.preview_k01 else 0.225
		var plant_at := 0.439 if k_rig.preview_k01 else 0.405
		if not reduced and t >= push_at and not actor["fx_flags"].has("launch_dust"):
			actor["fx_flags"]["launch_dust"] = true
			_fire_particles(_p_kaelen_dust, Vector2(rear_b.x, slot_feet.y), Color(0.76, 0.78, 0.88), 10)
		if not reduced and t >= plant_at and not actor["fx_flags"].has("plant_dust"):
			actor["fx_flags"]["plant_dust"] = true
			_fire_particles(_p_kaelen_dust, Vector2(front_b.x, slot_feet.y - 6.0), Color(0.80, 0.82, 0.92), 11)

		# O rastro vem do fio real. Fixar a centelha no ponto de contato
		# evita que acompanhe a espada de volta à guarda.
		var tip: Vector2 = space.transform * Vector2(strike.blade_tip_stage)
		var heel: Vector2 = space.transform * Vector2(strike.blade_base_stage)
		if t >= 0.48 and not actor.fx_flags.has("steel_contact"):
			actor.fx_flags["steel_contact"] = tip.lerp(heel,0.10)
		impact_pt = actor.fx_flags.get("steel_contact",tip)
		_kaelen_contact_fx(actor,t,impact_pt,is_exec,reduced)

	elif act_name == "hit":
		if k_rig != null:
			k_rig.restore_non_attack_state()
			k_rig.sync_idle_scarf()
		var hit_env := (0.72 + 0.28 * smoothstep(0.0, 0.04, t)) * (1.0 - smoothstep(0.08, 0.54, t))
		offset.x = -22.0 * hit_env
		p_rot = -3.4 * hit_env * motion_s
		p_scale = Vector2(1.0 - 0.03 * hit_env * motion_s, 1.0 + 0.025 * hit_env * motion_s)
		var flash := (0.75 * (1.0 - smoothstep(0.0, 0.16, t))) * (0.35 if reduced else 1.0)
		tint = base_tint.lerp(Color(1.42, 0.72, 0.70), flash)
		if t < 0.36:
			rig_w = 0.0
			pose_w["07_dano"] = 1.0
		elif t < 0.43:
			var cf := _crossfade_pair((t - 0.36) / 0.07)
			rig_w = cf.y
			pose_w["07_dano"] = cf.x
	elif act_name == "victory":
		if k_rig != null:
			k_rig.restore_non_attack_state()
			k_rig.sync_idle_scarf()
		if t < 0.18:
			var cf := _crossfade_pair(t / 0.18)
			rig_w = cf.x
			pose_w["08_vitoria"] = cf.y
		else:
			rig_w = 0.0
			pose_w["08_vitoria"] = 1.0
	elif act_name == "death":
		if k_rig != null:
			k_rig.restore_non_attack_state()
			k_rig.sync_idle_scarf()
		var dead := smoothstep(0.0, 0.65, t)
		offset = Vector2(-18.0 * dead, 18.0 * dead)
		p_rot = -6.0 * dead * motion_s
		alpha = 1.0 - dead
		rig_w = 0.0 if t > 0.08 else 1.0 - smoothstep(0.0, 0.08, t)
		pose_w["07_dano"] = smoothstep(0.0, 0.08, t)
	else:
		if k_rig != null:
			k_rig.restore_non_attack_state()
			k_rig.sync_idle_scarf()

	holder.position = KAELEN_GROUND + offset
	holder.modulate = Color(tint.r, tint.g, tint.b, alpha)
	pivot.scale = p_scale
	pivot.rotation_degrees = p_rot
	_apply_pose_weights(actor, rig_w, pose_w)
	if k_rig != null and act_name != "attack" and act_name != "execute":
		k_rig.sync_idle_scarf()
		k_rig.update_sword_anchors()

	var sh: Node2D = actor["shadow"]
	if is_instance_valid(sh):
		sh.position = Vector2(slot_feet.x + offset.x, slot_feet.y)
		sh.modulate.a = alpha


func _update_rinne(actor: Dictionary, reduced: bool, actor_dt: float) -> void:
	var holder: Node2D = actor["root"]
	var pivot: Node2D = actor["pivot"]
	var space: Node2D = actor["space"]
	var r_rig: RinneCombatRig = _hero_rigs.get("rinne") as RinneCombatRig
	var t: float = float(actor["time"])
	var act_name: String = String(actor["action"])
	var card_id := String(actor.meta.get("card_id","")) if act_name == "guard" else ""
	var custom := RinneMotion.KEYS.has(card_id) and not reduced
	var counter := card_id == RinneMotion.COUNTER
	var offensive := counter or card_id == RinneMotion.BASH
	space.z_index = 21 if custom and t > 0.06 and t < 0.86 else 0
	var base_tint: Color = actor["base_tint"]
	var motion_s := 0.38 if reduced else 1.0
	var slot_feet: Vector2 = _hero_slot_feet[int(actor["slot"])]

	var focus_w := float(actor["focus_w"])
	if r_rig != null:
		r_rig.apply_rest_pose(_clock,motion_s)

	var offset := Vector2.ZERO
	var p_scale := Vector2.ONE
	var p_rot := 0.0
	var tint := base_tint
	var alpha := 1.0
	var rig_w := 1.0
	var pose_w := {}

	_shield.visible = false
	_beacon_beam.visible = false
	_rune.visible = false
	_calm_wave.visible = false
	_rinne_ring.visible = false

	if focus_w > 0.02 and (act_name == "focus" or act_name == "idle"):
		_rinne_focus_glow.visible = true
		_rinne_focus_glow.position = _hero_caster_stage_anchor("rinne")
		var pr := 0.88 + 0.12 * sin(_clock * 4.8) * motion_s
		_rinne_focus_glow.scale = Vector2(0.95, 1.08) * (0.85 + 0.22 * focus_w) * pr
		_rinne_focus_glow.modulate = Color(0.96, 0.86, 0.52, 0.34 * focus_w * pr)
	else:
		_rinne_focus_glow.visible = false

	if act_name in ["guard", "block_impact", "calm", "hit"] and r_rig != null:
		var r_res: Dictionary = r_rig.update_action(actor, act_name, t, actor_dt, motion_s, reduced, actor["meta"])
		offset = r_res["offset"]
		rig_w = float(r_res.get("rig_alpha", 1.0))
		pose_w = r_res.get("pose_weights", {})
		p_scale = r_res.get("pivot_scale", Vector2.ONE)
		p_rot = float(r_res.get("pivot_rot", 0.0))
		var r_tmix := float(r_res.get("tint_mix", 0.0))
		if r_tmix > 0.001:
			tint = base_tint.lerp(r_res.get("tint_color", base_tint), r_tmix)

		var sh_face: Vector2 = space.transform * Vector2(r_res.get("shield_face_stage", Vector2(318.0, 526.0)))
		if act_name == "guard":
			var aura_a := smoothstep(0.10, 0.34, t) * (1.0 - smoothstep(0.62, 0.92, t))
			if custom:
				aura_a *= 0.42 if offensive else 0.66
				if counter:
					aura_a = 0.52 * _pulse(t, 0.06, 0.17, 0.28)
			if aura_a > 0.005:
				_shield.visible = true
				_shield.position = sh_face + Vector2(28.0, 8.0)
				_shield.scale = Vector2.ONE * (0.36 + 0.16 * aura_a)
				_shield.modulate = Color(1.0, 0.88, 0.56, 0.50 * aura_a)
			var beam_a := smoothstep(0.16, 0.36, t) * (1.0 - smoothstep(0.58, 0.88, t))
			if custom:
				beam_a *= 0.0 if offensive else 0.65
			if beam_a > 0.005:
				_beacon_beam.visible = true
				_beacon_beam.position = Vector2(slot_feet.x + 28.0 + offset.x * 0.55, 446.0)
				_beacon_beam.rotation = -0.24
				_beacon_beam.scale = Vector2(0.34 + 0.52 * beam_a, 1.06 + 0.14 * beam_a)
				_beacon_beam.modulate = Color(1.0, 0.92, 0.66, 0.58 * beam_a * (0.70 if reduced else 1.0))
			var rune_a := smoothstep(0.08, 0.32, t) * (1.0 - smoothstep(0.66, 0.93, t))
			if custom:
				rune_a *= 0.36 if offensive else 0.72
			if rune_a > 0.005:
				_rune.visible = true
				_rune_plane.position = Vector2(slot_feet.x + offset.x * 0.55, slot_feet.y)
				_rune.rotation = t * (0.55 if reduced else 1.65)
				_rune.scale = Vector2.ONE * (0.76 + 0.22 * rune_a)
				_rune.modulate = Color(1.0, 0.94, 0.76, 0.95 * rune_a)
			var contact_pos := sh_face
			if custom and counter:
				contact_pos = _rinne_blade_tip()
			if custom and t <= 0.38:
				# Amostrar depois da pose evita que o arco saia da posição
				# ocupada pelo escudo ou pela espada no quadro anterior.
				for stroke in _strokes.strokes:
					if stroke.get("rinne_card", "") == card_id:
						stroke.a = contact_pos
			if custom and t >= 0.38:
				if not actor.fx_flags.has("rinne_contact"):
					actor.fx_flags["rinne_contact"] = contact_pos
				contact_pos = actor.fx_flags.rinne_contact
			var ring_u := clampf((t - 0.38) / 0.36, 0.0, 1.0)
			if t >= 0.38 and ring_u < 1.0:
				_rinne_ring.visible = true
				_rinne_ring.position = contact_pos
				var r_sz := lerpf(65.0, 295.0, _ease_out_cubic(ring_u))
				_rinne_ring.scale = Vector2.ONE * (r_sz / 256.0)
				_rinne_ring.modulate = Color(1.0, 0.88, 0.52, (1.0 - ring_u) * 0.65 * (0.55 if reduced else 1.0))
				if custom and counter:
					_rinne_ring.scale *= 0.55
					_rinne_ring.modulate = Color(1.0, 0.25, 0.30, 0.48 * (1.0 - ring_u))
			if t >= 0.38 and not actor["fx_flags"].has("guard_sparks"):
				actor["fx_flags"]["guard_sparks"] = true
				var color := Color("ff5269") if counter else Color(1.0, 0.92, 0.62)
				_fire_particles(_p_rinne_guard, contact_pos + Vector2(8.0, 18.0), color, 12 if offensive else 22)
		elif act_name == "block_impact":
			var parry_a := (0.85 + 0.15 * smoothstep(0.0, 0.04, t)) * (1.0 - smoothstep(0.08, 0.36, t))
			if parry_a > 0.005:
				_shield.visible = true
				_shield.position = sh_face + Vector2(22.0, 4.0)
				_shield.scale = Vector2.ONE * (0.40 + 0.14 * parry_a)
				_shield.modulate = Color(1.0, 0.92, 0.62, 0.48 * parry_a * (0.65 if reduced else 1.0))
		elif act_name == "calm":
			var calm_all := smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.72, 0.94, t))
			var sweep_u := clampf((t - 0.24) / 0.64, 0.0, 1.0)
			if t >= 0.24 and sweep_u < 1.0:
				_calm_wave.visible = true
				_calm_wave.position = Vector2(lerpf(_hero_slot_feet[0].x, _hero_slot_feet[2].x, _ease_out_cubic(sweep_u)), 545.0 - 26.0 * sin(sweep_u * PI))
				_calm_wave.scale = Vector2(lerpf(1.2, 3.6, sweep_u), lerpf(1.6, 2.5, sweep_u))
				_calm_wave.modulate = Color(0.56, 0.96, 1.0, sin(sweep_u * PI) * 0.62 * (0.70 if reduced else 1.0))
			if calm_all > 0.005:
				_rune.visible = true
				_rune_plane.position = Vector2(slot_feet.x, slot_feet.y)
				_rune.rotation = -t * (0.35 if reduced else 0.95)
				_rune.scale = Vector2.ONE * (0.68 + 0.16 * calm_all)
				_rune.modulate = Color(0.54, 0.96, 1.0, 0.62 * calm_all)
			if t >= 0.26 and not actor["fx_flags"].has("calm_motes"):
				actor["fx_flags"]["calm_motes"] = true
				_fire_particles(_p_rinne_calm, Vector2(540.0, 585.0), Color(0.66, 0.98, 1.0), 26)
	elif act_name == "victory":
		if r_rig != null:
			r_rig.restore_idle_state()
		if t < 0.18:
			var cf := _crossfade_pair(t / 0.18)
			rig_w = cf.x
			pose_w["08_vitoria"] = cf.y
		else:
			rig_w = 0.0
			pose_w["08_vitoria"] = 1.0
	elif act_name == "death":
		if r_rig != null:
			r_rig.restore_idle_state()
		var dead := smoothstep(0.0, 0.65, t)
		offset = Vector2(-15.0 * dead, 16.0 * dead)
		p_rot = -5.0 * dead * motion_s
		alpha = 1.0 - dead
		rig_w = 0.0 if t > 0.08 else 1.0 - smoothstep(0.0, 0.08, t)
		pose_w["07_dano"] = smoothstep(0.0, 0.08, t)
	else:
		if r_rig != null:
			r_rig.restore_idle_state()

	holder.position = RINNE_GROUND + offset
	holder.modulate = Color(tint.r, tint.g, tint.b, alpha)
	pivot.scale = p_scale
	pivot.rotation_degrees = p_rot
	_apply_pose_weights(actor, rig_w, pose_w)
	if r_rig != null and not (act_name in ["guard", "block_impact", "calm", "hit"]):
		r_rig.update_shield_anchors()

	var sh: Node2D = actor["shadow"]
	if is_instance_valid(sh):
		sh.position = Vector2(slot_feet.x + offset.x, slot_feet.y)
		sh.modulate.a = alpha


func _update_vex(actor: Dictionary, reduced: bool, _actor_dt: float) -> void:
	var motion_s := 0.38 if reduced else 1.0
	var t := float(actor["time"])
	var act_name := String(actor["action"])
	var slot_feet: Vector2 = _hero_slot_feet[int(actor["slot"])]
	var v_rig: RefCounted = _hero_rigs.get("vex") as RefCounted

	if v_rig != null:
		var holder: Node2D = actor["root"]
		var base_g: Vector2 = actor.get("ground_pos", holder.position)
		if act_name == "idle":
			holder.position = base_g
			holder.modulate = actor["base_tint"]
			v_rig.call("apply_idle", actor, _clock, reduced, motion_s)
		elif act_name == "death":
			var dead := smoothstep(0.0, 0.65, t)
			v_rig.call("apply", actor, "hit", minf(t, 0.45), _clock, reduced, motion_s, Vector2.ZERO)
			holder.position = base_g + Vector2(-18.0 * dead, 16.0 * dead)
			holder.modulate.a = 1.0 - dead
		else:
			var target_w: Vector2 = actor["meta"].get("target_world", _first_alive_enemy_anchor())
			v_rig.call("apply", actor, act_name, t, _clock, reduced, motion_s, target_w)
		var sh: Node2D = actor["shadow"]
		if is_instance_valid(sh):
			sh.position = Vector2(slot_feet.x + (holder.position.x - base_g.x), slot_feet.y)
			sh.modulate.a = holder.modulate.a
		return

	# Clean procedural fallback when VexCombatRig isn't present yet
	var fb_holder: Node2D = actor["root"]
	var off := Vector2.ZERO
	var sc := Vector2(1.0 + 0.01 * sin(_clock * 2.4) * motion_s, 1.0 - 0.01 * sin(_clock * 2.4) * motion_s)
	var alpha := 1.0
	if act_name in ["attack", "flurry", "toxic"]:
		off.x = 180.0 * _pulse(t, 0.05, 0.36, 0.85)
	elif act_name == "guard":
		off.x = -38.0 * _pulse(t, 0.04, 0.25, 0.72)
	elif act_name == "hit":
		off.x = -26.0 * _pulse(t, 0.0, 0.12, 0.48)
	elif act_name == "death":
		var d := smoothstep(0.0, 0.65, t)
		off = Vector2(-16.0 * d, 18.0 * d)
		alpha = 1.0 - d
	fb_holder.position = slot_feet + off
	fb_holder.scale = sc
	fb_holder.modulate.a = alpha


func _apply_pose_weights(actor: Dictionary, rig_w: float, pose_weights: Dictionary) -> void:
	var rig: Node2D = actor["rig"]
	var rw := clampf(rig_w, 0.0, 1.0)
	rig.visible = rw > 0.005
	rig.modulate.a = rw
	actor["rig_alpha"] = rw
	for key in actor["poses"]:
		var sp: Sprite2D = actor["poses"][key]
		var w := clampf(float(pose_weights.get(key, 0.0)), 0.0, 1.0)
		sp.visible = w > 0.005
		sp.modulate.a = w




# ==============================================================================
# TRANSIENT STAGE IMPACT FX & SUPREMA CALLBACKS
# ==============================================================================

func _spawn_transient_ring(pos: Vector2, col: Color, r0: float, r1: float, dur: float) -> void:
	var sp := Sprite2D.new()
	sp.texture = _ring_tex
	sp.material = _add_mat
	sp.position = pos
	sp.z_index = 40
	_vfx_layer.add_child(sp)
	_transient_fx.append({
		"node": sp, "kind": "ring", "col": col, "r0": r0, "r1": r1, "t": 0.0, "delay": 0.0, "dur": dur
	})


func _spawn_transient_sigil(pos: Vector2, col: Color, delay: float, dur: float) -> void:
	var sp := Sprite2D.new()
	sp.texture = TEX_CORONA
	sp.material = _add_mat
	sp.position = pos
	sp.z_index = 40
	sp.visible = false
	_vfx_layer.add_child(sp)
	_transient_fx.append({
		"node": sp, "kind": "sigil", "col": col, "r0": 0.35, "r1": 1.12, "t": 0.0, "delay": delay, "dur": dur
	})


func _update_transient_fx(dt: float) -> void:
	var rm := 0.55 if _is_reduced_motion() else 1.0
	for i in range(_transient_fx.size() - 1, -1, -1):
		var fx: Dictionary = _transient_fx[i]
		var sp: Sprite2D = fx["node"] as Sprite2D
		if not is_instance_valid(sp):
			_transient_fx.remove_at(i)
			continue
		var t: float = float(fx["t"]) + dt
		fx["t"] = t
		var delay: float = float(fx["delay"])
		var dur: float = float(fx["dur"])
		if t < delay:
			sp.visible = false
			continue
		var u := clampf((t - delay) / maxf(dur, 0.01), 0.0, 1.0)
		if u >= 1.0:
			sp.queue_free()
			_transient_fx.remove_at(i)
			continue
		sp.visible = true
		var col: Color = fx["col"]
		if String(fx["kind"]) == "ring":
			var sz := lerpf(float(fx["r0"]), float(fx["r1"]), _ease_out_cubic(u))
			sp.scale = Vector2.ONE * (sz / 256.0)
			sp.modulate = Color(col.r, col.g, col.b, (1.0 - u) * 0.80 * rm)
		else:
			var sc := lerpf(float(fx["r0"]), float(fx["r1"]), _ease_out_cubic(u))
			sp.scale = Vector2.ONE * sc
			sp.rotation = 0.0 if _is_reduced_motion() else u * 1.4
			sp.modulate = Color(col.r, col.g, col.b, sin(u * PI) * 0.82 * rm)


func _on_requiem_phase(phase: String) -> void:
	var s_node: Node2D = _heroes["sera"]["sera_node"] if _heroes.has("sera") else null
	match phase:
		"darken":
			_camera.focus(_hero_caster_stage_anchor("sera") + Vector2(60.0, -25.0), 1.12, 4.2)
			if is_instance_valid(s_node):
				s_node.call("play_requiem_pose", "darken")
			for cid in _hero_order:
				if cid != "sera":
					_hero_act(cid, "focus")
		"eyes_banner":
			_camera.focus(_hero_caster_stage_anchor("sera") + Vector2(80.0, -35.0), 1.14, 3.5)
			if is_instance_valid(s_node):
				s_node.call("play_requiem_pose", "eyes_banner")
		"channel":
			_camera.focus(_hero_caster_stage_anchor("sera") + Vector2(90.0, -35.0), 1.14, 3.2)
			if is_instance_valid(s_node):
				s_node.call("play_requiem_pose", "channel")
		"release":
			if is_instance_valid(s_node):
				s_node.call("play_requiem_pose", "release")
			_camera.focus(Vector2(1080.0, 470.0), 1.09, 6.5)
			_camera.add_trauma(0.28)
		"explosion":
			if is_instance_valid(s_node):
				s_node.call("play_requiem_pose", "explosion")
		"idle":
			if is_instance_valid(s_node):
				s_node.call("play_requiem_pose", "idle")


func _on_requiem_impact() -> void:
	_camera.feedback(3, _first_alive_enemy_anchor(), Color(0.76, 0.16, 0.98))
	_camera.add_trauma(0.24)
	_apply_hit_stop(0.080)


func _on_hero_suprema_phase(phase: String) -> void:
	match phase:
		"darken", "eyes_banner":
			_camera.focus(_hero_caster_stage_anchor(_suprema_hero) + Vector2(40.0, -25.0), 1.11, 4.5)
			if _heroes.has(_suprema_hero) and _suprema_hero != "sera":
				_hero_act(_suprema_hero, "focus")
		"strike":
			if is_instance_valid(_herald) and _suprema_hero!="rinne":
				_herald.sound.sweep(_suprema_hero)
			if _suprema_hero == "kaelen":
				_hero_act("kaelen", "execute", {"targets": [_first_alive_enemy_anchor()]})
				_camera.focus(_first_alive_enemy_anchor().lerp(_hero_caster_stage_anchor("kaelen"), 0.35), 1.10, 7.0)
			elif _suprema_hero == "rinne":
				_hero_act("rinne", "guard")
				_camera.focus(Vector2(545.0, 520.0), 1.08, 6.0)
			elif _suprema_hero == "vex":
				_hero_act("vex", "flurry", {"target_world": _first_alive_enemy_anchor()})
				_camera.focus(_first_alive_enemy_anchor().lerp(_hero_caster_stage_anchor("vex"), 0.35), 1.10, 7.0)


func _on_hero_suprema_impact() -> void:
	hero_suprema_impact.emit()
	var col := _owner_tint(_suprema_hero, false)
	var focus_pt := Vector2(545.0, 520.0) if _suprema_hero == "rinne" else _first_alive_enemy_anchor()
	_camera.feedback(3 if _suprema_hero != "rinne" else 2, focus_pt, col)
	_apply_hit_stop(0.068 if _suprema_hero != "rinne" else 0.036)


func _on_suprema_finished() -> void:
	_suprema_hero = ""
	for cid in _hero_order:
		if cid == "sera":
			var s_node: Node2D = _heroes["sera"]["sera_node"]
			if is_instance_valid(s_node) and s_node.is_inside_tree():
				if s_node.has_method("play_requiem_pose"):
					s_node.call("play_requiem_pose", "idle")
				if s_node.has_method("set_expression"):
					s_node.call("set_expression", "neutral")
		elif String(_heroes[cid].get("action", "idle")) == "focus":
			_hero_act(cid, "idle")
	if is_instance_valid(_camera) and _camera.is_inside_tree():
		_camera.reset_framing(4.0)


# ==============================================================================
# HELPERS
# ==============================================================================

func _hero_caster_stage_anchor(cid: String) -> Vector2:
	if not _heroes.has(cid):
		return Vector2(548.0, 515.0)
	var h: Dictionary = _heroes[cid]
	var slot_feet: Vector2 = _hero_slot_feet[int(h["slot"])]
	if cid == "sera":
		return get_requiem_sera_palm()
	if h.has("muse") and h.muse.visible:
		return h.muse.anchor
	if h.has("bones"):
		var bones: Dictionary = h["bones"]
		var key_bone := "empunhadura" if cid == "kaelen" else ("escudo" if cid == "rinne" else "adaga_dir")
		if bones.has(key_bone) and is_inside_tree():
			var bn: Node2D = bones[key_bone] as Node2D
			if is_instance_valid(bn) and bn.is_inside_tree():
				return _actors_root.to_local(bn.global_position)
	return slot_feet + Vector2(12.0, -225.0)


func _resolve_target_points(target_indices: Array) -> Array[Vector2]:
	var pts: Array[Vector2] = []
	for raw_idx in target_indices:
		var ei := int(raw_idx)
		if ei >= 0 and ei < _enemies.size() and is_instance_valid(_enemies[ei]):
			pts.append(_enemies[ei].get_impact_anchor())
	if pts.is_empty():
		pts.append(_first_alive_enemy_anchor())
	return pts


func _first_alive_enemy_anchor() -> Vector2:
	for erig in _enemies:
		if is_instance_valid(erig) and not erig.is_dead():
			return erig.get_impact_anchor()
	if not _enemies.is_empty() and is_instance_valid(_enemies[0]):
		return _enemies[0].get_impact_anchor()
	return Vector2(1480.0, 480.0)


func _apply_hit_stop(duration: float) -> void:
	if duration <= 0.0 or _is_reduced_motion():
		return
	var scaled := duration / clampf(_battle_speed(), 1.0, 2.0)
	_hit_stop_remaining = maxf(_hit_stop_remaining, clampf(scaled, 0.0, 0.12))
	if _heroes.has("sera"):
		var s_node: Node2D = _heroes["sera"]["sera_node"]
		if is_instance_valid(s_node) and s_node.has_method("set_hit_stop"):
			s_node.call("set_hit_stop", scaled)
	for erig in _enemies:
		if is_instance_valid(erig):
			erig.set_hit_stop(scaled)


func _owner_tint(owner: String, broke: bool) -> Color:
	if broke:
		return Color(1.0, 0.80, 0.30)
	match owner:
		"sera", "requiem":
			return Color(0.76, 0.22, 0.98)
		"rinne":
			return Color(0.55, 0.88, 0.96)
		"vex":
			return Color(0.94, 0.28, 0.82)
		_:
			return Color(0.96, 0.22, 0.24)


func _battle_speed() -> float:
	var tree := get_tree()
	if tree == null or tree.root == null:
		return 1.0
	var gs := tree.root.get_node_or_null("/root/GameState")
	if gs != null:
		return clampf(float(gs.get("battle_speed")), 0.5, 2.5)
	return 1.0


func _is_reduced_motion() -> bool:
	var tree := get_tree()
	if tree == null or tree.root == null:
		return false
	var gs := tree.root.get_node_or_null("/root/GameState")
	return gs != null and bool(gs.get("reduced_motion"))


func _pulse(t: float, a: float, b: float, c: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(b, c, t))


func _ease_out_cubic(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	var inv := 1.0 - c
	return 1.0 - inv * inv * inv


func _crossfade_pair(u: float) -> Vector2:
	var c := clampf(u, 0.0, 1.0)
	var a_in := smoothstep(0.0, 1.0, c)
	return Vector2(1.0 - a_in * a_in, a_in)
