extends Node2D
## Suprema da Sera — "Réquiem do Véu Abissal" (Fase 5.94D.3).
## Diretor cinematográfico autônomo de 4.00 s (2.10 s em reduced_motion) em espaço 1920 × 1080.
## Orquestra 5 batidas precisas:
##   1. 0.00–0.50 s : Escurecimento do cenário e aproximação da câmera
##   2. 0.50–1.20 s : Faixa diagonal gótica com os olhos vermelhos da Sera
##   3. 1.20–2.60 s : Cabelos flutuando, pétalas, cristais e concentração do vórtice
##   4. 2.60–3.10 s : Liberação da magia abissal (feixe + fenda dimensional)
##   5. 3.10–4.00 s : Explosão abissal (impact_reached @ 3.10 s) e retorno ao combate

signal phase_changed(phase: String)
signal impact_reached()
signal finished()

const VIEW_SIZE := Vector2(1920.0, 1080.0)
const REQ_DIR := "res://assets/d1/requiem/"
const SERA_DIR := "res://assets/sera594b/"

const FONT_TITLE := preload("res://assets/fonts/cinzel.ttf")
const FONT_SERIF := preload("res://assets/fonts/ebgaramond.ttf")

const SHADER_CUTIN := preload("res://assets/d1/requiem/requiem_cutin.gdshader")
const SHADER_CHANNEL := preload("res://assets/d1/requiem/requiem_channel.gdshader")
const SHADER_BEAM := preload("res://assets/d1/requiem/requiem_beam.gdshader")

const TEX_FUNDO := preload("res://assets/d1/requiem/suprema_fundo.png")
const TEX_BRILHO := preload("res://assets/d1/requiem/suprema_brilho.png")
const TEX_MOLDURA := preload("res://assets/d1/requiem/suprema_moldura_diagonal.png")
const TEX_EYES := preload("res://assets/d1/requiem/sera_eyes_cutin.png")
const TEX_CHANNEL := preload("res://assets/d1/requiem/sera_requiem_channeling.png")
const TEX_ECLIPSE := preload("res://assets/d1/requiem/sera_abyssal_eclipse_sigil.png")
const TEX_VFX_SHEET := preload("res://assets/d1/requiem/requiem_vfx_sheet.png")
const TEX_PETAL_A := preload("res://assets/d1/requiem/petal_crimson_a.png")
const TEX_PETAL_B := preload("res://assets/d1/requiem/petal_crimson_b.png")
const TEX_SHARD_A := preload("res://assets/d1/requiem/shard_amethyst.png")
const TEX_SHARD_C := preload("res://assets/d1/requiem/shard_crimson.png")

const TEX_CIRCLE_V := preload("res://assets/sera594b/arcane_circle_violet.png")
const TEX_CIRCLE_C := preload("res://assets/sera594b/arcane_circle_crimson.png")
const TEX_CORONA := preload("res://assets/sera594b/sigil_eclipse_corona.png")
const TEX_ORB_V := preload("res://assets/sera594b/orb_violet.png")
const TEX_ORB_C := preload("res://assets/sera594b/orb_crimson.png")

# Standard 4.00s beat timeline
const STD_T_BANNER := 0.50
const STD_T_CHANNEL := 1.20
const STD_T_RELEASE := 2.60
const STD_T_IMPACT := 3.10
const STD_T_END := 4.00

# Reduced-motion 2.10s beat timeline (calm, zero strobe/shake, all signals preserved)
const RED_T_BANNER := 0.25
const RED_T_CHANNEL := 0.65
const RED_T_RELEASE := 1.15
const RED_T_IMPACT := 1.45
const RED_T_END := 2.10

# Diagonal eyes cut-in geometry (matches suprema_moldura_diagonal.png rotated +1.09 deg -> -5.50 deg)
const BANNER_CENTER_Y := 274.0
const BANNER_HALF_H := 122.0
const BANNER_ANGLE_RAD := -0.0959931 # -5.50 deg
const BANNER_SLOPE := -0.0962890     # tan(-5.50 deg)
const MOLDURA_ROT_DELTA := 0.019053  # native -6.592 deg -> -5.500 deg

# Measured vortex spiral core UV inside sera_requiem_channeling.png
const CHANNEL_VORTEX_UV := Vector2(0.876, 0.304)
const CHANNEL_HAND_UV := Vector2(0.715, 0.458)
const CHANNEL_ZOOM_PIVOT := Vector2(0.56, 0.36)

const PETAL_POOL_SIZE := 28
const SHARD_POOL_SIZE := 18
const EXTRA_TARGET_POOL_SIZE := 3
const VFX_FRAME_SIZE := 1024.0
const MAX_FLASH_ALPHA := 0.30 # Strictly <= 0.34 WCAG safe, single smooth non-strobing decay

# Playback state
var _playing: bool = false
var _elapsed: float = 0.0
var _speed_scale: float = 1.0
var _duration: float = STD_T_END
var _t_banner: float = STD_T_BANNER
var _t_channel: float = STD_T_CHANNEL
var _t_release: float = STD_T_RELEASE
var _t_impact: float = STD_T_IMPACT
var _phase: String = "idle"
var _impact_emitted: bool = false
var _reduced_run: bool = false
var _veil_alpha: float = 0.0
var _skill_name: String = "Réquiem do Véu Abissal"
var _damage_preview: int = 25

var _sera_palm_world: Vector2 = Vector2(564.0, 515.0)
var _enemy_pos_world: Vector2 = Vector2(1390.0, 482.0)
var _sera_palm_screen: Vector2 = Vector2(564.0, 515.0)
var _enemy_pos_screen: Vector2 = Vector2(1390.0, 482.0)
var _extra_enemy_world: Array[Vector2] = []
var _extra_enemy_screen: Array[Vector2] = []
var _extra_fx_slots: Array[Dictionary] = []

# Shared materials & procedural spark / dark-void textures
var _add_mat := CanvasItemMaterial.new()
var _cutin_mat := ShaderMaterial.new()
var _channel_mat := ShaderMaterial.new()
var _beam_mat := ShaderMaterial.new()
var _spark_tex: GradientTexture2D
var _void_tex: GradientTexture2D

# Layer 0 — Darkening veil & atmospheric mist
var _veil_tex: TextureRect
var _veil_mist: TextureRect
var _palm_mist_halo: Sprite2D
var _palm_mist_core: Sprite2D

# Layer 2 — Beat 3 Channeling vista
var _channel_group: Node2D
var _channel_art: TextureRect
var _channel_tendrils: Node2D
var _channel_eclipse: Sprite2D
var _channel_ring_v: Sprite2D
var _channel_ring_c: Sprite2D
var _channel_hand_sigil: Sprite2D
var _channel_vortex_halo: Sprite2D
var _channel_vortex_core: Sprite2D
var _channel_charge_cur: float = 0.0
var _channel_vortex_pos: Vector2 = Vector2(1682.0, 329.0)
var _channel_hand_pos: Vector2 = Vector2(1373.0, 495.0)

# Layer 5 — Beat 4 Abyssal Release Beam & Rift
var _release_group: Node2D
var _beam_root: Node2D
var _beam_rect: ColorRect
var _beam_bloom: Sprite2D
var _beam_muzzle_sigil: Sprite2D
var _beam_muzzle_glow: Sprite2D
var _beam_arcs: Node2D
var _beam_progress_cur: float = 0.0
var _beam_intensity_cur: float = 0.0

# Shared Enemy Rift & Explosion layers (Beat 4 -> Beat 5)
var _rift_group: Node2D
var _rift_circle_v: Sprite2D
var _rift_circle_c: Sprite2D
var _rift_eclipse: Sprite2D
var _vfx_sheet: Sprite2D
var _explosion_group: Node2D
var _explosion_void: Sprite2D
var _explosion_corona: Sprite2D
var _explosion_core_v: Sprite2D
var _explosion_core_c: Sprite2D
var _explosion_rings: Node2D
var _explosion_u_cur: float = -1.0

# Layer 8 — Beat 2 Diagonal Eyes Cut-In Banner
var _banner_group: Node2D
var _banner_art: TextureRect
var _banner_bar_top: Sprite2D
var _banner_bar_bot: Sprite2D
var _banner_title_pivot: Node2D
var _banner_ornament: Node2D
var _banner_title_glow: Label
var _banner_title: Label
var _banner_subtitle: Label
var _banner_title_alpha: float = 0.0

# Layer 10 — Managed crimson rose petals, crystal shards & CPUParticles2D
var _particles_group: Node2D
var _petals: Array[Dictionary] = []
var _shards: Array[Dictionary] = []
var _active_petal_count: int = 0
var _active_shard_count: int = 0
var _p_beam_sparks: CPUParticles2D
var _p_impact_sparks: CPUParticles2D
var _p_impact_petals: CPUParticles2D
var _p_impact_shards: CPUParticles2D

# Layer 12 — Gothic letterbox bars
var _letterbox_top: ColorRect
var _letterbox_top_trim: ColorRect
var _letterbox_bot: ColorRect
var _letterbox_bot_trim: ColorRect

# Layer 14 — WCAG-safe controlled impact flash
var _flash_rect: ColorRect


func _ready() -> void:
	z_index = 45
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_spark_tex = _make_spark_texture(40)
	_void_tex = _make_void_texture(256)

	_cutin_mat.shader = SHADER_CUTIN
	_channel_mat.shader = SHADER_CHANNEL
	_beam_mat.shader = SHADER_BEAM

	_build_veil_layer()
	_build_channel_layer()
	_build_release_and_explosion_layers()
	_build_banner_layer()
	_build_particles_layer()
	_build_letterbox_layer()
	_build_flash_layer()

	stop_and_reset()


func _make_void_texture(sz: int = 256) -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.width = sz
	tex.height = sz
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.48, 0.72, 1.0])
	g.colors = PackedColorArray([
		Color(0.012, 0.003, 0.032, 0.96),
		Color(0.025, 0.006, 0.062, 0.88),
		Color(0.18, 0.03, 0.34, 0.32),
		Color(0.18, 0.03, 0.34, 0.0)
	])
	tex.gradient = g
	return tex


func _make_spark_texture(sz: int = 40) -> GradientTexture2D:
	var tex := GradientTexture2D.new()
	tex.width = sz
	tex.height = sz
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.32, 1.0])
	g.colors = PackedColorArray([
		Color(1.0, 0.96, 1.0, 1.0),
		Color(0.96, 0.52, 1.0, 0.55),
		Color(0.58, 0.14, 0.92, 0.0)
	])
	tex.gradient = g
	return tex


func _make_tex_rect(tex: Texture2D, layer: int, parent: Node) -> TextureRect:
	var tr := TextureRect.new()
	tr.texture = tex
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_SCALE
	tr.position = Vector2.ZERO
	tr.size = VIEW_SIZE
	tr.z_index = layer
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	parent.add_child(tr)
	return tr


func _make_sprite(tex: Texture2D, layer: int, parent: Node, additive: bool = false) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = tex
	sp.z_index = layer
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if additive:
		sp.material = _add_mat
	parent.add_child(sp)
	return sp


func _build_veil_layer() -> void:
	_veil_tex = _make_tex_rect(TEX_FUNDO, 0, self)
	_veil_tex.modulate = Color(0.18, 0.09, 0.28, 0.0)

	_veil_mist = _make_tex_rect(TEX_BRILHO, 1, self)
	_veil_mist.material = _add_mat
	_veil_mist.modulate = Color(0.68, 0.24, 0.95, 0.0)

	_palm_mist_halo = _make_sprite(TEX_ORB_V, 1, self, true)
	_palm_mist_core = _make_sprite(TEX_ORB_C, 1, self, true)


func _build_channel_layer() -> void:
	_channel_group = Node2D.new()
	_channel_group.name = "ChannelLayer"
	_channel_group.z_index = 2
	add_child(_channel_group)

	_channel_art = _make_tex_rect(TEX_CHANNEL, 0, _channel_group)
	_channel_art.material = _channel_mat

	_channel_tendrils = Node2D.new()
	_channel_tendrils.z_index = 1
	_channel_tendrils.material = _add_mat
	_channel_tendrils.draw.connect(_draw_channel_tendrils)
	_channel_group.add_child(_channel_tendrils)

	_channel_ring_v = _make_sprite(TEX_CIRCLE_V, 1, _channel_group, true)
	_channel_ring_c = _make_sprite(TEX_CIRCLE_C, 1, _channel_group, true)
	_channel_eclipse = _make_sprite(TEX_ECLIPSE, 2, _channel_group, true)
	_channel_hand_sigil = _make_sprite(TEX_CIRCLE_C, 2, _channel_group, true)
	_channel_vortex_halo = _make_sprite(TEX_ORB_V, 2, _channel_group, true)
	_channel_vortex_core = _make_sprite(TEX_ORB_C, 3, _channel_group, true)


func _build_release_and_explosion_layers() -> void:
	_release_group = Node2D.new()
	_release_group.name = "ReleaseLayer"
	_release_group.z_index = 5
	add_child(_release_group)

	_beam_root = Node2D.new()
	_beam_root.z_index = 0
	_release_group.add_child(_beam_root)

	_beam_bloom = _make_sprite(TEX_ORB_V, 0, _beam_root, true)
	_beam_rect = ColorRect.new()
	_beam_rect.color = Color.WHITE
	_beam_rect.material = _beam_mat
	_beam_rect.z_index = 1
	_beam_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_beam_root.add_child(_beam_rect)

	_beam_muzzle_sigil = _make_sprite(TEX_CIRCLE_V, 2, _beam_root, true)
	_beam_muzzle_glow = _make_sprite(TEX_ORB_C, 2, _beam_root, true)

	_beam_arcs = Node2D.new()
	_beam_arcs.z_index = 3
	_beam_arcs.material = _add_mat
	_beam_arcs.draw.connect(_draw_beam_arcs)
	_release_group.add_child(_beam_arcs)

	# Enemy-centered Abyssal Eclipse Sigil & 6-frame VFX Rift/Explosion strip
	_rift_group = Node2D.new()
	_rift_group.name = "RiftLayer"
	_rift_group.z_index = 6
	add_child(_rift_group)

	_rift_circle_v = _make_sprite(TEX_CIRCLE_V, 0, _rift_group, true)
	_rift_circle_c = _make_sprite(TEX_CIRCLE_C, 0, _rift_group, true)
	_rift_eclipse = _make_sprite(TEX_ECLIPSE, 1, _rift_group, true)

	_vfx_sheet = _make_sprite(TEX_VFX_SHEET, 2, _rift_group, true)
	_vfx_sheet.region_enabled = true
	_vfx_sheet.region_rect = Rect2(0.0, 0.0, VFX_FRAME_SIZE, VFX_FRAME_SIZE)

	_explosion_group = Node2D.new()
	_explosion_group.name = "ExplosionLayer"
	_explosion_group.z_index = 7
	add_child(_explosion_group)

	_explosion_void = _make_sprite(_void_tex, 0, _explosion_group, false)
	_explosion_corona = _make_sprite(TEX_CORONA, 1, _explosion_group, true)
	_explosion_core_v = _make_sprite(TEX_ORB_V, 1, _explosion_group, true)
	_explosion_core_c = _make_sprite(TEX_ORB_C, 2, _explosion_group, true)

	_explosion_rings = Node2D.new()
	_explosion_rings.z_index = 3
	_explosion_rings.material = _add_mat
	_explosion_rings.draw.connect(_draw_explosion_rings)
	_explosion_group.add_child(_explosion_rings)

	# Pre-allocated extra enemy rift/explosion slots for multi-target campaign AoE
	_extra_fx_slots.clear()
	for idx in range(EXTRA_TARGET_POOL_SIZE):
		var ex_rift := Node2D.new()
		ex_rift.name = "ExtraRiftLayer_%d" % idx
		ex_rift.z_index = 6
		ex_rift.visible = false
		add_child(ex_rift)
		var ex_cv := _make_sprite(TEX_CIRCLE_V, 0, ex_rift, true)
		var ex_cc := _make_sprite(TEX_CIRCLE_C, 0, ex_rift, true)
		var ex_ec := _make_sprite(TEX_ECLIPSE, 1, ex_rift, true)
		var ex_sheet := _make_sprite(TEX_VFX_SHEET, 2, ex_rift, true)
		ex_sheet.region_enabled = true
		ex_sheet.region_rect = Rect2(0.0, 0.0, VFX_FRAME_SIZE, VFX_FRAME_SIZE)

		var ex_exp := Node2D.new()
		ex_exp.name = "ExtraExplosionLayer_%d" % idx
		ex_exp.z_index = 7
		ex_exp.visible = false
		add_child(ex_exp)
		var ex_void := _make_sprite(_void_tex, 0, ex_exp, false)
		var ex_cor := _make_sprite(TEX_CORONA, 1, ex_exp, true)
		var ex_cor_v := _make_sprite(TEX_ORB_V, 1, ex_exp, true)
		var ex_cor_c := _make_sprite(TEX_ORB_C, 2, ex_exp, true)
		var ex_rings := Node2D.new()
		ex_rings.z_index = 3
		ex_rings.material = _add_mat
		ex_rings.draw.connect(_draw_explosion_rings_on.bind(ex_rings))
		ex_exp.add_child(ex_rings)

		_extra_fx_slots.append({
			"rift_group": ex_rift,
			"circle_v": ex_cv,
			"circle_c": ex_cc,
			"eclipse": ex_ec,
			"vfx_sheet": ex_sheet,
			"explosion_group": ex_exp,
			"void": ex_void,
			"corona": ex_cor,
			"core_v": ex_cor_v,
			"core_c": ex_cor_c,
			"rings": ex_rings,
			"p_sparks": null,
			"p_petals": null,
		})


func _build_banner_layer() -> void:
	_banner_group = Node2D.new()
	_banner_group.name = "EyesBannerLayer"
	_banner_group.z_index = 8
	add_child(_banner_group)

	_banner_art = _make_tex_rect(TEX_EYES, 0, _banner_group)
	_banner_art.material = _cutin_mat

	# Top & bottom ornate gothic gold-violet bars split cleanly at y=540 (zero vertical squashing!)
	_banner_bar_top = _make_sprite(TEX_MOLDURA, 2, _banner_group, false)
	_banner_bar_top.centered = false
	_banner_bar_top.region_enabled = true
	_banner_bar_top.region_rect = Rect2(0.0, 0.0, 1920.0, 540.0)
	_banner_bar_top.offset = Vector2(-960.0, -309.6)
	_banner_bar_top.rotation = MOLDURA_ROT_DELTA
	_banner_bar_top.scale = Vector2(1.045, 1.045)

	_banner_bar_bot = _make_sprite(TEX_MOLDURA, 2, _banner_group, false)
	_banner_bar_bot.centered = false
	_banner_bar_bot.region_enabled = true
	_banner_bar_bot.region_rect = Rect2(0.0, 540.0, 1920.0, 540.0)
	_banner_bar_bot.offset = Vector2(-960.0, -230.1)
	_banner_bar_bot.rotation = MOLDURA_ROT_DELTA
	_banner_bar_bot.scale = Vector2(1.045, 1.045)

	# Slanted title assembly on the dark obsidian-violet nebula right half of the banner
	_banner_title_pivot = Node2D.new()
	_banner_title_pivot.z_index = 3
	_banner_title_pivot.rotation = BANNER_ANGLE_RAD
	_banner_group.add_child(_banner_title_pivot)

	_banner_ornament = Node2D.new()
	_banner_ornament.z_index = 0
	_banner_ornament.draw.connect(_draw_banner_ornament)
	_banner_title_pivot.add_child(_banner_ornament)

	_banner_title_glow = Label.new()
	_style_label(_banner_title_glow, FONT_SERIF, 58, Color(0.78, 0.34, 1.0, 0.50), Color(0.32, 0.08, 0.65, 0.68), 14)
	_banner_title_glow.size = Vector2(820.0, 88.0)
	_banner_title_glow.position = Vector2(-410.0, -56.0)
	_banner_title_glow.material = _add_mat
	_banner_title_pivot.add_child(_banner_title_glow)

	_banner_title = Label.new()
	_style_label(_banner_title, FONT_SERIF, 58, Color("fff3db"), Color("10051e"), 8)
	_banner_title.size = Vector2(820.0, 88.0)
	_banner_title.position = Vector2(-410.0, -57.0)
	_banner_title_pivot.add_child(_banner_title)

	_banner_subtitle = Label.new()
	_style_label(_banner_subtitle, FONT_TITLE, 16, Color("e6bf80"), Color("0c0418"), 5)
	_banner_subtitle.size = Vector2(720.0, 32.0)
	_banner_subtitle.position = Vector2(-360.0, 44.0)
	_banner_subtitle.text = "✦   SUPREMA  ·  SERA NOCTIS   ✦"
	_banner_title_pivot.add_child(_banner_subtitle)


func _style_label(lbl: Label, font: Font, px: int, ink: Color, outline: Color, outline_px: int) -> void:
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", px)
	lbl.add_theme_color_override("font_color", ink)
	lbl.add_theme_color_override("font_outline_color", outline)
	lbl.add_theme_constant_override("outline_size", outline_px)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_particles_layer() -> void:
	_particles_group = Node2D.new()
	_particles_group.name = "ParticlesLayer"
	_particles_group.z_index = 10
	add_child(_particles_group)

	# Deterministic seeded pool of crisp RGBA crimson rose petals (zero black boxes!)
	var rng := RandomNumberGenerator.new()
	rng.seed = 0x594D3_A1
	for i in range(PETAL_POOL_SIZE):
		var sp := _make_sprite(TEX_PETAL_A if (i % 2 == 0) else TEX_PETAL_B, 1 if (i % 3 == 0) else 0, _particles_group, false)
		sp.visible = false
		var ang := float(i) / float(PETAL_POOL_SIZE) * TAU + rng.randf_range(-0.18, 0.18)
		_petals.append({
			"sp": sp,
			"seed": rng.randf_range(0.0, TAU),
			"orbit_angle": ang,
			"orbit_r": rng.randf_range(210.0, 820.0),
			"orbit_speed": rng.randf_range(0.85, 1.85) * (1.0 if i % 4 != 0 else -0.75),
			"scale": rng.randf_range(0.11, 0.25),
			"spin": rng.randf_range(-2.6, 2.6),
			"flutter": rng.randf_range(2.8, 5.4),
			"banner_y": rng.randf_range(-128.0, 128.0),
			"banner_phase": rng.randf_range(0.0, 1.0),
			"beam_lane": rng.randf_range(-115.0, 115.0),
			"beam_phase": rng.randf_range(0.0, 1.0),
			"burst_dir": Vector2.RIGHT.rotated(ang + rng.randf_range(-0.22, 0.22)),
			"burst_speed": rng.randf_range(260.0, 760.0),
			"tint": Color(1.0, rng.randf_range(0.84, 1.0), rng.randf_range(0.88, 1.0), 1.0),
		})

	# Deterministic seeded pool of faceted RGBA amethyst & crimson crystal shards
	for i in range(SHARD_POOL_SIZE):
		var sp := _make_sprite(TEX_SHARD_A if (i % 3 != 0) else TEX_SHARD_C, 1, _particles_group, false)
		sp.visible = false
		var ang := float(i) / float(SHARD_POOL_SIZE) * TAU + rng.randf_range(-0.15, 0.15)
		_shards.append({
			"sp": sp,
			"seed": rng.randf_range(0.0, TAU),
			"orbit_angle": ang,
			"orbit_r": rng.randf_range(190.0, 780.0),
			"orbit_speed": rng.randf_range(0.75, 1.55),
			"scale": rng.randf_range(0.12, 0.28),
			"spin": rng.randf_range(-3.2, 3.2),
			"beam_lane": rng.randf_range(-130.0, 130.0),
			"beam_phase": rng.randf_range(0.0, 1.0),
			"burst_dir": Vector2.RIGHT.rotated(ang + rng.randf_range(-0.18, 0.18)),
			"burst_speed": rng.randf_range(310.0, 880.0),
		})

	# Additive CPUParticles2D for beam plasma embers & explosion radial bursts
	_p_beam_sparks = _make_cpu_particles(
		_spark_tex, 36, 0.44, false, 2, Vector2(1.0, 0.0), 26.0,
		260.0, 620.0, Vector2(0.0, -25.0), 0.22, 0.58,
		Color(1.0, 0.90, 1.0, 0.95), Color(0.68, 0.18, 1.0, 0.0), true
	)
	_p_beam_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_p_beam_sparks.emission_rect_extents = Vector2(280.0, 44.0)

	_p_impact_sparks = _make_cpu_particles(
		_spark_tex, 48, 0.68, true, 3, Vector2(0.0, -1.0), 180.0,
		240.0, 760.0, Vector2(0.0, 120.0), 0.28, 0.85,
		Color(1.0, 0.94, 0.98, 1.0), Color(0.95, 0.18, 0.56, 0.0), true
	)
	_p_impact_sparks.explosiveness = 0.90

	_p_impact_petals = _make_cpu_particles(
		TEX_PETAL_A, 16, 0.85, true, 3, Vector2(0.0, -1.0), 180.0,
		340.0, 760.0, Vector2(0.0, 190.0), 0.09, 0.17,
		Color(1.0, 0.94, 0.96, 0.96), Color(0.86, 0.24, 0.36, 0.0), false
	)
	_p_impact_petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RING
	_p_impact_petals.emission_ring_radius = 160.0
	_p_impact_petals.emission_ring_inner_radius = 110.0
	_p_impact_petals.explosiveness = 0.88
	_p_impact_petals.angular_velocity_min = -180.0
	_p_impact_petals.angular_velocity_max = 180.0

	_p_impact_shards = _make_cpu_particles(
		TEX_SHARD_A, 12, 0.74, true, 3, Vector2(0.0, -1.0), 180.0,
		420.0, 880.0, Vector2(0.0, 170.0), 0.09, 0.18,
		Color(1.0, 0.96, 1.0, 0.96), Color(0.70, 0.36, 1.0, 0.0), false
	)
	_p_impact_shards.emission_shape = CPUParticles2D.EMISSION_SHAPE_RING
	_p_impact_shards.emission_ring_radius = 155.0
	_p_impact_shards.emission_ring_inner_radius = 105.0
	_p_impact_shards.explosiveness = 0.92
	_p_impact_shards.angular_velocity_min = -260.0
	_p_impact_shards.angular_velocity_max = 260.0

	for idx in range(_extra_fx_slots.size()):
		var slot: Dictionary = _extra_fx_slots[idx]
		var ex_sparks := _make_cpu_particles(
			_spark_tex, 32, 0.64, true, 3, Vector2(0.0, -1.0), 180.0,
			210.0, 640.0, Vector2(0.0, 120.0), 0.24, 0.72,
			Color(1.0, 0.94, 0.98, 1.0), Color(0.95, 0.18, 0.56, 0.0), true
		)
		ex_sparks.explosiveness = 0.90
		var ex_petals := _make_cpu_particles(
			TEX_PETAL_A, 12, 0.80, true, 3, Vector2(0.0, -1.0), 180.0,
			280.0, 640.0, Vector2(0.0, 180.0), 0.08, 0.15,
			Color(1.0, 0.94, 0.96, 0.96), Color(0.86, 0.24, 0.36, 0.0), false
		)
		ex_petals.emission_shape = CPUParticles2D.EMISSION_SHAPE_RING
		ex_petals.emission_ring_radius = 135.0
		ex_petals.emission_ring_inner_radius = 90.0
		ex_petals.explosiveness = 0.88
		ex_petals.angular_velocity_min = -180.0
		ex_petals.angular_velocity_max = 180.0
		slot["p_sparks"] = ex_sparks
		slot["p_petals"] = ex_petals


func _make_cpu_particles(
	tex: Texture2D,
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
	p.texture = tex
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = one_shot
	p.emitting = false
	p.z_index = layer
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.gravity = grav
	p.damping_min = 160.0
	p.damping_max = 290.0
	p.scale_amount_min = scale_min
	p.scale_amount_max = scale_max
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	grad.colors = PackedColorArray([col_a, col_a.lerp(col_b, 0.28), col_b])
	p.color_ramp = grad
	if additive:
		p.material = _add_mat
	p.visible = false
	_particles_group.add_child(p)
	return p


func _build_letterbox_layer() -> void:
	_letterbox_top = ColorRect.new()
	_letterbox_top.color = Color(0.020, 0.008, 0.042, 0.96)
	_letterbox_top.position = Vector2.ZERO
	_letterbox_top.size = Vector2(VIEW_SIZE.x, 0.0)
	_letterbox_top.z_index = 12
	_letterbox_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_letterbox_top)

	_letterbox_top_trim = ColorRect.new()
	_letterbox_top_trim.color = Color(0.86, 0.68, 0.40, 0.62)
	_letterbox_top_trim.size = Vector2(VIEW_SIZE.x, 2.0)
	_letterbox_top_trim.z_index = 13
	_letterbox_top_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_letterbox_top_trim)

	_letterbox_bot = ColorRect.new()
	_letterbox_bot.color = Color(0.020, 0.008, 0.042, 0.96)
	_letterbox_bot.position = Vector2(0.0, VIEW_SIZE.y)
	_letterbox_bot.size = Vector2(VIEW_SIZE.x, 0.0)
	_letterbox_bot.z_index = 12
	_letterbox_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_letterbox_bot)

	_letterbox_bot_trim = ColorRect.new()
	_letterbox_bot_trim.color = Color(0.86, 0.68, 0.40, 0.62)
	_letterbox_bot_trim.size = Vector2(VIEW_SIZE.x, 2.0)
	_letterbox_bot_trim.z_index = 13
	_letterbox_bot_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_letterbox_bot_trim)


func _build_flash_layer() -> void:
	_flash_rect = ColorRect.new()
	_flash_rect.color = Color(0.88, 0.36, 1.0, 0.0)
	_flash_rect.position = Vector2.ZERO
	_flash_rect.size = VIEW_SIZE
	_flash_rect.z_index = 14
	_flash_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flash_rect.material = _add_mat
	_flash_rect.visible = false
	add_child(_flash_rect)


# ==============================================================================
# PUBLIC API CONTRACT
# ==============================================================================

func set_speed_scale(spd: float) -> void:
	_speed_scale = clampf(spd, 0.5, 3.0)


func play(sera_palm: Vector2, enemy_pos: Vector2, skill_name: String = "Réquiem do Véu Abissal", damage_preview: int = 25, extra_enemy_positions: Array = []) -> void:
	stop_and_reset()

	_sera_palm_world = sera_palm
	_enemy_pos_world = enemy_pos
	_extra_enemy_world.clear()
	_extra_enemy_screen.clear()
	for ep in extra_enemy_positions:
		if ep is Vector2 and _extra_enemy_world.size() < EXTRA_TARGET_POOL_SIZE:
			_extra_enemy_world.append(ep)
			_extra_enemy_screen.append(ep)
	_skill_name = skill_name if not skill_name.is_empty() else "Réquiem do Véu Abissal"
	_damage_preview = damage_preview
	_banner_title.text = _skill_name
	_banner_title_glow.text = _skill_name

	_reduced_run = _is_reduced_motion()
	if _reduced_run:
		_t_banner = RED_T_BANNER
		_t_channel = RED_T_CHANNEL
		_t_release = RED_T_RELEASE
		_t_impact = RED_T_IMPACT
		_duration = RED_T_END
	else:
		_t_banner = STD_T_BANNER
		_t_channel = STD_T_CHANNEL
		_t_release = STD_T_RELEASE
		_t_impact = STD_T_IMPACT
		_duration = STD_T_END

	_playing = true
	_elapsed = 0.0
	_impact_emitted = false
	visible = true

	_refresh_screen_anchors()
	_enter_phase("darken")
	_evaluate_frame(0.0)


func is_playing() -> bool:
	return _playing


func stop_and_reset() -> void:
	_playing = false
	_elapsed = 0.0
	_phase = "idle"
	_impact_emitted = false
	_veil_alpha = 0.0
	_channel_charge_cur = 0.0
	_beam_progress_cur = 0.0
	_beam_intensity_cur = 0.0
	_explosion_u_cur = -1.0
	_banner_title_alpha = 0.0
	_active_petal_count = 0
	_active_shard_count = 0

	if is_instance_valid(_veil_tex):
		_veil_tex.visible = false
		_veil_tex.modulate.a = 0.0
	if is_instance_valid(_veil_mist):
		_veil_mist.visible = false
		_veil_mist.modulate.a = 0.0
	if is_instance_valid(_palm_mist_halo):
		_palm_mist_halo.visible = false
	if is_instance_valid(_palm_mist_core):
		_palm_mist_core.visible = false
	if is_instance_valid(_banner_group):
		_banner_group.visible = false
	if is_instance_valid(_channel_group):
		_channel_group.visible = false
	if is_instance_valid(_release_group):
		_release_group.visible = false
	if is_instance_valid(_rift_group):
		_rift_group.visible = false
	if is_instance_valid(_explosion_group):
		_explosion_group.visible = false
	if is_instance_valid(_flash_rect):
		_flash_rect.visible = false
		_flash_rect.color.a = 0.0

	_set_letterbox(0.0)

	for item in _petals:
		var sp: Sprite2D = item["sp"]
		if is_instance_valid(sp):
			sp.visible = false
	for item in _shards:
		var sp: Sprite2D = item["sp"]
		if is_instance_valid(sp):
			sp.visible = false
	for p in [_p_beam_sparks, _p_impact_sparks, _p_impact_petals, _p_impact_shards]:
		if is_instance_valid(p):
			p.emitting = false
			p.visible = false

	_extra_enemy_world.clear()
	_extra_enemy_screen.clear()
	for slot in _extra_fx_slots:
		var ex_rift: Node2D = slot.get("rift_group") as Node2D
		if is_instance_valid(ex_rift):
			ex_rift.visible = false
		var ex_exp: Node2D = slot.get("explosion_group") as Node2D
		if is_instance_valid(ex_exp):
			ex_exp.visible = false
		var ex_sp: CPUParticles2D = slot.get("p_sparks") as CPUParticles2D
		if is_instance_valid(ex_sp):
			ex_sp.emitting = false
			ex_sp.visible = false
		var ex_pt: CPUParticles2D = slot.get("p_petals") as CPUParticles2D
		if is_instance_valid(ex_pt):
			ex_pt.emitting = false
			ex_pt.visible = false

	visible = false


func get_debug_state() -> Dictionary:
	return {
		"playing": _playing,
		"elapsed": _elapsed,
		"duration": _duration,
		"speed_scale": _speed_scale,
		"extra_targets": _extra_enemy_world.size(),
		"phase": _phase,
		"impact_emitted": _impact_emitted,
		"veil_alpha": _veil_alpha,
		"banner_visible": is_instance_valid(_banner_group) and _banner_group.visible,
		"channel_visible": is_instance_valid(_channel_group) and _channel_group.visible,
		"beam_visible": is_instance_valid(_release_group) and _release_group.visible,
		"explosion_visible": is_instance_valid(_explosion_group) and _explosion_group.visible,
		"petal_count": _active_petal_count,
		"shard_count": _active_shard_count,
		"reduced_motion": _reduced_run if _playing else _is_reduced_motion(),
	}


# ==============================================================================
# FRAME UPDATE & PHASE ORCHESTRATION
# ==============================================================================

func _process(delta: float) -> void:
	if not _playing:
		return
	var dt := clampf(delta, 0.0, 0.05) * _speed_scale
	_elapsed += dt
	_refresh_screen_anchors()

	# Ordered phase transitions (strictly once per phase)
	if _elapsed >= _t_banner and _phase == "darken":
		_enter_phase("eyes_banner")
	if _elapsed >= _t_channel and _phase == "eyes_banner":
		_enter_phase("channel")
	if _elapsed >= _t_release and _phase == "channel":
		_enter_phase("release")
	if _elapsed >= _t_impact and not _impact_emitted:
		_impact_emitted = true
		_enter_phase("explosion")
		impact_reached.emit()

	if _elapsed >= _duration:
		_elapsed = _duration
		_evaluate_frame(_elapsed)
		_playing = false
		_phase = "idle"
		stop_and_reset()
		phase_changed.emit("idle")
		finished.emit()
		return

	_evaluate_frame(_elapsed)


func _enter_phase(next_phase: String) -> void:
	if _phase == next_phase:
		return
	_phase = next_phase
	phase_changed.emit(next_phase)

	match next_phase:
		"darken":
			_play_sfx("ego_ult", 0.04)
		"eyes_banner":
			_play_sfx("cutin", 0.03)
		"channel":
			_play_sfx("epiphany", 0.0)
		"release":
			_play_sfx("weak_break", 0.05)
			if is_instance_valid(_p_beam_sparks):
				_p_beam_sparks.visible = true
				_p_beam_sparks.amount = 18 if _reduced_run else 36
				_p_beam_sparks.restart()
				_p_beam_sparks.emitting = true
		"explosion":
			_play_sfx("breakdown", 0.06)
			_play_sfx("slash", 0.08)
			if is_instance_valid(_p_beam_sparks):
				_p_beam_sparks.emitting = false
			_fire_impact_bursts()


func _fire_impact_bursts() -> void:
	var scale_amt := 0.45 if _reduced_run else 1.0
	if is_instance_valid(_p_impact_sparks):
		_p_impact_sparks.position = _enemy_pos_screen
		_p_impact_sparks.amount = maxi(10, int(round(48.0 * scale_amt)))
		_p_impact_sparks.visible = true
		_p_impact_sparks.restart()
		_p_impact_sparks.emitting = true
	if is_instance_valid(_p_impact_petals):
		_p_impact_petals.position = _enemy_pos_screen
		_p_impact_petals.amount = maxi(6, int(round(18.0 * scale_amt)))
		_p_impact_petals.visible = true
		_p_impact_petals.restart()
		_p_impact_petals.emitting = true
	if is_instance_valid(_p_impact_shards):
		_p_impact_shards.position = _enemy_pos_screen
		_p_impact_shards.amount = maxi(5, int(round(14.0 * scale_amt)))
		_p_impact_shards.visible = true
		_p_impact_shards.restart()
		_p_impact_shards.emitting = true

	for i in range(mini(_extra_enemy_screen.size(), _extra_fx_slots.size())):
		var ex_pos: Vector2 = _extra_enemy_screen[i]
		var slot: Dictionary = _extra_fx_slots[i]
		var ex_sp: CPUParticles2D = slot.get("p_sparks") as CPUParticles2D
		if is_instance_valid(ex_sp):
			ex_sp.position = ex_pos
			ex_sp.amount = maxi(8, int(round(32.0 * scale_amt)))
			ex_sp.visible = true
			ex_sp.restart()
			ex_sp.emitting = true
		var ex_pt: CPUParticles2D = slot.get("p_petals") as CPUParticles2D
		if is_instance_valid(ex_pt):
			ex_pt.position = ex_pos
			ex_pt.amount = maxi(4, int(round(12.0 * scale_amt)))
			ex_pt.visible = true
			ex_pt.restart()
			ex_pt.emitting = true


func _play_sfx(sfx_name: String, jitter: float = 0.05) -> void:
	if not is_inside_tree():
		return
	var tree := get_tree()
	if tree == null or tree.root == null:
		return
	var am := tree.root.get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("play"):
		am.call("play", sfx_name, absf(jitter))


func _is_reduced_motion() -> bool:
	if not is_inside_tree():
		return false
	var tree := get_tree()
	if tree == null or tree.root == null:
		return false
	var gs := tree.root.get_node_or_null("/root/GameState")
	return gs != null and bool(gs.get("reduced_motion"))


func _refresh_screen_anchors() -> void:
	var palm_w := _sera_palm_world
	var enemy_w := _enemy_pos_world
	var parent := get_parent()
	var cam_node: Node = null
	if parent != null:
		if parent.has_method("get_requiem_sera_palm"):
			var live_stage_p: Variant = parent.call("get_requiem_sera_palm")
			if live_stage_p is Vector2 and live_stage_p != Vector2.ZERO:
				palm_w = live_stage_p
		else:
			# Track live Sera palm pose during release if hosted inside Duel
			var sera_node: Variant = parent.get("sera")
			if sera_node is Object and is_instance_valid(sera_node) and sera_node.has_method("get_palm_point"):
				var live_p: Variant = sera_node.call("get_palm_point")
				if live_p is Vector2 and live_p != Vector2.ZERO:
					palm_w = live_p + Vector2(22.0, -8.0)
		cam_node = parent.get_node_or_null("CombatCamera")

	if cam_node != null and cam_node.has_method("world_to_screen"):
		_sera_palm_screen = cam_node.call("world_to_screen", palm_w)
		_enemy_pos_screen = cam_node.call("world_to_screen", enemy_w)
		_extra_enemy_screen.resize(_extra_enemy_world.size())
		for i in range(_extra_enemy_world.size()):
			_extra_enemy_screen[i] = cam_node.call("world_to_screen", _extra_enemy_world[i])
		return
	_sera_palm_screen = palm_w
	_enemy_pos_screen = enemy_w
	_extra_enemy_screen.resize(_extra_enemy_world.size())
	for i in range(_extra_enemy_world.size()):
		_extra_enemy_screen[i] = _extra_enemy_world[i]


# ==============================================================================
# DETERMINISTIC 5-BEAT CHOREOGRAPHY EVALUATION
# ==============================================================================

func _evaluate_frame(t: float) -> void:
	_update_veil_and_letterbox(t)
	_update_eyes_banner(t)
	_update_channel_vista(t)
	_update_release_and_explosion(t)
	_update_managed_petals_and_shards(t)
	_update_impact_flash(t)


func _update_veil_and_letterbox(t: float) -> void:
	var peak_veil := 0.58 if _reduced_run else 0.72
	var fade_in := smoothstep(0.0, _t_banner * 0.92, t)
	var return_start := _t_impact + (_duration - _t_impact) * 0.28
	var return_end := _duration - 0.04

	# Ease veil slightly at impact so floating combat numbers (-27, QUEBRA!, +3 Vulnerável) stay razor sharp
	var veil_a := peak_veil * fade_in
	if t >= _t_impact:
		var post_drop := smoothstep(_t_impact, return_start, t)
		var post_fade := smoothstep(return_start, return_end, t)
		veil_a = lerpf(peak_veil, peak_veil * 0.52, post_drop) * (1.0 - post_fade)
	_veil_alpha = clampf(veil_a, 0.0, 0.78)

	_veil_tex.visible = _veil_alpha > 0.004
	_veil_tex.modulate = Color(0.18, 0.08, 0.30, _veil_alpha)

	var mist_a := 0.0
	if t < _t_channel:
		mist_a = smoothstep(0.06, _t_banner, t) * (0.26 if _reduced_run else 0.42)
	elif t >= _t_release:
		mist_a = (1.0 - smoothstep(_t_impact + 0.12, return_end, t)) * (0.28 if _reduced_run else 0.48)
	_veil_mist.visible = mist_a > 0.005
	_veil_mist.modulate = Color(0.76, 0.26, 1.0, mist_a)

	# Rising violet-crimson aura at Sera's palm during Beat 1 & Beat 2 (live arena visible behind cut-in)
	var palm_aura := 0.0
	if t < _t_channel:
		palm_aura = smoothstep(0.04, _t_banner * 0.9, t) * (1.0 - smoothstep(_t_channel - 0.10, _t_channel, t))
	if palm_aura > 0.01:
		var pulse := 1.0 if _reduced_run else (0.90 + 0.10 * sin(t * 7.5))
		_palm_mist_halo.visible = true
		_palm_mist_halo.position = _sera_palm_screen
		_palm_mist_halo.scale = Vector2.ONE * lerpf(0.65, 1.35, palm_aura) * pulse
		_palm_mist_halo.modulate = Color(0.72, 0.28, 1.0, 0.56 * palm_aura)
		_palm_mist_core.visible = true
		_palm_mist_core.position = _sera_palm_screen
		_palm_mist_core.scale = Vector2.ONE * lerpf(0.32, 0.72, palm_aura) * pulse
		_palm_mist_core.modulate = Color(1.0, 0.26, 0.62, 0.62 * palm_aura)
	else:
		_palm_mist_halo.visible = false
		_palm_mist_core.visible = false

	# Gothic letterbox bar height choreography
	var lb_h := 0.0
	var lb_base := 46.0 if _reduced_run else 56.0
	var lb_channel := 62.0 if _reduced_run else 74.0
	if t < _t_banner:
		lb_h = lb_base * _ease_out_cubic(clampf(t / maxf(_t_banner * 0.85, 0.01), 0.0, 1.0))
	elif t < _t_channel:
		lb_h = lerpf(lb_base, lb_channel, smoothstep(_t_channel - 0.12, _t_channel, t))
	elif t < _t_release:
		lb_h = lerpf(lb_channel, lb_base, smoothstep(_t_release - 0.14, _t_release, t))
	elif t < return_start:
		lb_h = lb_base
	else:
		var retract := _ease_in_out_cubic(clampf((t - return_start) / maxf(return_end - return_start, 0.01), 0.0, 1.0))
		lb_h = lb_base * (1.0 - retract)
	_set_letterbox(lb_h)


func _set_letterbox(h: float) -> void:
	var vis := h > 0.5
	_letterbox_top.visible = vis
	_letterbox_top_trim.visible = vis
	_letterbox_bot.visible = vis
	_letterbox_bot_trim.visible = vis
	if not vis:
		return
	_letterbox_top.position = Vector2.ZERO
	_letterbox_top.size = Vector2(VIEW_SIZE.x, h)
	_letterbox_top_trim.position = Vector2(0.0, h - 1.5)
	_letterbox_bot.position = Vector2(0.0, VIEW_SIZE.y - h)
	_letterbox_bot.size = Vector2(VIEW_SIZE.x, h)
	_letterbox_bot_trim.position = Vector2(0.0, VIEW_SIZE.y - h)


func _update_eyes_banner(t: float) -> void:
	var b_start := _t_banner
	var b_end := _t_channel + (0.04 if not _reduced_run else 0.02)
	if t < b_start or t > b_end:
		_banner_group.visible = false
		return

	_banner_group.visible = true
	var dur := maxf(b_end - b_start, 0.01)
	var u := clampf((t - b_start) / dur, 0.0, 1.0)

	var open_amt: float
	var fade_a: float
	var slide_art: float
	var bar_slide: float
	var zoom_amt: float
	var sheen_p: float

	if _reduced_run:
		open_amt = 1.0
		fade_a = smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.82, 1.0, u))
		slide_art = 0.0
		bar_slide = 0.0
		zoom_amt = 1.02
		sheen_p = -0.35
	else:
		var enter_u := _ease_out_quart(clampf(u / 0.17, 0.0, 1.0))
		var exit_u := _ease_in_cubic(clampf((u - 0.86) / 0.14, 0.0, 1.0))
		open_amt = clampf(enter_u * (1.0 - exit_u), 0.0, 1.0)
		fade_a = clampf(smoothstep(0.0, 0.06, u) * (1.0 - smoothstep(0.90, 1.0, u)), 0.0, 1.0)
		slide_art = lerpf(-84.0, 14.0, _ease_out_cubic(clampf(u / 0.28, 0.0, 1.0))) + u * 16.0
		bar_slide = lerpf(320.0, 0.0, enter_u) + exit_u * 260.0
		zoom_amt = lerpf(0.98, 1.075, u)
		sheen_p = lerpf(-0.18, 1.38, smoothstep(0.10, 0.88, u))

	_cutin_mat.set_shader_parameter("open_amount", open_amt)
	_cutin_mat.set_shader_parameter("band_center_y_px", BANNER_CENTER_Y)
	_cutin_mat.set_shader_parameter("band_half_h_px", BANNER_HALF_H)
	_cutin_mat.set_shader_parameter("band_slope", BANNER_SLOPE)
	_cutin_mat.set_shader_parameter("slide_offset_px", slide_art)
	_cutin_mat.set_shader_parameter("zoom_amount", zoom_amt)
	_cutin_mat.set_shader_parameter("iris_glow", 0.95 if _reduced_run else lerpf(1.05, 1.72, smoothstep(0.15, 0.72, u)))
	_cutin_mat.set_shader_parameter("sheen_pos", sheen_p)
	_cutin_mat.set_shader_parameter("streak_strength", 0.20 if _reduced_run else 0.95)
	_cutin_mat.set_shader_parameter("flow_time", t)
	_cutin_mat.set_shader_parameter("fade_alpha", fade_a)

	# Lock ornate top/bottom gothic bars pixel-for-pixel along the -5.50 deg diagonal edges
	var half_cur := BANNER_HALF_H * open_amt
	var diag_vec := Vector2(cos(BANNER_ANGLE_RAD), sin(BANNER_ANGLE_RAD))
	_banner_bar_top.position = Vector2(960.0, BANNER_CENTER_Y - half_cur) - diag_vec * bar_slide
	_banner_bar_bot.position = Vector2(960.0, BANNER_CENTER_Y + half_cur) + diag_vec * bar_slide
	_banner_bar_top.modulate = Color(1.0, 0.98, 1.0, fade_a)
	_banner_bar_bot.modulate = Color(1.0, 0.98, 1.0, fade_a)

	# Title assembly locked along right-side dark violet nebula pocket (x=1470, zero eye overlap!)
	var title_x := 1470.0 + (0.0 if _reduced_run else lerpf(78.0, 0.0, _ease_out_quart(clampf((u - 0.06) / 0.24, 0.0, 1.0))))
	var title_y := BANNER_CENTER_Y + (title_x - 960.0) * BANNER_SLOPE + 2.0
	_banner_title_pivot.position = Vector2(title_x, title_y)
	_banner_title_alpha = smoothstep(0.08, 0.24, u) * (1.0 - smoothstep(0.84, 0.98, u)) * fade_a
	_banner_title_pivot.modulate = Color(1.0, 1.0, 1.0, _banner_title_alpha)
	_banner_ornament.queue_redraw()


func _update_channel_vista(t: float) -> void:
	var c_start := _t_channel - 0.05
	var c_end := _t_release + (0.06 if not _reduced_run else 0.02)
	if t < c_start or t > c_end:
		_channel_group.visible = false
		return

	_channel_group.visible = true
	var dur := maxf(_t_release - _t_channel, 0.01)
	var u := clampf((t - _t_channel) / dur, 0.0, 1.0)
	var enter_a := smoothstep(c_start, _t_channel + 0.14, t)
	var exit_wipe := smoothstep(_t_release - 0.18, c_end, t) if not _reduced_run else 0.0
	var exit_fade := (1.0 - smoothstep(_t_release - 0.14, c_end, t)) if _reduced_run else (1.0 - smoothstep(_t_release, c_end, t))

	var zoom_amt := 1.015 if _reduced_run else lerpf(1.00, 1.062, _ease_in_out_sine(u))
	var charge := smoothstep(0.05, 0.95, u)
	_channel_charge_cur = charge

	_channel_mat.set_shader_parameter("flow_time", t)
	_channel_mat.set_shader_parameter("wind_strength", 0.0 if _reduced_run else lerpf(0.95, 1.38, charge))
	_channel_mat.set_shader_parameter("charge_level", charge * (0.65 if _reduced_run else 1.25))
	_channel_mat.set_shader_parameter("zoom_amount", zoom_amt)
	_channel_mat.set_shader_parameter("zoom_pivot", CHANNEL_ZOOM_PIVOT)
	_channel_mat.set_shader_parameter("vignette_strength", 0.70)
	_channel_mat.set_shader_parameter("rift_wipe", exit_wipe)
	_channel_mat.set_shader_parameter("fade_alpha", enter_a * exit_fade)

	# Compute exact zoomed screen positions of the painted abyssal vortex & Sera's outstretched hand
	var vortex_screen_uv := CHANNEL_ZOOM_PIVOT + (CHANNEL_VORTEX_UV - CHANNEL_ZOOM_PIVOT) * zoom_amt
	var hand_screen_uv := CHANNEL_ZOOM_PIVOT + (CHANNEL_HAND_UV - CHANNEL_ZOOM_PIVOT) * zoom_amt
	_channel_vortex_pos = vortex_screen_uv * VIEW_SIZE
	_channel_hand_pos = hand_screen_uv * VIEW_SIZE

	var sigil_vis := enter_a * (1.0 - smoothstep(0.86, 1.02, u))
	var spin_t := 0.0 if _reduced_run else (t - _t_channel)

	# Contracting ornate cathedral rose-window Abyssal Eclipse Sigil centered on vortex core
	var contract := _ease_in_cubic(charge)
	var ec_scale := lerpf(0.68, 0.36, contract)
	_channel_eclipse.position = _channel_vortex_pos
	_channel_eclipse.scale = Vector2.ONE * ec_scale
	_channel_eclipse.rotation = spin_t * 0.68
	_channel_eclipse.modulate = Color(1.0, 0.90, 1.0, sigil_vis * lerpf(0.54, 0.92, charge))

	_channel_ring_v.position = _channel_vortex_pos
	_channel_ring_v.scale = Vector2.ONE * lerpf(1.42, 0.76, contract)
	_channel_ring_v.rotation = -spin_t * 1.15
	_channel_ring_v.modulate = Color(0.82, 0.42, 1.0, sigil_vis * lerpf(0.45, 0.85, charge))

	_channel_ring_c.position = _channel_vortex_pos
	_channel_ring_c.scale = Vector2.ONE * lerpf(1.06, 0.54, contract)
	_channel_ring_c.rotation = spin_t * 1.55
	_channel_ring_c.modulate = Color(1.0, 0.24, 0.62, sigil_vis * lerpf(0.38, 0.82, charge))

	# Companion arcane seal hovering right around Sera's outstretched chained fingertips
	_channel_hand_sigil.position = _channel_hand_pos
	_channel_hand_sigil.scale = Vector2(0.58, 0.44) * lerpf(0.82, 1.12, charge)
	_channel_hand_sigil.rotation = -0.35 - spin_t * 1.25
	_channel_hand_sigil.modulate = Color(1.0, 0.34, 0.76, sigil_vis * lerpf(0.30, 0.68, charge))

	var core_pulse := 1.0 if _reduced_run else (0.90 + 0.10 * sin(t * 13.0))
	_channel_vortex_halo.position = _channel_vortex_pos
	_channel_vortex_halo.scale = Vector2.ONE * lerpf(1.25, 2.25, charge) * core_pulse
	_channel_vortex_halo.modulate = Color(0.76, 0.24, 1.0, sigil_vis * lerpf(0.38, 0.86, charge))

	_channel_vortex_core.position = _channel_vortex_pos
	_channel_vortex_core.scale = Vector2.ONE * lerpf(0.48, 1.22, charge) * core_pulse
	_channel_vortex_core.modulate = Color(1.0, 0.62, 0.90, sigil_vis * lerpf(0.48, 0.96, charge))

	_channel_tendrils.modulate.a = sigil_vis
	_channel_tendrils.queue_redraw()


func _update_release_and_explosion(t: float) -> void:
	var beam_end := _t_impact + (0.08 if _reduced_run else 0.11)
	var show_beam := t >= _t_release and t <= beam_end

	# --- Beat 4: Abyssal Veil Torrent Beam ---
	if show_beam:
		_release_group.visible = true
		var rel_dur := maxf(_t_impact - _t_release, 0.01)
		var u_rel := clampf((t - _t_release) / rel_dur, 0.0, 1.0)
		var post_collapse := smoothstep(_t_impact, beam_end, t)

		var delta_vec := _enemy_pos_screen - _sera_palm_screen
		var dist := maxf(delta_vec.length(), 160.0)
		var ang := delta_vec.angle()

		_beam_root.position = _sera_palm_screen
		_beam_root.rotation = ang

		var beam_h := 340.0 if _reduced_run else 430.0
		var beam_len := dist + 145.0
		_beam_rect.position = Vector2(-24.0, -beam_h * 0.5)
		_beam_rect.size = Vector2(beam_len, beam_h)

		var prog := 1.0 if _reduced_run else _ease_out_cubic(clampf(u_rel / 0.28, 0.0, 1.0))
		var swell := lerpf(0.62, 1.16, _ease_out_quad(u_rel)) * lerpf(1.0, 0.18, post_collapse)
		var intens := smoothstep(0.0, 0.12, u_rel) * (1.0 - post_collapse) * (0.90 if _reduced_run else 1.24)
		_beam_progress_cur = prog
		_beam_intensity_cur = intens

		_beam_mat.set_shader_parameter("flow_time", t)
		_beam_mat.set_shader_parameter("beam_progress", prog)
		_beam_mat.set_shader_parameter("beam_width", clampf(swell, 0.08, 1.4))
		_beam_mat.set_shader_parameter("intensity", clampf(intens, 0.0, 1.8))
		_beam_mat.set_shader_parameter("motion_scale", 0.25 if _reduced_run else 1.0)

		_beam_bloom.position = Vector2(dist * 0.52 * prog, 0.0)
		_beam_bloom.scale = Vector2(beam_len * prog / maxf(float(TEX_ORB_V.get_width()), 1.0), 1.18 * swell)
		_beam_bloom.modulate = Color(0.68, 0.18, 1.0, 0.36 * intens)

		var m_pulse := 1.0 if _reduced_run else (0.92 + 0.08 * sin(t * 22.0))
		_beam_muzzle_sigil.position = Vector2(30.0, 0.0)
		_beam_muzzle_sigil.scale = Vector2(0.28, 0.62) * lerpf(0.80, 1.08, u_rel) * (1.0 - post_collapse * 0.6)
		_beam_muzzle_sigil.rotation = 0.0 if _reduced_run else (t * 2.4)
		_beam_muzzle_sigil.modulate = Color(0.92, 0.46, 1.0, 0.80 * (1.0 - post_collapse))

		_beam_muzzle_glow.position = Vector2(22.0, 0.0)
		_beam_muzzle_glow.scale = Vector2.ONE * lerpf(0.75, 1.22, u_rel) * m_pulse * (1.0 - post_collapse)
		_beam_muzzle_glow.modulate = Color(1.0, 0.38, 0.78, 0.86 * (1.0 - post_collapse))

		if is_instance_valid(_p_beam_sparks):
			_p_beam_sparks.position = _sera_palm_screen.lerp(_enemy_pos_screen, 0.50 * prog)
			_p_beam_sparks.rotation = ang
			_p_beam_sparks.emitting = (t < _t_impact)

		_beam_arcs.queue_redraw()
	else:
		_release_group.visible = false
		_beam_intensity_cur = 0.0
		if is_instance_valid(_p_beam_sparks):
			_p_beam_sparks.emitting = false

	# --- Shared Enemy Dimensional Rift (Beat 4) -> Shattering Eclipse & 6-Frame VFX Strip (Beat 5) ---
	var show_rift := t >= _t_release and t < _duration - 0.04
	if show_rift:
		_rift_group.visible = true
		_rift_group.position = _enemy_pos_screen
		var spin_t := 0.0 if _reduced_run else (t - _t_release)

		if t < _t_impact:
			var u_r := clampf((t - _t_release) / maxf(_t_impact - _t_release, 0.01), 0.0, 1.0)
			var open_s := _ease_out_back_soft(u_r)
			_rift_eclipse.scale = Vector2.ONE * lerpf(0.24, 0.66, open_s)
			_rift_eclipse.rotation = spin_t * 0.95
			_rift_eclipse.modulate = Color(1.0, 0.84, 0.98, lerpf(0.35, 0.86, u_r))

			_rift_circle_v.scale = Vector2.ONE * lerpf(0.65, 1.38, open_s)
			_rift_circle_v.rotation = -spin_t * 1.45
			_rift_circle_v.modulate = Color(0.76, 0.30, 1.0, lerpf(0.26, 0.72, u_r))

			_rift_circle_c.scale = Vector2.ONE * lerpf(0.42, 1.02, open_s)
			_rift_circle_c.rotation = spin_t * 1.85
			_rift_circle_c.modulate = Color(1.0, 0.20, 0.52, lerpf(0.24, 0.72, u_r))

			# requiem_vfx_sheet.png frames 0..2: dimensional rift opening over Predator!
			var f_idx := clampi(int(floor(u_r * 3.0)), 0, 2)
			_vfx_sheet.region_rect = Rect2(float(f_idx) * VFX_FRAME_SIZE, 0.0, VFX_FRAME_SIZE, VFX_FRAME_SIZE)
			_vfx_sheet.scale = Vector2.ONE * lerpf(0.48, 0.74, u_r)
			_vfx_sheet.rotation = 0.0 if _reduced_run else sin(u_r * PI) * 0.08
			_vfx_sheet.modulate = Color(1.0, 0.84, 1.0, smoothstep(0.04, 0.22, u_r) * 0.86)
		else:
			var exp_dur := maxf(_duration - _t_impact, 0.01)
			var u_e := clampf((t - _t_impact) / exp_dur, 0.0, 1.0)
			var shatter_s := _ease_out_cubic(clampf(u_e / 0.68, 0.0, 1.0))
			var sigil_a := 1.0 - smoothstep(0.22, 0.82, u_e)

			_rift_eclipse.scale = Vector2.ONE * lerpf(0.68, 1.24, shatter_s)
			_rift_eclipse.rotation = spin_t * 1.35
			_rift_eclipse.modulate = Color(1.0, 0.76, 0.90, sigil_a * 0.82)

			_rift_circle_v.scale = Vector2.ONE * lerpf(1.38, 2.15, shatter_s)
			_rift_circle_v.rotation = -spin_t * 1.65
			_rift_circle_v.modulate = Color(0.78, 0.30, 1.0, sigil_a * 0.56)

			_rift_circle_c.scale = Vector2.ONE * lerpf(1.02, 1.78, shatter_s)
			_rift_circle_c.rotation = spin_t * 2.15
			_rift_circle_c.modulate = Color(1.0, 0.22, 0.50, sigil_a * 0.62)

			# requiem_vfx_sheet.png frames 3..5: massive abyssal explosion blasting outward!
			var sheet_u := clampf(u_e / 0.76, 0.0, 1.0)
			var f_idx := clampi(3 + int(floor(sheet_u * 3.0)), 3, 5)
			var sheet_a := 1.0 - smoothstep(0.46, 0.86, u_e)
			_vfx_sheet.region_rect = Rect2(float(f_idx) * VFX_FRAME_SIZE, 0.0, VFX_FRAME_SIZE, VFX_FRAME_SIZE)
			_vfx_sheet.scale = Vector2.ONE * lerpf(0.78, 1.16, _ease_out_quad(sheet_u))
			_vfx_sheet.rotation = 0.0
			_vfx_sheet.modulate = Color(1.0, 0.86, 0.98, sheet_a * 0.86)
	else:
		_rift_group.visible = false

	# --- Beat 5: Dedicated Explosion Dark Eclipse Core, Corona & Shockwave Rings ---
	if t >= _t_impact and t < _duration - 0.02:
		_explosion_group.visible = true
		_explosion_group.position = _enemy_pos_screen
		var u_exp := clampf((t - _t_impact) / maxf(_duration - _t_impact, 0.01), 0.0, 1.0)
		_explosion_u_cur = u_exp

		# True pitch-obsidian Abyssal Eclipse void core preserves rich gothic contrast!
		var void_a := (1.0 - smoothstep(0.14, 0.56, u_exp)) * (0.65 if _reduced_run else 0.92)
		_explosion_void.scale = Vector2.ONE * lerpf(0.72, 1.55, _ease_out_cubic(minf(u_exp * 1.8, 1.0)))
		_explosion_void.modulate = Color(1.0, 1.0, 1.0, void_a)

		var corona_u := clampf(u_exp / 0.65, 0.0, 1.0)
		var corona_a := (1.0 - smoothstep(0.16, 0.72, u_exp)) * (0.50 if _reduced_run else 0.78)
		_explosion_corona.scale = Vector2.ONE * lerpf(0.55, 2.15, _ease_out_cubic(corona_u))
		_explosion_corona.rotation = 0.0 if _reduced_run else (u_exp * 1.4)
		_explosion_corona.modulate = Color(1.0, 0.34, 0.76, corona_a)

		var core_a := (1.0 - smoothstep(0.05, 0.42, u_exp)) * (0.48 if _reduced_run else 0.72)
		_explosion_core_v.scale = Vector2.ONE * lerpf(2.2, 3.6, _ease_out_quad(minf(u_exp * 2.2, 1.0)))
		_explosion_core_v.modulate = Color(0.68, 0.16, 1.0, core_a * 0.55)
		_explosion_core_c.scale = Vector2.ONE * lerpf(1.05, 1.95, _ease_out_quad(minf(u_exp * 2.4, 1.0)))
		_explosion_core_c.modulate = Color(1.0, 0.56, 0.82, core_a * 0.76)

		_explosion_rings.queue_redraw()
	else:
		_explosion_group.visible = false
		_explosion_u_cur = -1.0

	# Mirror Beat 4 rift & Beat 5 abyssal explosion onto extra enemies in multi-enemy encounters
	_update_extra_targets_fx(t, show_rift)


func _update_extra_targets_fx(_t: float, show_rift: bool) -> void:
	var active_count := mini(_extra_enemy_screen.size(), _extra_fx_slots.size())
	for i in range(_extra_fx_slots.size()):
		var slot: Dictionary = _extra_fx_slots[i]
		var ex_rift: Node2D = slot["rift_group"]
		var ex_exp: Node2D = slot["explosion_group"]
		if i >= active_count:
			ex_rift.visible = false
			ex_exp.visible = false
			continue
		var pos: Vector2 = _extra_enemy_screen[i]
		if show_rift:
			ex_rift.visible = true
			ex_rift.position = pos
			var ex_ec: Sprite2D = slot["eclipse"]
			var ex_cv: Sprite2D = slot["circle_v"]
			var ex_cc: Sprite2D = slot["circle_c"]
			var ex_sheet: Sprite2D = slot["vfx_sheet"]
			ex_ec.scale = _rift_eclipse.scale * 0.92
			ex_ec.rotation = -_rift_eclipse.rotation * 0.95 + float(i + 1) * 0.55
			ex_ec.modulate = _rift_eclipse.modulate
			ex_cv.scale = _rift_circle_v.scale * 0.92
			ex_cv.rotation = -_rift_circle_v.rotation
			ex_cv.modulate = _rift_circle_v.modulate
			ex_cc.scale = _rift_circle_c.scale * 0.92
			ex_cc.rotation = -_rift_circle_c.rotation
			ex_cc.modulate = _rift_circle_c.modulate
			ex_sheet.region_rect = _vfx_sheet.region_rect
			ex_sheet.scale = _vfx_sheet.scale * 0.90
			ex_sheet.rotation = -_vfx_sheet.rotation
			ex_sheet.modulate = _vfx_sheet.modulate
		else:
			ex_rift.visible = false

		if _explosion_group.visible and _explosion_u_cur >= 0.0:
			ex_exp.visible = true
			ex_exp.position = pos
			var ex_void: Sprite2D = slot["void"]
			var ex_cor: Sprite2D = slot["corona"]
			var ex_cor_v: Sprite2D = slot["core_v"]
			var ex_cor_c: Sprite2D = slot["core_c"]
			var ex_rings: Node2D = slot["rings"]
			ex_void.scale = _explosion_void.scale * 0.90
			ex_void.modulate = _explosion_void.modulate
			ex_cor.scale = _explosion_corona.scale * 0.90
			ex_cor.rotation = -_explosion_corona.rotation + float(i + 1) * 0.45
			ex_cor.modulate = _explosion_corona.modulate
			ex_cor_v.scale = _explosion_core_v.scale * 0.88
			ex_cor_v.modulate = _explosion_core_v.modulate
			ex_cor_c.scale = _explosion_core_c.scale * 0.88
			ex_cor_c.modulate = _explosion_core_c.modulate
			ex_rings.queue_redraw()
		else:
			ex_exp.visible = false


func _update_managed_petals_and_shards(t: float) -> void:
	var vis_petals := 0
	var vis_shards := 0
	var motion_mult := 0.35 if _reduced_run else 1.0

	# --- Crimson Rose Petals ---
	for i in range(_petals.size()):
		var item: Dictionary = _petals[i]
		var sp: Sprite2D = item["sp"]
		var show := false
		var pos := Vector2.ZERO
		var rot := 0.0
		var sc := float(item["scale"])
		var alpha := 0.0

		if t < _t_banner:
			# Beat 1: First 10 petals gently rising from Sera's palm
			if i < 10:
				var u := clampf(t / maxf(_t_banner, 0.01), 0.0, 1.0)
				var ang: float = float(item["seed"])
				pos = _sera_palm_screen + Vector2(
					cos(ang) * (24.0 + u * 165.0) + sin(t * 2.4 + ang) * 26.0,
					-u * (110.0 + float(i) * 24.0) + sin(ang) * 42.0
				)
				rot = ang + t * float(item["spin"]) * motion_mult
				alpha = smoothstep(0.05, 0.35, u) * 0.88
				show = true
		elif t < _t_channel:
			# Beat 2: Foreground crimson rose petals sweeping diagonally along the -5.5 deg banner
			# Strictly avoids covering Sera's crimson eyes (x=370..890) AND the title text (x=1130..1800)
			if i < 20:
				var u := clampf((t - _t_banner) / maxf(_t_channel - _t_banner, 0.01), 0.0, 1.0)
				var p_x := fmod(float(item["banner_phase"]) + u * (0.45 if _reduced_run else 1.35), 1.0)
				var sx := lerpf(-80.0, 2000.0, p_x)
				var sy_mid := BANNER_CENTER_Y + (sx - 960.0) * BANNER_SLOPE
				var lane_y: float = float(item["banner_y"])
				if sx > 360.0 and sx < 900.0 and absf(lane_y) < 105.0:
					lane_y = (1.0 if (i % 2 == 0) else -1.0) * (114.0 + float(i % 4) * 14.0)
				elif sx > 1120.0 and sx < 1820.0 and absf(lane_y) < 88.0:
					lane_y = (1.0 if (i % 2 == 0) else -1.0) * (102.0 + float(i % 4) * 14.0)
				pos = Vector2(sx, sy_mid + lane_y + sin(t * 4.5 + float(item["seed"])) * 10.0 * motion_mult)
				rot = BANNER_ANGLE_RAD + float(item["seed"]) + t * float(item["spin"]) * motion_mult
				sc *= 0.86
				alpha = smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.84, 1.0, u)) * 0.94
				show = true
		elif t < _t_release:
			# Beat 3: All 28 petals orbiting in 3D parallax & spiraling inward toward the abyssal vortex!
			var u := clampf((t - _t_channel) / maxf(_t_release - _t_channel, 0.01), 0.0, 1.0)
			var ang: float = float(item["orbit_angle"]) + (t - _t_channel) * float(item["orbit_speed"]) * motion_mult
			var r_pull := lerpf(1.0, 0.56, _ease_in_quad(u))
			var rx: float = float(item["orbit_r"]) * r_pull
			var ry: float = rx * 0.54
			var center := Vector2(1060.0, 520.0).lerp(_channel_vortex_pos, lerpf(0.18, 0.56, u))
			pos = center + Vector2(cos(ang) * rx, sin(ang) * ry)
			# Keep Sera's face, chained outstretched hand, and vortex core singularity crystal-clear
			if pos.x > 730.0 and pos.x < 1070.0 and pos.y > 140.0 and pos.y < 440.0:
				pos.y += 290.0 if (i % 2 == 0) else -190.0
			elif pos.x > 1110.0 and pos.x < 1475.0 and pos.y > 410.0 and pos.y < 710.0:
				pos.y += 210.0 if (i % 2 == 0) else -230.0
			var v_off := pos - _channel_vortex_pos
			if v_off.length() < 145.0:
				pos = _channel_vortex_pos + (v_off.normalized() if v_off.length() > 1.0 else Vector2.RIGHT.rotated(ang)) * 165.0
			var depth := 0.5 + 0.5 * sin(ang)
			sc *= lerpf(0.68, 1.24, depth)
			rot = ang + t * float(item["spin"]) * motion_mult
			alpha = smoothstep(0.0, 0.12, u) * (1.0 - smoothstep(0.90, 1.0, u)) * lerpf(0.58, 0.96, depth)
			show = true
		elif t < _t_impact:
			# Beat 4: Petals torn horizontally across the arena along the Abyssal Beam!
			if i < 22:
				var u := clampf((t - _t_release) / maxf(_t_impact - _t_release, 0.01), 0.0, 1.0)
				var prog := fmod(float(item["beam_phase"]) + u * (0.85 if _reduced_run else 2.25), 1.0)
				var b_dir := (_enemy_pos_screen - _sera_palm_screen).normalized()
				var b_perp := Vector2(-b_dir.y, b_dir.x)
				pos = _sera_palm_screen.lerp(_enemy_pos_screen, prog) + b_perp * (float(item["beam_lane"]) * (0.45 + 0.55 * sin(prog * PI)))
				rot = b_dir.angle() + t * float(item["spin"]) * 1.6 * motion_mult
				sc *= 0.88
				alpha = smoothstep(0.0, 0.12, prog) * (1.0 - smoothstep(0.88, 1.0, prog)) * 0.92
				show = true
		else:
			# Beat 5: Wide radial ring blast from Predator -> lazy gravity drift to wet stone floor
			var u := clampf((t - _t_impact) / maxf(_duration - _t_impact, 0.01), 0.0, 1.0)
			var dt_e := t - _t_impact
			var decel := 1.0 - exp(-3.4 * dt_e)
			var b_dir: Vector2 = item["burst_dir"]
			var dist := 135.0 + float(item["burst_speed"]) * decel * (0.48 if _reduced_run else 0.78)
			var drift := Vector2(sin(dt_e * 3.2 + float(item["seed"])) * 34.0, 145.0 * dt_e * dt_e)
			pos = _enemy_pos_screen + b_dir * dist + drift
			rot = float(item["seed"]) + dt_e * float(item["spin"]) * (2.2 - 1.5 * u) * motion_mult
			sc *= 0.86
			alpha = (1.0 - smoothstep(0.45, 0.96, u)) * 0.95
			show = alpha > 0.02

		if show and alpha > 0.01:
			var flutter := 0.52 + 0.48 * absf(cos(t * float(item["flutter"]) * motion_mult + float(item["seed"])))
			sp.visible = true
			sp.position = pos
			sp.rotation = rot
			sp.scale = Vector2(sc * flutter, sc)
			var c: Color = item["tint"]
			sp.modulate = Color(c.r, c.g, c.b, clampf(alpha, 0.0, 1.0))
			vis_petals += 1
		else:
			sp.visible = false

	# --- Faceted Amethyst & Crimson Crystal Shards ---
	for i in range(_shards.size()):
		var item: Dictionary = _shards[i]
		var sp: Sprite2D = item["sp"]
		var show := false
		var pos := Vector2.ZERO
		var rot := 0.0
		var sc := float(item["scale"])
		var alpha := 0.0

		if t < _t_banner:
			if i < 4:
				var u := clampf(t / maxf(_t_banner, 0.01), 0.0, 1.0)
				var ang: float = float(item["orbit_angle"])
				pos = _sera_palm_screen + Vector2(cos(ang) * 145.0, sin(ang) * 62.0 - 45.0 - u * 72.0)
				rot = ang + t * 0.8 * motion_mult
				sc *= 0.62
				alpha = smoothstep(0.15, 0.65, u) * 0.74
				show = true
		elif t < _t_channel:
			if i < 6:
				var u := clampf((t - _t_banner) / maxf(_t_channel - _t_banner, 0.01), 0.0, 1.0)
				var sx := lerpf(120.0, 1820.0, float(i) / 5.0) + (0.0 if _reduced_run else u * 90.0)
				var sy := BANNER_CENTER_Y + (sx - 960.0) * BANNER_SLOPE + (142.0 if (i % 2 == 0) else -142.0)
				pos = Vector2(sx, sy)
				rot = float(item["seed"]) + t * float(item["spin"]) * 0.5 * motion_mult
				sc *= 0.78
				alpha = smoothstep(0.08, 0.25, u) * (1.0 - smoothstep(0.82, 1.0, u)) * 0.80
				show = true
		elif t < _t_release:
			# Beat 3: All 18 amethyst & crimson crystal shards levitating & spiraling around Sera & vortex
			var u := clampf((t - _t_channel) / maxf(_t_release - _t_channel, 0.01), 0.0, 1.0)
			var ang: float = float(item["orbit_angle"]) + (t - _t_channel) * float(item["orbit_speed"]) * 0.85 * motion_mult
			var r_pull := lerpf(1.04, 0.60, _ease_in_quad(u))
			var rx: float = float(item["orbit_r"]) * r_pull
			var ry: float = rx * 0.54
			var center := Vector2(1020.0, 540.0).lerp(_channel_vortex_pos, lerpf(0.15, 0.52, u))
			pos = center + Vector2(cos(ang) * rx, sin(ang) * ry)
			# Keep face, outstretched fingers, and vortex core singularity crystal-clear
			if pos.x > 720.0 and pos.x < 1080.0 and pos.y > 140.0 and pos.y < 450.0:
				pos.y += 290.0 if (i % 2 == 0) else -185.0
			elif pos.x > 1110.0 and pos.x < 1475.0 and pos.y > 410.0 and pos.y < 710.0:
				pos.y += 210.0 if (i % 2 == 0) else -230.0
			var v_off := pos - _channel_vortex_pos
			if v_off.length() < 165.0:
				pos = _channel_vortex_pos + (v_off.normalized() if v_off.length() > 1.0 else Vector2.RIGHT.rotated(ang)) * 185.0
			var depth := 0.5 + 0.5 * sin(ang + 0.8)
			sc *= lerpf(0.68, 1.18, depth)
			rot = ang + float(item["seed"]) + t * float(item["spin"]) * 0.7 * motion_mult
			alpha = smoothstep(0.0, 0.14, u) * (1.0 - smoothstep(0.90, 1.0, u)) * lerpf(0.62, 0.96, depth)
			show = true
		elif t < _t_impact:
			if i < 14:
				var u := clampf((t - _t_release) / maxf(_t_impact - _t_release, 0.01), 0.0, 1.0)
				var prog := fmod(float(item["beam_phase"]) + u * (0.95 if _reduced_run else 2.55), 1.0)
				var b_dir := (_enemy_pos_screen - _sera_palm_screen).normalized()
				var b_perp := Vector2(-b_dir.y, b_dir.x)
				pos = _sera_palm_screen.lerp(_enemy_pos_screen, prog) + b_perp * (float(item["beam_lane"]) * (0.45 + 0.55 * sin(prog * PI)))
				rot = b_dir.angle() + PI * 0.25 + t * float(item["spin"]) * motion_mult
				sc *= 0.84
				alpha = smoothstep(0.0, 0.12, prog) * (1.0 - smoothstep(0.86, 1.0, prog)) * 0.94
				show = true
		else:
			var u := clampf((t - _t_impact) / maxf(_duration - _t_impact, 0.01), 0.0, 1.0)
			var dt_e := t - _t_impact
			var decel := 1.0 - exp(-3.8 * dt_e)
			var b_dir: Vector2 = item["burst_dir"]
			var dist := 155.0 + float(item["burst_speed"]) * decel * (0.50 if _reduced_run else 0.82)
			pos = _enemy_pos_screen + b_dir * dist + Vector2(0.0, 185.0 * dt_e * dt_e)
			rot = float(item["seed"]) + dt_e * float(item["spin"]) * 1.8 * motion_mult
			sc *= 0.82
			alpha = (1.0 - smoothstep(0.38, 0.92, u)) * 0.96
			show = alpha > 0.02

		if show and alpha > 0.01:
			sp.visible = true
			sp.position = pos
			sp.rotation = rot
			sp.scale = Vector2.ONE * sc
			sp.modulate = Color(1.0, 0.96, 1.0, clampf(alpha, 0.0, 1.0))
			vis_shards += 1
		else:
			sp.visible = false

	_active_petal_count = vis_petals
	_active_shard_count = vis_shards


func _update_impact_flash(t: float) -> void:
	# WCAG 2.3.1 safe: single smooth non-strobing violet-crimson eclipse flash <= 0.30 alpha
	if t < _t_impact:
		_flash_rect.visible = false
		_flash_rect.color.a = 0.0
		return
	var dt := t - _t_impact
	var peak := 0.12 if _reduced_run else MAX_FLASH_ALPHA
	var a := peak * exp(-dt * (7.5 if _reduced_run else 5.8))
	if a < 0.004:
		_flash_rect.visible = false
		_flash_rect.color.a = 0.0
	else:
		_flash_rect.visible = true
		_flash_rect.color = Color(0.86, 0.28, 1.0, minf(a, MAX_FLASH_ALPHA))


# ==============================================================================
# PROCEDURAL GOTHIC VECTOR OVERLAYS (_draw callbacks)
# ==============================================================================

func _draw_banner_ornament() -> void:
	if _banner_title_alpha <= 0.01:
		return
	var gold := Color(0.92, 0.76, 0.46, 0.85)
	var violet := Color(0.76, 0.38, 1.0, 0.52)
	var y_rule := 31.0
	# Crisp gothic hairline rule flanking a central amethyst-gold diamond beneath title
	_banner_ornament.draw_line(Vector2(-290.0, y_rule), Vector2(-18.0, y_rule), gold, 1.8, true)
	_banner_ornament.draw_line(Vector2(18.0, y_rule), Vector2(290.0, y_rule), gold, 1.8, true)
	_banner_ornament.draw_line(Vector2(-250.0, y_rule), Vector2(250.0, y_rule), violet, 4.5, true)
	var pts := PackedVector2Array([
		Vector2(0.0, y_rule - 8.5),
		Vector2(11.0, y_rule),
		Vector2(0.0, y_rule + 8.5),
		Vector2(-11.0, y_rule),
	])
	_banner_ornament.draw_colored_polygon(pts, gold)
	var inner := PackedVector2Array([
		Vector2(0.0, y_rule - 4.5),
		Vector2(5.5, y_rule),
		Vector2(0.0, y_rule + 4.5),
		Vector2(-5.5, y_rule),
	])
	_banner_ornament.draw_colored_polygon(inner, Color(0.86, 0.44, 1.0, 0.95))


func _draw_channel_tendrils() -> void:
	if not _channel_group.visible:
		return
	var charge := _channel_charge_cur
	var v_pos := _channel_vortex_pos
	var h_pos := _channel_hand_pos
	var t_flow := 0.0 if _reduced_run else _elapsed

	# 1. Curved luminous crimson-violet filaments flowing from Sera's outstretched fingers into the vortex
	for s in range(4):
		var prev := h_pos + Vector2(float(s - 1) * 18.0, float(s - 1) * 20.0)
		var col := Color(1.0, 0.22, 0.56) if (s % 2 == 0) else Color(0.76, 0.34, 1.0)
		for k in range(1, 17):
			var f := float(k) / 16.0
			var base_p := prev.lerp(v_pos, f) if k == 1 else (h_pos + Vector2(float(s - 1) * 18.0, float(s - 1) * 20.0)).lerp(v_pos, f)
			var perp := (v_pos - h_pos).normalized().rotated(PI * 0.5)
			var wave := sin(f * PI) * sin(f * 7.5 - t_flow * 6.5 + float(s) * 1.57) * (34.0 + 18.0 * charge)
			var p := base_p + perp * wave
			var env := sin(f * PI) * (0.35 + 0.65 * charge)
			var c_out := col
			c_out.a = env * 0.26
			_channel_tendrils.draw_line(prev, p, c_out, 7.5 * (1.0 - f * 0.4), true)
			var c_in := col.lightened(0.45)
			c_in.a = env * 0.85
			_channel_tendrils.draw_line(prev, p, c_in, 2.2 * (1.0 - f * 0.3), true)
			prev = p

	# 2. Radial inward-suction energy lines pulling straight toward the abyssal singularity
	var ray_count := 8 if _reduced_run else 16
	for r in range(ray_count):
		var ang := float(r) / float(ray_count) * TAU + t_flow * 0.42
		var phase := fmod(float(r) * 0.37 + t_flow * (0.0 if _reduced_run else 1.45), 1.0)
		var r_far := lerpf(380.0, 120.0, phase)
		var r_near := maxf(32.0, r_far - lerpf(90.0, 165.0, charge))
		var p_far := v_pos + Vector2.RIGHT.rotated(ang) * r_far
		var p_near := v_pos + Vector2.RIGHT.rotated(ang) * r_near
		var c := Color(0.84, 0.46, 1.0) if (r % 2 == 0) else Color(1.0, 0.28, 0.64)
		c.a = sin(phase * PI) * (0.28 + 0.56 * charge)
		_channel_tendrils.draw_line(p_far, p_near, c, 2.4, true)


func _draw_beam_arcs() -> void:
	if not _release_group.visible or _beam_intensity_cur < 0.06:
		return
	var origin := _sera_palm_screen
	var target := _sera_palm_screen.lerp(_enemy_pos_screen, _beam_progress_cur)
	var span := target - origin
	if span.length() < 30.0:
		return
	var perp := span.normalized().rotated(PI * 0.5)
	var tick: float = 0.0 if _reduced_run else floorf(_elapsed * 24.0)
	var strands: int = 1 if _reduced_run else 3

	# Organic crackling gothic lightning forks hugging the abyssal beam (no uniform sine grids)
	for s in range(strands):
		var prev := origin
		var col := Color(1.0, 0.28, 0.62) if (s == 0) else Color(0.78, 0.44, 1.0)
		var base_bias: float = float(s - 1) * 18.0
		for k in range(1, 21):
			var f: float = float(k) / 20.0
			var env: float = sin(f * PI) * lerpf(0.35, 1.15, f)
			var h1: float = sin(float(k) * 12.9898 + tick * 7.13 + float(s) * 41.7) * 43758.5453
			var jitter: float = (h1 - floorf(h1)) * 2.0 - 1.0
			var h2: float = sin(float(k) * 3.7 + tick * 3.1 + float(s) * 19.3) * 19341.2
			var drift: float = ((h2 - floorf(h2)) * 2.0 - 1.0) * 16.0
			var off: float = (base_bias + jitter * 38.0 + drift) * env
			var p: Vector2 = origin.lerp(target, f) + perp * off
			var c_glow := col
			c_glow.a = 0.24 * env * _beam_intensity_cur
			_beam_arcs.draw_line(prev, p, c_glow, 6.0, true)
			var c_core := Color(1.0, 0.90, 1.0, 0.86 * env * _beam_intensity_cur)
			_beam_arcs.draw_line(prev, p, c_core, 1.55, true)
			prev = p

	# Fork secondary abyssal rift lightning to any extra AoE enemies
	if _beam_progress_cur > 0.25 and not _extra_enemy_screen.is_empty():
		var branch_origin := _sera_palm_screen.lerp(_enemy_pos_screen, 0.52)
		for ei in range(_extra_enemy_screen.size()):
			var ex_target := branch_origin.lerp(_extra_enemy_screen[ei], clampf((_beam_progress_cur - 0.15) / 0.85, 0.0, 1.0))
			var ex_span := ex_target - branch_origin
			if ex_span.length() < 24.0:
				continue
			var ex_perp := ex_span.normalized().rotated(PI * 0.5)
			var prev_e := branch_origin
			for k in range(1, 13):
				var f: float = float(k) / 12.0
				var env: float = sin(f * PI) * 0.92
				var h: float = sin(float(k) * 17.31 + tick * 6.7 + float(ei) * 29.1) * 43758.5453
				var jit: float = ((h - floorf(h)) * 2.0 - 1.0) * 34.0 * env
				var pe: Vector2 = branch_origin.lerp(ex_target, f) + ex_perp * jit
				_beam_arcs.draw_line(prev_e, pe, Color(0.84, 0.28, 1.0, 0.34 * _beam_intensity_cur), 9.0, true)
				_beam_arcs.draw_line(prev_e, pe, Color(1.0, 0.84, 1.0, 0.82 * _beam_intensity_cur), 2.4, true)
				prev_e = pe


func _draw_explosion_rings() -> void:
	_draw_explosion_rings_on(_explosion_rings)


func _draw_explosion_rings_on(canvas: Node2D) -> void:
	if not _explosion_group.visible or _explosion_u_cur < 0.0 or not is_instance_valid(canvas):
		return
	var u := _explosion_u_cur
	var rm := 0.55 if _reduced_run else 1.0

	# Primary crimson-magenta gothic shockwave ring
	var u1 := clampf(u / 0.68, 0.0, 1.0)
	if u1 < 1.0:
		var r1 := 48.0 + 540.0 * _ease_out_cubic(u1)
		var a1 := (1.0 - smoothstep(0.18, 1.0, u1)) * 0.92 * rm
		canvas.draw_arc(Vector2.ZERO, r1, 0.0, TAU, 64, Color(1.0, 0.20, 0.56, a1 * 0.55), lerpf(24.0, 3.0, u1), true)
		canvas.draw_arc(Vector2.ZERO, r1 * 0.97, 0.0, TAU, 64, Color(1.0, 0.88, 0.96, a1 * 0.90), lerpf(6.0, 1.0, u1), true)

	# Secondary royal-violet delayed shockwave ring
	if u > 0.05:
		var u2 := clampf((u - 0.05) / 0.72, 0.0, 1.0)
		if u2 < 1.0:
			var r2 := 36.0 + 430.0 * _ease_out_cubic(u2)
			var a2 := (1.0 - smoothstep(0.14, 1.0, u2)) * 0.84 * rm
			canvas.draw_arc(Vector2.ZERO, r2, 0.0, TAU, 56, Color(0.66, 0.22, 1.0, a2 * 0.78), lerpf(15.0, 2.0, u2), true)

	# Inner antique-gold eclipse corona ring + radial impact spikes
	var u3 := clampf(u / 0.45, 0.0, 1.0)
	if u3 < 1.0:
		var r3 := 28.0 + 260.0 * _ease_out_quad(u3)
		var a3 := (1.0 - smoothstep(0.12, 1.0, u3)) * 0.88 * rm
		canvas.draw_arc(Vector2.ZERO, r3, 0.0, TAU, 48, Color(0.98, 0.84, 0.56, a3), lerpf(5.0, 1.0, u3), true)
		var spikes := 8 if _reduced_run else 16
		for i in range(spikes):
			var ang := float(i) / float(spikes) * TAU + 0.14
			var len_s := (160.0 + float(i % 3) * 85.0) * _ease_out_cubic(u3)
			var p0 := Vector2.RIGHT.rotated(ang) * (r3 * 0.35)
			var p1 := Vector2.RIGHT.rotated(ang) * (r3 * 0.35 + len_s)
			var sc := Color(1.0, 0.42, 0.82, a3 * 0.72) if (i % 2 == 0) else Color(0.84, 0.52, 1.0, a3 * 0.65)
			canvas.draw_line(p0, p1, sc, lerpf(4.5, 1.0, u3), true)


# ==============================================================================
# EASING HELPERS
# ==============================================================================

func _ease_out_quad(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - c) * (1.0 - c)


func _ease_in_quad(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return c * c


func _ease_out_cubic(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 3.0)


func _ease_in_cubic(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return c * c * c


func _ease_in_out_cubic(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 4.0 * c * c * c if c < 0.5 else 1.0 - pow(-2.0 * c + 2.0, 3.0) * 0.5


func _ease_out_quart(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 1.0 - pow(1.0 - c, 4.0)


func _ease_in_out_sine(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return -(cos(PI * c) - 1.0) * 0.5


func _ease_out_back_soft(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	var c1 := 1.05
	var c3 := c1 + 1.0
	return 1.0 + c3 * pow(c - 1.0, 3.0) + c1 * pow(c - 1.0, 2.0)
