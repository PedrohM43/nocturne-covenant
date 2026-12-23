extends RefCounted
## Predador da Espiral — 13-Bone Arachnid Physics, Aggressive 4-Beat Assault & Directional Hit Rig.
## Phase 5.94D.4 (Path B — Full Cast).
##
## Hierarchy (assets/d1/stage/rig.json):
##   rig (direct children):
##     - body (z=7)
##         - head (z=11) -> jaw (z=10), eye_spiral (z=12)
##         - spines (z=4)
##         - tail (z=3)
##     - 7 independent legs (direct children of rig, NOT body!):
##         Near (foreground): leg_front_near (z=8), leg_mid_near (z=9),
##                            leg_rear_mid_near (z=6), leg_back_near (z=5)
##         Far (background):  leg_aux_front_far (z=0), leg_aux_mid_far (z=1),
##                            leg_aux_back_far (z=2)
##
## Key biomechanics:
##   - Exact floor-pinned knee compression (leg tips stay planted on the wet obsidian floor
##     when body compresses/slumps, while femur sockets stay buried inside the ribcage!).
##   - Alternating arachnid tripod gait:
##       Group A: leg_front_near, leg_rear_mid_near, leg_aux_mid_far
##       Group B: leg_mid_near, leg_back_near, leg_aux_front_far, leg_aux_back_far
##   - Staggered "broken" (QUEBRADO) state with +38 rig px body slump, panting -14 deg jaw,
##     splayed strained legs, sputtering eye spiral, and violet-gold stagger sparks.
##   - 4-beat aggressive assault (1.05s, peak contact at t=0.48s) with -315 px forward pounce,
##     -40 deg -> +7 deg jaw bite snap, procedural additive crimson-void claw-rake arc ribbons,
##     heavy claw brake with stone splash, and 7-leg tripod scuttle retreat.
##   - Directional 2nd-order damped spring hit reactions ("hit" 0.54s, "hit_heavy" 0.70s,
##     "death" 1.25s) differentiating Kaelen, Sera, Requiem, and Tenacity Break.

const GROUND_ENEMY := Vector2(1203.0, 263.0)
const STAGE_SCALE := 0.427
const Z_ACTOR := 8

const ATTACK_DURATION := 1.05
const HIT_DURATION := 0.54
const HIT_HEAVY_DURATION := 0.70
const DEATH_DURATION := 1.25

const PREDATOR_LEGS := [
	"leg_front_near",
	"leg_mid_near",
	"leg_rear_mid_near",
	"leg_back_near",
	"leg_aux_front_far",
	"leg_aux_mid_far",
	"leg_aux_back_far"
]

const TRIPOD_A := [
	"leg_front_near",
	"leg_rear_mid_near",
	"leg_aux_mid_far"
]

const TRIPOD_B := [
	"leg_mid_near",
	"leg_back_near",
	"leg_aux_front_far",
	"leg_aux_back_far"
]

# Exact audited claw-tip vectors relative to each leg's pivot in rig space.
# Used for floor-pinned splay compensation: d(tip_y)/d(theta_rad) = tip_x!
# Negative tip_x (front/mid near, aux front) -> +deg lifts claw up/left.
# Positive tip_x (rear near, aux mid/back)   -> -deg lifts claw up/right.
const LEG_TIP_X := {
	"leg_front_near": -318.1,
	"leg_mid_near": -170.2,
	"leg_rear_mid_near": 341.3,
	"leg_back_near": 308.2,
	"leg_aux_front_far": -400.0,
	"leg_aux_mid_far": 72.1,
	"leg_aux_back_far": 98.0
}

# Body-to-leg vertical socket coupling so femurs stay seamlessly buried inside the ribcage.
const LEG_BODY_Y_COUPLE := {
	"leg_front_near": 0.58,
	"leg_mid_near": 0.56,
	"leg_rear_mid_near": 0.54,
	"leg_back_near": 0.52,
	"leg_aux_front_far": 0.62,
	"leg_aux_mid_far": 0.66,
	"leg_aux_back_far": 0.60
}

# Safe rotation bounds (deg) verified against sprite overlap masks to guarantee ZERO detached limbs.
const LEG_ROT_MIN := {
	"leg_front_near": -16.0,
	"leg_mid_near": -15.0,
	"leg_rear_mid_near": -19.0,
	"leg_back_near": -21.0,
	"leg_aux_front_far": -12.0,
	"leg_aux_mid_far": -10.5,
	"leg_aux_back_far": -14.5
}

const LEG_ROT_MAX := {
	"leg_front_near": 24.5,
	"leg_mid_near": 16.0,
	"leg_rear_mid_near": 14.5,
	"leg_back_near": 15.5,
	"leg_aux_front_far": 18.0,
	"leg_aux_mid_far": 10.5,
	"leg_aux_back_far": 14.0
}

const CLAW_ARC_SAMPLES := 16

var _stage: Node2D
var _actor: Dictionary = {}
var _bones: Dictionary = {}
var _rest_pos: Dictionary = {}
var _ground_pos: Vector2 = GROUND_ENEMY

# Broken / stagger state
var _broken := false
var _broken_blend := 0.0
var _recovery_snap := 0.0

# Action tracking & 2nd-order damped spring state for smooth settle back to idle
var _last_action := "idle"
var _last_action_time := -1.0
var _spring_offset_x := 0.0
var _spring_vel_x := 0.0
var _spring_head_rot := 0.0
var _spring_head_vel := 0.0
var _spring_spine_rot := 0.0
var _spring_spine_vel := 0.0

# Reusable VFX nodes created cleanly on stage_node in setup()
var _vfx_root: Node2D
var _add_mat: CanvasItemMaterial
var _ring_tex: GradientTexture2D
var _spark_tex: GradientTexture2D
var _dust_tex: GradientTexture2D
var _flare_tex: GradientTexture2D

var _claw_slash_root: Node2D
var _claw_ribbons: Array[Dictionary] = []
var _bite_flare: Sprite2D
var _void_ring: Sprite2D
var _hit_ring: Sprite2D
var _hit_crack_lines: Array[Line2D] = []

var _p_claw_dust: CPUParticles2D
var _p_claw_sparks: CPUParticles2D
var _p_void_burst: CPUParticles2D
var _p_hit_ichor: CPUParticles2D
var _p_broken_sparks: CPUParticles2D
var _p_death_ash: CPUParticles2D
var _p_death_embers: CPUParticles2D
var _all_particles: Array[CPUParticles2D] = []

var _broken_spark_cd := 0.0

# Telemetry cache for get_debug_state()
var _dbg_phase := "idle"
var _dbg_jaw_deg := -3.8
var _dbg_claw_vfx_active := false
var _dbg_legs_deg: Dictionary = {}
var _dbg_hit_source := ""
var _dbg_hit_broke := false
var _dbg_offset_x := 0.0
var _dbg_body_off_y := 0.0
var _dbg_head_deg := 0.0
var _dbg_spines_deg := 0.0
var _dbg_dissolve := 0.0


func setup(actor: Dictionary, stage_node: Node2D) -> void:
	_actor = actor
	_stage = stage_node
	_bones = actor.get("bones", {})
	_rest_pos = actor.get("rest_pos", {})
	if actor.has("root") and actor["root"] is Node2D:
		_ground_pos = GROUND_ENEMY

	for leg_name in PREDATOR_LEGS:
		_dbg_legs_deg[leg_name] = 0.0

	if _stage == null:
		return

	# Guard against duplicate setup calls
	if is_instance_valid(_vfx_root):
		_vfx_root.queue_free()
	_claw_ribbons.clear()
	_hit_crack_lines.clear()
	_all_particles.clear()

	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_build_textures()

	_vfx_root = Node2D.new()
	_vfx_root.name = "PredatorCombatVfx"
	_stage.add_child(_vfx_root)

	_setup_claw_slash_ribbons()
	_setup_rings_and_flares()
	_setup_particles()
	reset(actor)


func _build_textures() -> void:
	_ring_tex = GradientTexture2D.new()
	_ring_tex.width = 256
	_ring_tex.height = 256
	_ring_tex.fill = GradientTexture2D.FILL_RADIAL
	_ring_tex.fill_from = Vector2(0.5, 0.5)
	_ring_tex.fill_to = Vector2(1.0, 0.5)
	_ring_tex.gradient = Gradient.new()
	_ring_tex.gradient.offsets = PackedFloat32Array([0.0, 0.58, 0.78, 0.90, 1.0])
	_ring_tex.gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.95),
		Color(1.0, 1.0, 1.0, 0.42),
		Color(1.0, 1.0, 1.0, 0.0)
	])

	_spark_tex = GradientTexture2D.new()
	_spark_tex.width = 24
	_spark_tex.height = 24
	_spark_tex.fill = GradientTexture2D.FILL_RADIAL
	_spark_tex.fill_from = Vector2(0.5, 0.5)
	_spark_tex.fill_to = Vector2(1.0, 0.5)
	_spark_tex.gradient = Gradient.new()
	_spark_tex.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	_spark_tex.gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 1.0),
		Color(1.0, 1.0, 1.0, 0.65),
		Color(1.0, 1.0, 1.0, 0.0)
	])

	_dust_tex = GradientTexture2D.new()
	_dust_tex.width = 40
	_dust_tex.height = 40
	_dust_tex.fill = GradientTexture2D.FILL_RADIAL
	_dust_tex.fill_from = Vector2(0.5, 0.5)
	_dust_tex.fill_to = Vector2(1.0, 0.5)
	_dust_tex.gradient = Gradient.new()
	_dust_tex.gradient.offsets = PackedFloat32Array([0.0, 0.48, 1.0])
	_dust_tex.gradient.colors = PackedColorArray([
		Color(0.82, 0.85, 0.96, 0.62),
		Color(0.58, 0.62, 0.76, 0.30),
		Color(0.45, 0.48, 0.62, 0.0)
	])

	_flare_tex = GradientTexture2D.new()
	_flare_tex.width = 192
	_flare_tex.height = 192
	_flare_tex.fill = GradientTexture2D.FILL_RADIAL
	_flare_tex.fill_from = Vector2(0.5, 0.5)
	_flare_tex.fill_to = Vector2(1.0, 0.5)
	_flare_tex.gradient = Gradient.new()
	_flare_tex.gradient.offsets = PackedFloat32Array([0.0, 0.24, 0.58, 1.0])
	_flare_tex.gradient.colors = PackedColorArray([
		Color(1.0, 0.86, 0.72, 0.95),
		Color(0.95, 0.08, 0.12, 0.78),
		Color(0.38, 0.02, 0.16, 0.28),
		Color(0.18, 0.01, 0.12, 0.0)
	])


func _setup_claw_slash_ribbons() -> void:
	_claw_slash_root = Node2D.new()
	_claw_slash_root.name = "PredatorClawSlashArcs"
	_claw_slash_root.z_index = 40
	_claw_slash_root.visible = false
	_vfx_root.add_child(_claw_slash_root)

	# Three staggered scythe talon arcs raking downward-left in front of the snout & claws
	# through the squad strike zone (never obscuring Predator's iconic glowing red spiral eye!).
	# Each arc uses 4 painterly vertex-colored crescent ribbons (zero hard vector edges!):
	#   smoke: soft normal-blend dark abyssal under-gash with feathered 0-alpha tail
	#   bloom: soft wide additive crimson aura glow
	#   mid:   intense additive blood-crimson talon gash
	#   core:  razor-thin molten scarlet-ember filament along the fast leading edge
	var specs := [
		{
			"p0": Vector2(102.0, -162.0),
			"p1": Vector2(-62.0, -112.0),
			"p2": Vector2(-202.0, 52.0),
			"delay": 0.00,
			"w_smoke": 24.0,
			"w_bloom": 19.0,
			"w_mid": 9.5,
			"w_core": 2.4
		},
		{
			"p0": Vector2(124.0, -114.0),
			"p1": Vector2(-50.0, -48.0),
			"p2": Vector2(-224.0, 126.0),
			"delay": 0.015,
			"w_smoke": 30.0,
			"w_bloom": 24.0,
			"w_mid": 11.8,
			"w_core": 3.0
		},
		{
			"p0": Vector2(104.0, -60.0),
			"p1": Vector2(-30.0, 16.0),
			"p2": Vector2(-172.0, 174.0),
			"delay": 0.030,
			"w_smoke": 22.0,
			"w_bloom": 17.0,
			"w_mid": 8.4,
			"w_core": 2.1
		}
	]

	for i in range(specs.size()):
		var spec: Dictionary = specs[i]
		var smoke := Polygon2D.new()
		smoke.name = "ClawArcSmoke_%d" % i
		smoke.color = Color.WHITE
		_claw_slash_root.add_child(smoke)

		var bloom := Polygon2D.new()
		bloom.name = "ClawArcBloom_%d" % i
		bloom.material = _add_mat
		bloom.color = Color.WHITE
		_claw_slash_root.add_child(bloom)

		var mid := Polygon2D.new()
		mid.name = "ClawArcMid_%d" % i
		mid.material = _add_mat
		mid.color = Color.WHITE
		_claw_slash_root.add_child(mid)

		var core := Polygon2D.new()
		core.name = "ClawArcCore_%d" % i
		core.material = _add_mat
		core.color = Color.WHITE
		_claw_slash_root.add_child(core)

		_claw_ribbons.append({
			"smoke": smoke,
			"bloom": bloom,
			"mid": mid,
			"core": core,
			"p0": spec["p0"],
			"p1": spec["p1"],
			"p2": spec["p2"],
			"delay": float(spec["delay"]),
			"w_smoke": float(spec["w_smoke"]),
			"w_bloom": float(spec["w_bloom"]),
			"w_mid": float(spec["w_mid"]),
			"w_core": float(spec["w_core"])
		})


func _setup_rings_and_flares() -> void:
	_bite_flare = Sprite2D.new()
	_bite_flare.name = "PredatorBiteFlare"
	_bite_flare.texture = _flare_tex
	_bite_flare.material = _add_mat
	_bite_flare.z_index = 41
	_bite_flare.visible = false
	_vfx_root.add_child(_bite_flare)

	_void_ring = Sprite2D.new()
	_void_ring.name = "PredatorVoidRing"
	_void_ring.texture = _ring_tex
	_void_ring.material = _add_mat
	_void_ring.z_index = 39
	_void_ring.visible = false
	_vfx_root.add_child(_void_ring)

	_hit_ring = Sprite2D.new()
	_hit_ring.name = "PredatorHitRing"
	_hit_ring.texture = _ring_tex
	_hit_ring.material = _add_mat
	_hit_ring.z_index = 39
	_hit_ring.visible = false
	_vfx_root.add_child(_hit_ring)

	# Asymmetric jagged branching Tenacity-Break armor fracture cracks (tapered razor tips!)
	var crack_curve := Curve.new()
	crack_curve.add_point(Vector2(0.0, 1.0))
	crack_curve.add_point(Vector2(0.45, 0.65))
	crack_curve.add_point(Vector2(1.0, 0.0))

	var crack_rays := [
		PackedVector2Array([Vector2(-8, -4), Vector2(-34, -26), Vector2(-56, -20), Vector2(-94, -56)]),
		PackedVector2Array([Vector2(6, -8), Vector2(36, -34), Vector2(68, -28), Vector2(104, -58)]),
		PackedVector2Array([Vector2(-10, 6), Vector2(-42, 16), Vector2(-62, 38), Vector2(-98, 44)]),
		PackedVector2Array([Vector2(10, 6), Vector2(34, 28), Vector2(58, 22), Vector2(88, 52)]),
		PackedVector2Array([Vector2(-4, -10), Vector2(-14, -46), Vector2(4, -78)]),
		PackedVector2Array([Vector2(8, 10), Vector2(22, 48), Vector2(10, 76)])
	]
	for idx in range(crack_rays.size()):
		var ln := Line2D.new()
		ln.name = "PredatorBreakCrack_%d" % idx
		ln.points = crack_rays[idx]
		ln.width = 4.2 if idx < 4 else 2.8
		ln.width_curve = crack_curve
		ln.default_color = Color(1.0, 0.82, 0.34, 0.92)
		ln.material = _add_mat
		ln.z_index = 41
		ln.begin_cap_mode = Line2D.LINE_CAP_ROUND
		ln.end_cap_mode = Line2D.LINE_CAP_ROUND
		ln.joint_mode = Line2D.LINE_JOINT_SHARP
		ln.visible = false
		_vfx_root.add_child(ln)
		_hit_crack_lines.append(ln)


func _setup_particles() -> void:
	# Stone-launch & heavy-brake obsidian dust / splash
	_p_claw_dust = _make_particles(
		18, 0.48, true, 36, _dust_tex,
		Vector2(0.75, -0.58), 38.0, 70.0, 195.0, Vector2(0.0, 160.0),
		0.75, 1.65, Color(0.74, 0.78, 0.90, 0.56), Color(0.42, 0.46, 0.58, 0.0), false
	)
	_p_claw_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_p_claw_dust.emission_rect_extents = Vector2(72.0, 12.0)

	# Sharp claw-scrape sparks on wet stone (hit skid & heavy brake)
	_p_claw_sparks = _make_particles(
		20, 0.42, true, 39, _spark_tex,
		Vector2(-0.82, -0.52), 34.0, 150.0, 340.0, Vector2(0.0, 320.0),
		0.45, 1.05, Color(1.0, 0.68, 0.34, 0.96), Color(0.95, 0.16, 0.28, 0.0), true
	)
	_p_claw_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_p_claw_sparks.emission_rect_extents = Vector2(58.0, 8.0)

	# Crimson-void pounce bite & claw burst
	_p_void_burst = _make_particles(
		28, 0.52, true, 40, _spark_tex,
		Vector2(-0.90, -0.24), 48.0, 175.0, 395.0, Vector2(0.0, 145.0),
		0.65, 1.45, Color(1.0, 0.16, 0.36, 0.98), Color(0.48, 0.08, 0.72, 0.0), true
	)

	# Directional ichor / arcane / steel spark burst on hit & hit_heavy
	_p_hit_ichor = _make_particles(
		30, 0.54, true, 40, _spark_tex,
		Vector2(0.86, -0.44), 50.0, 165.0, 380.0, Vector2(0.0, 295.0),
		0.62, 1.42, Color(1.0, 0.28, 0.32, 0.98), Color(0.38, 0.08, 0.54, 0.0), true
	)

	# Fractured violet-gold stagger sparks around eye/head when QUEBRADO (broken)
	_p_broken_sparks = _make_particles(
		10, 0.62, true, 39, _spark_tex,
		Vector2(0.0, -1.0), 75.0, 42.0, 128.0, Vector2(0.0, 48.0),
		0.45, 1.05, Color(1.0, 0.84, 0.40, 0.95), Color(0.68, 0.24, 1.0, 0.0), true
	)
	_p_broken_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_p_broken_sparks.emission_sphere_radius = 48.0

	# Rising abyssal ash & embers on death dissolution
	_p_death_ash = _make_particles(
		38, 1.05, true, 36, _dust_tex,
		Vector2(0.0, -1.0), 42.0, 48.0, 132.0, Vector2(0.0, -58.0),
		0.65, 1.65, Color(0.56, 0.22, 0.78, 0.85), Color(0.18, 0.08, 0.32, 0.0), false
	)
	_p_death_ash.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_p_death_ash.emission_rect_extents = Vector2(210.0, 110.0)

	_p_death_embers = _make_particles(
		36, 1.12, true, 39, _spark_tex,
		Vector2(0.0, -1.0), 48.0, 62.0, 175.0, Vector2(0.0, -68.0),
		0.55, 1.45, Color(1.0, 0.20, 0.42, 0.96), Color(0.46, 0.14, 0.82, 0.0), true
	)
	_p_death_embers.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_p_death_embers.emission_rect_extents = Vector2(200.0, 105.0)


func _make_particles(
	amount: int,
	lifetime: float,
	one_shot: bool,
	layer: int,
	tex: Texture2D,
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
	p.texture = tex
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = one_shot
	p.explosiveness = 0.82 if one_shot else 0.18
	p.emitting = false
	p.visible = false
	p.z_index = layer
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.gravity = grav
	p.damping_min = 42.0
	p.damping_max = 96.0
	p.scale_amount_min = scale_min
	p.scale_amount_max = scale_max
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([col_a, col_a.lerp(col_b, 0.35), col_b])
	p.color_ramp = grad
	if additive:
		p.material = _add_mat
	_vfx_root.add_child(p)
	_all_particles.append(p)
	return p


func _fire_particles(
	p: CPUParticles2D,
	pos: Vector2,
	tint: Color,
	amount_override: int,
	reduced: bool,
	dir_override: Vector2 = Vector2.ZERO
) -> void:
	if p == null or not is_instance_valid(p):
		return
	p.visible = true
	p.position = pos
	p.modulate = Color(tint.r, tint.g, tint.b, tint.a * (0.55 if reduced else 1.0))
	if dir_override != Vector2.ZERO:
		p.direction = dir_override.normalized()
	if amount_override > 0:
		p.amount = maxi(4, int(round(float(amount_override) * (0.50 if reduced else 1.0))))
	p.emitting = false
	p.restart()
	p.emitting = true


func set_broken(is_broken: bool) -> void:
	if _broken == is_broken:
		return
	var was_broken := _broken
	_broken = is_broken
	if was_broken and not _broken:
		# Snappy predatory surge back to full towering dominance on turn recovery!
		_recovery_snap = 1.0
		if is_instance_valid(_p_broken_sparks):
			_p_broken_sparks.emitting = false
			_p_broken_sparks.visible = false
	elif _broken:
		_broken_spark_cd = 0.0


func reset(actor: Dictionary) -> void:
	if not actor.is_empty():
		_actor = actor
		_bones = actor.get("bones", _bones)
		_rest_pos = actor.get("rest_pos", _rest_pos)

	_broken = false
	_broken_blend = 0.0
	_recovery_snap = 0.0
	_broken_spark_cd = 0.0
	_last_action = "idle"
	_last_action_time = -1.0

	_spring_offset_x = 0.0
	_spring_vel_x = 0.0
	_spring_head_rot = 0.0
	_spring_head_vel = 0.0
	_spring_spine_rot = 0.0
	_spring_spine_vel = 0.0

	_dbg_phase = "idle"
	_dbg_jaw_deg = -3.8
	_dbg_claw_vfx_active = false
	_dbg_hit_source = ""
	_dbg_hit_broke = false
	_dbg_offset_x = 0.0
	_dbg_body_off_y = 0.0
	_dbg_head_deg = 0.0
	_dbg_spines_deg = 0.0
	_dbg_dissolve = 0.0

	_hide_all_vfx(true)

	# Restore clean rest transforms across all 13 bones & holder/pivot
	if not actor.is_empty():
		var holder: Node2D = actor.get("root") as Node2D
		var pivot: Node2D = actor.get("pivot") as Node2D
		var base_tint: Color = actor.get("base_tint", Color(0.94, 0.96, 1.03))
		if is_instance_valid(holder):
			holder.position = _ground_pos
			holder.modulate = Color(base_tint.r, base_tint.g, base_tint.b, 1.0)
		if is_instance_valid(pivot):
			pivot.scale = Vector2.ONE
			pivot.rotation_degrees = 0.0
		actor["dissolve"] = 0.0
		actor["phase"] = "idle"
		actor["active_vfx"] = []

	for bone_name in _bones:
		var bn: Node2D = _bones[bone_name] as Node2D
		if is_instance_valid(bn):
			if _rest_pos.has(bone_name):
				bn.position = _rest_pos[bone_name]
			bn.rotation_degrees = 0.0
			bn.scale = Vector2.ONE
			bn.modulate = Color.WHITE
			if _dbg_legs_deg.has(bone_name):
				_dbg_legs_deg[bone_name] = 0.0


func _hide_all_vfx(stop_particles: bool) -> void:
	if is_instance_valid(_claw_slash_root):
		_claw_slash_root.visible = false
	if is_instance_valid(_bite_flare):
		_bite_flare.visible = false
	if is_instance_valid(_void_ring):
		_void_ring.visible = false
	if is_instance_valid(_hit_ring):
		_hit_ring.visible = false
	for ln in _hit_crack_lines:
		if is_instance_valid(ln):
			ln.visible = false
	if stop_particles:
		for p in _all_particles:
			if is_instance_valid(p):
				p.emitting = false
				p.visible = false


func update_predator(actor: Dictionary, delta: float, clock: float, motion_s: float, reduced: bool) -> Dictionary:
	if actor.is_empty():
		return {
			"active_vfx": [] as Array[String],
			"halo_pos": Vector2.ZERO,
			"halo_alpha": 0.0,
			"halo_scale": Vector2.ONE
		}

	if _bones.is_empty():
		_bones = actor.get("bones", {})
		_rest_pos = actor.get("rest_pos", {})

	var t: float = float(actor.get("time", 0.0))
	var holder: Node2D = actor["root"] as Node2D
	var pivot: Node2D = actor["pivot"] as Node2D
	var j: Dictionary = actor["bones"]
	var rest: Dictionary = actor["rest_pos"]
	var act_name: String = String(actor.get("action", "idle"))
	var base_tint: Color = actor.get("base_tint", Color(0.94, 0.96, 1.03))
	var meta: Dictionary = actor.get("meta", {})
	var fx_flags: Dictionary = actor.get("fx_flags", {})
	var vfx_list: Array[String] = []

	# Detect action transition for spring carry-over & clean VFX state
	var action_changed := (act_name != _last_action) or (t < _last_action_time - 0.001)
	if action_changed:
		if act_name == "idle" and _last_action == "death":
			_broken = false
			_broken_blend = 0.0
			_hide_all_vfx(true)
		elif act_name == "hit" or act_name == "hit_heavy":
			# Seed subtle residual spring inertia that carries over seamlessly into idle
			var heavy_init := (act_name == "hit_heavy")
			_spring_offset_x = 0.0
			_spring_vel_x = 0.0
			_spring_head_rot = 0.0
			_spring_head_vel = 0.0
			_spring_spine_rot = 0.0
			_spring_spine_vel = 0.0
			_dbg_hit_source = String(meta.get("source", ""))
			_dbg_hit_broke = bool(meta.get("broke", false))
			if _dbg_hit_broke:
				set_broken(true)
			# Small trailing impulse once action finishes
			if heavy_init:
				_spring_vel_x = -26.0
		elif act_name == "idle":
			# Leave small residual spring to settle smoothly on transition from hit/attack
			if _last_action == "hit" or _last_action == "hit_heavy":
				_spring_offset_x = clampf(_dbg_offset_x * 0.35, -18.0, 18.0)
				_spring_vel_x = -_spring_offset_x * 5.0
				_spring_head_rot = clampf(_dbg_head_deg * 0.25, -6.0, 8.0)
				_spring_head_vel = -_spring_head_rot * 6.0
			else:
				_spring_offset_x = 0.0
				_spring_vel_x = 0.0
				_spring_head_rot = 0.0
				_spring_head_vel = 0.0
		elif act_name == "attack":
			_dbg_hit_source = ""
			_dbg_hit_broke = false
	_last_action = act_name
	_last_action_time = t

	# Smoothly advance broken blend & recovery bristle snap
	var target_broken := 1.0 if (_broken and act_name != "death") else 0.0
	if delta > 0.0:
		var b_rate := 10.5 if _broken else 14.5
		_broken_blend = lerpf(_broken_blend, target_broken, 1.0 - exp(-b_rate * delta))
		if absf(_broken_blend - target_broken) < 0.002:
			_broken_blend = target_broken
		if _recovery_snap > 0.001:
			_recovery_snap = maxf(0.0, _recovery_snap - delta * 3.8)
		# Integrate residual settle springs in idle (2nd-order damped harmonic oscillator)
		if act_name == "idle":
			var dt_step := minf(delta, 0.033)
			var ax := -120.0 * _spring_offset_x - 16.5 * _spring_vel_x
			_spring_vel_x += ax * dt_step
			_spring_offset_x += _spring_vel_x * dt_step
			if absf(_spring_offset_x) < 0.05 and absf(_spring_vel_x) < 0.2:
				_spring_offset_x = 0.0
				_spring_vel_x = 0.0

			var ah := -135.0 * _spring_head_rot - 17.5 * _spring_head_vel
			_spring_head_vel += ah * dt_step
			_spring_head_rot += _spring_head_vel * dt_step
			if absf(_spring_head_rot) < 0.02 and absf(_spring_head_vel) < 0.1:
				_spring_head_rot = 0.0
				_spring_head_vel = 0.0
	elif _broken and _broken_blend < 0.01 and act_name == "idle":
		# Allow immediate visual registration when inspected at delta=0 right after set_broken(true)
		_broken_blend = 1.0
	elif not _broken and _broken_blend > 0.99 and act_name == "idle":
		_broken_blend = 0.0

	# Hide transient overlays each frame before evaluating active beats
	_hide_all_vfx(false)
	_dbg_claw_vfx_active = false

	# ==========================================================================
	# 1. ORGANIC PREDATORY PROWL BASE (Weighted 7-Leg Arachnid Idle)
	# ==========================================================================
	var pw := clock * 2.38
	var breath := sin(pw) + 0.22 * sin(pw * 2.0 - 0.80)
	var prowl_u := fposmod(clock * 0.31 + 0.12, 1.0)
	var gait_a := _gait_cycle(prowl_u, 0.74)
	var gait_b := _gait_cycle(fposmod(prowl_u + 0.50, 1.0), 0.74)
	var weight_rock := sin(prowl_u * TAU)

	var body_off := Vector2(
		4.8 * weight_rock * motion_s,
		(-6.8 * breath + 2.2 * absf(weight_rock)) * motion_s
	)
	var body_rot := (1.15 * breath + 0.45 * weight_rock) * motion_s
	var body_scale := Vector2(
		1.0 + 0.011 * breath * motion_s,
		1.0 + 0.021 * breath * motion_s
	)
	var head_off := Vector2.ZERO
	var head_rot := (-1.2 + 2.05 * sin(pw - 0.58) + 0.85 * sin(clock * 1.12)) * motion_s
	var jaw_twitch := pow(maxf(0.0, sin(clock * 3.15) * sin(clock * 7.45)), 4.0)
	var jaw_rot := -3.6 - (2.35 * breath + 2.6 * jaw_twitch) * motion_s
	var spines_rot := (1.75 * sin(pw - 0.76) + 0.65 * sin(pw * 2.25 - 0.35)) * motion_s
	var spines_scale := Vector2(1.0, 1.0 + 0.016 * sin(pw - 0.60) * motion_s)
	var tail_rot := (5.0 * sin(clock * 1.88) + 2.3 * sin(clock * 3.76 - 0.82) + 0.85 * sin(clock * 5.64 - 1.4)) * motion_s

	var eye_spin := clock * (0.34 if reduced else 0.76)
	var eye_alpha := 1.0
	var eye_boost := 0.20 * breath * motion_s
	var eye_tint := Color(1.24 + eye_boost, 1.04, 1.08, 1.0)
	var halo_alpha := 0.22 + 0.08 * breath * motion_s
	var halo_scale := Vector2.ONE * (1.0 + 0.06 * breath * motion_s)

	var leg_rot := {}
	var leg_off := {}

	# Compute weighted alternating tripod prowl across all 7 legs.
	# At clock == 0.0 (prowl_u = 0.12, u_b = 0.62), BOTH tripods have lift == 0.0
	# so Stage._sync_reflections calibrates exact floor_y on frame 0!
	for leg_name in PREDATOR_LEGS:
		var in_a: bool = leg_name in TRIPOD_A
		var g: Dictionary = gait_a if in_a else gait_b
		var sweep: float = float(g["sweep"])
		var lift: float = float(g["lift"])
		var press: float = float(g["press"])
		var sign_front := 1.0 if float(LEG_TIP_X[leg_name]) < 0.0 else -1.0
		var amp_rot := 2.45 if leg_name in ["leg_front_near", "leg_back_near", "leg_aux_front_far"] else 1.85
		var amp_lift := 10.5 if leg_name in ["leg_front_near", "leg_mid_near", "leg_back_near"] else 7.2
		if String(leg_name).begins_with("leg_aux_"):
			amp_lift *= 0.68
			amp_rot *= 0.78

		# During stance, claws press firmly; during brief swing, claw curls & lifts slightly then settles cleanly!
		var micro_rot := (amp_rot * sweep * sign_front + lift * 2.1 * sign_front) * motion_s
		var micro_off := Vector2(
			-3.8 * sweep * motion_s,
			(-amp_lift * lift + 1.4 * press) * motion_s
		)
		leg_rot[leg_name] = micro_rot
		leg_off[leg_name] = micro_off

	var offset := Vector2(_spring_offset_x if act_name == "idle" else 0.0, 0.0)
	var p_scale := Vector2.ONE
	var p_rot := 0.0
	var tint := base_tint
	var alpha := 1.0
	var dissolve := 0.0
	var phase := "idle"

	if act_name == "idle":
		head_rot += _spring_head_rot

	# ==========================================================================
	# 2. STAGGERED "BROKEN" (QUEBRADO) POSTURE OVERLAY
	# ==========================================================================
	# Applies fully in "idle" and fades cleanly out during aggressive attacks.
	var broken_w := _broken_blend
	if act_name == "attack":
		broken_w = 0.0
	elif act_name == "death":
		broken_w = 0.0
	elif act_name == "hit_heavy":
		# Blend smoothly into the broken slump during the recovery tail of the breaking hit!
		broken_w *= smoothstep(0.32, 0.64, t)
	elif act_name == "hit":
		broken_w *= smoothstep(0.24, 0.50, t)

	if broken_w > 0.005:
		if act_name == "idle" and broken_w > 0.35:
			phase = "broken_idle"
		var pant := sin(clock * 6.8)
		var quiver := sin(clock * 23.0) * (0.28 if reduced else 1.0)
		var b_slump_y := 38.0 * broken_w
		body_off.y += b_slump_y + 4.8 * pant * broken_w * motion_s
		body_off.x += 5.0 * broken_w
		# Split downward slump across body (-6.8 deg) + head (-8.2 deg) with subtle neck tuck
		# so total head droop reaches -15 deg while keeping head 100% sealed over body's neck edge!
		body_rot -= (6.8 + 1.1 * pant) * broken_w
		body_scale = Vector2(
			body_scale.x + 0.045 * broken_w,
			body_scale.y - 0.058 * broken_w
		)
		head_rot -= (8.2 + 1.8 * sin(clock * 6.8 - 0.55)) * broken_w
		head_off += Vector2(18.0, -14.0) * broken_w
		var broken_jaw := -14.0 - 4.4 * sin(clock * 6.8 - 0.85) * motion_s
		jaw_rot = lerpf(jaw_rot, broken_jaw, broken_w)
		# Sagging quivering dorsal spines + limp tail
		spines_rot -= (8.2 * broken_w) + 1.35 * quiver * broken_w
		spines_scale.y = lerpf(spines_scale.y, 0.91, broken_w)
		tail_rot += 9.5 * broken_w

		# Legs splay wider under crippling weight (claws remain pinned to obsidian stone!)
		var splay_drop := 24.0 * broken_w
		for leg_name in PREDATOR_LEGS:
			var tip_x: float = float(LEG_TIP_X[leg_name])
			var comp_deg: float = -splay_drop / (tip_x * (PI / 180.0))
			if leg_name == "leg_aux_mid_far":
				comp_deg = -4.2 * broken_w
			elif leg_name == "leg_aux_back_far":
				comp_deg = -5.6 * broken_w
			var extra_splay := 2.4 * broken_w * (1.0 if tip_x < 0.0 else -1.0)
			if String(leg_name).begins_with("leg_aux_"):
				extra_splay *= 0.55
			leg_off[leg_name] += Vector2(0.0, splay_drop * float(LEG_BODY_Y_COUPLE[leg_name]))
			leg_rot[leg_name] += comp_deg + extra_splay + 0.65 * quiver * broken_w

		# Erratic flickering spiral eye (smooth pulse in reduced_motion, fractured flicker otherwise)
		var flicker: float = 0.72 + 0.28 * sin(clock * 5.2) if reduced else (
			0.55 + 0.45 * sin(clock * 19.5) * cos(clock * 31.0)
		)
		flicker = clampf(flicker, 0.34, 1.0)
		eye_alpha = lerpf(eye_alpha, flicker, broken_w)
		eye_spin -= (0.45 * clock * broken_w) if not reduced else 0.0
		eye_tint = eye_tint.lerp(Color(1.42, 0.72, 1.38, 1.0), 0.45 * broken_w)
		halo_alpha = lerpf(halo_alpha, 0.14 + 0.24 * flicker, broken_w)
		halo_scale = halo_scale.lerp(Vector2(0.86, 0.86) * (0.85 + 0.30 * flicker), broken_w)
		tint = tint.lerp(Color(0.84, 0.75, 0.98), 0.28 * broken_w)
		vfx_list.append("predator_broken_stagger")

		# Periodic fractured violet-gold stagger sparks around eye/head
		if delta > 0.0 and act_name == "idle":
			_broken_spark_cd -= delta
			if _broken_spark_cd <= 0.0:
				_broken_spark_cd = 0.65 if reduced else 0.34
				var eye_pt := _get_eye_stage_pos(j, holder)
				_fire_particles(_p_broken_sparks, eye_pt, Color.WHITE, 9, reduced)
				vfx_list.append("predator_broken_sparks")

	# Snappy towering bristle on turn recovery (set_broken(false))
	if _recovery_snap > 0.005 and act_name == "idle":
		var rs := sin(_recovery_snap * PI)
		body_off.y -= 16.0 * rs * motion_s
		head_rot += 7.5 * rs * motion_s
		spines_rot += 9.5 * rs * motion_s
		spines_scale.y += 0.05 * rs * motion_s
		jaw_rot = lerpf(jaw_rot, -18.0, rs * 0.7)
		eye_boost += 0.75 * rs
		halo_alpha += 0.38 * rs
		halo_scale *= (1.0 + 0.28 * rs)

	# ==========================================================================
	# 3. MORE AGGRESSIVE 4-BEAT ASSAULT ("attack", 1.05s, peak contact t=0.48s)
	# ==========================================================================
	if act_name == "attack":
		# Beat 1 (0.00-0.28s): Deep Predatory Coil (+68 px, jaw -40 deg, front scythe claws rear high)
		# Beat 2 (0.28-0.52s): Explosive Pounce (-315 px!) + Raking Claw Slash + Bite Snap (+7 deg at t=0.48s!)
		# Beat 3 (0.52-0.64s): Heavy Claw Brake onto wet stone (stone splash/dust!)
		# Beat 4 (0.64-1.05s): Rapid Articulated 7-Leg Tripod Scuttle Retreat back to offset.x = 0!
		if t < 0.28:
			phase = "coil"
		elif t < 0.52:
			phase = "pounce_strike"
		elif t < 0.64:
			phase = "claw_brake"
		else:
			phase = "scuttle_retreat"

		# Continuous horizontal trajectory across all 4 beats (zero kinks!)
		if t < 0.28:
			var u1 := _ease_out_cubic(t / 0.28)
			offset.x = 68.0 * u1
		elif t < 0.48:
			var u2 := (t - 0.28) / 0.20
			# Explosive acceleration off coiled rear legs slamming into peak -315 px at t=0.48s
			var launch_e := _ease_in_out_quint_bias(u2)
			offset.x = lerpf(68.0, -315.0, launch_e)
		elif t < 0.54:
			# Impact crunch slight follow-through carry (-315 -> -321 -> -310)
			var u2b := (t - 0.48) / 0.06
			offset.x = -315.0 - 6.0 * sin(u2b * PI) + 5.0 * u2b
		elif t < 0.64:
			# Heavy claw brake arresting slide on wet obsidian stone (-310 -> -286)
			var u3 := _ease_out_cubic((t - 0.54) / 0.10)
			offset.x = lerpf(-310.0, -286.0, u3)
		else:
			# Articulated 7-leg tripod scuttle retreat back to exact origin (-286 -> 0.0)
			var u4 := _ease_in_out_cubic((t - 0.64) / 0.41)
			offset.x = lerpf(-286.0, 0.0, u4)

		var coil := _ease_out_cubic(clampf(t / 0.22, 0.0, 1.0)) * (1.0 - smoothstep(0.26, 0.36, t))
		var pounce := _pulse(t, 0.27, 0.46, 0.58)
		var bite_snap := _pulse(t, 0.43, 0.48, 0.58)
		var brake := _pulse(t, 0.50, 0.56, 0.66)
		var retreat_u := clampf((t - 0.64) / 0.41, 0.0, 1.0)
		var retreat_env := sin(retreat_u * PI) if t >= 0.64 else 0.0

		# Body compression -> explosive stretch -> heavy brake squat -> tripod bob
		body_off.y += 30.0 * coil - 14.0 * pounce + 22.0 * brake
		body_rot += 6.2 * coil - 7.6 * pounce - 4.4 * brake
		body_scale = Vector2(
			1.0 - 0.055 * coil * motion_s + 0.078 * pounce * motion_s - 0.032 * brake * motion_s,
			1.0 + 0.058 * coil * motion_s - 0.065 * pounce * motion_s + 0.038 * brake * motion_s
		)

		# Head rears snarling on coil, drives fiercely into strike (neck sealed via body+head split!)
		head_rot += 11.5 * coil - 8.2 * pounce - 3.6 * brake
		head_off += Vector2(12.0, -9.0) * (pounce + brake * 0.6)

		# Dorsal spines bristle violently upright (+12.5 deg) on coil + shock-ripple on bite snap!
		var spine_ripple := sin((t - 0.45) * 58.0) * 3.2 * bite_snap * motion_s
		spines_rot += 12.5 * coil + 7.2 * bite_snap - 2.8 * brake + spine_ripple
		spines_scale.y += (0.075 * coil + 0.055 * bite_snap) * motion_s

		# Tail coils down-back, whips wildly forward-up on pounce, counterbalances retreat
		tail_rot += -10.5 * coil + 16.5 * pounce + 5.5 * brake

		# Blazing crimson spiral eye acceleration & crimson flare
		eye_spin += (0.35 * coil + 1.15 * pounce + 0.65 * bite_snap) * (0.45 if reduced else 1.0)
		eye_boost += 0.95 * coil + 1.25 * bite_snap + 0.45 * pounce
		eye_tint = Color(1.24 + eye_boost, 0.98 + 0.16 * bite_snap, 1.04, 1.0)
		halo_alpha += 0.58 * coil + 0.68 * bite_snap
		halo_scale *= (1.0 + 0.35 * coil + 0.48 * bite_snap)

		# JAW CHOREOGRAPHY: Roars wide open to -40 deg during coil/launch,
		# then snaps VIOLENTLY SHUT to +7.0 deg right at t = 0.48s!
		if t < 0.42:
			var jaw_roar := smoothstep(0.02, 0.24, t)
			var hold_snarl := 1.0 - 0.10 * smoothstep(0.28, 0.42, t)
			jaw_rot = lerpf(jaw_rot, -40.0 * hold_snarl, jaw_roar)
		elif t < 0.48:
			# Explosive 60 ms fang snap (-36 deg -> +7.0 deg!)
			var snap_u := _ease_in_cubic((t - 0.42) / 0.06)
			jaw_rot = lerpf(-36.0, 7.0, snap_u)
		elif t < 0.58:
			# Clenching bite hold (+7.0 deg -> +2.5 deg)
			var clench_u := smoothstep(0.48, 0.58, t)
			jaw_rot = lerpf(7.0, 2.5, clench_u)
		else:
			# Snarl release back to predatory idle crack
			var rel_u := smoothstep(0.58, 0.84, t)
			jaw_rot = lerpf(2.5, jaw_rot, rel_u)

		# LEG BIOMECHANICS — Beat 1 (Coil), Beat 2 (Pounce & Scythe Slash), Beat 3 (Brake)
		# Front scythe claws: rear high (+19.8 / +11.8 deg) on Beat 1 with inward chest tuck so femurs stay 100% seated
		# and leg_aux_front_far stays nested cleanly behind leg_front_near (zero cutout gap!), then slash down on Beat 2!
		var claw_slash := _pulse(t, 0.39, 0.48, 0.56)
		leg_rot["leg_front_near"] += 19.8 * coil - 14.5 * claw_slash - 6.0 * brake
		leg_off["leg_front_near"] += Vector2(6.0 * coil + 6.0 * claw_slash, -15.0 * coil + 8.0 * claw_slash + 10.0 * brake)

		leg_rot["leg_aux_front_far"] += 11.8 * coil - 9.5 * claw_slash - 4.5 * brake
		leg_off["leg_aux_front_far"] += Vector2(18.0 * coil + 4.0 * claw_slash, -6.0 * coil + 6.0 * brake)

		# Rear & mid legs: dig deep into stone on Beat 1 (+rot), kick violently backward at full extension on Beat 2 (-rot)!
		leg_rot["leg_mid_near"] += -7.0 * coil - 11.5 * pounce + 4.5 * brake
		leg_off["leg_mid_near"] += Vector2(0.0, 12.0 * coil - 10.0 * pounce + 8.0 * brake)

		leg_rot["leg_aux_mid_far"] += -5.5 * coil - 8.0 * pounce + 3.0 * brake
		leg_off["leg_aux_mid_far"] += Vector2(0.0, 10.0 * coil - 6.0 * pounce + 6.0 * brake)

		leg_rot["leg_rear_mid_near"] += 11.8 * coil - 14.0 * pounce + 5.0 * brake
		leg_off["leg_rear_mid_near"] += Vector2(0.0, 14.0 * coil - 12.0 * pounce + 6.0 * brake)

		leg_rot["leg_back_near"] += 13.8 * coil - 16.5 * pounce + 6.5 * brake
		leg_off["leg_back_near"] += Vector2(0.0, 14.0 * coil - 14.0 * pounce + 6.0 * brake)

		leg_rot["leg_aux_back_far"] += 10.5 * coil - 11.5 * pounce + 4.0 * brake
		leg_off["leg_aux_back_far"] += Vector2(0.0, 10.0 * coil - 8.0 * pounce + 5.0 * brake)

		# Beat 4 — TRUE Articulated Alternating 7-Leg Tripod Scuttle Retreat (0.64-1.05s)
		if retreat_env > 0.005:
			var stride_phase := retreat_u * 3.5
			var sc_a := _gait_cycle(fposmod(stride_phase, 1.0), 0.50)
			var sc_b := _gait_cycle(fposmod(stride_phase + 0.50, 1.0), 0.50)
			body_off.y -= 9.5 * absf(sin(stride_phase * PI)) * retreat_env * motion_s
			body_rot += 1.6 * sin(stride_phase * TAU) * retreat_env * motion_s

			for leg_name in PREDATOR_LEGS:
				var in_a: bool = leg_name in TRIPOD_A
				var sg: Dictionary = sc_a if in_a else sc_b
				var sw: float = float(sg["sweep"]) * retreat_env
				var lf: float = float(sg["lift"]) * retreat_env
				var is_aux := String(leg_name).begins_with("leg_aux_")
				var rot_amp := 8.5 if is_aux else 13.5
				var lift_amp := 18.0 if is_aux else 30.0
				var reach_amp := 10.0 if is_aux else 18.0
				# Elliptical forward-lift / ground-push arc carrying Predator backward to offset.x = 0
				var sign_f := 1.0 if float(LEG_TIP_X[leg_name]) < 0.0 else -1.0
				leg_rot[leg_name] += (rot_amp * sw * sign_f + 4.2 * lf * sign_f) * motion_s
				leg_off[leg_name] += Vector2(
					reach_amp * sw * motion_s,
					-lift_amp * lf * motion_s
				)

		# Stone-launch dust/sparks as rear claws explode off the obsidian floor (t=0.30s)
		if t >= 0.30 and not fx_flags.has("launch_dust"):
			fx_flags["launch_dust"] = true
			var rear_pos := Vector2(_ground_pos.x + offset.x + 1280.0 * STAGE_SCALE, 728.0)
			_fire_particles(_p_claw_dust, rear_pos, Color(0.84, 0.86, 0.96), 18, reduced, Vector2(0.88, -0.45))
			_fire_particles(_p_claw_sparks, rear_pos + Vector2(-40.0, 2.0), Color(1.0, 0.42, 0.30), 12, reduced, Vector2(0.92, -0.35))

		# Procedural dynamic crimson-void claw-rake arc ribbons (t = 0.39..0.58s, peak t = 0.48s!)
		# Anchored forward of snout & front scythe claws so the slashes rip through Kaelen's zone
		# while keeping Predator's glowing red spiral eye 100% crisp and unobstructed!
		if t >= 0.39 and t <= 0.58:
			var slash_anchor := Vector2(
				_ground_pos.x + offset.x + 125.0 * STAGE_SCALE,
				_ground_pos.y + 620.0 * STAGE_SCALE
			)
			_update_claw_slash_ribbons(t, slash_anchor, reduced)
			if _dbg_claw_vfx_active:
				vfx_list.append("predator_claw_rake")

		# Bite impact cross-flare & crimson-void shockwave ring at t = 0.45..0.78s
		if t >= 0.45 and t <= 0.62:
			var bf_u := clampf((t - 0.45) / 0.17, 0.0, 1.0)
			var bf_env := sin(bf_u * PI)
			if is_instance_valid(_bite_flare):
				_bite_flare.visible = true
				_bite_flare.position = Vector2(
					_ground_pos.x + offset.x + 95.0 * STAGE_SCALE,
					_ground_pos.y + 645.0 * STAGE_SCALE
				)
				_bite_flare.rotation = -0.32 + bf_u * 0.55
				var bf_sc := lerpf(0.45, 1.35, _ease_out_cubic(bf_u))
				_bite_flare.scale = Vector2(bf_sc * 1.25, bf_sc * 0.78)
				_bite_flare.modulate = Color(0.95, 0.12, 0.16, bf_env * (0.48 if reduced else 0.82))
			vfx_list.append("predator_bite_flare")

		var v_ring_u := clampf((t - 0.45) / 0.34, 0.0, 1.0)
		if t >= 0.45 and v_ring_u < 1.0 and is_instance_valid(_void_ring):
			_void_ring.visible = true
			_void_ring.position = Vector2(965.0, 520.0)
			var vr := lerpf(54.0, 340.0, _ease_out_cubic(v_ring_u))
			_void_ring.scale = Vector2.ONE * (vr / 256.0)
			_void_ring.modulate = Color(0.92, 0.08, 0.16, (1.0 - v_ring_u) * 0.74 * (0.55 if reduced else 1.0))
			vfx_list.append("predator_void_shockwave")

		if t >= 0.46 and not fx_flags.has("void_burst"):
			fx_flags["void_burst"] = true
			_fire_particles(_p_void_burst, Vector2(965.0, 525.0), Color(0.96, 0.14, 0.20), 28, reduced, Vector2(-0.92, -0.22))

		# Heavy Claw Brake stone-impact dust & wet splash at t = 0.52s!
		if t >= 0.52 and not fx_flags.has("brake_dust"):
			fx_flags["brake_dust"] = true
			var front_claw_pos := Vector2(_ground_pos.x + offset.x + 335.0 * STAGE_SCALE, 738.0)
			_fire_particles(_p_claw_dust, front_claw_pos, Color(0.78, 0.84, 0.96), 20, reduced, Vector2(-0.85, -0.50))
			_fire_particles(_p_claw_sparks, front_claw_pos, Color(1.0, 0.56, 0.34), 16, reduced, Vector2(-0.90, -0.40))
			vfx_list.append("predator_brake_splash")

	# ==========================================================================
	# 4. EXPRESSIVE DIRECTIONAL DAMAGE REACTIONS ("hit" 0.54s, "hit_heavy" 0.70s)
	# ==========================================================================
	elif act_name == "hit" or act_name == "hit_heavy":
		var is_heavy := (act_name == "hit_heavy")
		var dur := HIT_HEAVY_DURATION if is_heavy else HIT_DURATION
		phase = "hit_heavy" if is_heavy else "hit"

		var source: String = String(meta.get("source", ""))
		var broke_hit: bool = bool(meta.get("broke", false))
		_dbg_hit_source = source
		_dbg_hit_broke = broke_hit

		# Resolve directional tint & style flavor from source + broke + meta.tint
		var raw_tint := _meta_tint(meta, Color(1.0, 0.34, 0.28))
		var eff_source := source
		if eff_source == "":
			if raw_tint.b > raw_tint.r * 0.95:
				eff_source = "sera"
			else:
				eff_source = "kaelen"

		var flash_col := raw_tint
		if broke_hit:
			flash_col = Color(1.0, 0.76, 0.24) # Gold-crimson Tenacity Break fracture!
		elif eff_source == "kaelen":
			flash_col = Color(1.0, 0.30, 0.26) # Crimson-steel cleave!
		elif eff_source == "sera" or eff_source == "requiem":
			flash_col = Color(0.84, 0.26, 1.0) # Violet-magenta arcane surge!

		# Analytical 2nd-order damped spring recoil with immediate t=0 crunch registration
		# (so hit-stop freezes Predator right at impact!) + realistic secondary settle!
		var spring_rec := _damped_spring_recoil(t, dur, is_heavy)
		var snap := (0.88 + 0.12 * smoothstep(0.0, 0.035, t)) * (1.0 - smoothstep(0.06, 0.32 if is_heavy else 0.22, t))
		var tremor_freq := 66.0 if eff_source in ["sera", "requiem"] else 54.0
		var tremor := sin(t * tremor_freq) * (3.2 if is_heavy else 1.8) * snap * motion_s

		var peak_kb := 82.0 if is_heavy else 46.0
		if eff_source == "kaelen" and not is_heavy:
			peak_kb = 49.0
		offset.x = peak_kb * spring_rec

		if is_heavy:
			# Massive rearing knockback (+9.5 deg pitch, front claws wrench off stone then slam back down!)
			var wrench := _pulse(t, 0.0, 0.09, 0.35)
			var catch_slam := _pulse(t, 0.31, 0.38, 0.52)
			body_off.y += -16.0 * wrench + 18.0 * catch_slam
			body_rot += 9.5 * spring_rec - 3.0 * catch_slam
			p_rot = 2.4 * wrench * motion_s
			body_scale = Vector2(
				1.0 - 0.068 * snap * motion_s + 0.035 * catch_slam * motion_s,
				1.0 + 0.072 * snap * motion_s - 0.032 * catch_slam * motion_s
			)
			# Violent +22 deg head snap & agonizing -38 deg jaw roar!
			head_rot += 22.5 * spring_rec + tremor
			jaw_rot = lerpf(jaw_rot, -38.5, clampf(spring_rec * 1.25, 0.0, 1.0)) + tremor * 0.8
			# Violently rippling dorsal spines & lashing tail
			var wave := sin(t * 44.0) * 3.8 * snap * motion_s
			spines_rot += 11.5 * spring_rec + wave
			spines_scale.y += 0.065 * snap * motion_s
			tail_rot -= 14.5 * spring_rec

			# Front two legs WRENCH OFF STONE before slamming back down to catch balance (femurs tucked into chest!)
			leg_rot["leg_front_near"] += 17.5 * wrench - 7.5 * catch_slam + 5.5 * spring_rec
			leg_off["leg_front_near"] += Vector2(6.0 * wrench, -16.0 * wrench + 8.0 * catch_slam)
			leg_rot["leg_aux_front_far"] += 10.5 * wrench - 5.0 * catch_slam + 4.0 * spring_rec
			leg_off["leg_aux_front_far"] += Vector2(16.0 * wrench, -8.0 * wrench + 5.0 * catch_slam)

			# Mid & rear legs dig violently into the stone to absorb the impact
			leg_rot["leg_mid_near"] += 9.5 * spring_rec
			leg_rot["leg_aux_mid_far"] += 7.5 * spring_rec
			leg_rot["leg_rear_mid_near"] += 11.0 * spring_rec
			leg_rot["leg_back_near"] += 12.5 * spring_rec
			leg_rot["leg_aux_back_far"] += 9.5 * spring_rec

			# Spiral eye destabilizes & flickers wildly!
			var destabil := (1.0 - smoothstep(0.18, 0.62, t))
			var eye_flick := 0.50 + 0.50 * sin(t * 48.0) if not reduced else (0.75 + 0.25 * sin(t * 14.0))
			eye_spin += (2.8 * snap * sin(t * 28.0)) if not reduced else 0.0
			eye_alpha = lerpf(1.0, clampf(eye_flick, 0.35, 1.0), destabil)
			eye_tint = Color(1.55, 0.85, 0.92, 1.0).lerp(Color(1.85, 1.35, 0.45, 1.0) if broke_hit else flash_col * 1.45, 0.55 * snap)
			halo_alpha += 0.65 * snap
			halo_scale *= (1.0 + 0.52 * snap)

			# Balance-catch front claw slam dust & sparks at t = 0.34s!
			if t >= 0.34 and not fx_flags.has("heavy_catch_slam"):
				fx_flags["heavy_catch_slam"] = true
				var catch_pos := Vector2(_ground_pos.x + offset.x + 345.0 * STAGE_SCALE, 738.0)
				_fire_particles(_p_claw_dust, catch_pos, Color(0.80, 0.84, 0.96), 16, reduced, Vector2(-0.80, -0.55))
				_fire_particles(_p_claw_sparks, catch_pos, flash_col, 14, reduced, Vector2(-0.85, -0.45))
		else:
			# Sharp directional "hit" (0.54s): +46 px knockback, +14 deg head whip, -28 deg jaw shriek,
			# outward spine ripple, and front legs visibly SKIDDING & BRACING backward with claw-scrape sparks!
			body_rot += 4.6 * spring_rec
			body_off.y += 8.0 * snap
			body_scale = Vector2(
				1.0 - 0.040 * snap * motion_s,
				1.0 + 0.044 * snap * motion_s
			)
			head_rot += 14.5 * spring_rec + tremor
			jaw_rot = lerpf(jaw_rot, -28.5, clampf(spring_rec * 1.22, 0.0, 1.0)) + tremor * 0.6
			var wave_l := sin(t * 42.0) * 2.6 * snap * motion_s
			spines_rot += 7.8 * spring_rec + wave_l
			spines_scale.y += 0.042 * snap * motion_s
			tail_rot -= 8.8 * spring_rec

			# Front claws skid backward with bracing resistance; rear legs anchor the skid
			leg_rot["leg_front_near"] += 10.5 * spring_rec
			leg_off["leg_front_near"] += Vector2(-6.0 * snap, -8.5 * snap)
			leg_rot["leg_aux_front_far"] += 8.2 * spring_rec
			leg_off["leg_aux_front_far"] += Vector2(-4.0 * snap, -6.0 * snap)
			leg_rot["leg_mid_near"] += 6.2 * spring_rec
			leg_rot["leg_aux_mid_far"] += 5.0 * spring_rec
			leg_rot["leg_rear_mid_near"] += 7.2 * spring_rec
			leg_rot["leg_back_near"] += 8.5 * spring_rec
			leg_rot["leg_aux_back_far"] += 6.5 * spring_rec

			eye_boost += 0.52 * snap
			halo_alpha += 0.38 * snap
			halo_scale *= (1.0 + 0.24 * snap)

		# Directional tint flash across silhouette
		var flash_mix := (0.74 if is_heavy else 0.54) * snap * (0.48 if reduced else 1.0)
		var hi_col := Color(
			clampf(flash_col.r * 1.65 + 0.32, 0.0, 2.3),
			clampf(flash_col.g * 1.50 + 0.24, 0.0, 2.3),
			clampf(flash_col.b * 1.65 + 0.32, 0.0, 2.3)
		)
		tint = base_tint.lerp(hi_col, flash_mix)
		vfx_list.append("predator_hit_tint")
		if eff_source != "":
			vfx_list.append("predator_hit_" + eff_source)

		# One-shot directional ichor + front-claw stone-scrape sparks at hit onset!
		if not fx_flags.has("hit_burst_rig"):
			fx_flags["hit_burst_rig"] = true
			var eye_pos := _get_eye_stage_pos(j, holder)
			var burst_dir := Vector2(0.92, -0.32) if eff_source == "kaelen" else Vector2(0.75, -0.62)
			var ichor_amt := 30 if is_heavy else 18
			_fire_particles(_p_hit_ichor, eye_pos + Vector2(18.0, 26.0), flash_col, ichor_amt, reduced, burst_dir)
			var skid_pos := Vector2(_ground_pos.x + offset.x + 335.0 * STAGE_SCALE, 738.0)
			_fire_particles(_p_claw_sparks, skid_pos, Color(1.0, 0.72, 0.38) if not broke_hit else Color(1.0, 0.88, 0.34), 18 if is_heavy else 12, reduced, Vector2(-0.92, -0.35))
			_fire_particles(_p_claw_dust, skid_pos, Color(0.78, 0.82, 0.94), 12 if is_heavy else 8, reduced, Vector2(-0.85, -0.45))

		# Expanding directional shockwave ring on hit_heavy (plus gold-crimson fracture cracks on broke!)
		if is_heavy:
			var hr_u := clampf(t / 0.36, 0.0, 1.0)
			var anchor := _get_eye_stage_pos(j, holder) + Vector2(18.0, 18.0)
			if hr_u < 1.0 and is_instance_valid(_hit_ring):
				_hit_ring.visible = true
				_hit_ring.position = anchor
				var hr := lerpf(62.0, 365.0 if broke_hit else 325.0, _ease_out_cubic(hr_u))
				_hit_ring.scale = Vector2.ONE * (hr / 256.0)
				_hit_ring.modulate = Color(flash_col.r, flash_col.g, flash_col.b, (1.0 - hr_u) * 0.76 * (0.55 if reduced else 1.0))
				vfx_list.append("predator_heavy_hit_ring")

			if broke_hit and t <= 0.34:
				var cr_u := clampf(t / 0.34, 0.0, 1.0)
				var cr_alpha := (1.0 - cr_u) * (0.55 if reduced else 0.96)
				var cr_sc := lerpf(0.65, 1.45, _ease_out_cubic(cr_u))
				for ln in _hit_crack_lines:
					if is_instance_valid(ln):
						ln.visible = true
						ln.position = anchor
						ln.scale = Vector2.ONE * cr_sc
						ln.default_color = Color(1.0, 0.84, 0.36, cr_alpha)
				vfx_list.append("predator_break_fracture")

	# ==========================================================================
	# 5. COLOSSAL DYING SHRIEK, SEQUENTIAL 7-LEG COLLAPSE & ASH DISSOLVE ("death", 1.25s)
	# ==========================================================================
	elif act_name == "death":
		phase = "death"
		var roar := _pulse(t, 0.0, 0.16, 0.44)
		var collapse := smoothstep(0.20, 0.88, t)
		dissolve = smoothstep(0.42, 1.22, t)

		offset.x = 42.0 * roar + 22.0 * collapse
		offset.y = 48.0 * collapse
		body_rot += 7.5 * roar - 13.0 * collapse
		body_scale = Vector2(
			1.0 + 0.095 * collapse,
			1.0 - 0.165 * collapse
		)
		head_rot += 18.0 * roar - 11.5 * collapse
		head_off += Vector2(18.0, -14.0) * collapse
		# Colossal -42 deg dying shriek, then slack collapsed mandible!
		jaw_rot = lerpf(jaw_rot, -42.0, roar)
		jaw_rot = lerpf(jaw_rot, -18.5, collapse)
		spines_rot += 11.5 * roar - 8.5 * collapse
		spines_scale.y = lerpf(1.0 + 0.06 * roar, 0.88, collapse)
		tail_rot -= 16.5 * collapse

		# Eye spiral sputters wildly then dims out completely
		var sputter := (1.0 - smoothstep(0.18, 0.72, t))
		var death_flick := 0.5 + 0.5 * sin(t * 46.0) if not reduced else 0.85
		eye_spin += (t * 4.6 * sputter) if not reduced else 0.0
		eye_alpha = clampf((1.0 - smoothstep(0.16, 0.70, t)) * (0.45 + 0.55 * death_flick), 0.0, 1.0)
		halo_alpha = (0.72 * roar + 0.24 * (1.0 - collapse)) * (1.0 - dissolve)
		halo_scale = Vector2.ONE * (1.0 + 0.45 * roar - 0.35 * collapse)

		# All 7 legs buckle and splay outward SEQUENTIALLY so creature loses footing organically!
		var d_front := smoothstep(0.20, 0.64, t)
		var d_aux_f := smoothstep(0.24, 0.68, t)
		var d_mid := smoothstep(0.30, 0.74, t)
		var d_aux_m := smoothstep(0.34, 0.78, t)
		var d_rmid := smoothstep(0.38, 0.82, t)
		var d_aux_b := smoothstep(0.42, 0.84, t)
		var d_back := smoothstep(0.44, 0.88, t)

		leg_rot["leg_front_near"] += 18.5 * d_front
		leg_off["leg_front_near"] += Vector2(-12.0 * d_front, 26.0 * d_front)
		leg_rot["leg_aux_front_far"] += 14.0 * d_aux_f
		leg_off["leg_aux_front_far"] += Vector2(-8.0 * d_aux_f, 18.0 * d_aux_f)
		leg_rot["leg_mid_near"] += 13.5 * d_mid
		leg_off["leg_mid_near"] += Vector2(-6.0 * d_mid, 24.0 * d_mid)
		leg_rot["leg_aux_mid_far"] -= 8.5 * d_aux_m
		leg_off["leg_aux_mid_far"] += Vector2(0.0, 16.0 * d_aux_m)
		leg_rot["leg_rear_mid_near"] -= 16.5 * d_rmid
		leg_off["leg_rear_mid_near"] += Vector2(10.0 * d_rmid, 24.0 * d_rmid)
		leg_rot["leg_aux_back_far"] -= 12.5 * d_aux_b
		leg_off["leg_aux_back_far"] += Vector2(6.0 * d_aux_b, 16.0 * d_aux_b)
		leg_rot["leg_back_near"] -= 19.5 * d_back
		leg_off["leg_back_near"] += Vector2(12.0 * d_back, 24.0 * d_back)

		tint = base_tint.lerp(Color(0.54, 0.24, 0.76), 0.78 * dissolve)
		alpha = 1.0 - dissolve
		vfx_list.append("predator_death_dissolve")

		if t >= 0.08 and not fx_flags.has("death_ash_1"):
			fx_flags["death_ash_1"] = true
			var center_pos := Vector2(_ground_pos.x + offset.x + 860.0 * STAGE_SCALE, 575.0)
			_fire_particles(_p_death_embers, center_pos, Color(1.0, 0.22, 0.48), 36, reduced)
			_fire_particles(_p_death_ash, center_pos + Vector2(0.0, 24.0), Color(0.62, 0.28, 0.85), 34, reduced)
		if t >= 0.46 and not fx_flags.has("death_ash_2"):
			fx_flags["death_ash_2"] = true
			var low_pos := Vector2(_ground_pos.x + offset.x + 860.0 * STAGE_SCALE, 635.0)
			_fire_particles(_p_death_embers, low_pos, Color(0.76, 0.20, 0.92), 28, reduced)

	# ==========================================================================
	# 6. SOCKET-LOCKED COUPLING & CLAMPED BONE APPLICATION (ZERO DETACHED LEGS!)
	# ==========================================================================
	# Subtly couple leg pivots toward body displacement & tuck inward on high lifts
	# so all 7 femurs remain 100% seated inside the dark carapace at every angle!
	for leg_name in PREDATOR_LEGS:
		var r_deg: float = clampf(float(leg_rot[leg_name]), float(LEG_ROT_MIN[leg_name]), float(LEG_ROT_MAX[leg_name]))
		var off_v: Vector2 = leg_off[leg_name]
		var cy: float = float(LEG_BODY_Y_COUPLE[leg_name])
		# Gentle vertical/horizontal ribcage following (skip doubling broken_slump already added above)
		var base_body_follow_y := body_off.y - (38.0 * broken_w)
		off_v.y += base_body_follow_y * (cy * 0.42)
		off_v.x += body_off.x * 0.45

		# Inward socket tuck when front claws rear high (+rot) so upper femur stays buried in chest
		if leg_name == "leg_front_near" and r_deg > 4.0:
			var tuck_f := (r_deg - 4.0) / 20.0
			off_v += Vector2(14.0 * tuck_f, 6.0 * tuck_f)
		elif leg_name == "leg_aux_front_far" and r_deg > 4.0:
			var tuck_af := (r_deg - 4.0) / 14.0
			off_v += Vector2(16.0 * tuck_af, 8.0 * tuck_af)

		leg_rot[leg_name] = r_deg
		leg_off[leg_name] = off_v

	holder.position = _ground_pos + offset
	holder.modulate = Color(tint.r, tint.g, tint.b, clampf(alpha, 0.0, 1.0))
	pivot.scale = p_scale
	pivot.rotation_degrees = p_rot

	(j["body"] as Node2D).position = rest["body"] + body_off
	(j["body"] as Node2D).rotation_degrees = body_rot
	(j["body"] as Node2D).scale = body_scale
	(j["head"] as Node2D).position = rest["head"] + head_off
	(j["head"] as Node2D).rotation_degrees = head_rot
	(j["jaw"] as Node2D).rotation_degrees = jaw_rot
	(j["spines"] as Node2D).rotation_degrees = spines_rot
	(j["spines"] as Node2D).scale = spines_scale
	(j["tail"] as Node2D).rotation_degrees = tail_rot
	(j["eye_spiral"] as Node2D).rotation = eye_spin
	(j["eye_spiral"] as Node2D).modulate = Color(eye_tint.r, eye_tint.g, eye_tint.b, clampf(eye_alpha, 0.0, 1.0))

	for leg_name in PREDATOR_LEGS:
		var lb: Node2D = j[leg_name] as Node2D
		lb.position = rest[leg_name] + leg_off[leg_name]
		lb.rotation_degrees = float(leg_rot[leg_name])
		_dbg_legs_deg[leg_name] = float(leg_rot[leg_name])

	var halo_pos := _get_eye_stage_pos(j, holder)
	var final_halo_alpha := clampf(halo_alpha * alpha, 0.0, 1.0)
	if final_halo_alpha > 0.005:
		vfx_list.append("predator_eye_halo")

	# Sync actor fields & internal telemetry
	actor["phase"] = phase
	actor["dissolve"] = dissolve
	actor["active_vfx"] = vfx_list

	_dbg_phase = phase
	_dbg_jaw_deg = jaw_rot
	_dbg_offset_x = offset.x
	_dbg_body_off_y = body_off.y
	_dbg_head_deg = head_rot
	_dbg_spines_deg = spines_rot
	_dbg_dissolve = dissolve

	return {
		"active_vfx": vfx_list,
		"halo_pos": halo_pos,
		"halo_alpha": final_halo_alpha,
		"halo_scale": halo_scale
	}


func _update_claw_slash_ribbons(t: float, anchor: Vector2, reduced: bool) -> void:
	if not is_instance_valid(_claw_slash_root):
		return
	_claw_slash_root.position = anchor
	var any_visible := false
	var alpha_scale := 0.58 if reduced else 1.0

	for arc in _claw_ribbons:
		var delay: float = float(arc["delay"])
		var lt := t - (0.39 + delay)
		var smoke: Polygon2D = arc["smoke"] as Polygon2D
		var bloom: Polygon2D = arc["bloom"] as Polygon2D
		var mid: Polygon2D = arc["mid"] as Polygon2D
		var core: Polygon2D = arc["core"] as Polygon2D

		if lt <= 0.0 or lt >= 0.175:
			smoke.visible = false
			bloom.visible = false
			mid.visible = false
			core.visible = false
			continue

		# Head sweeps fiercely 0 -> 1 over 0.085s (full crescent right at t=0.48s!),
		# Tail follows 0 -> 1 over 0.055..0.175s for a razor-sharp tearing arc.
		var head_u := _ease_out_cubic(clampf(lt / 0.085, 0.0, 1.0))
		var tail_u := _ease_in_cubic(clampf((lt - 0.055) / 0.120, 0.0, 1.0))
		if head_u - tail_u < 0.04:
			smoke.visible = false
			bloom.visible = false
			mid.visible = false
			core.visible = false
			continue

		var fade := clampf(1.0 - smoothstep(0.115, 0.175, lt), 0.0, 1.0)
		var p0: Vector2 = arc["p0"]
		var p1: Vector2 = arc["p1"]
		var p2: Vector2 = arc["p2"]

		_apply_feathered_crescent(
			smoke, p0, p1, p2, tail_u, head_u,
			float(arc["w_smoke"]) * (0.78 + 0.22 * fade),
			Color(0.16, 0.01, 0.06, 0.0),
			Color(0.10, 0.006, 0.04, 0.42 * fade * alpha_scale),
			Color(0.18, 0.01, 0.05, 0.12 * fade * alpha_scale)
		)
		_apply_feathered_crescent(
			bloom, p0, p1, p2, tail_u, head_u,
			float(arc["w_bloom"]) * (0.80 + 0.20 * fade),
			Color(0.55, 0.02, 0.16, 0.0),
			Color(0.88, 0.04, 0.09, 0.48 * fade * alpha_scale),
			Color(0.95, 0.08, 0.12, 0.18 * fade * alpha_scale)
		)
		_apply_feathered_crescent(
			mid, p0, p1, p2, tail_u, head_u,
			float(arc["w_mid"]) * (0.82 + 0.18 * fade),
			Color(0.85, 0.03, 0.10, 0.0),
			Color(1.0, 0.10, 0.14, 0.92 * fade * alpha_scale),
			Color(1.0, 0.28, 0.22, 0.72 * fade * alpha_scale)
		)
		_apply_feathered_crescent(
			core, p0, p1, p2, lerpf(tail_u, head_u, 0.28), head_u,
			float(arc["w_core"]) * fade,
			Color(1.0, 0.35, 0.24, 0.0),
			Color(1.0, 0.80, 0.66, 0.96 * fade * alpha_scale),
			Color(1.0, 0.96, 0.90, 0.98 * fade * alpha_scale)
		)

		smoke.visible = true
		bloom.visible = true
		mid.visible = true
		core.visible = true
		any_visible = true

	_claw_slash_root.visible = any_visible
	_dbg_claw_vfx_active = any_visible


func _apply_feathered_crescent(
	poly_node: Polygon2D,
	p0: Vector2,
	p1: Vector2,
	p2: Vector2,
	u_start: float,
	u_end: float,
	max_half_w: float,
	col_tail: Color,
	col_mid: Color,
	col_tip: Color
) -> void:
	var n := CLAW_ARC_SAMPLES
	var left_pts := PackedVector2Array()
	var right_pts := PackedVector2Array()
	var left_cols := PackedColorArray()
	var right_cols := PackedColorArray()
	left_pts.resize(n + 1)
	right_pts.resize(n + 1)
	left_cols.resize(n + 1)
	right_cols.resize(n + 1)

	for i in range(n + 1):
		var frac := float(i) / float(n)
		var u := lerpf(u_start, u_end, frac)
		var inv := 1.0 - u
		var pt := (inv * inv) * p0 + (2.0 * inv * u) * p1 + (u * u) * p2
		var tang := 2.0 * inv * (p1 - p0) + 2.0 * u * (p2 - p1)
		var nrm := Vector2(-tang.y, tang.x).normalized()
		# Sleek painterly predator talon profile: feather-thin trailing tail -> taut curved blade -> needle fang tip!
		var profile := pow(sin(frac * PI), 0.85) * (0.25 + 0.75 * frac)
		var hw := max_half_w * profile
		left_pts[i] = pt + nrm * hw
		right_pts[n - i] = pt - nrm * hw

		var c: Color
		if frac < 0.65:
			c = col_tail.lerp(col_mid, pow(frac / 0.65, 0.85))
		else:
			c = col_mid.lerp(col_tip, (frac - 0.65) / 0.35)
		left_cols[i] = c
		right_cols[n - i] = c

	var poly := PackedVector2Array()
	var cols := PackedColorArray()
	poly.resize((n + 1) * 2)
	cols.resize((n + 1) * 2)
	for i in range(n + 1):
		poly[i] = left_pts[i]
		poly[n + 1 + i] = right_pts[i]
		cols[i] = left_cols[i]
		cols[n + 1 + i] = right_cols[i]
	poly_node.polygon = poly
	poly_node.vertex_colors = cols


func _get_eye_stage_pos(j: Dictionary, holder: Node2D) -> Vector2:
	if is_instance_valid(_stage) and _stage.is_inside_tree() and j.has("eye_spiral"):
		var eye_node: Node2D = j["eye_spiral"] as Node2D
		if is_instance_valid(eye_node) and eye_node.is_inside_tree():
			return _stage.to_local(eye_node.global_position)
	if is_instance_valid(holder):
		return holder.position + Vector2(176.0, 219.0)
	return _ground_pos + Vector2(176.0, 219.0)


func get_debug_state() -> Dictionary:
	var emitting_count := 0
	for p in _all_particles:
		if is_instance_valid(p) and p.emitting:
			emitting_count += 1
	return {
		"broken": _broken,
		"broken_blend": _broken_blend,
		"phase": _dbg_phase,
		"jaw_deg": _dbg_jaw_deg,
		"claw_vfx_active": _dbg_claw_vfx_active,
		"all_7_legs_deg": _dbg_legs_deg.duplicate(),
		"hit_source": _dbg_hit_source,
		"hit_broke": _dbg_hit_broke,
		"offset_x": _dbg_offset_x,
		"body_off_y": _dbg_body_off_y,
		"head_deg": _dbg_head_deg,
		"spines_deg": _dbg_spines_deg,
		"dissolve": _dbg_dissolve,
		"active_particles": emitting_count
	}


# ==============================================================================
# MATH & GAIT HELPERS
# ==============================================================================
func _gait_cycle(u: float, stance_ratio: float) -> Dictionary:
	# Shaped arachnid stance/swing cycle:
	#   0 .. stance_ratio : foot planted firmly on stone (lift = 0), body weight sweeps across leg
	#   stance_ratio .. 1 : foot lifts smoothly off stone in a predatory curl & plants onto next foothold
	var cu := fposmod(u, 1.0)
	if cu < stance_ratio:
		var su := cu / maxf(0.001, stance_ratio)
		return {
			"sweep": lerpf(0.5, -0.5, su),
			"lift": 0.0,
			"press": sin(su * PI)
		}
	var sw_u := (cu - stance_ratio) / maxf(0.001, 1.0 - stance_ratio)
	return {
		"sweep": lerpf(-0.5, 0.5, _ease_in_out_cubic(sw_u)),
		"lift": pow(sin(sw_u * PI), 1.32),
		"press": 0.0
	}


func _damped_spring_recoil(t: float, dur: float, is_heavy: bool) -> float:
	# Deterministic 2nd-order underdamped spring recoil response:
	#   - Instant impact crunch registration at t = 0.0 (~0.74) for crisp hit-stop freeze!
	#   - Peaks cleanly at exact 1.00 at t = peak_t (0.052s hit / 0.068s hit_heavy)
	#   - Smooth physical spring rebound with slight damped counter-settle and clean 0.0 arrival at dur!
	var u := clampf(t / maxf(0.01, dur), 0.0, 1.0)
	var peak_t := 0.068 if is_heavy else 0.052
	if t <= peak_t:
		return 0.74 + 0.26 * _ease_out_cubic(clampf(t / peak_t, 0.0, 1.0))
	var decay_u := clampf((t - peak_t) / maxf(0.01, dur - peak_t), 0.0, 1.0)
	var zeta := 0.56 if is_heavy else 0.62
	var wn := 9.2 if is_heavy else 10.0
	var wd := wn * sqrt(maxf(0.05, 1.0 - zeta * zeta))
	var spring_wave := exp(-zeta * wn * decay_u) * (cos(wd * decay_u) + (zeta / sqrt(1.0 - zeta * zeta)) * sin(wd * decay_u))
	var end_window := 1.0 - smoothstep(0.76, 1.0, u)
	return spring_wave * end_window


func _pulse(t: float, a: float, b: float, c: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(b, c, t))


func _ease_out_cubic(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	var inv := 1.0 - c
	return 1.0 - inv * inv * inv


func _ease_in_cubic(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	return c * c * c


func _ease_in_out_cubic(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	return 4.0 * c * c * c if c < 0.5 else 1.0 - pow(-2.0 * c + 2.0, 3.0) * 0.5


func _ease_in_out_quint_bias(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	# Fast explosive push-off accelerating into violent strike impact
	var s := c * c * (3.0 - 2.0 * c)
	return lerpf(s, _ease_out_cubic(c), 0.42)


func _meta_tint(meta: Dictionary, fallback: Color) -> Color:
	var v: Variant = meta.get("tint", fallback)
	if v is Color:
		return v
	return fallback
