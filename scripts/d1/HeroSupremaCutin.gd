extends Node2D
## Suprema Cut-in Cinematográfica — Kaelen, Rinne e Vex (Fase 5.94D.5).
## Espaço 1920 × 1080, z_index 45. Duração ~2.10 s (~1.15 s em reduced_motion),
## escalável por GameState.battle_speed, sem flashes estroboscópicos (<= 0.28 alpha).

signal phase_changed(phase: String)
signal impact_reached()
signal finished()

# Quando há um palco com sons próprios ele pode tratar cada entrada da Suprema.
var stage_sound := Callable()

const VIEW_SIZE := Vector2(1920.0, 1080.0)
const FONT_TITLE := preload("res://assets/fonts/cinzel.ttf")
const FONT_SERIF := preload("res://assets/fonts/ebgaramond.ttf")

const TEX_FUNDO := preload("res://assets/d1/requiem/suprema_fundo.png")
const TEX_BRILHO := preload("res://assets/d1/requiem/suprema_brilho.png")
const TEX_MOLDURA := preload("res://assets/d1/requiem/suprema_moldura_diagonal.png")
const TEX_PARTICULAS := preload("res://assets/d1/stage/suprema_particulas.png")

const TEX_EYES_KAELEN := preload("res://assets/d1/stage/suprema_olhos_kaelen.png")
const TEX_EYES_RINNE := preload("res://assets/d1/stage/suprema_olhos_rinne.png")
const TEX_EYES_VEX := preload("res://assets/d1/stage/suprema_olhos_vex.png")

# Thematic climax VFX assets
const TEX_KAELEN_SLASH := preload("res://assets/d1/stage/kaelen_corte_execucao.png")
const TEX_KAELEN_ARC := preload("res://assets/d1/stage/kaelen_arco_carmesim.png")
const TEX_KAELEN_EMBERS := preload("res://assets/d1/stage/kaelen_brasas_impacto.png")

const TEX_RINNE_SHIELD := preload("res://assets/d1/stage/rinne_escudo_aura.png")
const TEX_RINNE_BEAM := preload("res://assets/d1/stage/rinne_farol_feixe.png")
const TEX_RINNE_RUNES := preload("res://assets/d1/stage/rinne_runas_ciano_ouro.png")

const TEX_VEX_TRAIL_1 := preload("res://assets/d1/stage/vex_rastro_violeta_01.png")
const TEX_VEX_TRAIL_2 := preload("res://assets/d1/stage/vex_rastro_violeta_02.png")
const TEX_VEX_SHARDS := preload("res://assets/d1/stage/vex_estilhacos_magenta.png")

# Standard (~2.10 s) & Reduced-Motion (~1.15 s) timelines
const STD_T_BANNER := 0.24
const STD_T_STRIKE := 1.08
const STD_T_IMPACT := 1.32
const STD_T_END := 2.10

const RED_T_BANNER := 0.14
const RED_T_STRIKE := 0.62
const RED_T_IMPACT := 0.76
const RED_T_END := 1.15

const BANNER_CENTER_Y := 336.0
const BANNER_HALF_H := 146.0
const BANNER_ANGLE_RAD := -0.0959931 # -5.50 deg matching suprema_moldura_diagonal.png
const BANNER_SLOPE := -0.0962890
const MOLDURA_ROT_DELTA := 0.019053
const MAX_FLASH_ALPHA := 0.26 # Strictly <= 0.28 WCAG-safe non-strobing decay

const HERO_PROFILES := {
	"kaelen": {
		"subtitle": "✦   SUPREMA  ·  KAELEN VANCE   ✦",
		"default_skill": "Sentença da Maré Zero",
		"accent": Color(1.0, 0.24, 0.20, 1.0),
		"secondary": Color(1.0, 0.74, 0.34, 1.0),
		"veil": Color(0.20, 0.05, 0.09, 1.0),
		"flash": Color(1.0, 0.32, 0.22, 1.0),
		"moldura_tint": Color(1.08, 0.90, 0.86, 1.0),
	},
	"rinne": {
		"subtitle": "✦   SUPREMA  ·  RINNE TACHIBANA   ✦",
		"default_skill": "Bastião Eterno de Véspera",
		"accent": Color(0.46, 0.92, 1.0, 1.0),
		"secondary": Color(1.0, 0.86, 0.44, 1.0),
		"veil": Color(0.06, 0.14, 0.22, 1.0),
		"flash": Color(0.92, 0.96, 1.0, 1.0),
		"moldura_tint": Color(0.96, 1.02, 1.08, 1.0),
	},
	"vex": {
		"subtitle": "✦   SUPREMA  ·  VEX KUROSAWA   ✦",
		"default_skill": "Dança das Mil Sombras",
		"accent": Color(0.92, 0.24, 1.0, 1.0),
		"secondary": Color(1.0, 0.34, 0.74, 1.0),
		"veil": Color(0.18, 0.05, 0.26, 1.0),
		"flash": Color(0.94, 0.32, 1.0, 1.0),
		"moldura_tint": Color(1.06, 0.90, 1.10, 1.0),
	},
}

const EYES_STRIP_SHADER_CODE := """shader_type canvas_item;
render_mode unshaded;

uniform float open_amount : hint_range(0.0, 1.0) = 1.0;
uniform float band_center_y_px = 336.0;
uniform float band_half_h_px = 146.0;
uniform float band_slope = -0.09629;
uniform float slide_px = 0.0;
uniform float zoom_amount : hint_range(0.85, 1.35) = 1.04;
uniform float sheen_pos : hint_range(-0.5, 1.8) = 0.25;
uniform float streak_strength : hint_range(0.0, 1.5) = 0.85;
uniform float flow_time = 0.0;
uniform float fade_alpha : hint_range(0.0, 1.0) = 1.0;
uniform vec4 accent_color : source_color = vec4(1.0, 0.25, 0.22, 1.0);
uniform vec4 secondary_color : source_color = vec4(1.0, 0.80, 0.40, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float noise2d(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x), u.y);
}

void fragment() {
	vec2 px = UV * vec2(1920.0, 1080.0);
	float y_mid = band_center_y_px + (px.x - 960.0) * band_slope;
	float rel_y = px.y - y_mid;
	float half_h = max(band_half_h_px * open_amount, 0.001);

	float dist_edge = abs(rel_y);
	float band_mask = (1.0 - smoothstep(max(half_h - 2.2, 0.0), half_h + 0.8, dist_edge)) * step(0.01, open_amount);
	float outer_shadow = (1.0 - smoothstep(half_h, half_h + 28.0, dist_edge)) * (1.0 - band_mask) * 0.62 * open_amount;

	float norm_y = clamp(rel_y / max(band_half_h_px, 1.0), -1.0, 1.0);

	// Map 1920x280 eye strip cleanly into the slanted diagonal band, cropping top/bottom 4% edge trim.
	float img_u = clamp((UV.x - 0.5) / zoom_amount + 0.5 + slide_px / 1920.0, 0.004, 0.996);
	float img_v = clamp(0.5 + norm_y * 0.435 / zoom_amount, 0.045, 0.955);
	vec3 col = texture(TEXTURE, vec2(img_u, img_v)).rgb;
	col = pow(max(col, vec3(0.0)), vec3(0.95)) * 1.05;

	// Hero-specific atmospheric energy streaks along outer diagonal lanes (never obstructing eyes)
	float eye_clear = smoothstep(0.26, 0.44, abs(UV.x - 0.5));
	float lane = noise2d(vec2(norm_y * 13.0, UV.x * 2.2 - flow_time * 4.4));
	float streak = pow(smoothstep(0.64, 0.95, lane), 2.2) * (0.12 + 0.88 * eye_clear);
	col += accent_color.rgb * streak * 0.40 * streak_strength;

	// Sweeping diagonal sheen across the eyes band
	float diag_coord = UV.x + norm_y * 0.08;
	float sheen_d = abs(diag_coord - sheen_pos);
	float sheen_core = exp(-sheen_d * sheen_d / 0.0014);
	float sheen_wide = exp(-sheen_d * sheen_d / 0.012);
	col += mix(vec3(1.0), secondary_color.rgb, 0.45) * sheen_core * 0.34 + accent_color.rgb * sheen_wide * 0.16;

	// Inner accent-gold rim luminance hugging top & bottom gothic borders
	float inner_rim = smoothstep(0.74, 0.99, abs(norm_y));
	col += mix(accent_color.rgb, secondary_color.rgb, smoothstep(0.88, 0.99, abs(norm_y))) * inner_rim * 0.52;

	// Crisp opening blade-slash glint
	float open_glint = (1.0 - smoothstep(0.05, 0.38, open_amount)) * 0.85;
	col += mix(accent_color.rgb, vec3(1.0), 0.55) * open_glint;

	vec3 out_rgb = mix(vec3(0.018, 0.008, 0.032), col, band_mask);
	float out_alpha = clamp(band_mask + outer_shadow, 0.0, 1.0) * fade_alpha;
	COLOR = vec4(out_rgb, out_alpha);
}
"""

var _playing: bool = false
var _hero_id: String = "kaelen"
var _skill_name: String = ""
var _elapsed: float = 0.0
var _speed_scale: float = 1.0
var _duration: float = STD_T_END
var _t_banner: float = STD_T_BANNER
var _t_strike: float = STD_T_STRIKE
var _t_impact: float = STD_T_IMPACT
var _phase: String = "idle"
var _impact_emitted: bool = false
var _reduced_run: bool = false

var _hero_anchor: Vector2 = Vector2(540.0, 520.0)
var _target_anchor: Vector2 = Vector2(1420.0, 490.0)

var _add_mat := CanvasItemMaterial.new()
var _eyes_mat := ShaderMaterial.new()
var _spark_tex: GradientTexture2D
var _ring_tex: GradientTexture2D

# Layer 0 — Dark veil, glow & drifting particles
var _veil_tex: TextureRect
var _glow_tex: TextureRect
var _particles_sheet_a: TextureRect
var _particles_sheet_b: TextureRect

# Layer 4 — Diagonal eyes cut-in + gothic borders
var _banner_group: Node2D
var _banner_art: TextureRect
var _banner_bar_top: Sprite2D
var _banner_bar_bot: Sprite2D

# Layer 6 — Gothic Title plate cleanly below the diagonal eyes band (zero eye overlap!)
var _title_group: Node2D
var _title_plate: Node2D
var _title_glow: Label
var _title_lbl: Label
var _subtitle_lbl: Label
var _title_alpha: float = 0.0

# Layer 8 — Thematic Climax FX
var _climax_group: Node2D
var _climax_draw: Node2D
var _climax_u: float = -1.0
var _climax_sp_a: Sprite2D
var _climax_sp_b: Sprite2D
var _climax_sp_c: Sprite2D
var _climax_sp_d: Sprite2D
var _climax_floor_plane: Node2D
var _climax_floor_rune: Sprite2D
var _p_climax_a: CPUParticles2D
var _p_climax_b: CPUParticles2D

# Layer 12 — Letterbox bars & WCAG-safe flash
var _letterbox_top: ColorRect
var _letterbox_top_trim: ColorRect
var _letterbox_bot: ColorRect
var _letterbox_bot_trim: ColorRect
var _flash_rect: ColorRect


func _ready() -> void:
	z_index = 45
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_build_procedural_textures()

	var sh := Shader.new()
	sh.code = EYES_STRIP_SHADER_CODE
	_eyes_mat.shader = sh

	_build_veil_layers()
	_build_banner_layers()
	_build_title_layers()
	_build_climax_layers()
	_build_letterbox_and_flash()
	stop_and_reset()


func _build_procedural_textures() -> void:
	_spark_tex = GradientTexture2D.new()
	_spark_tex.width = 36
	_spark_tex.height = 36
	_spark_tex.fill = GradientTexture2D.FILL_RADIAL
	_spark_tex.fill_from = Vector2(0.5, 0.5)
	_spark_tex.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.34, 1.0])
	g.colors = PackedColorArray([Color(1.0, 0.98, 1.0, 1.0), Color(1.0, 0.85, 0.96, 0.58), Color(1.0, 0.65, 0.90, 0.0)])
	_spark_tex.gradient = g

	_ring_tex = GradientTexture2D.new()
	_ring_tex.width = 256
	_ring_tex.height = 256
	_ring_tex.fill = GradientTexture2D.FILL_RADIAL
	_ring_tex.fill_from = Vector2(0.5, 0.5)
	_ring_tex.fill_to = Vector2(1.0, 0.5)
	var rg := Gradient.new()
	rg.offsets = PackedFloat32Array([0.0, 0.64, 0.82, 0.92, 1.0])
	rg.colors = PackedColorArray([
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.0),
		Color(1.0, 1.0, 1.0, 0.92),
		Color(1.0, 1.0, 1.0, 0.40),
		Color(1.0, 1.0, 1.0, 0.0)
	])
	_ring_tex.gradient = rg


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


func _build_veil_layers() -> void:
	_veil_tex = _make_tex_rect(TEX_FUNDO, 0, self)
	_glow_tex = _make_tex_rect(TEX_BRILHO, 1, self)
	_glow_tex.material = _add_mat

	_particles_sheet_a = _make_tex_rect(TEX_PARTICULAS, 2, self)
	_particles_sheet_a.material = _add_mat
	_particles_sheet_b = _make_tex_rect(TEX_PARTICULAS, 2, self)
	_particles_sheet_b.material = _add_mat
	_particles_sheet_b.flip_h = true


func _build_banner_layers() -> void:
	_banner_group = Node2D.new()
	_banner_group.name = "HeroEyesBanner"
	_banner_group.z_index = 4
	add_child(_banner_group)

	_banner_art = _make_tex_rect(TEX_EYES_KAELEN, 0, _banner_group)
	_banner_art.material = _eyes_mat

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


func _build_title_layers() -> void:
	_title_group = Node2D.new()
	_title_group.name = "SupremaTitlePlate"
	_title_group.z_index = 6
	add_child(_title_group)

	_title_plate = Node2D.new()
	_title_plate.z_index = 0
	_title_plate.draw.connect(_draw_title_plate)
	_title_group.add_child(_title_plate)

	_title_glow = Label.new()
	_style_label(_title_glow, FONT_SERIF, 58, Color(1.0, 0.55, 0.45, 0.45), Color(0.28, 0.05, 0.14, 0.65), 14)
	_title_glow.size = Vector2(1100.0, 88.0)
	_title_glow.position = Vector2(-550.0, -48.0)
	_title_glow.material = _add_mat
	_title_group.add_child(_title_glow)

	_title_lbl = Label.new()
	_style_label(_title_lbl, FONT_SERIF, 58, Color("fff3db"), Color("0e0516"), 8)
	_title_lbl.size = Vector2(1100.0, 88.0)
	_title_lbl.position = Vector2(-550.0, -49.0)
	_title_group.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_style_label(_subtitle_lbl, FONT_TITLE, 16, Color("e8c488"), Color("0c0414"), 5)
	_subtitle_lbl.size = Vector2(880.0, 32.0)
	_subtitle_lbl.position = Vector2(-440.0, 44.0)
	_title_group.add_child(_subtitle_lbl)


func _style_label(lbl: Label, font: Font, px: int, ink: Color, outline: Color, outline_px: int) -> void:
	lbl.add_theme_font_override("font", font)
	lbl.add_theme_font_size_override("font_size", px)
	lbl.add_theme_color_override("font_color", ink)
	lbl.add_theme_color_override("font_outline_color", outline)
	lbl.add_theme_constant_override("outline_size", outline_px)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _build_climax_layers() -> void:
	_climax_group = Node2D.new()
	_climax_group.name = "HeroClimaxLayer"
	_climax_group.z_index = 8
	add_child(_climax_group)

	_climax_floor_plane = Node2D.new()
	_climax_floor_plane.scale = Vector2(1.0, 0.24)
	_climax_floor_plane.z_index = 0
	_climax_group.add_child(_climax_floor_plane)
	_climax_floor_rune = _make_sprite(TEX_RINNE_RUNES, 0, _climax_floor_plane, true)

	_climax_sp_a = _make_sprite(TEX_KAELEN_ARC, 1, _climax_group, true)
	_climax_sp_b = _make_sprite(TEX_KAELEN_SLASH, 2, _climax_group, true)
	_climax_sp_c = _make_sprite(TEX_KAELEN_SLASH, 2, _climax_group, true)
	_climax_sp_d = _make_sprite(TEX_KAELEN_EMBERS, 3, _climax_group, true)

	_climax_draw = Node2D.new()
	_climax_draw.z_index = 4
	_climax_draw.material = _add_mat
	_climax_draw.draw.connect(_draw_climax_fx)
	_climax_group.add_child(_climax_draw)

	_p_climax_a = _make_particles(42, 0.62, Vector2(0.0, -1.0), 180.0, 220.0, 620.0, Vector2(0.0, 140.0), 0.30, 0.85)
	_p_climax_b = _make_particles(26, 0.72, Vector2(0.0, -1.0), 75.0, 140.0, 360.0, Vector2(0.0, -60.0), 0.24, 0.68)


func _make_particles(
	amount: int,
	lifetime: float,
	dir: Vector2,
	spread: float,
	vel_min: float,
	vel_max: float,
	grav: Vector2,
	sc_min: float,
	sc_max: float
) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = _spark_tex
	p.amount = amount
	p.lifetime = lifetime
	p.one_shot = true
	p.explosiveness = 0.86
	p.emitting = false
	p.visible = false
	p.z_index = 5
	p.direction = dir
	p.spread = spread
	p.initial_velocity_min = vel_min
	p.initial_velocity_max = vel_max
	p.gravity = grav
	p.damping_min = 140.0
	p.damping_max = 260.0
	p.scale_amount_min = sc_min
	p.scale_amount_max = sc_max
	p.material = _add_mat
	_climax_group.add_child(p)
	return p


func _build_letterbox_and_flash() -> void:
	_letterbox_top = ColorRect.new()
	_letterbox_top.color = Color(0.018, 0.008, 0.036, 0.96)
	_letterbox_top.position = Vector2.ZERO
	_letterbox_top.size = Vector2(VIEW_SIZE.x, 0.0)
	_letterbox_top.z_index = 12
	_letterbox_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_letterbox_top)

	_letterbox_top_trim = ColorRect.new()
	_letterbox_top_trim.color = Color(0.86, 0.68, 0.40, 0.65)
	_letterbox_top_trim.size = Vector2(VIEW_SIZE.x, 2.0)
	_letterbox_top_trim.z_index = 13
	_letterbox_top_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_letterbox_top_trim)

	_letterbox_bot = ColorRect.new()
	_letterbox_bot.color = Color(0.018, 0.008, 0.036, 0.96)
	_letterbox_bot.position = Vector2(0.0, VIEW_SIZE.y)
	_letterbox_bot.size = Vector2(VIEW_SIZE.x, 0.0)
	_letterbox_bot.z_index = 12
	_letterbox_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_letterbox_bot)

	_letterbox_bot_trim = ColorRect.new()
	_letterbox_bot_trim.color = Color(0.86, 0.68, 0.40, 0.65)
	_letterbox_bot_trim.size = Vector2(VIEW_SIZE.x, 2.0)
	_letterbox_bot_trim.z_index = 13
	_letterbox_bot_trim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_letterbox_bot_trim)

	_flash_rect = ColorRect.new()
	_flash_rect.color = Color(1.0, 1.0, 1.0, 0.0)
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

func get_estimated_duration(speed_scale: float = 1.0) -> float:
	var base := RED_T_END if _is_reduced_motion() else STD_T_END
	return base / clampf(speed_scale, 0.5, 3.0)


func play(hero_id: String, hero_anchor: Vector2, target_anchor: Vector2, skill_name: String, speed_scale: float = 1.0) -> void:
	stop_and_reset()

	var key := hero_id.strip_edges().to_lower()
	if not HERO_PROFILES.has(key):
		key = "kaelen"
	_hero_id = key
	_hero_anchor = hero_anchor
	_target_anchor = target_anchor
	_speed_scale = clampf(speed_scale, 0.5, 3.0)

	var prof: Dictionary = HERO_PROFILES[_hero_id]
	_skill_name = skill_name if not skill_name.is_empty() else String(prof["default_skill"])
	_title_lbl.text = _skill_name
	_title_glow.text = _skill_name
	_subtitle_lbl.text = String(prof["subtitle"])

	var accent: Color = prof["accent"]
	var secondary: Color = prof["secondary"]
	_title_glow.add_theme_color_override("font_color", Color(accent.r, accent.g, accent.b, 0.52))
	_subtitle_lbl.add_theme_color_override("font_color", secondary.lerp(Color("f5ddb0"), 0.45))

	match _hero_id:
		"rinne":
			_banner_art.texture = TEX_EYES_RINNE
		"vex":
			_banner_art.texture = TEX_EYES_VEX
		_:
			_banner_art.texture = TEX_EYES_KAELEN

	_eyes_mat.set_shader_parameter("accent_color", accent)
	_eyes_mat.set_shader_parameter("secondary_color", secondary)
	_configure_climax_sprites_for_hero(_hero_id)

	_reduced_run = _is_reduced_motion()
	if _reduced_run:
		_t_banner = RED_T_BANNER
		_t_strike = RED_T_STRIKE
		_t_impact = RED_T_IMPACT
		_duration = RED_T_END
	else:
		_t_banner = STD_T_BANNER
		_t_strike = STD_T_STRIKE
		_t_impact = STD_T_IMPACT
		_duration = STD_T_END

	_playing = true
	_elapsed = 0.0
	_impact_emitted = false
	visible = true

	_enter_phase("darken")
	_evaluate_frame(0.0)


func is_playing() -> bool:
	return _playing


func stop_and_reset() -> void:
	_playing = false
	_elapsed = 0.0
	_phase = "idle"
	_impact_emitted = false
	_title_alpha = 0.0
	_climax_u = -1.0

	for node in [_veil_tex, _glow_tex, _particles_sheet_a, _particles_sheet_b, _banner_group, _title_group, _climax_group, _flash_rect]:
		if is_instance_valid(node):
			node.visible = false
	for sp in [_climax_sp_a, _climax_sp_b, _climax_sp_c, _climax_sp_d, _climax_floor_rune]:
		if is_instance_valid(sp):
			sp.visible = false
	for p in [_p_climax_a, _p_climax_b]:
		if is_instance_valid(p):
			p.emitting = false
			p.visible = false
	if is_instance_valid(_letterbox_top):
		_set_letterbox(0.0)
	visible = false


func get_debug_state() -> Dictionary:
	return {
		"playing": _playing,
		"hero_id": _hero_id,
		"skill_name": _skill_name,
		"elapsed": _elapsed,
		"duration": _duration,
		"speed_scale": _speed_scale,
		"phase": _phase,
		"impact_emitted": _impact_emitted,
		"banner_visible": is_instance_valid(_banner_group) and _banner_group.visible,
		"title_visible": is_instance_valid(_title_group) and _title_group.visible,
		"climax_visible": is_instance_valid(_climax_group) and _climax_group.visible,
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

	if _elapsed >= _t_banner and _phase == "darken":
		_enter_phase("eyes_banner")
	if _elapsed >= _t_strike and _phase == "eyes_banner":
		_enter_phase("strike")
	if _elapsed >= _t_impact and not _impact_emitted:
		_impact_emitted = true
		_enter_phase("impact")
		impact_reached.emit()

	if _elapsed >= _duration:
		_elapsed = _duration
		_evaluate_frame(_elapsed)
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
		"strike":
			_play_sfx("epiphany" if _hero_id == "rinne" else "slash", 0.04)
		"impact":
			if _hero_id == "rinne":
				_play_sfx("shield", 0.03)
				_play_sfx("epiphany", 0.04)
			elif _hero_id == "vex":
				_play_sfx("slash", 0.06)
				_play_sfx("weak_break", 0.05)
			else:
				_play_sfx("weak_break", 0.05)
				_play_sfx("slash", 0.08)
			_fire_climax_particles()


func _configure_climax_sprites_for_hero(hero_id: String) -> void:
	_climax_sp_a.flip_h = false
	_climax_sp_b.flip_h = false
	_climax_sp_c.flip_h = false
	_climax_sp_d.flip_h = false
	match hero_id:
		"rinne":
			_climax_sp_a.texture = TEX_RINNE_BEAM
			_climax_sp_b.texture = TEX_RINNE_SHIELD
			_climax_sp_c.texture = _ring_tex
			_climax_sp_d.texture = TEX_RINNE_SHIELD
			_climax_floor_rune.texture = TEX_RINNE_RUNES
		"vex":
			_climax_sp_a.texture = TEX_VEX_TRAIL_1
			_climax_sp_b.texture = TEX_VEX_TRAIL_2
			_climax_sp_c.texture = TEX_VEX_TRAIL_1
			_climax_sp_c.flip_h = true
			_climax_sp_d.texture = TEX_VEX_SHARDS
		_:
			_climax_sp_a.texture = TEX_KAELEN_ARC
			_climax_sp_b.texture = TEX_KAELEN_SLASH
			_climax_sp_c.texture = TEX_KAELEN_SLASH
			_climax_sp_c.flip_h = true
			_climax_sp_d.texture = TEX_KAELEN_EMBERS


func _fire_climax_particles() -> void:
	var prof: Dictionary = HERO_PROFILES[_hero_id]
	var accent: Color = prof["accent"]
	var secondary: Color = prof["secondary"]
	var scale_amt := 0.48 if _reduced_run else 1.0
	var center := _target_anchor

	if is_instance_valid(_p_climax_a):
		var grad_a := Gradient.new()
		grad_a.offsets = PackedFloat32Array([0.0, 0.40, 1.0])
		grad_a.colors = PackedColorArray([Color(1.0, 0.96, 0.94, 1.0), accent, Color(accent.r, accent.g, accent.b, 0.0)])
		_p_climax_a.color_ramp = grad_a
		_p_climax_a.position = center
		if _hero_id == "rinne":
			_p_climax_a.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			_p_climax_a.emission_rect_extents = Vector2(310.0, 110.0)
			_p_climax_a.spread = 38.0
			_p_climax_a.initial_velocity_min = 60.0
			_p_climax_a.initial_velocity_max = 165.0
			_p_climax_a.gravity = Vector2(0.0, -55.0)
			_p_climax_a.amount = maxi(10, int(round(30.0 * scale_amt)))
		else:
			_p_climax_a.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINT
			_p_climax_a.spread = 180.0
			_p_climax_a.initial_velocity_min = 220.0
			_p_climax_a.initial_velocity_max = 620.0
			_p_climax_a.gravity = Vector2(0.0, 140.0)
			_p_climax_a.amount = maxi(10, int(round(42.0 * scale_amt)))
		_p_climax_a.visible = true
		_p_climax_a.restart()
		_p_climax_a.emitting = true

	if is_instance_valid(_p_climax_b):
		var grad_b := Gradient.new()
		grad_b.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
		grad_b.colors = PackedColorArray([secondary, accent.lerp(secondary, 0.5), Color(secondary.r, secondary.g, secondary.b, 0.0)])
		_p_climax_b.color_ramp = grad_b
		_p_climax_b.position = center + Vector2(0.0, 55.0 if _hero_id == "rinne" else 0.0)
		if _hero_id == "rinne":
			_p_climax_b.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
			_p_climax_b.emission_rect_extents = Vector2(320.0, 75.0)
			_p_climax_b.initial_velocity_min = 45.0
			_p_climax_b.initial_velocity_max = 135.0
		else:
			_p_climax_b.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINT
			_p_climax_b.initial_velocity_min = 140.0
			_p_climax_b.initial_velocity_max = 360.0
		_p_climax_b.amount = maxi(8, int(round(26.0 * scale_amt)))
		_p_climax_b.visible = true
		_p_climax_b.restart()
		_p_climax_b.emitting = true


func _evaluate_frame(t: float) -> void:
	var prof: Dictionary = HERO_PROFILES[_hero_id]
	var accent: Color = prof["accent"]
	var secondary: Color = prof["secondary"]
	var veil_col: Color = prof["veil"]

	# 1. Veil, atmospheric glow & drifting suprema_particulas.png
	var peak_veil := 0.56 if _reduced_run else 0.72
	var fade_in := smoothstep(0.0, _t_banner * 0.95, t)
	var return_start := _t_impact + (_duration - _t_impact) * 0.30
	var return_end := _duration - 0.03
	var veil_a := peak_veil * fade_in
	if t >= _t_impact:
		var post_drop := smoothstep(_t_impact, return_start, t)
		var post_fade := smoothstep(return_start, return_end, t)
		veil_a = lerpf(peak_veil, peak_veil * 0.48, post_drop) * (1.0 - post_fade)

	_veil_tex.visible = veil_a > 0.004
	_veil_tex.modulate = Color(veil_col.r, veil_col.g, veil_col.b, veil_a)

	var glow_a := smoothstep(0.04, _t_banner, t) * (1.0 - smoothstep(return_start, return_end, t)) * (0.28 if _reduced_run else 0.46)
	_glow_tex.visible = glow_a > 0.004
	_glow_tex.modulate = Color(accent.r, accent.g, accent.b, glow_a)

	var part_a := smoothstep(0.05, _t_banner, t) * (1.0 - smoothstep(return_start, return_end, t)) * (0.45 if _reduced_run else 0.85)
	_particles_sheet_a.visible = part_a > 0.005
	_particles_sheet_b.visible = part_a > 0.005
	if part_a > 0.005:
		var drift := 0.0 if _reduced_run else t * 52.0
		_particles_sheet_a.position = Vector2(fmod(-drift, 160.0), sin(t * 2.2) * 10.0)
		_particles_sheet_a.modulate = Color(accent.r * 0.6 + 0.4, accent.g * 0.6 + 0.4, accent.b * 0.6 + 0.4, part_a)
		_particles_sheet_b.position = Vector2(fmod(drift * 0.7, 160.0) - 80.0, -sin(t * 1.8) * 12.0)
		_particles_sheet_b.modulate = Color(secondary.r * 0.5 + 0.5, secondary.g * 0.5 + 0.5, secondary.b * 0.5 + 0.5, part_a * 0.65)

	# 2. Gothic letterbox bars
	var lb_base := 44.0 if _reduced_run else 56.0
	var lb_h := lb_base
	if t < _t_banner:
		lb_h = lb_base * _ease_out_cubic(clampf(t / maxf(_t_banner * 0.9, 0.01), 0.0, 1.0))
	elif t >= return_start:
		lb_h = lb_base * (1.0 - _ease_in_out_cubic(clampf((t - return_start) / maxf(return_end - return_start, 0.01), 0.0, 1.0)))
	_set_letterbox(lb_h)
	_letterbox_top_trim.color = Color(secondary.r, secondary.g, secondary.b, 0.65)
	_letterbox_bot_trim.color = Color(secondary.r, secondary.g, secondary.b, 0.65)

	# 3. Diagonal Eyes Banner & Title Plate
	_update_eyes_and_title(t, prof)

	# 4. Thematic Hero Climax
	_update_climax(t, prof)

	# 5. WCAG-safe single smooth impact flash (<= 0.26 alpha)
	if t < _t_impact:
		_flash_rect.visible = false
		_flash_rect.color.a = 0.0
	else:
		var dt_f := t - _t_impact
		var peak := 0.11 if _reduced_run else MAX_FLASH_ALPHA
		var fa := peak * exp(-dt_f * (8.5 if _reduced_run else 6.4))
		var fc: Color = prof["flash"]
		_flash_rect.visible = fa > 0.004
		_flash_rect.color = Color(fc.r, fc.g, fc.b, minf(fa, MAX_FLASH_ALPHA))


func _update_eyes_and_title(t: float, prof: Dictionary) -> void:
	var b_start := _t_banner
	var b_end := _t_strike + (0.08 if not _reduced_run else 0.04)
	if t < b_start or t > b_end:
		_banner_group.visible = false
		_title_group.visible = false
		_title_alpha = 0.0
		return

	_banner_group.visible = true
	_title_group.visible = true
	var dur := maxf(b_end - b_start, 0.01)
	var u := clampf((t - b_start) / dur, 0.0, 1.0)

	var open_amt: float
	var fade_a: float
	var slide_px: float
	var bar_slide: float
	var zoom_amt: float
	var sheen_p: float

	if _reduced_run:
		open_amt = 1.0
		fade_a = smoothstep(0.0, 0.16, u) * (1.0 - smoothstep(0.80, 1.0, u))
		slide_px = 0.0
		bar_slide = 0.0
		zoom_amt = 1.03
		sheen_p = -0.35
	else:
		var enter_u := _ease_out_quart(clampf(u / 0.18, 0.0, 1.0))
		var exit_u := _ease_in_cubic(clampf((u - 0.84) / 0.16, 0.0, 1.0))
		open_amt = clampf(enter_u * (1.0 - exit_u), 0.0, 1.0)
		fade_a = clampf(smoothstep(0.0, 0.07, u) * (1.0 - smoothstep(0.88, 1.0, u)), 0.0, 1.0)
		slide_px = lerpf(-56.0, 18.0, _ease_out_cubic(clampf(u / 0.35, 0.0, 1.0))) + u * 16.0
		bar_slide = lerpf(320.0, 0.0, enter_u) + exit_u * 260.0
		zoom_amt = lerpf(1.01, 1.08, u)
		sheen_p = lerpf(-0.18, 1.38, smoothstep(0.08, 0.88, u))

	_eyes_mat.set_shader_parameter("open_amount", open_amt)
	_eyes_mat.set_shader_parameter("band_center_y_px", BANNER_CENTER_Y)
	_eyes_mat.set_shader_parameter("band_half_h_px", BANNER_HALF_H)
	_eyes_mat.set_shader_parameter("band_slope", BANNER_SLOPE)
	_eyes_mat.set_shader_parameter("slide_px", slide_px)
	_eyes_mat.set_shader_parameter("zoom_amount", zoom_amt)
	_eyes_mat.set_shader_parameter("sheen_pos", sheen_p)
	_eyes_mat.set_shader_parameter("streak_strength", 0.14 if _reduced_run else 0.52)
	_eyes_mat.set_shader_parameter("flow_time", t)
	_eyes_mat.set_shader_parameter("fade_alpha", fade_a)

	var half_cur := BANNER_HALF_H * open_amt
	var diag_vec := Vector2(cos(BANNER_ANGLE_RAD), sin(BANNER_ANGLE_RAD))
	var m_tint: Color = prof["moldura_tint"]
	_banner_bar_top.position = Vector2(960.0, BANNER_CENTER_Y - half_cur) - diag_vec * bar_slide
	_banner_bar_bot.position = Vector2(960.0, BANNER_CENTER_Y + half_cur) + diag_vec * bar_slide
	_banner_bar_top.modulate = Color(m_tint.r, m_tint.g, m_tint.b, fade_a)
	_banner_bar_bot.modulate = Color(m_tint.r, m_tint.g, m_tint.b, fade_a)

	# Title sits cleanly below the diagonal eyes band (zero overlap on any hero's eyes!)
	var tx_slide := 0.0 if _reduced_run else lerpf(64.0, 0.0, _ease_out_quart(clampf((u - 0.05) / 0.24, 0.0, 1.0)))
	_title_group.position = Vector2(960.0 + tx_slide, 602.0)
	_title_alpha = smoothstep(0.06, 0.22, u) * (1.0 - smoothstep(0.84, 0.98, u)) * fade_a
	_title_group.modulate = Color(1.0, 1.0, 1.0, _title_alpha)
	_title_plate.queue_redraw()


func _update_climax(t: float, _prof: Dictionary) -> void:
	if t < _t_strike or t >= _duration - 0.02:
		_climax_group.visible = false
		_climax_u = -1.0
		return

	_climax_group.visible = true
	_climax_sp_a.visible = false
	_climax_sp_b.visible = false
	_climax_sp_c.visible = false
	_climax_sp_d.visible = false
	_climax_floor_rune.visible = false

	var pre_u := clampf((t - _t_strike) / maxf(_t_impact - _t_strike, 0.01), 0.0, 1.0)
	var imp_u := clampf((t - _t_impact) / maxf(_duration - _t_impact, 0.01), 0.0, 1.0) if t >= _t_impact else -1.0
	_climax_u = imp_u
	var rm := 0.58 if _reduced_run else 1.0

	match _hero_id:
		"kaelen":
			# Pre-impact sweeping crimson blade arc converging on target
			if t < _t_impact + 0.22:
				var arc_u := clampf((t - _t_strike) / maxf((_t_impact + 0.22) - _t_strike, 0.01), 0.0, 1.0)
				var arc_a := sin(arc_u * PI) * 0.90 * rm
				_climax_sp_a.visible = arc_a > 0.01
				_climax_sp_a.position = _hero_anchor.lerp(_target_anchor, _ease_out_cubic(arc_u))
				_climax_sp_a.rotation = lerpf(-1.25, 0.55, arc_u)
				_climax_sp_a.scale = Vector2.ONE * lerpf(0.95, 1.75, arc_u)
				_climax_sp_a.modulate = Color(1.0, 0.42, 0.34, arc_a)

			# Monumental dual crimson X-cleave & molten embers at impact
			if imp_u >= 0.0:
				var fade1 := 1.0 - smoothstep(0.24, 0.92, imp_u)
				var p1 := _ease_out_cubic(clampf(imp_u / 0.32, 0.0, 1.0))
				_climax_sp_b.visible = fade1 > 0.01
				_climax_sp_b.position = _target_anchor + Vector2(-24.0 + 48.0 * p1, 14.0 - 28.0 * p1)
				_climax_sp_b.rotation = lerpf(-0.24, 0.08, p1)
				_climax_sp_b.scale = Vector2(lerpf(0.85, 2.05, p1), lerpf(1.75, 1.32, p1))
				_climax_sp_b.modulate = Color(1.0, 0.84, 0.58, fade1 * rm)

				var imp_b := clampf((imp_u - 0.08) / 0.92, 0.0, 1.0)
				if imp_u > 0.08:
					var fade2 := 1.0 - smoothstep(0.22, 0.92, imp_b)
					var p2 := _ease_out_cubic(clampf(imp_b / 0.32, 0.0, 1.0))
					_climax_sp_c.visible = fade2 > 0.01
					_climax_sp_c.position = _target_anchor + Vector2(22.0 - 38.0 * p2, -16.0 + 26.0 * p2)
					_climax_sp_c.rotation = lerpf(-0.72, -0.46, p2)
					_climax_sp_c.scale = Vector2(lerpf(0.75, 1.88, p2), lerpf(1.55, 1.20, p2))
					_climax_sp_c.modulate = Color(1.0, 0.32, 0.22, fade2 * 0.94 * rm)

				var emb_a := (1.0 - smoothstep(0.18, 0.94, imp_u)) * 0.92 * rm
				_climax_sp_d.visible = emb_a > 0.01
				_climax_sp_d.position = _target_anchor
				_climax_sp_d.scale = Vector2.ONE * lerpf(0.65, 1.72, _ease_out_quad(imp_u))
				_climax_sp_d.modulate = Color(1.0, 0.78, 0.52, emb_a)

		"rinne":
			# Descending radiant sanctuary beacon beam + translucent dome + rotating floor runes over the squad
			var squad_pt := _target_anchor
			var floor_pt := Vector2(squad_pt.x, 738.0)
			var beam_a := smoothstep(0.0, 0.65, pre_u) if imp_u < 0.0 else (1.0 - smoothstep(0.26, 0.96, imp_u))
			_climax_sp_a.visible = beam_a > 0.01
			_climax_sp_a.position = Vector2(squad_pt.x, 420.0)
			_climax_sp_a.rotation = 0.0
			_climax_sp_a.scale = Vector2(lerpf(0.85, 2.05, _ease_out_cubic(maxf(pre_u, 0.0 if imp_u < 0.0 else 1.0))), 1.44)
			_climax_sp_a.modulate = Color(1.0, 0.90, 0.62, beam_a * 0.42 * rm)

			_climax_floor_plane.position = floor_pt
			_climax_floor_rune.visible = beam_a > 0.01
			_climax_floor_rune.rotation = 0.0 if _reduced_run else t * 1.45
			_climax_floor_rune.scale = Vector2.ONE * lerpf(1.25, 2.25, _ease_out_cubic(maxf(pre_u * 0.5, 0.5 + maxf(imp_u, 0.0) * 0.5)))
			_climax_floor_rune.modulate = Color(0.76, 0.96, 1.0, beam_a * 0.72 * rm)

			if imp_u >= 0.0:
				var dome_a := (1.0 - smoothstep(0.28, 0.96, imp_u)) * rm
				var dome_s := _ease_out_cubic(clampf(imp_u / 0.42, 0.0, 1.0))
				_climax_sp_b.visible = dome_a > 0.01
				_climax_sp_b.position = squad_pt + Vector2(0.0, -18.0)
				_climax_sp_b.rotation = 0.0
				_climax_sp_b.scale = Vector2(lerpf(1.15, 2.15, dome_s), lerpf(0.95, 1.48, dome_s))
				_climax_sp_b.modulate = Color(0.58, 0.92, 1.0, dome_a * 0.42)

				_climax_sp_d.visible = dome_a > 0.01
				_climax_sp_d.position = squad_pt + Vector2(0.0, -8.0)
				_climax_sp_d.scale = Vector2(lerpf(0.85, 1.65, dome_s), lerpf(0.78, 1.26, dome_s))
				_climax_sp_d.modulate = Color(1.0, 0.88, 0.50, dome_a * 0.26)

		"vex":
			# 4-cut rapid violet-magenta cross-slash flurry across target_anchor
			if imp_u >= 0.0:
				var s1_a := _pulse(imp_u, 0.00, 0.10, 0.52) * rm
				_climax_sp_a.visible = s1_a > 0.01
				_climax_sp_a.position = _target_anchor + Vector2(-46.0, -44.0)
				_climax_sp_a.rotation = -0.52
				_climax_sp_a.scale = Vector2(1.48, 1.15) * lerpf(0.72, 1.24, clampf(imp_u / 0.25, 0.0, 1.0))
				_climax_sp_a.modulate = Color(0.96, 0.44, 1.0, s1_a)

				var s2_a := _pulse(imp_u, 0.08, 0.18, 0.66) * rm
				_climax_sp_b.visible = s2_a > 0.01
				_climax_sp_b.position = _target_anchor + Vector2(36.0, -20.0)
				_climax_sp_b.rotation = 0.62
				_climax_sp_b.scale = Vector2(1.38, 1.22) * lerpf(0.70, 1.26, clampf((imp_u - 0.08) / 0.25, 0.0, 1.0))
				_climax_sp_b.modulate = Color(1.0, 0.30, 0.80, s2_a)

				var s3_a := _pulse(imp_u, 0.16, 0.28, 0.80) * rm
				_climax_sp_c.visible = s3_a > 0.01
				_climax_sp_c.position = _target_anchor + Vector2(-18.0, 36.0)
				_climax_sp_c.rotation = 0.18
				_climax_sp_c.scale = Vector2(1.62, 1.18) * lerpf(0.74, 1.30, clampf((imp_u - 0.16) / 0.25, 0.0, 1.0))
				_climax_sp_c.modulate = Color(0.84, 0.34, 1.0, s3_a)

				var sh_a := (1.0 - smoothstep(0.24, 0.94, imp_u)) * 0.95 * rm
				_climax_sp_d.visible = sh_a > 0.01
				_climax_sp_d.position = _target_anchor
				_climax_sp_d.rotation = 0.0 if _reduced_run else imp_u * 0.85
				_climax_sp_d.scale = Vector2.ONE * lerpf(0.65, 1.68, _ease_out_cubic(clampf(imp_u / 0.55, 0.0, 1.0)))
				_climax_sp_d.modulate = Color(1.0, 0.48, 0.92, sh_a)

	_climax_draw.queue_redraw()


func _draw_title_plate() -> void:
	if _title_alpha <= 0.01:
		return
	var prof: Dictionary = HERO_PROFILES[_hero_id]
	var accent: Color = prof["accent"]
	var gold: Color = prof["secondary"]

	# Dark feathered gothic ink backing strip behind title for >10:1 readability over any arena
	var bg_pts := PackedVector2Array([
		Vector2(-460.0, -48.0),
		Vector2(490.0, -48.0),
		Vector2(455.0, 74.0),
		Vector2(-495.0, 74.0),
	])
	_title_plate.draw_colored_polygon(bg_pts, Color(0.025, 0.010, 0.045, 0.78))
	_title_plate.draw_line(Vector2(-420.0, -47.0), Vector2(450.0, -47.0), Color(gold.r, gold.g, gold.b, 0.55), 1.6, true)
	_title_plate.draw_line(Vector2(-455.0, 73.0), Vector2(415.0, 73.0), Color(accent.r, accent.g, accent.b, 0.48), 1.6, true)

	# Ornate divider hairline + central hero diamond between title and subtitle
	var y_rule := 34.0
	_title_plate.draw_line(Vector2(-320.0, y_rule), Vector2(-18.0, y_rule), Color(gold.r, gold.g, gold.b, 0.85), 1.8, true)
	_title_plate.draw_line(Vector2(18.0, y_rule), Vector2(320.0, y_rule), Color(gold.r, gold.g, gold.b, 0.85), 1.8, true)
	_title_plate.draw_line(Vector2(-260.0, y_rule), Vector2(260.0, y_rule), Color(accent.r, accent.g, accent.b, 0.46), 4.5, true)
	var dia := PackedVector2Array([
		Vector2(0.0, y_rule - 8.5),
		Vector2(11.0, y_rule),
		Vector2(0.0, y_rule + 8.5),
		Vector2(-11.0, y_rule),
	])
	_title_plate.draw_colored_polygon(dia, Color(gold.r, gold.g, gold.b, 0.92))
	var inner := PackedVector2Array([
		Vector2(0.0, y_rule - 4.5),
		Vector2(5.5, y_rule),
		Vector2(0.0, y_rule + 4.5),
		Vector2(-5.5, y_rule),
	])
	_title_plate.draw_colored_polygon(inner, accent)


func _draw_climax_fx() -> void:
	if not _climax_group.visible or _climax_u < 0.0:
		return
	var u := _climax_u
	var rm := 0.55 if _reduced_run else 1.0
	var prof: Dictionary = HERO_PROFILES[_hero_id]
	var accent: Color = prof["accent"]
	var secondary: Color = prof["secondary"]
	var c := _target_anchor

	# Delicate feathered shockwave accents supporting painterly climax sprites
	var u1 := clampf(u / 0.72, 0.0, 1.0)
	if u1 < 1.0:
		var r1 := 52.0 + (450.0 if _hero_id == "kaelen" else (420.0 if _hero_id == "rinne" else 370.0)) * _ease_out_cubic(u1)
		var a1 := (1.0 - smoothstep(0.16, 1.0, u1)) * 0.62 * rm
		_climax_draw.draw_arc(c, r1, 0.0, TAU, 64, Color(accent.r, accent.g, accent.b, a1 * 0.36), lerpf(10.0, 2.0, u1), true)
		_climax_draw.draw_arc(c, r1 * 0.97, 0.0, TAU, 64, Color(1.0, 0.95, 0.96, a1 * 0.62), lerpf(2.8, 0.8, u1), true)

	if u > 0.06:
		var u2 := clampf((u - 0.06) / 0.74, 0.0, 1.0)
		if u2 < 1.0:
			var r2 := 34.0 + 320.0 * _ease_out_cubic(u2)
			var a2 := (1.0 - smoothstep(0.14, 1.0, u2)) * 0.54 * rm
			_climax_draw.draw_arc(c, r2, 0.0, TAU, 56, Color(secondary.r, secondary.g, secondary.b, a2 * 0.45), lerpf(6.0, 1.2, u2), true)

	# Hero-specific razor streaks integrated softly with painterly slash textures
	if _hero_id == "vex":
		var cuts := [
			[0.00, Vector2(-265.0, -170.0), Vector2(265.0, 165.0)],
			[0.09, Vector2(250.0, -185.0), Vector2(-255.0, 180.0)],
			[0.18, Vector2(-295.0, 56.0), Vector2(300.0, -80.0)],
			[0.27, Vector2(-180.0, -225.0), Vector2(205.0, 220.0)],
		]
		for cut in cuts:
			var delay := float(cut[0])
			var lu := clampf((u - delay) / 0.42, 0.0, 1.0)
			if u >= delay and lu < 1.0:
				var p0: Vector2 = c + Vector2(cut[1])
				var p1: Vector2 = c + Vector2(cut[2])
				var sweep := _ease_out_cubic(clampf(lu / 0.24, 0.0, 1.0))
				var ca := (1.0 - smoothstep(0.24, 1.0, lu)) * rm
				var head := p0.lerp(p1, sweep)
				_climax_draw.draw_line(p0, head, Color(0.90, 0.20, 1.0, ca * 0.34), lerpf(14.0, 2.5, lu), true)
				_climax_draw.draw_line(p0, head, Color(1.0, 0.90, 1.0, ca * 0.78), lerpf(3.2, 0.8, lu), true)
	elif _hero_id == "kaelen":
		var ku := clampf(u / 0.58, 0.0, 1.0)
		if ku < 1.0:
			var ka := (1.0 - smoothstep(0.22, 1.0, ku)) * rm
			var k_sweep := _ease_out_cubic(clampf(ku / 0.22, 0.0, 1.0))
			var kp0 := c + Vector2(-320.0, -215.0)
			var kp1 := c + Vector2(330.0, 225.0)
			var k_head := kp0.lerp(kp1, k_sweep)
			_climax_draw.draw_line(kp0, k_head, Color(1.0, 0.18, 0.14, ka * 0.38), lerpf(20.0, 3.0, ku), true)
			_climax_draw.draw_line(kp0, k_head, Color(1.0, 0.92, 0.74, ka * 0.82), lerpf(4.8, 1.0, ku), true)
	elif _hero_id == "rinne":
		var ru := clampf(u / 0.85, 0.0, 1.0)
		if ru < 1.0:
			var ra := (1.0 - smoothstep(0.24, 1.0, ru)) * 0.68 * rm
			var dome_r := lerpf(160.0, 335.0, _ease_out_cubic(clampf(ru / 0.45, 0.0, 1.0)))
			var base_c := Vector2(c.x, 738.0)
			_climax_draw.draw_arc(base_c, dome_r, PI, TAU, 48, Color(0.46, 0.94, 1.0, ra * 0.30), 10.0, true)
			_climax_draw.draw_arc(base_c, dome_r, PI, TAU, 48, Color(1.0, 0.92, 0.62, ra * 0.64), 2.4, true)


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


func _play_sfx(sfx_name: String, jitter: float = 0.05) -> void:
	if stage_sound.is_valid() and stage_sound.call(sfx_name):
		return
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


func _pulse(t: float, a: float, b: float, c: float) -> float:
	return smoothstep(a, b, t) * (1.0 - smoothstep(b, c, t))


func _ease_out_quad(x: float) -> float:
	var c := clampf(x, 0.0, 1.0)
	return 1.0 - (1.0 - c) * (1.0 - c)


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
