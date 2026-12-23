extends Node2D
## Palco 1920 × 1080 — Fase 5.94D.4 (Path B — Elenco Completo).
## Rigs físicos de combate: KaelenStrikeRig (28 ossos + Execução híbrida),
## RinneCombatRig (28 ossos defensivo + resistência ao impacto) e
## PredatorCombatRig (13 ossos / 7 patas + estado Quebrado), VFX e reflexos no piso úmido.

const ROOT := "res://assets/d1/stage/"
const KaelenStrikeRig := preload("res://scripts/d1/KaelenStrikeRig.gd")
const RinneCombatRig := preload("res://scripts/d1/RinneCombatRig.gd")
const PredatorCombatRig := preload("res://scripts/d1/PredatorCombatRig.gd")
const SKY := Vector2(960.0, 540.0)
const RED := Color(1.0, 0.06, 0.12)
const GROUND := {
	"rinne": Vector2(112.0, 293.0),
	"kaelen": Vector2(653.0, 277.0),
	"enemy": Vector2(1203.0, 263.0)
}
const FEET_LOCAL := {
	"rinne": Vector2(525.0, 1466.0),
	"kaelen": Vector2(520.0, 1466.0),
	"enemy": Vector2(975.0, 1094.0)
}
const BASE_TINT := {
	"rinne": Color(0.91, 0.94, 1.02),
	"kaelen": Color(0.92, 0.93, 1.0),
	"enemy": Color(0.94, 0.96, 1.03)
}
const POSE_KEYS := [
	"02_prontidao",
	"03_antecipacao",
	"04_liberacao",
	"05_recuperacao",
	"06_defesa",
	"07_dano",
	"08_vitoria"
]
const PREDATOR_LEGS := [
	"leg_front_near",
	"leg_mid_near",
	"leg_rear_mid_near",
	"leg_back_near",
	"leg_aux_front_far",
	"leg_aux_mid_far",
	"leg_aux_back_far"
]
const Z_ACTOR := 8
const POSE_GROUND_Y := 1464.0

var _actors := {}
var _clock := 0.0
var _hit_stop_remaining := 0.0
var _sky: Sprite2D
var _clouds: Sprite2D
var _fog: Sprite2D
var _lights: Sprite2D
var _ruins: Sprite2D

# Stage VFX sprites (reusable, zero runtime allocation)
var _halo: Sprite2D
var _arc: Sprite2D
var _exec_slash_a: Sprite2D
var _exec_slash_b: Sprite2D
var _embers: Sprite2D
var _shield: Sprite2D
var _beacon_beam: Sprite2D
var _rune_plane: Node2D
var _rune: Sprite2D
var _kaelen_focus_glow: Sprite2D
var _rinne_focus_glow: Sprite2D
var _calm_wave: Sprite2D
var _kaelen_ring: Sprite2D
var _kaelen_ring_outer: Sprite2D
var _rinne_ring: Sprite2D
var _halo_base_scale := Vector2.ONE

# Lightweight reusable CPUParticles2D emitters
var _p_kaelen_embers: CPUParticles2D
var _p_kaelen_dust: CPUParticles2D
var _p_rinne_guard: CPUParticles2D
var _p_rinne_calm: CPUParticles2D
var _all_particles: Array[CPUParticles2D] = []

# Shared procedural textures & materials
var _orb: GradientTexture2D
var _ring_tex: GradientTexture2D
var _spark_tex: GradientTexture2D
var _add := CanvasItemMaterial.new()
var _refl := ShaderMaterial.new()
var _pose_refl := ShaderMaterial.new()
var _reflections: Array[Dictionary] = []
var _shadows: Dictionary = {}
var _reflections_initialized := false
var _kaelen_strike_rig: KaelenStrikeRig
var _rinne_combat_rig: RinneCombatRig
var _predator_combat_rig: PredatorCombatRig


func _ready() -> void:
	z_index = -40
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_build_procedural_textures()

	var refl_shader: Shader = load(ROOT + "reflection.gdshader")
	_refl.shader = refl_shader
	_refl.set_shader_parameter("ground_uv_y", 1.0)
	_refl.set_shader_parameter("fade_span", 0.39)
	_refl.set_shader_parameter("reflection_strength", 0.42)

	_pose_refl.shader = refl_shader
	_pose_refl.set_shader_parameter("ground_uv_y", POSE_GROUND_Y / 1536.0)
	_pose_refl.set_shader_parameter("fade_span", 0.23)
	_pose_refl.set_shader_parameter("reflection_strength", 0.38)

	_backdrop()

	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT + "rig.json"))
	_assemble("rinne", data.rinne, 0.307939, BASE_TINT["rinne"])
	_assemble("kaelen", data.kaelen, 0.327844, BASE_TINT["kaelen"])
	_assemble("enemy", data.enemy, 0.427, BASE_TINT["enemy"])

	_setup_vfx()
	_setup_particles()

	_kaelen_strike_rig = KaelenStrikeRig.new()
	_kaelen_strike_rig.setup(_actors["kaelen"], self, Z_ACTOR, ROOT + "sword_trail.gdshader")

	_rinne_combat_rig = RinneCombatRig.new()
	_rinne_combat_rig.setup(_actors["rinne"], self, Z_ACTOR)

	_predator_combat_rig = PredatorCombatRig.new()
	_predator_combat_rig.setup(_actors["enemy"], self)

	_update_stage(0.0)


func _build_procedural_textures() -> void:
	_orb = GradientTexture2D.new()
	_orb.width = 192
	_orb.height = 96
	_orb.fill = GradientTexture2D.FILL_RADIAL
	_orb.fill_from = Vector2(0.5, 0.5)
	_orb.fill_to = Vector2(1.0, 0.5)
	_orb.gradient = Gradient.new()
	_orb.gradient.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	_orb.gradient.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.43), Color(1.0, 1.0, 1.0, 0.0)])

	_ring_tex = GradientTexture2D.new()
	_ring_tex.width = 256
	_ring_tex.height = 256
	_ring_tex.fill = GradientTexture2D.FILL_RADIAL
	_ring_tex.fill_from = Vector2(0.5, 0.5)
	_ring_tex.fill_to = Vector2(1.0, 0.5)
	_ring_tex.gradient = Gradient.new()
	_ring_tex.gradient.offsets = PackedFloat32Array([0.0, 0.62, 0.80, 0.90, 1.0])
	_ring_tex.gradient.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.92),
		Color(1.0, 1.0, 1.0, 0.45),
		Color(1.0, 1.0, 1.0, 0.0)
	])

	_spark_tex = GradientTexture2D.new()
	_spark_tex.width = 24
	_spark_tex.height = 24
	_spark_tex.fill = GradientTexture2D.FILL_RADIAL
	_spark_tex.fill_from = Vector2(0.5, 0.5)
	_spark_tex.fill_to = Vector2(1.0, 0.5)
	_spark_tex.gradient = Gradient.new()
	_spark_tex.gradient.offsets = PackedFloat32Array([0.0, 0.38, 1.0])
	_spark_tex.gradient.colors = PackedColorArray([Color.WHITE, Color(1.0, 1.0, 1.0, 0.65), Color(1.0, 1.0, 1.0, 0.0)])


func _setup_vfx() -> void:
	_halo = _ellipse(Vector2.ZERO, Vector2(87.0, 68.0), RED, 36, true)
	_halo_base_scale = _halo.scale

	_kaelen_focus_glow = _ellipse(Vector2(780.0, 520.0), Vector2(72.0, 58.0), Color(1.0, 0.20, 0.16, 0.0), 34, true)
	_kaelen_focus_glow.visible = false

	_rinne_focus_glow = _ellipse(Vector2(280.0, 520.0), Vector2(86.0, 96.0), Color(0.95, 0.85, 0.48, 0.0), 34, true)
	_rinne_focus_glow.visible = false

	_calm_wave = _ellipse(Vector2(300.0, 540.0), Vector2(180.0, 120.0), Color(0.56, 0.94, 1.0, 0.0), 35, true)
	_calm_wave.visible = false

	_arc = _light("kaelen_arco_carmesim.png", 38)
	_exec_slash_a = _light("kaelen_corte_execucao.png", 39)
	_exec_slash_b = _light("kaelen_corte_execucao.png", 39)
	_exec_slash_b.flip_h = true
	_embers = _light("kaelen_brasas_impacto.png", 38)

	_shield = _light("rinne_escudo_aura.png", 38)
	_beacon_beam = _light("rinne_farol_feixe.png", Z_ACTOR + 22)

	# Perspective floor plane so Rinne's rune circle spins smoothly inside the ellipse.
	_rune_plane = Node2D.new()
	_rune_plane.position = Vector2(272.0, 736.0)
	_rune_plane.scale = Vector2(1.0, 0.20)
	_rune_plane.z_index = 7
	add_child(_rune_plane)
	_rune = _sprite("rinne_runas_ciano_ouro.png", Vector2.ZERO, 0, _rune_plane)
	_rune.material = _add
	_rune.visible = false

	_kaelen_ring = _make_ring(39)
	_kaelen_ring_outer = _make_ring(39)
	_rinne_ring = _make_ring(38)


func _make_ring(layer: int) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _ring_tex
	sp.material = _add
	sp.z_index = layer
	sp.visible = false
	add_child(sp)
	return sp


func _setup_particles() -> void:
	_p_kaelen_embers = _make_particles(28, 0.54, true, 39, Vector2(1.0, -0.35), 42.0, 190.0, 420.0, Vector2(0.0, 260.0), 0.72, 1.35, Color(1.0, 0.34, 0.18, 1.0), Color(1.0, 0.82, 0.36, 0.0), true)
	_p_kaelen_dust = _make_particles(10, 0.44, true, 35, Vector2(-0.85, -0.55), 32.0, 55.0, 130.0, Vector2(0.0, 60.0), 0.9, 1.75, Color(0.66, 0.70, 0.82, 0.38), Color(0.55, 0.60, 0.72, 0.0), false)
	_p_rinne_guard = _make_particles(22, 0.68, true, 39, Vector2(0.0, -1.0), 38.0, 75.0, 185.0, Vector2(0.0, -45.0), 0.55, 1.15, Color(1.0, 0.90, 0.52, 0.95), Color(0.58, 0.92, 1.0, 0.0), true)
	_p_rinne_guard.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_p_rinne_guard.emission_rect_extents = Vector2(72.0, 95.0)

	_p_rinne_calm = _make_particles(26, 0.95, true, 36, Vector2(0.85, -0.52), 28.0, 70.0, 175.0, Vector2(30.0, -35.0), 0.55, 1.25, Color(0.62, 0.96, 1.0, 0.92), Color(0.86, 0.98, 1.0, 0.0), true)
	_p_rinne_calm.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_p_rinne_calm.emission_rect_extents = Vector2(270.0, 88.0)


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
	p.explosiveness = 0.78 if one_shot else 0.15
	p.emitting = false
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
		p.material = _add
	add_child(p)
	_all_particles.append(p)
	return p


func _fire_particles(p: CPUParticles2D, pos: Vector2, tint: Color = Color.WHITE, amount_override: int = -1) -> void:
	if p == null:
		return
	var reduced := _is_reduced_motion()
	p.visible = true
	p.position = pos
	p.modulate = Color(tint.r, tint.g, tint.b, tint.a * (0.55 if reduced else 1.0))
	if amount_override > 0:
		p.amount = maxi(4, int(round(float(amount_override) * (0.5 if reduced else 1.0))))
	p.emitting = false
	p.restart()
	p.emitting = true


func _sprite(file: String, where: Vector2, layer: int, holder: Node) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load(ROOT + file)
	sp.position = where
	sp.z_index = layer
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	holder.add_child(sp)
	return sp


func _light(file: String, layer: int = 38) -> Sprite2D:
	var sp := _sprite(file, Vector2.ZERO, layer, self)
	sp.material = _add
	sp.visible = false
	return sp


func _ellipse(at: Vector2, radius: Vector2, tint: Color, layer: int, additive := false) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = _orb
	sp.scale = radius * 2.0 / _orb.get_size()
	sp.position = at
	sp.modulate = tint
	sp.z_index = layer
	if additive:
		sp.material = _add
	add_child(sp)
	return sp


func _backdrop() -> void:
	_sky = _sprite("env_sky_cathedral.webp", SKY, 0, self)
	_sky.scale = Vector2.ONE * 0.951
	_clouds = _sprite("env_clouds_tile.png", Vector2(960.0, 210.0), 1, self)
	_clouds.scale = Vector2(2.36, 1.1)
	_clouds.modulate.a = 0.45
	_lights = _sprite("env_emission_tint.png", SKY, 2, self)
	_lights.scale = _sky.scale * 2.0
	_lights.material = _add
	_sprite("env_battle_floor.webp", SKY, 3, self).scale = Vector2.ONE * 0.9375
	_fog = _sprite("env_fog_tile.png", Vector2(960.0, 555.0), 4, self)
	_fog.scale = Vector2(2.36, 0.59)
	_fog.modulate = Color(0.77, 0.87, 1.0, 0.33)
	_ruins = _sprite("env_fg_ruins.webp", SKY, 37, self)
	_ruins.scale = _sky.scale
	# Lajes em perspectiva. A bota de trás toca o piso acima da dianteira.
	var contacts := {
		"rinne": [[275, 739, 162, 28, 0.70], [222, 744, 45, 11, 0.96], [316, 730, 45, 10, 0.94]],
		"sera": [[506, 736, 141, 25, 0.81], [549, 737, 49, 11, 0.96], [467, 731, 60, 12, 0.89]],
		"kaelen": [[805, 750, 191, 31, 0.84], [760, 757, 48, 10, 0.93], [893, 736, 49, 10, 0.89]],
		"enemy": [[1606, 718, 445, 41, 0.84], [1253, 710, 69, 13, 0.79], [1351, 738, 85, 14, 0.88],
			[1533, 742, 80, 14, 0.90], [1816, 719, 91, 14, 0.88]]
	}
	for id in contacts:
		var group := Node2D.new()
		add_child(group)
		_shadows[id] = group
		for c in contacts[id]:
			var shadow := _ellipse(Vector2(c[0], c[1]), Vector2(c[2], c[3]), Color(0.01, 0.006, 0.025, c[4]), 5)
			shadow.reparent(group, false)
	_ellipse(Vector2(1425, 718), Vector2(261, 19), Color(0.86, 0.02, 0.05, 0.17), 6, true).reparent(_shadows.enemy, false)
	_ellipse(Vector2(455, 711), Vector2(128, 18), Color(0.55, 0.17, 0.97, 0.14), 6, true)


func _vec(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


func _assemble(id: String, pieces: Array, factor: float, tint: Color) -> void:
	# Os pivôs usam o espaço local do pai. O Z pertence somente à imagem.
	var holder := Node2D.new()
	holder.name = id
	holder.position = GROUND[id]
	holder.scale = Vector2.ONE * factor
	holder.modulate = tint
	add_child(holder)

	# motion_pivot ancora squash/stretch e inclinação exatamente nos pés do ator.
	var feet: Vector2 = FEET_LOCAL[id]
	var motion_pivot := Node2D.new()
	motion_pivot.name = "motion_pivot"
	motion_pivot.position = feet
	holder.add_child(motion_pivot)

	var rig := Node2D.new()
	rig.name = "rig"
	rig.position = -feet
	motion_pivot.add_child(rig)

	var bones := {}
	var rest_pos := {}
	for part in pieces:
		var joint := Node2D.new()
		joint.name = part.name
		var p := _vec(part.at)
		joint.position = p
		bones[part.name] = joint
		rest_pos[part.name] = p

	for part in pieces:
		var joint: Node2D = bones[part.name]
		var parent: Node2D = bones.get(part.parent, rig)
		parent.add_child(joint)
		var sp := _sprite(part.file, -_vec(part.anchor), Z_ACTOR + int(part.z), joint)
		sp.centered = false
		if part.name in ["bota_dir", "bota_esq"] or String(part.name).begins_with("leg_"):
			var reflection := Sprite2D.new()
			reflection.texture = sp.texture
			reflection.centered = false
			reflection.material = _refl
			reflection.z_index = 6
			reflection.texture_filter = sp.texture_filter
			add_child(reflection)
			_reflections.append({
				"owner": holder,
				"pivot": motion_pivot,
				"group": rig,
				"image": sp,
				"mirror": reflection,
				"is_pose": false,
				"ground_local_y": float(sp.texture.get_height() - 9),
				"floor_y": 0.0
			})

	var poses := {}
	if id != "enemy":
		for pose in POSE_KEYS:
			var sp := _sprite(id + "/" + pose + ".png", -feet, Z_ACTOR + 25, motion_pivot)
			sp.centered = false
			sp.modulate.a = 0.0
			sp.hide()
			poses[pose] = sp

			var pose_mirror := Sprite2D.new()
			pose_mirror.texture = sp.texture
			pose_mirror.centered = false
			pose_mirror.material = _pose_refl
			pose_mirror.z_index = 6
			pose_mirror.texture_filter = sp.texture_filter
			pose_mirror.hide()
			add_child(pose_mirror)
			_reflections.append({
				"owner": holder,
				"pivot": motion_pivot,
				"group": sp,
				"image": sp,
				"mirror": pose_mirror,
				"is_pose": true,
				"ground_local_y": POSE_GROUND_Y,
				"floor_y": 0.0
			})

	_actors[id] = {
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
		"active_vfx": []
	}


func _is_reduced_motion() -> bool:
	var gs := get_node_or_null("/root/GameState")
	if gs != null:
		return bool(gs.get("reduced_motion"))
	return false


func set_hit_stop(duration: float) -> void:
	if duration <= 0.0:
		_hit_stop_remaining = 0.0
		return
	_hit_stop_remaining = maxf(_hit_stop_remaining, duration)


func set_enemy_broken(is_broken: bool) -> void:
	if _predator_combat_rig != null:
		_predator_combat_rig.set_broken(is_broken)


func act(hero: String, action: String, meta: Dictionary = {}) -> void:
	if not _actors.has(hero):
		return
	var actor: Dictionary = _actors[hero]
	var prev_action: String = String(actor.action)
	if prev_action == "death" and action != "idle":
		return
	if action == "focus" and prev_action == "focus":
		actor.meta = meta.duplicate()
		return
	if action == "idle":
		if prev_action == "focus":
			# Smooth exponential decay back to idle without pop.
			actor.action = "idle"
			actor.meta = {}
			_update_stage(0.0)
			return
		# Hard clean reset (used on _retry() or exiting death/victory/active/broken state).
		actor.action = "idle"
		actor.time = 0.0
		actor.meta = {}
		actor.fx_flags = {}
		actor.focus_w = 0.0
		actor.follow_through = 0.0
		actor.follow_time = 0.0
		actor.dissolve = 0.0
		if hero == "enemy":
			if prev_action == "death":
				_hit_stop_remaining = 0.0
			set_enemy_broken(false)
		_clear_actor_vfx(hero)
		_update_stage(0.0)
		return

	actor.action = action
	actor.time = 0.0
	actor.meta = meta.duplicate()
	actor.fx_flags = {}
	if action != "focus":
		actor.focus_w = 0.0
	_update_stage(0.0)


func _clear_actor_vfx(hero: String) -> void:
	match hero:
		"kaelen":
			if _kaelen_strike_rig != null:
				_kaelen_strike_rig.reset(_actors["kaelen"])
			_arc.visible = false
			_exec_slash_a.visible = false
			_exec_slash_b.visible = false
			_embers.visible = false
			_kaelen_focus_glow.visible = false
			_kaelen_ring.visible = false
			_kaelen_ring_outer.visible = false
			_p_kaelen_embers.emitting = false
			_p_kaelen_embers.visible = false
			_p_kaelen_dust.emitting = false
			_p_kaelen_dust.visible = false
		"rinne":
			if _rinne_combat_rig != null:
				_rinne_combat_rig.reset(_actors["rinne"])
			_shield.visible = false
			_beacon_beam.visible = false
			_rune.visible = false
			_rinne_focus_glow.visible = false
			_calm_wave.visible = false
			_rinne_ring.visible = false
			_p_rinne_guard.emitting = false
			_p_rinne_guard.visible = false
			_p_rinne_calm.emitting = false
			_p_rinne_calm.visible = false
		"enemy":
			if _predator_combat_rig != null:
				_predator_combat_rig.reset(_actors["enemy"])
			_halo.visible = false


func get_caster_anchor(hero: String) -> Vector2:
	if hero == "sera":
		return Vector2(564.0, 515.0)
	if not _actors.has(hero):
		return SKY
	var actor: Dictionary = _actors[hero]
	var j: Dictionary = actor.bones
	var holder: Node2D = actor.root
	match hero:
		"kaelen":
			if j.has("empunhadura") and is_inside_tree():
				var p := to_local((j["empunhadura"] as Node2D).global_position)
				return p + Vector2(36.0, -42.0)
			return holder.position + Vector2(150.0, 225.0)
		"rinne":
			if j.has("escudo") and is_inside_tree():
				var p := to_local((j["escudo"] as Node2D).global_position)
				return p + Vector2(44.0, -30.0)
			return holder.position + Vector2(155.0, 220.0)
		"enemy":
			if j.has("eye_spiral") and is_inside_tree():
				return to_local((j["eye_spiral"] as Node2D).global_position)
			return holder.position + Vector2(176.0, 219.0)
	return SKY


func get_debug_state() -> Dictionary:
	var combined_vfx: Array[String] = []
	var r_tel: Dictionary = _rinne_combat_rig.get_debug_state() if _rinne_combat_rig != null else {}
	var p_tel: Dictionary = _predator_combat_rig.get_debug_state() if _predator_combat_rig != null else {}
	var state := {
		"hit_stop": _hit_stop_remaining,
		"clock": _clock,
		"reduced_motion": _is_reduced_motion(),
		"reflections_count": _reflections.size(),
		"enemy_broken": bool(p_tel.get("broken", false))
	}

	if _actors.has("kaelen"):
		var k: Dictionary = _actors["kaelen"]
		var kb: Dictionary = k.bones
		var kvfx: Array = k.active_vfx
		for name in kvfx:
			combined_vfx.append(String(name))
		var k_tel: Dictionary = _kaelen_strike_rig.get_debug_state() if _kaelen_strike_rig != null else {}
		state["kaelen"] = {
			"action": k.action,
			"time": k.time,
			"phase": k.phase,
			"mode": String(k_tel.get("mode", "idle")),
			"pose_key": k.pose_key,
			"rig_alpha": k.rig_alpha,
			"pose_alphas": k.pose_alphas.duplicate(),
			"offset_x": (k.root as Node2D).position.x - GROUND["kaelen"].x,
			"focus_weight": k.focus_w,
			"uses_28bone_strike": bool(k_tel.get("uses_28bone_strike", true)),
			"hip_pos": k_tel.get("hip_pos", (kb.quadril as Node2D).position),
			"sword_tip": k_tel.get("sword_tip", Vector2.ZERO),
			"trail_points": int(k_tel.get("trail_points", 0)),
			"blade_glow_visible": bool(k_tel.get("blade_glow_visible", false)),
			"joint_travel": k_tel.get("joint_travel", {}),
			"bones": {
				"coxa_dir": (kb.coxa_dir as Node2D).rotation_degrees,
				"perna_dir": (kb.perna_dir as Node2D).rotation_degrees,
				"bota_dir": (kb.bota_dir as Node2D).rotation_degrees,
				"coxa_esq": (kb.coxa_esq as Node2D).rotation_degrees,
				"perna_esq": (kb.perna_esq as Node2D).rotation_degrees,
				"bota_esq": (kb.bota_esq as Node2D).rotation_degrees,
				"espada": (kb.espada as Node2D).rotation_degrees,
				"empunhadura": (kb.empunhadura as Node2D).rotation_degrees,
				"mao_dir": (kb.mao_dir as Node2D).rotation_degrees,
				"braco_dir": (kb.braco_dir as Node2D).rotation_degrees,
				"antebraco_dir": (kb.antebraco_dir as Node2D).rotation_degrees,
				"ombro_dir": (kb.ombro_dir as Node2D).rotation_degrees,
				"capa_tras": (kb.capa_tras as Node2D).rotation_degrees,
				"faixa_carmesim": (kb.faixa_carmesim as Node2D).rotation_degrees,
				"tronco": (kb.tronco as Node2D).rotation_degrees,
				"cabeca": (kb.cabeca as Node2D).rotation_degrees
			},
			"active_vfx": kvfx.duplicate()
		}

	if _actors.has("rinne"):
		var r: Dictionary = _actors["rinne"]
		var rb: Dictionary = r.bones
		var rvfx: Array = r.active_vfx
		for name in rvfx:
			combined_vfx.append(String(name))
		state["rinne"] = {
			"action": r.action,
			"time": r.time,
			"phase": r.phase,
			"pose_key": r.pose_key,
			"rig_alpha": r.rig_alpha,
			"pose_alphas": r.pose_alphas.duplicate(),
			"offset_x": (r.root as Node2D).position.x - GROUND["rinne"].x,
			"focus_weight": r.focus_w,
			"uses_28bone_guard": bool(r_tel.get("uses_28bone_guard", true)),
			"shield_cumulative_deg": float(r_tel.get("shield_cumulative_deg", 0.0)),
			"parry_ring_visible": bool(r_tel.get("parry_ring_visible", false)),
			"crest_glow_visible": bool(r_tel.get("crest_glow_visible", false)),
			"joint_travel": r_tel.get("joint_travel", {}),
			"bones": {
				"coxa_dir": (rb.coxa_dir as Node2D).rotation_degrees,
				"perna_dir": (rb.perna_dir as Node2D).rotation_degrees,
				"bota_dir": (rb.bota_dir as Node2D).rotation_degrees,
				"coxa_esq": (rb.coxa_esq as Node2D).rotation_degrees,
				"perna_esq": (rb.perna_esq as Node2D).rotation_degrees,
				"bota_esq": (rb.bota_esq as Node2D).rotation_degrees,
				"ombro_dir": (rb.ombro_dir as Node2D).rotation_degrees,
				"ombro_esq": (rb.ombro_esq as Node2D).rotation_degrees,
				"mao_escudo_dir": (rb.mao_escudo_dir as Node2D).rotation_degrees,
				"escudo": (rb.escudo as Node2D).rotation_degrees,
				"espada": (rb.espada as Node2D).rotation_degrees,
				"capa_tras": (rb.capa_tras as Node2D).rotation_degrees,
				"capa_frente": (rb.capa_frente as Node2D).rotation_degrees,
				"fitas_cabelo": (rb.fitas_cabelo as Node2D).rotation_degrees,
				"braco_dir": (rb.braco_dir as Node2D).rotation_degrees,
				"braco_esq": (rb.braco_esq as Node2D).rotation_degrees,
				"antebraco_dir": (rb.antebraco_dir as Node2D).rotation_degrees,
				"antebraco_esq": (rb.antebraco_esq as Node2D).rotation_degrees,
				"tronco": (rb.tronco as Node2D).rotation_degrees,
				"cabeca": (rb.cabeca as Node2D).rotation_degrees
			},
			"active_vfx": rvfx.duplicate()
		}

	if _actors.has("enemy"):
		var e: Dictionary = _actors["enemy"]
		var eb: Dictionary = e.bones
		var evfx: Array = e.active_vfx
		for name in evfx:
			combined_vfx.append(String(name))
		var e_bones := {
			"body": (eb.body as Node2D).rotation_degrees,
			"head": (eb.head as Node2D).rotation_degrees,
			"jaw": (eb.jaw as Node2D).rotation_degrees,
			"spines": (eb.spines as Node2D).rotation_degrees,
			"tail": (eb.tail as Node2D).rotation_degrees,
			"eye_spiral": (eb.eye_spiral as Node2D).rotation_degrees
		}
		for leg_name in PREDATOR_LEGS:
			if eb.has(leg_name):
				e_bones[leg_name] = (eb[leg_name] as Node2D).rotation_degrees
		state["enemy"] = {
			"action": e.action,
			"time": e.time,
			"phase": e.phase,
			"dissolve": e.dissolve,
			"broken": bool(p_tel.get("broken", false)),
			"broken_blend": float(p_tel.get("broken_blend", 0.0)),
			"jaw_deg": float(p_tel.get("jaw_deg", e_bones["jaw"])),
			"claw_vfx_active": bool(p_tel.get("claw_vfx_active", false)),
			"hit_source": String(p_tel.get("hit_source", "")),
			"hit_broke": bool(p_tel.get("hit_broke", false)),
			"body_off_y": float(p_tel.get("body_off_y", 0.0)),
			"offset_x": (e.root as Node2D).position.x - GROUND["enemy"].x,
			"tint": (e.root as Node2D).modulate,
			"bones": e_bones,
			"active_vfx": evfx.duplicate()
		}
		state["predator"] = p_tel.duplicate(true)

	var emitting_count := 0
	for p in _all_particles:
		if is_instance_valid(p) and p.emitting:
			emitting_count += 1
	emitting_count += int(r_tel.get("active_particles", 0))
	emitting_count += int(p_tel.get("active_particles", 0))
	state["active_vfx"] = combined_vfx
	state["active_particles"] = emitting_count
	return state


func _process(delta: float) -> void:
	_update_stage(delta)


func _action_duration(id: String, action: String) -> float:
	if action in ["idle", "focus", "victory", "death"]:
		return -1.0
	if id == "enemy":
		match action:
			"attack":
				return 1.05
			"hit":
				return 0.54
			"hit_heavy":
				return 0.70
		return 1.05
	if id == "rinne":
		match action:
			"guard", "calm":
				return 0.95
			"block_impact":
				return 0.78
			"hit":
				return 0.58
		return 0.95
	match action:
		"attack", "execute":
			return 1.04
		"hit":
			return 0.58
	return 1.04


func _update_stage(delta: float) -> void:
	var reduced := _is_reduced_motion()
	var motion_scale := 0.35 if reduced else 1.0

	# Sync wet-stone reflection ripple uniforms to reduced_motion cleanly.
	_refl.set_shader_parameter("ripple_speed", 0.0 if reduced else 1.35)
	_refl.set_shader_parameter("ripple_amp", 0.0035 if reduced else 0.0085)
	_pose_refl.set_shader_parameter("ripple_speed", 0.0 if reduced else 1.20)
	_pose_refl.set_shader_parameter("ripple_amp", 0.0030 if reduced else 0.0070)

	# Localized actor-clock hit-stop (NEVER touches Engine.time_scale).
	var actor_delta := delta
	if _hit_stop_remaining > 0.0 and delta > 0.0:
		_hit_stop_remaining = maxf(0.0, _hit_stop_remaining - delta)
		actor_delta = 0.0

	_clock += actor_delta

	var drift := Vector2(sin(0.23 * _clock), sin(0.37 * _clock)) * motion_scale
	_sky.position = SKY + drift * Vector2(3.8, 1.5)
	_lights.position = _sky.position
	_lights.modulate.a = 0.27 + (0.06 * sin(_clock * 4.4) + 0.04 * sin(_clock * 8.3)) * motion_scale
	_ruins.position = SKY - drift * Vector2(6.0, 1.4)
	_clouds.position.x = 960.0 + 128.0 * sin(_clock * 0.058)
	_fog.position.x = 960.0 - 197.0 * sin(_clock * 0.091)

	for id in _actors:
		var actor: Dictionary = _actors[id]
		actor.time += actor_delta

		var target_focus := 1.0 if actor.action == "focus" else 0.0
		if delta > 0.0:
			actor.focus_w = lerpf(actor.focus_w, target_focus, 1.0 - exp(-11.0 * delta))
		elif target_focus > 0.5 and actor.focus_w < 0.05:
			actor.focus_w = 0.15

		if actor.follow_through > 0.001:
			actor.follow_time += actor_delta
			actor.follow_through = exp(-5.2 * actor.follow_time)
			if actor.follow_through < 0.004:
				actor.follow_through = 0.0

		var dur := _action_duration(id, String(actor.action))
		if dur > 0.0 and actor.time >= dur:
			var finished_action := String(actor.action)
			actor.action = "idle"
			actor.time = 0.0
			actor.meta = {}
			actor.fx_flags = {}
			if finished_action in ["attack", "execute", "guard", "block_impact", "calm", "hit"]:
				actor.follow_through = 1.0 if finished_action in ["attack", "execute"] else 0.80
				actor.follow_time = 0.0

		if id == "enemy":
			_predator(actor, reduced, actor_delta)
		elif id == "kaelen":
			_kaelen(actor, reduced, actor_delta)
		else:
			_rinne(actor, reduced, actor_delta)

		var holder: Node2D = actor.root
		_shadows[id].position.x = holder.position.x - GROUND[id].x
		_shadows[id].modulate.a = holder.modulate.a

	_sync_reflections()


func _sync_reflections() -> void:
	for item in _reflections:
		var src: Sprite2D = item.image
		var mirror: Sprite2D = item.mirror
		var owner: Node2D = item.owner
		var group: CanvasItem = item.group
		var alpha: float = owner.modulate.a * group.modulate.a
		var show_mirror: bool = src.is_visible_in_tree() and alpha > 0.015
		mirror.visible = show_mirror
		if not show_mirror:
			continue

		var tex_size: Vector2 = src.texture.get_size()
		var ground_local_y: float = float(item.ground_local_y)
		var bc_local := Vector2(tex_size.x * 0.5, ground_local_y)
		var src_bc := to_local(src.to_global(bc_local))

		if not _reflections_initialized:
			item.floor_y = src_bc.y

		var pivot: Node2D = item.pivot
		var sc: Vector2 = owner.scale * pivot.scale
		var src_rot: float = src.global_rotation - global_rotation

		var floor_y: float = float(item.floor_y)
		var lift := maxf(0.0, floor_y - src_bc.y)
		var lift_fade := clampf(1.0 - lift / 145.0, 0.14, 1.0)
		var mirror_bc := Vector2(src_bc.x, src_bc.y + lift * 1.18)

		mirror.modulate = Color(1.0, 1.0, 1.0, alpha * lift_fade)
		mirror.scale = Vector2(sc.x, -0.59 * sc.y)
		mirror.rotation = -src_rot
		var offset_vec := Vector2(bc_local.x * mirror.scale.x, bc_local.y * mirror.scale.y).rotated(mirror.rotation)
		mirror.position = mirror_bc - offset_vec

	if not _reflections_initialized:
		_reflections_initialized = true


func _pulse(t: float, a: float, b: float, c: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(b, c, t))


func _ease_out_cubic(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	var inv := 1.0 - c
	return 1.0 - inv * inv * inv


func _ease_in_out_cubic(u: float) -> float:
	var c := clampf(u, 0.0, 1.0)
	return 4.0 * c * c * c if c < 0.5 else 1.0 - pow(-2.0 * c + 2.0, 3.0) * 0.5


func _meta_tint(meta: Dictionary, fallback: Color) -> Color:
	var v: Variant = meta.get("tint", fallback)
	if v is Color:
		return v
	return fallback


func _apply_pose_weights(actor: Dictionary, rig_w: float, pose_weights: Dictionary) -> void:
	var rig: Node2D = actor.rig
	var rw := clampf(rig_w, 0.0, 1.0)
	rig.visible = rw > 0.005
	rig.modulate.a = rw
	actor.rig_alpha = rw

	var dominant_key := "rig"
	var dominant_w := rw
	var alphas := {}
	for key in actor.poses:
		var sp: Sprite2D = actor.poses[key]
		var w := clampf(float(pose_weights.get(key, 0.0)), 0.0, 1.0)
		sp.visible = w > 0.005
		sp.modulate.a = w
		if w > 0.005:
			alphas[key] = w
		if w > dominant_w:
			dominant_w = w
			dominant_key = String(key)
	actor.pose_key = dominant_key
	actor.pose_alphas = alphas


func _crossfade_pair(u: float) -> Vector2:
	# Perceptual crossfade: avoids hollow semi-transparent dip at 50% blend.
	var c := clampf(u, 0.0, 1.0)
	var a_in := smoothstep(0.0, 1.0, c)
	var a_out := 1.0 - a_in * a_in
	return Vector2(a_out, a_in)


# ==============================================================================
# PRIORITY #1 — KAELEN (28-Bone Rig + Continuous 4-Phase Attack & Execution)
# ==============================================================================
func _kaelen(actor: Dictionary, reduced: bool, actor_dt: float = 0.0) -> void:
	var j: Dictionary = actor.bones
	var rest: Dictionary = actor.rest_pos
	var holder: Node2D = actor.root
	var pivot: Node2D = actor.pivot
	var t: float = actor.time
	var act_name: String = String(actor.action)
	var base_tint: Color = actor.base_tint
	var motion_s := 0.38 if reduced else 1.0
	var vfx_list: Array[String] = []

	var w := _clock * 1.95 + 1.48
	var breath := sin(w)
	var gust_a := sin(w - 0.72)
	var gust_b := sin(w * 2.35 - 1.15)
	var focus_w: float = actor.focus_w
	var ft: float = actor.follow_through * cos(actor.follow_time * 13.5)

	# 1. Enriched 28-bone living idle (strictly within safe ±8-10° bone tolerances)
	var hip_shift_x := 3.2 * sin(w * 0.5) * motion_s
	var hip_shift_y := (2.0 * (1.0 - breath) + 7.5 * focus_w) * motion_s
	j.quadril.position = rest["quadril"] + Vector2(hip_shift_x, hip_shift_y)
	j.coxa_dir.rotation_degrees = (0.75 * sin(w * 0.5) - 1.2 * focus_w) * motion_s
	j.perna_dir.rotation_degrees = (-1.15 * sin(w * 0.5) + 1.9 * focus_w) * motion_s
	j.bota_dir.rotation_degrees = (0.40 * sin(w * 0.5) - 0.7 * focus_w) * motion_s
	j.coxa_esq.rotation_degrees = (-0.75 * sin(w * 0.5) + 1.1 * focus_w) * motion_s
	j.perna_esq.rotation_degrees = (1.15 * sin(w * 0.5) - 1.7 * focus_w) * motion_s
	j.bota_esq.rotation_degrees = (-0.40 * sin(w * 0.5) + 0.6 * focus_w) * motion_s

	j.tronco.rotation_degrees = (-1.25 * breath + 3.1 * focus_w - 2.4 * ft) * motion_s
	j.tronco.scale = Vector2(1.0 + 0.005 * breath * motion_s, 1.0 + 0.011 * breath * motion_s)
	j.pescoco.rotation_degrees = (0.65 * sin(w - 0.35) - 0.8 * focus_w) * motion_s
	j.cabeca.rotation_degrees = (1.15 * sin(w - 0.62) - 1.8 * focus_w + 1.2 * ft) * motion_s

	# Sword arm & wrist pendulum (negative = raises blade forward/up, positive = draws back)
	j.ombro_dir.rotation_degrees = (1.1 * sin(w - 0.25) - 2.6 * focus_w + 2.2 * ft) * motion_s
	j.braco_dir.rotation_degrees = (1.85 * sin(w + 0.18) - 4.2 * focus_w + 3.8 * ft) * motion_s
	j.antebraco_dir.rotation_degrees = (2.15 * sin(w + 0.72) - 4.8 * focus_w + 4.4 * ft) * motion_s
	j.mao_dir.rotation_degrees = (1.40 * sin(w + 1.15) - 2.4 * focus_w + 2.5 * ft) * motion_s
	j.espada.rotation_degrees = (1.75 * sin(w + 1.48) - 3.6 * focus_w + 4.2 * ft) * motion_s

	# Far-side counter-balance arm
	j.ombro_esq.rotation_degrees = (-0.95 * sin(w - 0.20) + 1.8 * focus_w) * motion_s
	j.braco_esq.rotation_degrees = (-1.35 * sin(w - 0.45) + 2.6 * focus_w) * motion_s
	j.antebraco_esq.rotation_degrees = (-1.75 * sin(w - 0.85) + 3.2 * focus_w) * motion_s
	j.mao_esq.rotation_degrees = (-1.10 * sin(w - 1.15)) * motion_s

	# Secondary nocturnal wind on cape, crimson scarf, coat tails, and hair
	j.capa_tras.rotation_degrees = (3.8 * gust_a + 1.35 * gust_b + 2.4 * focus_w + 6.5 * ft) * motion_s
	j.capa_frente.rotation_degrees = (1.7 * sin(w - 0.35) + 0.55 * gust_b + 1.8 * ft) * motion_s
	j.pontas_tecido.rotation_degrees = (4.4 * sin(w + 0.65) + 1.65 * sin(w * 2.3 + 1.1) + 5.2 * ft) * motion_s
	j.faixa_carmesim.rotation_degrees = (5.0 * sin(w - 0.85) + 1.95 * sin(w * 2.4 - 1.4) + 3.2 * focus_w + 7.2 * ft) * motion_s
	j.cabelo_traseiro.rotation_degrees = (1.5 * sin(w - 0.55) + 1.8 * ft) * motion_s
	j.pontas_cabelo.rotation_degrees = (3.5 * sin(w - 1.05) + 1.25 * gust_b + 3.6 * ft) * motion_s
	j.franja.rotation_degrees = (1.7 * sin(w - 0.42) + 0.65 * gust_b) * motion_s

	var offset := Vector2.ZERO
	var p_scale := Vector2.ONE
	var p_rot := 0.0
	var tint := base_tint
	var alpha := 1.0
	var rig_w := 1.0
	var pose_w := {}
	actor.phase = "focus" if act_name == "focus" else "idle"

	# Hide Kaelen combat VFX by default; enabled cleanly per phase below.
	_arc.visible = false
	_exec_slash_a.visible = false
	_exec_slash_b.visible = false
	_embers.visible = false
	_kaelen_ring.visible = false
	_kaelen_ring_outer.visible = false

	# Focus subtle crimson spark along sword hilt
	if focus_w > 0.02 and (act_name == "focus" or act_name == "idle"):
		_kaelen_focus_glow.visible = true
		var hilt_pt := get_caster_anchor("kaelen")
		_kaelen_focus_glow.position = hilt_pt
		var pulse_f := 0.86 + 0.14 * sin(_clock * 5.2) * motion_s
		_kaelen_focus_glow.scale = Vector2(0.72, 0.58) * (0.85 + 0.25 * focus_w) * pulse_f
		_kaelen_focus_glow.modulate = Color(1.0, 0.20, 0.16, 0.34 * focus_w * pulse_f)
		vfx_list.append("kaelen_focus_glow")
	else:
		_kaelen_focus_glow.visible = false

	if (act_name == "attack" or act_name == "execute") and _kaelen_strike_rig != null:
		# PHASE 5.94D.4 PATH B — Unlocked 28-Bone "Golpe de Ferro" AND Hybrid "Lâmina da Execução"
		var is_exec := (act_name == "execute")
		var strike: Dictionary = _kaelen_strike_rig.update_attack(actor, t, actor_dt, motion_s, reduced, act_name)
		offset = strike.offset
		actor.phase = String(strike.phase)
		rig_w = float(strike.get("rig_alpha", 1.0))
		pose_w = strike.get("pose_weights", {})
		p_scale = strike.get("pivot_scale", Vector2.ONE)
		p_rot = float(strike.get("pivot_rot", 0.0))

		for fx_name in strike.get("active_vfx", []):
			vfx_list.append(String(fx_name))

		var tint_mix := float(strike.get("tint_mix", 0.0))
		if is_exec and tint_mix > 0.005:
			tint = base_tint.lerp(Color(1.16, 0.96, 0.90), 0.32 * tint_mix)

		# Grounded boot-contact dust puffs directly at live rear/front boot soles
		var rear_boot: Vector2 = strike.rear_boot_stage
		var front_boot: Vector2 = strike.front_boot_stage
		if t >= 0.225 and not actor.fx_flags.has("launch_dust"):
			actor.fx_flags["launch_dust"] = true
			_fire_particles(_p_kaelen_dust, Vector2(rear_boot.x, 752.0), Color(0.76, 0.78, 0.88), 10)
		if t >= 0.405 and not actor.fx_flags.has("plant_dust"):
			actor.fx_flags["plant_dust"] = true
			_fire_particles(_p_kaelen_dust, Vector2(front_boot.x, 738.0), Color(0.80, 0.82, 0.92), 11)
		if t >= 0.715 and not actor.fx_flags.has("brake_dust"):
			actor.fx_flags["brake_dust"] = true
			_fire_particles(_p_kaelen_dust, Vector2(front_boot.x, 740.0), Color(0.74, 0.76, 0.86), 8)
		if t >= 0.94 and not actor.fx_flags.has("settle_dust"):
			actor.fx_flags["settle_dust"] = true
			_fire_particles(_p_kaelen_dust, Vector2(front_boot.x, 740.0), Color(0.70, 0.74, 0.84), 6)

		if not is_exec:
			# Live blade tip coordinates for harmonized crimson impact VFX
			var live_tip: Vector2 = strike.blade_tip_stage
			var impact_pt := Vector2(clampf(live_tip.x + 38.0, 1335.0, 1425.0), clampf(live_tip.y - 22.0, 445.0, 520.0))
			if t < 0.44 or t > 0.56:
				impact_pt = Vector2(1378.0, 486.0)

			var slash := _pulse(t, 0.36, 0.48, 0.62)
			if slash > 0.005:
				_arc.visible = true
				var sweep := smoothstep(0.36, 0.56, t)
				_arc.position = Vector2(lerpf(1170.0, 1368.0, sweep), lerpf(446.0, 504.0, sweep))
				_arc.rotation = lerpf(-0.92, 0.42, sweep)
				var arc_s := 0.92 * (0.86 + 0.18 * slash)
				_arc.scale = Vector2.ONE * arc_s
				_arc.modulate = Color(1.0, 0.78, 0.78, slash * (0.42 if reduced else 0.56))
				vfx_list.append("kaelen_arco_carmesim")

			var sparks := _pulse(t, 0.44, 0.50, 0.82)
			if sparks > 0.005:
				_embers.visible = true
				_embers.position = impact_pt
				_embers.modulate = Color(1.0, 0.96, 0.92, sparks)
				_embers.scale = Vector2.ONE * (0.34 + 0.72 * smoothstep(0.44, 0.80, t))
				vfx_list.append("kaelen_brasas_impacto")

			if t >= 0.46 and not actor.fx_flags.has("impact_embers"):
				actor.fx_flags["impact_embers"] = true
				_fire_particles(_p_kaelen_embers, impact_pt, Color(1.0, 0.30, 0.22), 18)

			var ring_u := clampf((t - 0.45) / 0.30, 0.0, 1.0)
			if t >= 0.45 and ring_u < 1.0:
				var ring_a := (1.0 - ring_u) * 0.56 * (0.6 if reduced else 1.0)
				_kaelen_ring.visible = true
				_kaelen_ring.position = impact_pt
				var r_size := lerpf(42.0, 215.0, _ease_out_cubic(ring_u))
				_kaelen_ring.scale = Vector2.ONE * (r_size / 256.0)
				_kaelen_ring.modulate = Color(1.0, 0.34, 0.30, ring_a)
				vfx_list.append("kaelen_shockwave")
		else:
			# Execution molten charge glow during anticipation
			if t < 0.44:
				var charge := _pulse(t, 0.02, 0.28, 0.44)
				_kaelen_focus_glow.visible = charge > 0.01
				_kaelen_focus_glow.position = GROUND["kaelen"] + Vector2(180.0 + offset.x, 225.0)
				_kaelen_focus_glow.scale = Vector2(1.45, 1.35) * (0.75 + 0.55 * charge)
				_kaelen_focus_glow.modulate = Color(1.0, 0.36, 0.14, 0.55 * charge * (0.6 if reduced else 1.0))
				vfx_list.append("kaelen_exec_charge")

			# Molten slash arc & impact embers
			var slash := _pulse(t, 0.32, 0.48, 0.67)
			if slash > 0.005:
				_arc.visible = true
				var sweep := smoothstep(0.31, 0.55, t)
				_arc.position = Vector2(920.0 + 450.0 * sweep, 484.0)
				_arc.rotation = lerpf(-1.18, 0.45, sweep)
				var arc_s := 1.22 * (0.88 + 0.22 * slash)
				_arc.scale = Vector2.ONE * arc_s
				_arc.modulate = Color(1.0, 0.58, 0.48, slash)
				vfx_list.append("kaelen_arco_carmesim")

			var sparks := _pulse(t, 0.44, 0.51, 0.84)
			if sparks > 0.005:
				_embers.visible = true
				_embers.position = Vector2(1376.0, 486.0)
				_embers.modulate = Color(1.0, 0.88, 0.72, sparks)
				_embers.scale = Vector2.ONE * (0.42 + 0.96 * smoothstep(0.44, 0.82, t))
				vfx_list.append("kaelen_brasas_impacto")

			if t >= 0.46 and not actor.fx_flags.has("impact_embers"):
				actor.fx_flags["impact_embers"] = true
				_fire_particles(_p_kaelen_embers, Vector2(1365.0, 490.0), Color(1.0, 0.62, 0.24), 30)

			var ring_u := clampf((t - 0.45) / 0.30, 0.0, 1.0)
			if t >= 0.45 and ring_u < 1.0:
				var ring_a := (1.0 - ring_u) * 0.78 * (0.6 if reduced else 1.0)
				_kaelen_ring.visible = true
				_kaelen_ring.position = Vector2(1368.0, 488.0)
				var r_size := lerpf(42.0, 290.0, _ease_out_cubic(ring_u))
				_kaelen_ring.scale = Vector2.ONE * (r_size / 256.0)
				_kaelen_ring.modulate = Color(1.0, 0.84, 0.54, ring_a)
				vfx_list.append("kaelen_shockwave")

			# Execution exclusive: dual layered molten slash + outer shockwave
			var cut_a := _pulse(t, 0.39, 0.49, 0.79)
			if cut_a > 0.005:
				_exec_slash_a.visible = true
				var prog_a := smoothstep(0.39, 0.56, t)
				_exec_slash_a.position = Vector2(1335.0 + 48.0 * prog_a, 492.0 - 24.0 * prog_a)
				_exec_slash_a.rotation = lerpf(-0.18, 0.10, prog_a)
				_exec_slash_a.scale = Vector2(lerpf(0.45, 1.38, prog_a), lerpf(1.48, 1.18, prog_a))
				_exec_slash_a.modulate = Color(1.0, 0.86, 0.62, cut_a * (0.78 if reduced else 1.0))
				vfx_list.append("kaelen_corte_execucao_primary")

			var cut_b := _pulse(t, 0.44, 0.54, 0.84)
			if cut_b > 0.005:
				_exec_slash_b.visible = true
				var prog_b := smoothstep(0.44, 0.64, t)
				_exec_slash_b.position = Vector2(1370.0 + 26.0 * prog_b, 476.0 + 18.0 * prog_b)
				_exec_slash_b.rotation = lerpf(-0.68, -0.46, prog_b)
				_exec_slash_b.scale = Vector2(lerpf(0.40, 1.24, prog_b), lerpf(1.30, 1.05, prog_b))
				_exec_slash_b.modulate = Color(1.0, 0.36, 0.18, cut_b * (0.72 if reduced else 0.92))
				vfx_list.append("kaelen_corte_execucao_echo")

			var outer_u := clampf((t - 0.48) / 0.36, 0.0, 1.0)
			if t >= 0.48 and outer_u < 1.0:
				_kaelen_ring_outer.visible = true
				_kaelen_ring_outer.position = Vector2(1374.0, 488.0)
				var or_size := lerpf(70.0, 420.0, _ease_out_cubic(outer_u))
				_kaelen_ring_outer.scale = Vector2(or_size / 256.0, (or_size * 0.82) / 256.0)
				_kaelen_ring_outer.modulate = Color(1.0, 0.24, 0.12, (1.0 - outer_u) * 0.68 * (0.55 if reduced else 1.0))
				vfx_list.append("kaelen_exec_shockwave_outer")

	elif act_name == "hit":
		if _kaelen_strike_rig != null:
			_kaelen_strike_rig.restore_non_attack_state()
			_kaelen_strike_rig.sync_idle_scarf()
		actor.phase = "hit"
		# Solid 07_dano impact pose immediately at t=0 (zero double-exposure ghosting during hit-stop!)
		var hit_env := (0.72 + 0.28 * smoothstep(0.0, 0.04, t)) * (1.0 - smoothstep(0.08, 0.54, t))
		offset.x = -22.0 * hit_env
		p_rot = -3.4 * hit_env * motion_s
		p_scale = Vector2(1.0 - 0.03 * hit_env * motion_s, 1.0 + 0.025 * hit_env * motion_s)
		j.tronco.rotation_degrees -= 6.0 * hit_env
		j.cabeca.rotation_degrees -= 4.5 * hit_env
		var flash := (0.75 * (1.0 - smoothstep(0.0, 0.16, t))) * (0.35 if reduced else 1.0)
		tint = base_tint.lerp(Color(1.42, 0.72, 0.70), flash)
		if t < 0.36:
			rig_w = 0.0
			pose_w["07_dano"] = 1.0
		elif t < 0.43:
			var cf := _crossfade_pair((t - 0.36) / 0.07)
			rig_w = cf.y
			pose_w["07_dano"] = cf.x
		else:
			rig_w = 1.0

	elif act_name == "victory":
		if _kaelen_strike_rig != null:
			_kaelen_strike_rig.restore_non_attack_state()
			_kaelen_strike_rig.sync_idle_scarf()
		actor.phase = "victory"
		var vic_breath := sin(_clock * 2.1 + 0.5) * motion_s
		p_scale = Vector2(1.0 + 0.006 * vic_breath, 1.0 + 0.014 * vic_breath)
		var blade_raise := smoothstep(0.0, 0.16, t)
		j.braco_dir.rotation_degrees -= 7.5 * blade_raise
		j.espada.rotation_degrees -= 6.5 * blade_raise
		if t < 0.18:
			var cf := _crossfade_pair(t / 0.18)
			rig_w = cf.x
			pose_w["08_vitoria"] = cf.y
		else:
			rig_w = 0.0
			pose_w["08_vitoria"] = 1.0
		tint = base_tint.lerp(Color(1.04, 1.01, 0.96), 0.25)

	elif act_name == "death":
		if _kaelen_strike_rig != null:
			_kaelen_strike_rig.restore_non_attack_state()
			_kaelen_strike_rig.sync_idle_scarf()
		actor.phase = "death"
		var dead := smoothstep(0.0, 0.65, t)
		offset.y = 18.0 * dead
		offset.x = -18.0 * dead
		p_rot = -6.0 * dead * motion_s
		j.tronco.rotation_degrees -= 8.0 * dead
		j.cabeca.rotation_degrees -= 6.0 * dead
		alpha = 1.0 - dead
		rig_w = 0.0 if t > 0.08 else 1.0 - smoothstep(0.0, 0.08, t)
		pose_w["07_dano"] = smoothstep(0.0, 0.08, t)

	else:
		if _kaelen_strike_rig != null:
			_kaelen_strike_rig.restore_non_attack_state()
			_kaelen_strike_rig.sync_idle_scarf()

	holder.position = GROUND["kaelen"] + offset
	holder.modulate = Color(tint.r, tint.g, tint.b, alpha)
	pivot.scale = p_scale
	pivot.rotation_degrees = p_rot
	_apply_pose_weights(actor, rig_w, pose_w)
	if _kaelen_strike_rig != null and act_name != "attack" and act_name != "execute":
		_kaelen_strike_rig.sync_idle_scarf()
		_kaelen_strike_rig.update_sword_anchors()
	actor.active_vfx = vfx_list


# ==============================================================================
# PRIORITY #2 — RINNE (28-Bone Grounded Defense, Impact Resistance & Calm Poise)
# ==============================================================================
func _rinne(actor: Dictionary, reduced: bool, actor_dt: float = 0.0) -> void:
	var j: Dictionary = actor.bones
	var rest: Dictionary = actor.rest_pos
	var holder: Node2D = actor.root
	var pivot: Node2D = actor.pivot
	var t: float = actor.time
	var act_name: String = String(actor.action)
	var base_tint: Color = actor.base_tint
	var motion_s := 0.38 if reduced else 1.0
	var vfx_list: Array[String] = []

	var w := _clock * 1.85
	var breath := sin(w)
	var wind_slow := sin(w - 0.85)
	var wind_fast := sin(w * 2.25 - 1.30)
	var focus_w: float = actor.focus_w
	var ft: float = actor.follow_through * cos(actor.follow_time * 12.0)

	# 1. Enriched 28-bone living idle (shield chain clamped safely within ±6°!)
	var hip_x := 2.4 * sin(w * 0.5) * motion_s
	var hip_y := (1.6 * (1.0 - breath) + 3.5 * focus_w) * motion_s
	j.quadril.position = rest["quadril"] + Vector2(hip_x, hip_y)
	j.coxa_dir.rotation_degrees = 0.65 * sin(w * 0.5) * motion_s
	j.perna_dir.rotation_degrees = -0.95 * sin(w * 0.5) * motion_s
	j.bota_dir.rotation_degrees = 0.30 * sin(w * 0.5) * motion_s
	j.coxa_esq.rotation_degrees = -0.65 * sin(w * 0.5) * motion_s
	j.perna_esq.rotation_degrees = 0.95 * sin(w * 0.5) * motion_s
	j.bota_esq.rotation_degrees = -0.30 * sin(w * 0.5) * motion_s

	j.tronco.rotation_degrees = (-1.15 * breath + 1.8 * focus_w - 1.8 * ft) * motion_s
	j.tronco.scale = Vector2(1.0 + 0.005 * breath * motion_s, 1.0 + 0.011 * breath * motion_s)
	j.pescoco.rotation_degrees = (0.75 * sin(w - 0.35) - 0.6 * focus_w) * motion_s
	j.cabeca.rotation_degrees = (1.35 * sin(w - 0.62) - 1.1 * focus_w + 1.0 * ft) * motion_s

	# Layered nocturnal wind across cloak, mantle, skirt tails, ribbons, and hair
	j.capa_tras.rotation_degrees = (4.2 * wind_slow + 1.45 * wind_fast + 2.2 * focus_w + 5.8 * ft) * motion_s
	j.capa_frente.rotation_degrees = (1.65 * sin(w - 0.35) + 0.55 * wind_fast + 1.5 * ft) * motion_s
	j.pontas_tecido.rotation_degrees = (3.8 * sin(w + 0.55) + 1.3 * sin(w * 2.2 + 0.9) + 4.4 * ft) * motion_s
	j.fitas_cabelo.rotation_degrees = (6.2 * sin(w * 1.25 - 0.4) + 2.3 * sin(w * 2.6 - 0.8) + 6.5 * ft) * motion_s
	j.franja.rotation_degrees = (1.8 * sin(w - 0.25) + 0.65 * wind_fast) * motion_s
	j.cabelo_traseiro.rotation_degrees = (1.9 * sin(w - 0.60) + 1.6 * ft) * motion_s
	j.pontas_cabelo.rotation_degrees = (3.5 * sin(w - 1.10) + 1.2 * wind_fast + 3.2 * ft) * motion_s

	# Shield arm counter-balance (ombro_dir -> braco_dir -> antebraco_dir -> mao_escudo_dir -> escudo)
	# Kept strictly inside ±6° so behind-shield cloak stays 100% solid!
	j.ombro_dir.rotation_degrees = clampf((0.95 * sin(w - 0.15) - 1.8 * focus_w + 1.4 * ft) * motion_s, -5.5, 5.5)
	j.braco_dir.rotation_degrees = clampf((1.45 * sin(w + 0.25) - 2.3 * focus_w + 1.8 * ft) * motion_s, -5.5, 5.5)
	j.antebraco_dir.rotation_degrees = clampf((1.85 * sin(w + 0.75) - 2.6 * focus_w + 2.0 * ft) * motion_s, -5.5, 5.5)
	j.mao_escudo_dir.rotation_degrees = clampf((1.15 * sin(w + 1.05) - 1.6 * focus_w + 1.4 * ft) * motion_s, -5.5, 5.5)
	j.escudo.rotation_degrees = clampf((2.25 * sin(w + 0.35) + 0.60 * sin(w * 2.0) - 3.0 * focus_w + 2.5 * ft) * motion_s, -5.8, 5.8)

	# Sword arm poised sway (ombro_esq -> braco_esq -> antebraco_esq -> mao_esq -> espada) — alive, never frozen!
	j.ombro_esq.rotation_degrees = (-1.15 * sin(w - 0.25) - 1.4 * focus_w) * motion_s
	j.braco_esq.rotation_degrees = (-1.85 * sin(w - 0.55) - 2.4 * focus_w + 1.8 * ft) * motion_s
	j.antebraco_esq.rotation_degrees = (-2.45 * sin(w - 0.95) - 3.1 * focus_w + 2.4 * ft) * motion_s
	j.mao_esq.rotation_degrees = (-1.55 * sin(w - 1.25) - 1.8 * focus_w + 1.5 * ft) * motion_s
	j.espada.rotation_degrees = (-3.25 * sin(w - 1.55) - 0.85 * sin(w * 2.1) - 4.0 * focus_w + 3.2 * ft) * motion_s

	var offset := Vector2.ZERO
	var p_scale := Vector2.ONE
	var p_rot := 0.0
	var tint := base_tint
	var alpha := 1.0
	var rig_w := 1.0
	var pose_w := {}
	actor.phase = "focus" if act_name == "focus" else "idle"

	# Hide Rinne VFX by default
	_shield.visible = false
	_beacon_beam.visible = false
	_rune.visible = false
	_calm_wave.visible = false
	_rinne_ring.visible = false

	# Smooth focus golden rim readiness on shield
	if focus_w > 0.02 and (act_name == "focus" or act_name == "idle"):
		_rinne_focus_glow.visible = true
		_rinne_focus_glow.position = get_caster_anchor("rinne")
		var pulse_r := 0.88 + 0.12 * sin(_clock * 4.8) * motion_s
		_rinne_focus_glow.scale = Vector2(0.95, 1.08) * (0.85 + 0.22 * focus_w) * pulse_r
		_rinne_focus_glow.modulate = Color(0.96, 0.86, 0.52, 0.34 * focus_w * pulse_r)
		vfx_list.append("rinne_focus_glow")
	else:
		_rinne_focus_glow.visible = false

	if act_name in ["guard", "block_impact", "calm", "hit"] and _rinne_combat_rig != null:
		# PHASE 5.94D.4 PATH B — 100% Continuous 28-Bone Grounded Rinne Combat Rig!
		var r_res: Dictionary = _rinne_combat_rig.update_action(actor, act_name, t, actor_dt, motion_s, reduced, actor.meta)
		offset = r_res.offset
		actor.phase = String(r_res.phase)
		rig_w = float(r_res.get("rig_alpha", 1.0))
		pose_w = r_res.get("pose_weights", {})
		p_scale = r_res.get("pivot_scale", Vector2.ONE)
		p_rot = float(r_res.get("pivot_rot", 0.0))

		var r_tint_mix := float(r_res.get("tint_mix", 0.0))
		if r_tint_mix > 0.001:
			var r_tint_col: Color = r_res.get("tint_color", base_tint)
			tint = base_tint.lerp(r_tint_col, r_tint_mix)

		for fx_name in r_res.get("active_vfx", []):
			vfx_list.append(String(fx_name))

		var sh_face: Vector2 = r_res.get("shield_face_stage", Vector2(318.0, 526.0))

		if act_name == "guard":
			# Pulsing shield barrier aura anchored near raised shield face (keeps face & cross crisp)
			var aura_a := smoothstep(0.10, 0.34, t) * (1.0 - smoothstep(0.62, 0.92, t))
			if aura_a > 0.005:
				var shimmer := 1.0 + 0.04 * sin(t * 22.0) * motion_s
				_shield.visible = true
				_shield.position = Vector2(sh_face.x + 28.0, sh_face.y + 8.0)
				_shield.scale = Vector2.ONE * (0.36 + 0.16 * aura_a) * shimmer
				_shield.modulate = Color(1.0, 0.88, 0.56, 0.50 * aura_a)
				vfx_list.append("rinne_escudo_aura")

			# Vertical radiant beacon beam framing Rinne's guard stance
			var beam_a := smoothstep(0.16, 0.36, t) * (1.0 - smoothstep(0.58, 0.88, t))
			if beam_a > 0.005:
				_beacon_beam.visible = true
				_beacon_beam.position = Vector2(304.0 + offset.x * 0.55, 446.0)
				_beacon_beam.rotation = -0.24
				_beacon_beam.scale = Vector2(0.34 + 0.52 * beam_a, 1.06 + 0.14 * beam_a)
				_beacon_beam.modulate = Color(1.0, 0.92, 0.66, 0.58 * beam_a * (0.70 if reduced else 1.0))
				vfx_list.append("rinne_farol_feixe")

			# Rotating golden-cyan rune circle in perspective on the cathedral floor
			var rune_a := smoothstep(0.08, 0.32, t) * (1.0 - smoothstep(0.66, 0.93, t))
			if rune_a > 0.005:
				_rune.visible = true
				_rune_plane.position = Vector2(276.0 + offset.x * 0.55, 736.0)
				_rune_plane.scale = Vector2(1.0, 0.20)
				_rune.rotation = t * (0.55 if reduced else 1.65)
				_rune.scale = Vector2.ONE * (0.76 + 0.22 * rune_a)
				_rune.modulate = Color(1.0, 0.94, 0.76, 0.95 * rune_a)
				vfx_list.append("rinne_runas_guard")

			# Expanding golden barrier shockwave ring at t=0.32s
			var ring_u := clampf((t - 0.32) / 0.36, 0.0, 1.0)
			if t >= 0.32 and ring_u < 1.0:
				_rinne_ring.visible = true
				_rinne_ring.position = sh_face
				var r_size := lerpf(65.0, 295.0, _ease_out_cubic(ring_u))
				_rinne_ring.scale = Vector2.ONE * (r_size / 256.0)
				_rinne_ring.modulate = Color(1.0, 0.88, 0.52, (1.0 - ring_u) * 0.65 * (0.55 if reduced else 1.0))
				vfx_list.append("rinne_guard_ring")

			if t >= 0.30 and not actor.fx_flags.has("guard_sparks"):
				actor.fx_flags["guard_sparks"] = true
				_fire_particles(_p_rinne_guard, sh_face + Vector2(8.0, 18.0), Color(1.0, 0.92, 0.62), 22)

		elif act_name == "block_impact":
			# Harmonize Stage shield barrier flash & floor rune anchor with RinneCombatRig's parry ring & sparks!
			var parry_a := (0.85 + 0.15 * smoothstep(0.0, 0.04, t)) * (1.0 - smoothstep(0.08, 0.36, t))
			if parry_a > 0.005:
				_shield.visible = true
				_shield.position = Vector2(sh_face.x + 22.0, sh_face.y + 4.0)
				_shield.scale = Vector2.ONE * (0.40 + 0.14 * parry_a)
				_shield.modulate = Color(1.0, 0.92, 0.62, 0.48 * parry_a * (0.65 if reduced else 1.0))
				vfx_list.append("rinne_block_aura")

			var rune_b := (1.0 - smoothstep(0.14, 0.48, t))
			if rune_b > 0.005:
				_rune.visible = true
				_rune_plane.position = Vector2(276.0 + offset.x * 0.60, 736.0)
				_rune_plane.scale = Vector2(1.0, 0.20)
				_rune.rotation = t * (0.40 if reduced else 1.35)
				_rune.scale = Vector2.ONE * (0.78 + 0.18 * (1.0 - rune_b))
				_rune.modulate = Color(1.0, 0.92, 0.68, 0.82 * rune_b)
				vfx_list.append("rinne_runas_block")

		elif act_name == "calm":
			var calm_all := smoothstep(0.0, 0.22, t) * (1.0 - smoothstep(0.72, 0.94, t))

			# Sweeping cyan-silver sanctuary wave moving rightward across Rinne -> Sera -> Kaelen!
			var sweep_u := clampf((t - 0.24) / 0.64, 0.0, 1.0)
			if t >= 0.24 and sweep_u < 1.0:
				var wave_a := sin(sweep_u * PI) * 0.62 * (0.70 if reduced else 1.0)
				_calm_wave.visible = true
				_calm_wave.position = Vector2(lerpf(275.0, 815.0, _ease_out_cubic(sweep_u)), 545.0 - 26.0 * sin(sweep_u * PI))
				_calm_wave.scale = Vector2(lerpf(1.2, 3.6, sweep_u), lerpf(1.6, 2.5, sweep_u))
				_calm_wave.modulate = Color(0.56, 0.96, 1.0, wave_a)
				vfx_list.append("rinne_calm_sanctuary_wave")

			# Wide cyan-silver floor sanctuary ripple across the squad
			var ring_u := clampf((t - 0.28) / 0.56, 0.0, 1.0)
			if t >= 0.28 and ring_u < 1.0:
				_rinne_ring.visible = true
				_rinne_ring.position = Vector2(lerpf(300.0, 560.0, ring_u), 734.0)
				var r_size := lerpf(120.0, 720.0, _ease_out_cubic(ring_u))
				_rinne_ring.scale = Vector2(r_size / 256.0, (r_size * 0.24) / 256.0)
				_rinne_ring.modulate = Color(0.58, 0.96, 1.0, (1.0 - ring_u) * 0.68 * (0.60 if reduced else 1.0))
				vfx_list.append("rinne_calm_floor_ripple")

			# Gentle cool cyan floor rune
			if calm_all > 0.005:
				_rune.visible = true
				_rune_plane.position = Vector2(276.0, 736.0)
				_rune_plane.scale = Vector2(1.0, 0.20)
				_rune.rotation = -t * (0.35 if reduced else 0.95)
				_rune.scale = Vector2.ONE * (0.68 + 0.16 * calm_all)
				_rune.modulate = Color(0.54, 0.96, 1.0, 0.62 * calm_all)
				vfx_list.append("rinne_runas_calm")

			if t >= 0.26 and not actor.fx_flags.has("calm_motes"):
				actor.fx_flags["calm_motes"] = true
				_fire_particles(_p_rinne_calm, Vector2(540.0, 585.0), Color(0.66, 0.98, 1.0), 26)

	elif act_name == "victory":
		if _rinne_combat_rig != null:
			_rinne_combat_rig.restore_idle_state()
		actor.phase = "victory"
		var vic_breath := sin(_clock * 2.0) * motion_s
		p_scale = Vector2(1.0 + 0.006 * vic_breath, 1.0 + 0.014 * vic_breath)
		var sword_lift := smoothstep(0.0, 0.16, t)
		j.braco_esq.rotation_degrees -= 6.5 * sword_lift
		j.espada.rotation_degrees -= 8.0 * sword_lift
		if t < 0.18:
			var cf := _crossfade_pair(t / 0.18)
			rig_w = cf.x
			pose_w["08_vitoria"] = cf.y
		else:
			rig_w = 0.0
			pose_w["08_vitoria"] = 1.0
		tint = base_tint.lerp(Color(1.02, 1.04, 1.08), 0.25)

	elif act_name == "death":
		if _rinne_combat_rig != null:
			_rinne_combat_rig.restore_idle_state()
		actor.phase = "death"
		var dead := smoothstep(0.0, 0.65, t)
		offset.y = 16.0 * dead
		offset.x = -15.0 * dead
		p_rot = -5.0 * dead * motion_s
		j.tronco.rotation_degrees -= 7.0 * dead
		alpha = 1.0 - dead
		rig_w = 0.0 if t > 0.08 else 1.0 - smoothstep(0.0, 0.08, t)
		pose_w["07_dano"] = smoothstep(0.0, 0.08, t)

	else:
		if _rinne_combat_rig != null:
			_rinne_combat_rig.restore_idle_state()

	holder.position = GROUND["rinne"] + offset
	holder.modulate = Color(tint.r, tint.g, tint.b, alpha)
	pivot.scale = p_scale
	pivot.rotation_degrees = p_rot
	_apply_pose_weights(actor, rig_w, pose_w)
	if _rinne_combat_rig != null and not (act_name in ["guard", "block_impact", "calm", "hit"]):
		_rinne_combat_rig.update_shield_anchors()
	actor.active_vfx = vfx_list


# ==============================================================================
# PRIORITY #4 — PREDADOR DA ESPIRAL (13-Bone Arachnid Rig via PredatorCombatRig)
# ==============================================================================
func _predator(actor: Dictionary, reduced: bool, actor_dt: float = 0.0) -> void:
	if _predator_combat_rig == null:
		return
	var motion_s := 0.38 if reduced else 1.0
	var res: Dictionary = _predator_combat_rig.update_predator(actor, actor_dt, _clock, motion_s, reduced)
	_halo.position = res.get("halo_pos", Vector2.ZERO)
	_halo.modulate.a = clampf(float(res.get("halo_alpha", 0.0)), 0.0, 1.0)
	var hs: Vector2 = res.get("halo_scale", Vector2.ONE)
	_halo.scale = _halo_base_scale * hs
	_halo.visible = _halo.modulate.a > 0.005
