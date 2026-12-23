# GDScript | scripts/ui/CharacterPresentation.gd | Controlador de presenca viva, rig articulado de 7 camadas, poses de acao e assinatura visual.
class_name CharacterPresentation
extends Control

var cid: String = ""
var mode: String = "stage"
var slot_index: int = 0
var target_rect: TextureRect = null

var current_mood: String = "neutral"
var prev_mood: String = "neutral"
var face_blend: float = 1.0
var focus_val: float = 0.0

var breath_phase: float = 0.0
var breath_val: float = 0.0
var wind_time: float = 0.0
var signature_alpha: float = 1.0

var blink_timer: float = 3.0
var blink_elapsed: float = -1.0
var blink_duration: float = 0.13
var double_blink_pending: bool = false
var blink_val: float = 0.0
var blink_count_completed: int = 0

# Rig articulado de 7 camadas e exibicao das 5 poses de acao (Etapa 5.5).
var rig_active: bool = false
var _rig_root: Control = null
var _layer_rects: Dictionary = {}
var _body_mat: ShaderMaterial = null
var _torso_mat: ShaderMaterial = null
var _head_mat: ShaderMaterial = null
var _action_rect: TextureRect = null
var _action_mat: ShaderMaterial = null
var _pose_textures: Dictionary = {}
var _has_poses_cached: bool = false
var active_action_pose: String = ""
var seen_action_poses: Dictionary = {}
# Fase 5.9: exibicao suavizada do quadro de sequencia (offset/escala/rotacao
# interpolados entre quadros para nao saltar; contato mantem snap parcial).
var _seq_disp_off := Vector2.ZERO
var _seq_disp_sc := 1.0
var _seq_disp_rot := 0.0
var _seq_was_active := false
# 5.12: velocidades da mola de continuidade entre quadros.
var _seq_vel_off := Vector2.ZERO
var _seq_vel_sc := 0.0
var _seq_vel_rot := 0.0
var _seq_last_elapsed := -1.0
var last_seq_event: String = ""

var _stage_act_state: String = "rest"
var _stage_act_kind: String = ""
var _stage_act_t: float = 0.0
var _stage_act_dur: float = 0.52
var _stage_dim: float = 1.0
var _stage_flash: float = 0.0
var _stage_focus: float = 0.0
var _stage_alpha: float = 1.0
var _stage_stress: float = 0.0
var _last_rig_rect_sz: Vector2 = Vector2.ZERO
var _last_action_rect_sz: Vector2 = Vector2.ZERO

var _rng := RandomNumberGenerator.new()
# 5.17 idle: variacao discreta de olhar (cabeca) em ritmo proprio e
# acomodacao de recuperacao ao sair de uma pose de acao.
var _gaze_t := 0.0
var _gaze_val := Vector2.ZERO
var _recover_t := 0.0
var _was_action_pose := false
# 5.25: transferencia de peso por eventos irregulares, antecipacao na
# selecao, lag secundario acoplado a velocidade e postura por estado.
var _weight_val := 0.0
var _weight_target := 0.0
var _weight_timer := 4.0
var _anticip_t := 0.0
var _prev_target_focus := 0.0
var _prev_torso_off := Vector2.ZERO
var _lag_vel := 0.0
var _slump_val := 0.0


func _is_reduced_motion() -> bool:
	var ml := Engine.get_main_loop()
	if ml is SceneTree:
		var gs := (ml as SceneTree).root.get_node_or_null("GameState")
		return gs != null and bool(gs.get("reduced_motion"))
	return false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _clear_rig() -> void:
	rig_active = false
	active_action_pose = ""
	_last_rig_rect_sz = Vector2.ZERO
	_last_action_rect_sz = Vector2.ZERO
	_layer_rects.clear()
	_pose_textures.clear()
	_has_poses_cached = false
	_body_mat = null
	_torso_mat = null
	_head_mat = null
	_action_mat = null
	if _rig_root != null and is_instance_valid(_rig_root):
		_rig_root.queue_free()
	_rig_root = null
	if _action_rect != null and is_instance_valid(_action_rect):
		_action_rect.queue_free()
	_action_rect = null
	if target_rect != null and is_instance_valid(target_rect):
		var base_mat := target_rect.material as ShaderMaterial
		if base_mat != null:
			base_mat.set_shader_parameter("alpha_mul", 1.0)


func _clone_stage_material(base_mat: ShaderMaterial, with_face: bool, keep_restore_cloak: bool = false) -> ShaderMaterial:
	var m := base_mat.duplicate() as ShaderMaterial
	if m == null:
		return null
	m.set_shader_parameter("node_rig", true)
	m.set_shader_parameter("restore_sera_face", with_face and cid == "sera" and base_mat.get_shader_parameter("source_art") != null)
	if not keep_restore_cloak:
		m.set_shader_parameter("restore_cloak", false)
	m.set_shader_parameter("gesture", Vector3.ZERO)
	m.set_shader_parameter("alpha_mul", 1.0)
	if not with_face:
		if cid == "sera":
			m.set_shader_parameter("midtone_gain", 0.32)
		m.set_shader_parameter("has_face_atlas", false)
		m.set_shader_parameter("has_blink_atlas", false)
	return m


func _build_motion_rig() -> void:
	_clear_rig()
	if mode != "stage" or target_rect == null or not is_instance_valid(target_rect):
		return
	var base_mat := target_rect.material as ShaderMaterial
	if base_mat == null:
		return
	var can_rig := CharacterExpressions.has_motion_rig(cid)
	var can_poses := CharacterExpressions.has_action_poses(cid)
	var can_seq := CharacterExpressions.has_sequence(cid, "attack")
	if not can_rig and not can_poses and not can_seq:
		return

	if can_rig:
		var loaded: Dictionary = {}
		var all_ok := true
		for lname in CharacterExpressions.MOTION_LAYERS:
			var tex := CharacterExpressions.load_motion_layer(cid, lname)
			if tex == null:
				all_ok = false
				break
			loaded[lname] = tex
		if all_ok:
			_body_mat = _clone_stage_material(base_mat, false, false)
			_head_mat = _clone_stage_material(base_mat, true, false)
			var needs_cloak := bool(base_mat.get_shader_parameter("restore_cloak"))
			_torso_mat = _clone_stage_material(base_mat, false, true) if needs_cloak else _body_mat
			if _body_mat != null and _head_mat != null and _torso_mat != null:
				_rig_root = Control.new()
				_rig_root.name = "ArticulatedRig"
				_rig_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
				_rig_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
				target_rect.add_child(_rig_root)
				for lname in CharacterExpressions.MOTION_LAYERS:
					var tr := TextureRect.new()
					tr.name = "Layer_" + lname
					tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
					tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
					tr.stretch_mode = TextureRect.STRETCH_SCALE
					tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
					tr.texture = loaded[lname]
					if lname == "head":
						tr.material = _head_mat
					elif lname == "torso":
						tr.material = _torso_mat
					else:
						tr.material = _body_mat
					_rig_root.add_child(tr)
					_layer_rects[lname] = tr
				rig_active = true
				base_mat.set_shader_parameter("alpha_mul", 0.0)

	if can_poses or can_seq:
		# Pre-aquecimento e cache local das 5 poses: zero consultas ao ResourceLoader por quadro.
		# Quadros 5.9 NAO sao pre-carregados: entram sob demanda com cache LRU.
		_has_poses_cached = can_poses
		for pk in CharacterExpressions.ACTION_POSE_KEYS:
			var pname := String(pk["name"])
			var ptex := CharacterExpressions.load_action_pose(cid, pname)
			if ptex != null:
				_pose_textures[pname] = ptex
			else:
				_has_poses_cached = false
		_action_mat = _clone_stage_material(base_mat, false, false)
		if _action_mat != null:
			_action_rect = TextureRect.new()
			_action_rect.name = "ActionPoseRect"
			_action_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_action_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			_action_rect.stretch_mode = TextureRect.STRETCH_SCALE
			_action_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_action_rect.material = _action_mat
			_action_rect.visible = false
			target_rect.add_child(_action_rect)


func setup(p_cid: String, p_rect: TextureRect, p_mode: String = "stage", p_slot_index: int = 0) -> void:
	_clear_rig()
	cid = p_cid
	target_rect = p_rect
	mode = p_mode
	slot_index = p_slot_index
	var cfg := CharacterExpressions.get_config(cid)
	_rng.seed = hash(cid) ^ (p_slot_index * 2654435761 + 17)
	breath_phase = float(cfg.get("phase_seed", 0.0)) + float(p_slot_index) * 1.47
	wind_time = float(p_slot_index) * 1.37
	blink_duration = float(cfg.get("blink_duration", 0.13))
	var iv: Vector2 = cfg.get("blink_interval", Vector2(2.8, 6.2))
	blink_timer = _rng.randf_range(iv.x * 0.45, iv.y * 0.85)
	blink_elapsed = -1.0
	double_blink_pending = false
	blink_val = 0.0
	current_mood = "neutral"
	prev_mood = "neutral"
	face_blend = 1.0
	focus_val = 0.0
	_stage_act_state = "rest"
	_stage_act_kind = ""
	_stage_act_t = 0.0
	_stage_act_dur = CharacterExpressions.ACTION_POSE_TOTAL_DUR
	_stage_dim = 1.0
	_stage_flash = 0.0
	_stage_focus = 0.0
	seen_action_poses.clear()
	_build_motion_rig()
	_push_uniforms()
	_layout_and_animate_rig()


func set_mood(mood: String, immediate: bool = false) -> void:
	var clean := mood if CharacterExpressions.MOODS.has(mood) else "neutral"
	if clean == current_mood and not immediate:
		return
	prev_mood = clean if immediate else current_mood
	current_mood = clean
	face_blend = 1.0 if immediate else 0.0
	if mode == "portrait" and target_rect != null:
		target_rect.texture = CharacterExpressions.portrait_for({"id": cid}, current_mood)
		target_rect.set_meta("mood", current_mood)
		var mat := target_rect.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("cell_uv_rect", CharacterExpressions.cell_uv_rect(cid, current_mood))
	_push_uniforms()


func snap_focus(v: float) -> void:
	focus_val = clampf(v, 0.0, 1.0)


func is_using_action_pose() -> bool:
	return _action_rect != null and is_instance_valid(_action_rect) and _action_rect.visible and active_action_pose != ""


func sync_stage_state(act_state: String, act_kind: String, act_t: float, act_dur: float, dim_val: float, flash_val: float, focus_override: float, alpha_override: float = 1.0) -> void:
	_stage_act_state = act_state
	_stage_act_kind = act_kind
	_stage_act_t = clampf(act_t, 0.0, 1.0)
	_stage_act_dur = maxf(0.05, act_dur)
	_stage_dim = dim_val
	_stage_flash = flash_val
	_stage_focus = focus_override
	_stage_alpha = clampf(alpha_override, 0.0, 1.0)
	_push_stage_lighting()
	_layout_and_animate_rig()


func _push_stage_lighting() -> void:
	for m in [_body_mat, _torso_mat, _head_mat, _action_mat]:
		var sm := m as ShaderMaterial
		if sm == null:
			continue
		sm.set_shader_parameter("dim", _stage_dim)
		sm.set_shader_parameter("flash", _stage_flash)
		sm.set_shader_parameter("focus", _stage_focus)
		sm.set_shader_parameter("alpha_mul", _stage_alpha)


func _layout_and_animate_rig() -> void:
	if target_rect == null or not is_instance_valid(target_rect):
		return
	var rect_sz := target_rect.size
	if rect_sz.x < 4.0 or rect_sz.y < 4.0:
		return
	var canvas_sz := CharacterExpressions.motion_canvas_size(cid)
	var fit := minf(rect_sz.x / maxf(1.0, canvas_sz.x), rect_sz.y / maxf(1.0, canvas_sz.y))
	var draw_sz := canvas_sz * fit
	var draw_off := (rect_sz - draw_sz) * 0.5
	var red := _is_reduced_motion()

	# Sequencias 5.9 (qualquer estado de atuacao) ou 5 poses ofensivas (fallback).
	if not red and _action_rect != null and is_instance_valid(_action_rect) \
			and _stage_act_state != "rest" and _stage_act_state != "focus" and _stage_act_kind != "":
		var elapsed := _stage_act_t * _stage_act_dur
		var custom_f := CharacterExpressions.resolve_sequence_frame(cid, _stage_act_kind, elapsed)
		if not custom_f.is_empty():
			var ctex: Texture2D = custom_f["tex"]
			var cname := String(custom_f["name"])
			var is_contact := bool(custom_f.get("contact", false))
			if active_action_pose != cname:
				_action_rect.texture = ctex
				active_action_pose = cname
				seen_action_poses[cname] = true
				last_seq_event = String(custom_f.get("event", ""))
				if not _seq_was_active:
					_seq_disp_off = Vector2(custom_f["offset"])
					_seq_disp_sc = float(custom_f["scale"])
					_seq_disp_rot = float(custom_f.get("rot", 0.0))
					_seq_vel_off = Vector2.ZERO
					_seq_vel_sc = 0.0
					_seq_vel_rot = 0.0
					_seq_last_elapsed = elapsed
			_seq_was_active = true
			# Overlay cinetico por fase (curva individual 5.8) sobre o quadro:
			# peso/antecipacao/impacto sem deformar o desenho.
			var mcurve59 := CharacterExpressions.action_motion_curve(cid)
			var surge59 := sin(clampf(_stage_act_t, 0.0, 1.0) * PI)
			var kin_off := Vector2.ZERO
			var kin_rot := 0.0
			match String(custom_f.get("phase", "")):
				"prep":
					kin_off = Vector2(float(mcurve59["prep_dx"]), float(mcurve59["prep_dy"])) * 0.55
					kin_rot = float(mcurve59["prep_rot"]) * 0.7
				"drive":
					kin_off = Vector2(float(mcurve59["drive_dx"]), float(mcurve59["drive_dy"])) * 0.45 * surge59
					kin_rot = float(mcurve59["drive_rot"]) * 0.6 * surge59
				"contact":
					kin_off = Vector2(float(mcurve59["hit_dx"]), float(mcurve59["hit_dy"])) * 0.55
					kin_rot = float(mcurve59["hit_rot"]) * 0.7
				"follow":
					kin_off = Vector2(float(mcurve59["drive_dx"]) * 0.3, float(mcurve59["drive_dy"]) * 0.25)
					kin_rot = float(mcurve59["drive_rot"]) * 0.3
			var target_off: Vector2 = Vector2(custom_f["offset"]) + kin_off
			var target_sc := float(custom_f["scale"])
			var target_rot := float(custom_f.get("rot", 0.0)) + kin_rot
			# 5.12: mola criticamente amortecida entre quadros (continuidade
			# de escala/cabeca/roupa, follow-through natural); contato mais
			# rigido para impacto seco. Sem crossfade entre anatomias.
			var dt_seq := clampf(elapsed - _seq_last_elapsed, 0.0, 0.05)
			if dt_seq <= 0.0:
				dt_seq = 1.0 / 60.0
			_seq_last_elapsed = elapsed
			# 5.14: rigidez por personalidade (Rinne peso/estabilidade,
			# Kaelen impacto, Sera fluidez, Vex agilidade curta).
			var stiff_base := 240.0
			match cid:
				"rinne": stiff_base = 310.0
				"kaelen": stiff_base = 390.0
				"sera": stiff_base = 195.0
				"vex": stiff_base = 470.0
			var stiff := 560.0 if is_contact else stiff_base
			var stepped := CardPhysics.spring_step(_seq_disp_off, _seq_vel_off, target_off, dt_seq, stiff, 0.96)
			_seq_disp_off = stepped["pos"]
			_seq_vel_off = stepped["vel"]
			var sstep := CardPhysics.spring_step_f(_seq_disp_sc, _seq_vel_sc, target_sc, dt_seq, stiff, 0.96)
			_seq_disp_sc = sstep["value"]
			_seq_vel_sc = sstep["vel"]
			var rstep := CardPhysics.spring_step_f(_seq_disp_rot, _seq_vel_rot, target_rot, dt_seq, stiff * 0.85, 0.94)
			_seq_disp_rot = rstep["value"]
			_seq_vel_rot = rstep["vel"]
			var cpiv: Vector2 = Vector2(custom_f["pivot"])
			if _last_action_rect_sz != rect_sz:
				_action_rect.size = draw_sz
				_last_action_rect_sz = rect_sz
			_action_rect.pivot_offset = draw_sz * cpiv
			_action_rect.position = draw_off + _seq_disp_off * fit
			_action_rect.scale = Vector2(_seq_disp_sc, _seq_disp_sc)
			_action_rect.rotation = deg_to_rad(_seq_disp_rot)
			_action_rect.visible = true
			if _rig_root != null and is_instance_valid(_rig_root):
				_rig_root.visible = false
			var base_mat_c := target_rect.material as ShaderMaterial
			if base_mat_c != null:
				base_mat_c.set_shader_parameter("alpha_mul", 0.0)
			return
	_seq_was_active = false

	var want_pose := (
		not red
		and _has_poses_cached
		and _action_rect != null
		and is_instance_valid(_action_rect)
		and _stage_act_state == "action"
		and (_stage_act_kind == "attack" or _stage_act_kind == "aoe")
	)
	if want_pose:
		var elapsed := _stage_act_t * _stage_act_dur
		var pname := CharacterExpressions.action_pose_for_time(cid, elapsed)
		if pname != "":
			var ptex: Texture2D = _pose_textures.get(pname, null)
			if ptex != null:
				if active_action_pose != pname:
					_action_rect.texture = ptex
					active_action_pose = pname
					seen_action_poses[pname] = true
				var pprof := CharacterExpressions.action_pose_profile(cid, pname)
				var mcurve := CharacterExpressions.action_motion_curve(cid)
				# Interpolacao cinetica individual por personalidade (Rinne/Kaelen/Sera/Vex).
				var surge := sin(_stage_act_t * PI)
				var kinetic_off := Vector2.ZERO
				var kinetic_rot := 0.0
				var kinetic_sc := 0.0
				match pname:
					"01_prepare":
						kinetic_off = Vector2(float(mcurve["prep_dx"]), float(mcurve["prep_dy"])) * (0.65 + 0.35 * surge)
						kinetic_rot = float(mcurve["prep_rot"])
					"02_drive":
						kinetic_off = Vector2(float(mcurve["drive_dx"]), float(mcurve["drive_dy"])) * surge
						kinetic_rot = float(mcurve["drive_rot"]) * surge
					"03_contact":
						kinetic_off = Vector2(float(mcurve["hit_dx"]), float(mcurve["hit_dy"])) * surge
						kinetic_rot = float(mcurve["hit_rot"]) * surge
						kinetic_sc = float(mcurve["hit_sc"]) * surge
					"04_follow":
						var tail := 1.0 - _stage_act_t
						kinetic_off = Vector2(float(mcurve["drive_dx"]) * 0.65, float(mcurve["drive_dy"]) * 0.5) * tail
						kinetic_rot = float(mcurve["drive_rot"]) * 0.55 * tail
					"05_recover":
						kinetic_off = Vector2.ZERO
						kinetic_rot = 0.0
				var poff: Vector2 = (Vector2(pprof.get("offset", Vector2.ZERO)) + kinetic_off) * fit
				var psc := float(pprof.get("scale", 1.0)) + kinetic_sc
				if _last_action_rect_sz != rect_sz:
					_action_rect.size = draw_sz
					_action_rect.pivot_offset = draw_sz * Vector2(0.5, 0.72)
					_last_action_rect_sz = rect_sz
				_action_rect.position = draw_off + poff
				_action_rect.scale = Vector2(psc, psc)
				_action_rect.rotation = deg_to_rad(kinetic_rot)
				_action_rect.visible = true
				if _rig_root != null and is_instance_valid(_rig_root):
					_rig_root.visible = false
				var base_mat_p := target_rect.material as ShaderMaterial
				if base_mat_p != null:
					base_mat_p.set_shader_parameter("alpha_mul", 0.0)
				return

	# Sai da pose de acao e retoma rig articulado (ou recorte fallback se rig indisponivel).
	active_action_pose = ""
	if _action_rect != null and is_instance_valid(_action_rect):
		_action_rect.visible = false
	if not rig_active or _rig_root == null or not is_instance_valid(_rig_root):
		var base_mat_fb := target_rect.material as ShaderMaterial
		if base_mat_fb != null:
			base_mat_fb.set_shader_parameter("alpha_mul", 1.0)
		return

	_rig_root.visible = true
	var base_mat_r := target_rect.material as ShaderMaterial
	if base_mat_r != null:
		base_mat_r.set_shader_parameter("alpha_mul", 0.0)

	var prof := CharacterExpressions.rig_profile(cid)
	var mcurve_i := CharacterExpressions.action_motion_curve(cid)
	var b := 0.0 if red else breath_val
	var wt := 0.0 if red else wind_time * float(prof.get("wind_speed", 1.7))
	var foc := 0.0 if red else focus_val
	var st_tremor := 0.0 if (red or (_stage_stress < 0.65 and current_mood != "collapse")) else sin(wt * 14.0) * 0.9

	# Oscilacao organica de postura (harmonica lenta em X, independente da respiracao em Y).
	var posture_x := 0.0 if red else sin(breath_phase * 0.5) * float(mcurve_i.get("posture_x", 1.4)) + foc * 2.2
	# 5.25: peso transferido desloca o quadril, contra-rotaciona o tronco,
	# a cabeca compensa e o corpo acomoda na vertical durante a troca.
	var wgt := 0.0 if red else _weight_val * float(mcurve_i.get("posture_x", 1.4)) * 1.6
	var anticip := 0.0 if red else sin(clampf(1.0 - _anticip_t / 0.34, 0.0, 1.0) * PI) if _anticip_t > 0.0 else 0.0
	var slump := 0.0 if red else _slump_val
	var torso_off := Vector2(posture_x + wgt + st_tremor, -b * float(prof.get("breath_y", 2.0)) + absf(wgt) * 0.22 + anticip * 2.6 + slump * 3.4)
	var torso_rot := 0.0 if red else sin(breath_phase * 0.5 - 0.35) * 0.45 + foc * 0.65 - wgt * 0.16 + slump * 1.5
	var torso_sc := Vector2(1.0 + b * float(prof.get("breath_sx", 0.0045)), 1.0 - b * float(prof.get("breath_sx", 0.0045)) * 0.45)
	var head_off := Vector2(posture_x * 0.72 + wgt * 0.45 + st_tremor * 0.8, -b * float(prof.get("head_y", 1.0)) + anticip * 1.8 + slump * 4.6)
	if not red:
		head_off += _gaze_val
		if _recover_t > 0.0:
			var rec := sin(clampf(_recover_t / 0.45, 0.0, 1.0) * PI)
			head_off += Vector2(0.0, 2.2 * rec)
			torso_off += Vector2(0.0, 1.6 * rec)
	var head_rot := 0.0 if red else sin(wt * 0.65 - 0.25) * float(prof.get("head_rot", 0.5)) + foc * 0.60 + wgt * 0.10 + slump * 2.4
	var arm_off := torso_off + Vector2(foc * 1.4, -b * float(prof.get("arm_y", 0.8)))
	var arm_rot := 0.0 if red else sin(wt * 0.85 - 0.55) * float(prof.get("arm_rot", 0.65)) - foc * 0.85
	# 5.25: lag secundario = oscilacao propria + reacao a velocidade do
	# tronco (roupa/cabelo/acessorio atrasam quando o corpo se move).
	var torso_vel_x := 0.0 if red else clampf((torso_off.x - _prev_torso_off.x) * 0.55, -2.2, 2.2)
	_lag_vel = lerpf(_lag_vel, torso_vel_x, 0.35)
	_prev_torso_off = torso_off
	var cloth_lag := 0.0 if red else sin(wt * 1.15 - 0.90) * float(prof.get("cloth_rot", 0.8)) * (1.0 + foc * 0.40) - _lag_vel * 0.9
	var acc_lag := 0.0 if red else sin(wt * 1.35 - 0.65) * float(prof.get("accessory_rot", 1.0)) * (1.0 + foc * 0.45) - _lag_vel * 1.15
	var bangs_lag := 0.0 if red else sin(wt * 1.25 - 0.50) * float(prof.get("bangs_rot", 0.7)) - _lag_vel * 0.7
	var back_rot := 0.0 if red else sin(wt * 0.90 - 0.80) * float(prof.get("back_hair_rot", 0.5))

	if not red and (_stage_act_state == "action" or _stage_act_state == "reaction" or _stage_act_state == "recovery"):
		var s := sin(_stage_act_t * PI)
		match _stage_act_kind:
			"defense":
				torso_off += Vector2(3.0 * s, -2.5 * s)
				torso_rot += 0.9 * s
				arm_off += Vector2(5.0 * s, -4.5 * s)
				arm_rot -= 2.4 * s
				cloth_lag -= 2.0 * s
				acc_lag -= 2.5 * s
			"support":
				torso_off += Vector2(0.0, -4.0 * s)
				head_rot -= 1.0 * s
				arm_off += Vector2(2.5 * s, -6.0 * s)
				arm_rot -= 1.8 * s
				cloth_lag += 1.6 * s
			"block":
				torso_off += Vector2(-4.0 * s, 1.5 * s)
				arm_off += Vector2(3.5 * s, -2.5 * s)
				arm_rot -= 2.0 * s
				cloth_lag += 2.2 * s
			"hp_loss", "stress":
				var recoil := sin(_stage_act_t * PI)
				torso_off += Vector2(-6.5 * recoil, 3.0 * recoil)
				torso_rot -= 1.6 * recoil
				head_off += Vector2(-4.0 * recoil, 3.5 * recoil)
				head_rot -= 2.2 * recoil
				cloth_lag += 2.6 * recoil
				acc_lag += 3.0 * recoil
			"recovery":
				torso_off += Vector2(0.0, -3.2 * s)
				head_off += Vector2(0.0, -2.2 * s)
				head_rot += 0.8 * s
				cloth_lag -= 1.2 * s

	var cloth_coupled := bool(prof.get("cloth_coupled", false))
	var bangs_coupled := bool(prof.get("bangs_coupled", false))
	var sz_changed := _last_rig_rect_sz != rect_sz

	for lname in CharacterExpressions.MOTION_LAYERS:
		var tr: TextureRect = _layer_rects.get(lname) as TextureRect
		if tr == null or not is_instance_valid(tr):
			continue
		if sz_changed:
			var piv := CharacterExpressions.motion_pivot(cid, lname) * fit
			tr.size = draw_sz
			tr.pivot_offset = piv
		var loff := Vector2.ZERO
		var lrot := 0.0
		var lsc := Vector2.ONE
		match lname:
			"back_hair":
				loff = head_off * 0.92
				lrot = head_rot * 0.80 + back_rot
			"cloth":
				loff = torso_off
				lrot = torso_rot + (cloth_lag * 0.35 if cloth_coupled else cloth_lag)
				lsc = torso_sc
			"torso":
				loff = torso_off
				lrot = torso_rot
				lsc = torso_sc
			"arm":
				loff = arm_off
				lrot = torso_rot + arm_rot
				lsc = torso_sc
			"accessory":
				loff = head_off if cid in ["rinne", "sera"] else torso_off
				lrot = (head_rot if cid in ["rinne", "sera"] else torso_rot) + acc_lag
			"head":
				loff = head_off
				lrot = head_rot
			"bangs":
				loff = head_off
				lrot = head_rot + (bangs_lag * 0.25 if bangs_coupled else bangs_lag)
		tr.position = draw_off + loff * fit
		tr.rotation = deg_to_rad(lrot)
		tr.scale = lsc
	if sz_changed:
		_last_rig_rect_sz = rect_sz


func step(delta: float, target_focus: float = 0.0, stress_ratio: float = 0.0, force_pause: bool = false, skip_rig_update: bool = false) -> void:
	if force_pause or not is_visible_in_tree():
		return
	_stage_stress = clampf(stress_ratio, 0.0, 1.0)
	var cfg := CharacterExpressions.get_config(cid)
	var dt := maxf(0.0, delta)

	# Selecao e retorno ao repouso sem acumulacao de tweens.
	var tau := float(cfg.get("select_sec", 0.22)) if target_focus > focus_val else float(cfg.get("rest_sec", 0.34))
	var rate := 4.5 / maxf(0.05, tau)
	focus_val = lerpf(focus_val, clampf(target_focus, 0.0, 1.0), 1.0 - exp(-rate * dt))

	# Transicao facial (120-220 ms) continua ativa mesmo com movimento reduzido.
	if face_blend < 1.0:
		var t_sec := maxf(0.08, float(cfg.get("transition_sec", 0.15)))
		face_blend = minf(1.0, face_blend + dt / t_sec)

	if _is_reduced_motion():
		breath_val = 0.0
		blink_val = 0.0
		blink_elapsed = -1.0
		_push_uniforms()
		if not skip_rig_update:
			_layout_and_animate_rig()
		return

	# Respiracao organica independente entre personagens (3-6 s) e sensivel ao estado.
	var period := maxf(2.6, float(cfg.get("breath_period", 4.2)))
	var emo_boost := clampf(stress_ratio, 0.0, 1.0) * 0.35 + (0.28 if current_mood == "collapse" or current_mood == "hurt" else 0.0)
	# Olhar: deriva lenta e independente por personagem (sem deformar rosto).
	_gaze_t += dt * (0.55 + float(slot_index) * 0.13)
	var gaze_amp: float = float({"sera": 1.1, "rinne": 0.7, "kaelen": 0.9, "vex": 1.6}.get(cid, 1.0))
	_gaze_val = Vector2(sin(_gaze_t * 0.9) * gaze_amp, sin(_gaze_t * 0.63 + 1.2) * gaze_amp * 0.45) \
		* (1.0 - focus_val * 0.7)
	if _was_action_pose and active_action_pose == "":
		_recover_t = 0.45
	_was_action_pose = active_action_pose != ""
	_recover_t = maxf(0.0, _recover_t - dt)
	breath_phase += dt * (TAU / period) * (1.0 + emo_boost + focus_val * 0.12)
	# 5.25: curva assimetrica (inspirar ~38%, expirar longa com pausa),
	# sem seno mecanico; amplitude cresce com estresse como antes.
	var bph := fposmod(breath_phase, TAU) / TAU
	var bcurve := sin(bph / 0.38 * PI * 0.5) if bph < 0.38 else cos((bph - 0.38) / 0.62 * PI * 0.5)
	breath_val = (bcurve * 2.0 - 1.0) * (1.0 + clampf(stress_ratio, 0.0, 1.0) * 0.25)
	# 5.25: transferencia de peso em eventos irregulares (nao periodica):
	# novo apoio a cada 3.5-8 s, transicao lenta com acomodacao vertical.
	_weight_timer -= dt
	if _weight_timer <= 0.0:
		_weight_timer = _rng.randf_range(3.5, 8.0)
		_weight_target = _rng.randf_range(-1.0, 1.0)
	_weight_val = lerpf(_weight_val, _weight_target, 1.0 - exp(-1.6 * dt))
	# 5.25: antecipacao ao ganhar foco/selecao (agachamento curto).
	if target_focus > 0.55 and _prev_target_focus <= 0.55:
		_anticip_t = 0.34
	_prev_target_focus = target_focus
	_anticip_t = maxf(0.0, _anticip_t - dt)
	# 5.25: postura de exaustao/colapso gradual (sem deformar rosto).
	var slump_target := 1.0 if current_mood == "collapse" else (0.45 if current_mood == "hurt" else clampf((stress_ratio - 0.65) * 1.4, 0.0, 0.6))
	_slump_val = lerpf(_slump_val, slump_target, 1.0 - exp(-2.2 * dt))
	wind_time += dt * (1.0 + focus_val * 0.25)

	# Piscada natural irregular + piscada dupla ocasional.
	_step_blink(dt, cfg, stress_ratio)
	_push_uniforms()
	if not skip_rig_update:
		_layout_and_animate_rig()
	queue_redraw()


func _step_blink(dt: float, cfg: Dictionary, stress_ratio: float) -> void:
	if not CharacterExpressions.allows_blink(cid, current_mood) or face_blend < 0.85:
		blink_elapsed = -1.0
		blink_val = 0.0
		return
	if blink_elapsed >= 0.0:
		blink_elapsed += dt
		if blink_elapsed >= blink_duration:
			blink_elapsed = -1.0
			blink_val = 0.0
			blink_count_completed += 1
			if double_blink_pending:
				double_blink_pending = false
				blink_timer = 0.11
			else:
				var iv: Vector2 = cfg.get("blink_interval", Vector2(2.8, 6.2))
				var calm_mul := 0.72 if (stress_ratio >= 0.7 or current_mood == "collapse") else 1.0
				blink_timer = _rng.randf_range(iv.x, iv.y) * calm_mul
		else:
			var p := blink_elapsed / maxf(0.05, blink_duration)
			# Fechamento rapido (~40%) e abertura suave (~60%).
			blink_val = p / 0.40 if p < 0.40 else (1.0 - p) / 0.60
			blink_val = clampf(blink_val, 0.0, 1.0)
	else:
		blink_timer -= dt
		if blink_timer <= 0.0:
			blink_elapsed = 0.0
			blink_duration = float(cfg.get("blink_duration", 0.13))
			double_blink_pending = _rng.randf() < float(cfg.get("double_blink_chance", 0.15))
			blink_val = 0.05


func _push_uniforms() -> void:
	if target_rect == null or not is_instance_valid(target_rect):
		return
	var red := _is_reduced_motion()
	var mats: Array = []
	var base_mat := target_rect.material as ShaderMaterial
	if base_mat != null:
		mats.append(base_mat)
	if _head_mat != null:
		mats.append(_head_mat)
	for m in mats:
		var mat := m as ShaderMaterial
		mat.set_shader_parameter("face_index", CharacterExpressions.mood_index(current_mood))
		mat.set_shader_parameter("face_index_prev", CharacterExpressions.mood_index(prev_mood))
		mat.set_shader_parameter("face_blend", face_blend)
		mat.set_shader_parameter("blink", blink_val)
		mat.set_shader_parameter("breath_val", breath_val)
		mat.set_shader_parameter("wind", wind_time)
		mat.set_shader_parameter("motion_scale", 0.0 if red else 1.0)
	if _body_mat != null:
		_body_mat.set_shader_parameter("motion_scale", 0.0 if red else 1.0)
	if _torso_mat != null and _torso_mat != _body_mat:
		_torso_mat.set_shader_parameter("motion_scale", 0.0 if red else 1.0)
	if _action_mat != null:
		_action_mat.set_shader_parameter("motion_scale", 0.0 if red else 1.0)


func _draw() -> void:
	if _is_reduced_motion() or not is_visible_in_tree() or signature_alpha <= 0.01:
		return
	var sz := size
	if sz.x < 16.0 or sz.y < 16.0:
		return
	var cfg := CharacterExpressions.get_config(cid)
	var style := String(cfg.get("signature_style", ""))
	if style == "":
		return
	var alpha_base := signature_alpha * (0.42 + focus_val * 0.48)
	var t := wind_time
	match style:
		"embers":
			# Rinne: brasas escarlates, cinzas e luz quente sutil.
			var warm := Color(0.98, 0.46, 0.24, alpha_base * 0.55)
			var ash := Color(0.86, 0.78, 0.70, alpha_base * 0.34)
			for i in range(7):
				var u := 0.18 + fposmod(float(i) * 0.29 + sin(t * 0.4 + i) * 0.06, 0.68)
				var v := fposmod(1.0 - (t * (0.14 + float(i % 3) * 0.05) + float(i) * 0.19), 0.78) + 0.12
				var r := (1.1 + float(i % 3) * 0.45) * (1.0 + focus_val * 0.25)
				var col := warm if i % 2 == 0 else ash
				col.a *= sin(clampf((v - 0.12) / 0.78, 0.0, 1.0) * PI)
				draw_circle(Vector2(u * sz.x, v * sz.y), r, col)
		"arcane_veil":
			# Sera: nevoa violeta, particulas arcanas, arco runico discreto e brilho suave na palma.
			var vio := Color(0.68, 0.44, 0.96, alpha_base * 0.32)
			var rune_c := Color(0.86, 0.32, 0.52, alpha_base * (0.28 + focus_val * 0.30))
			var center := Vector2(sz.x * 0.52, sz.y * 0.38)
			var rad := minf(sz.x, sz.y) * 0.28
			draw_arc(center, rad, t * 0.35, t * 0.35 + 1.55, 24, rune_c, 1.1, true)
			draw_arc(center, rad * 1.12, -t * 0.28 + 2.4, -t * 0.28 + 3.6, 20, vio, 1.0, true)
			# Brilho arcano sutil na palma da mao esquerda (compensa magia recortada das camadas).
			if rig_active and not is_using_action_pose():
				var palm := Vector2(sz.x * 0.26, sz.y * 0.55 + sin(t * 2.1) * 2.0)
				var pr := minf(sz.x, sz.y) * (0.065 + 0.012 * sin(t * 3.0))
				draw_circle(palm, pr * 1.45, Color(0.66, 0.24, 0.78, alpha_base * 0.22))
				draw_circle(palm, pr * 0.72, Color(0.92, 0.38, 0.62, alpha_base * 0.36))
			for i in range(6):
				var ang := t * 0.45 + float(i) * (TAU / 6.0)
				var p := center + Vector2(cos(ang) * rad * (0.85 + 0.25 * sin(t + i)), sin(ang) * rad * 0.72)
				draw_circle(p, 1.4 + float(i % 2) * 0.5, vio)
		"shadow_shards":
			# Vex: fragmentos escuros e brilhos magenta sutis.
			var mag := Color(0.88, 0.30, 0.78, alpha_base * 0.48)
			var dark := Color(0.10, 0.06, 0.14, alpha_base * 0.55)
			for i in range(6):
				var u := 0.14 + fposmod(float(i) * 0.31 + sin(t * 0.7 + i) * 0.05, 0.74)
				var v := 0.16 + fposmod(float(i) * 0.23 - t * (0.10 + float(i % 2) * 0.04), 0.70)
				var p := Vector2(u * sz.x, v * sz.y)
				var s := 2.4 + float(i % 3) * 0.9
				var pts := PackedVector2Array([
					p + Vector2(0.0, -s * 1.4),
					p + Vector2(s * 0.75, 0.0),
					p + Vector2(0.0, s * 1.4),
					p + Vector2(-s * 0.75, 0.0)
				])
				draw_colored_polygon(pts, mag if i % 2 == 0 else dark)
		"eclipse_frost":
			# Kaelen: arco fino de eclipse frio e particulas espectrais discretas.
			var cold := Color(0.70, 0.80, 0.94, alpha_base * 0.34)
			var crimson := Color(0.84, 0.28, 0.34, alpha_base * 0.30)
			var center := Vector2(sz.x * 0.48, sz.y * 0.30)
			var rad := minf(sz.x, sz.y) * 0.24
			draw_arc(center, rad, -2.3 + sin(t * 0.4) * 0.08, -0.4 + sin(t * 0.4) * 0.08, 28, cold, 1.2, true)
			for i in range(6):
				var u := 0.16 + fposmod(float(i) * 0.27 + t * 0.03, 0.72)
				var v := 0.18 + fposmod(float(i) * 0.21 + t * 0.08, 0.68)
				var col := crimson if i == 0 else cold
				draw_circle(Vector2(u * sz.x, v * sz.y), 1.3 + float(i % 2) * 0.4, col)
