# GDScript | scripts/ui/CardInspectionView.gd | Fase 5.12
# Inspecao ampliada da carta: ilustracao protagonista em alta resolucao com
# movimento interno em intensidade completa, painel lateral com a descricao
# integral e a previa numerica. Diferente do hover rapido (que agora mostra
# so a faixa-resumo): aqui o jogador observa a pintura.
# Abre por clique direito, toque longo ou tecla I sobre a carta em hover;
# fecha com clique, Esc ou clique direito. Nao altera estado de gameplay.
class_name CardInspectionView
extends Control

signal closed

var _t := 0.0
var _closing := false
var _card_root: Control
var _art_mat: ShaderMaterial
var _frame_mat: ShaderMaterial
var _reduced := false
var card_id := ""


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 90
	visible = false


# data: {card, art_tex, frame_tex, art_mat, frame_mat, accent, cost_text,
#        owner_line, full_desc, preview_text, summary, reduced}
func open_card(data: Dictionary) -> void:
	for ch in get_children():
		ch.queue_free()
	_t = 0.0
	_closing = false
	_reduced = bool(data.get("reduced", false))
	var c: Dictionary = data.get("card", {})
	card_id = String(c.get("id", ""))
	var accent: Color = data.get("accent", UITokens.ACCENT)

	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.02, 0.01, 0.04, 0.72)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)

	# Carta ampliada a esquerda do centro; painel de informacoes a direita.
	var vp := get_viewport_rect().size
	if vp.x < 100.0:
		vp = Vector2(1280, 720)
	# 5.14: altura util real (barra superior + margens), sem corte inferior.
	var card_h := minf(vp.y - 96.0, 640.0)
	var card_w := card_h * (140.0 / 190.0)
	_card_root = Control.new()
	_card_root.size = Vector2(card_w, card_h)
	_card_root.position = Vector2(vp.x * 0.5 - card_w - 28.0, (vp.y - card_h) * 0.5)
	_card_root.pivot_offset = _card_root.size * 0.5
	_card_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_card_root)

	var shadow := Panel.new()
	shadow.size = _card_root.size
	shadow.position = Vector2(10, 18)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sst := StyleBoxFlat.new()
	sst.bg_color = Color(0.0, 0.0, 0.0, 0.55)
	sst.set_corner_radius_all(14)
	sst.shadow_size = 42
	sst.shadow_color = Color(0, 0, 0, 0.6)
	shadow.add_theme_stylebox_override("panel", sst)
	_card_root.add_child(shadow)

	var art := TextureRect.new()
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	art.texture = data.get("art_tex", null)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art_mat = data.get("art_mat", null)
	if _art_mat != null:
		art.material = _art_mat
		# 5.14: emissao contida na inspecao (fim da superexposicao da Chama).
		_art_mat.set_shader_parameter("living_amt", 0.0 if _reduced else 0.95)
		_art_mat.set_shader_parameter("hover_amt", 1.0)
		_art_mat.set_shader_parameter("inspect_amt", 1.0)
		_art_mat.set_shader_parameter("quality", 0.0 if _reduced else 2.0)
		_art_mat.set_shader_parameter("activation_amt", 0.0)
		_art_mat.set_shader_parameter("dissolve_amt", 0.0)
	_card_root.add_child(art)
	# 5.14: multicamadas em qualidade de inspecao sobre a pintura-base.
	var layered := CardLayeredArt.new()
	if layered.setup(String(data.get("card_id", "")), _reduced):
		_card_root.add_child(layered)
		layered.set_state(1 if _reduced else 4, Vector2.ZERO)  # 5.18: inspecao = nivel 4 (maxima)
	else:
		layered.queue_free()

	var frame := TextureRect.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame.texture = data.get("frame_tex", null)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame_mat = data.get("frame_mat", null)
	if _frame_mat != null:
		frame.material = _frame_mat
		_frame_mat.set_shader_parameter("hover_amt", 1.0)
		_frame_mat.set_shader_parameter("energy_amt", 1.25)
	_card_root.add_child(frame)

	# Titulo + custo sobre gradiente localizado (ilustracao protagonista).
	var top_shade := TextureRect.new()
	top_shade.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_shade.offset_bottom = card_h * 0.16
	top_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_shade.stretch_mode = TextureRect.STRETCH_SCALE
	top_shade.texture = ThemeUI.vertical_fade(
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.78),
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.0))
	top_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.add_child(top_shade)

	var cost_lbl := Label.new()
	cost_lbl.text = String(data.get("cost_text", ""))
	cost_lbl.position = Vector2(18, 12)
	cost_lbl.add_theme_font_size_override("font_size", 34)
	cost_lbl.add_theme_color_override("font_color", UITokens.ACCENT_LIGHT)
	cost_lbl.add_theme_constant_override("outline_size", 8)
	cost_lbl.add_theme_color_override("font_outline_color", UITokens.PLANE_VOID)
	cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.add_child(cost_lbl)

	var title_lbl := Label.new()
	title_lbl.text = String(c.get("name", ""))
	title_lbl.position = Vector2(64, 16)
	title_lbl.size = Vector2(card_w - 80.0, 64)
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 30)
	title_lbl.add_theme_color_override("font_color", Color.WHITE)
	title_lbl.add_theme_constant_override("outline_size", 8)
	title_lbl.add_theme_color_override("font_outline_color", UITokens.PLANE_VOID)
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_card_root.add_child(title_lbl)

	# Faixa-resumo inferior compacta (~18% da altura).
	var strip := PanelContainer.new()
	strip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	strip.offset_left = 12
	strip.offset_right = -12
	strip.offset_top = -card_h * 0.20
	strip.offset_bottom = -12
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var strip_st := StyleBoxFlat.new()
	strip_st.bg_color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.62)
	strip_st.set_corner_radius_all(8)
	strip_st.set_content_margin_all(10.0)
	strip_st.border_color = UITokens.with_alpha(ThemeUI.heraldic(accent), 0.8)
	strip_st.set_border_width(SIDE_LEFT, 3)
	strip.add_theme_stylebox_override("panel", strip_st)
	var strip_lbl := Label.new()
	strip_lbl.text = String(data.get("summary", "")).replace("\n", " · ")
	strip_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	strip_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	strip_lbl.add_theme_font_size_override("font_size", 19)
	strip_lbl.add_theme_color_override("font_color", UITokens.TEXT)
	strip_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	strip.add_child(strip_lbl)
	strip.visible = false  # 5.14: sem redundancia com o painel lateral
	_card_root.add_child(strip)

	# Painel lateral: descricao integral + previa numerica + dono/tipo.
	var panel := PanelContainer.new()
	var panel_w := minf(380.0, vp.x * 0.34)
	panel.size = Vector2(panel_w, card_h * 0.72)
	panel.position = Vector2(vp.x * 0.5 + 28.0, (vp.y - panel.size.y) * 0.5)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pst := StyleBoxFlat.new()
	pst.bg_color = UITokens.with_alpha(UITokens.PLANE_CHROME, 0.94)
	pst.set_corner_radius_all(10)
	pst.set_content_margin_all(20.0)
	pst.border_color = UITokens.with_alpha(ThemeUI.heraldic(accent), 0.75)
	pst.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", pst)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(vb)
	var owner_lbl := Label.new()
	owner_lbl.text = String(data.get("owner_line", "")).to_upper()
	owner_lbl.add_theme_font_size_override("font_size", 14)
	owner_lbl.add_theme_color_override("font_color", ThemeUI.heraldic(accent).lightened(0.35))
	vb.add_child(owner_lbl)
	var desc_lbl := Label.new()
	desc_lbl.text = String(data.get("full_desc", ""))
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 20)
	desc_lbl.add_theme_color_override("font_color", UITokens.TEXT)
	vb.add_child(desc_lbl)
	var prev_lbl := Label.new()
	prev_lbl.text = String(data.get("preview_text", ""))
	prev_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prev_lbl.add_theme_font_size_override("font_size", 16)
	prev_lbl.add_theme_color_override("font_color", UITokens.ACCENT_LIGHT)
	vb.add_child(prev_lbl)
	var hint := Label.new()
	hint.text = "Clique ou Esc para fechar"
	hint.add_theme_font_size_override("font_size", 13)
	hint.add_theme_color_override("font_color", UITokens.TEXT_3)
	vb.add_child(hint)
	add_child(panel)

	visible = true
	modulate.a = 0.0
	_card_root.scale = Vector2.ONE * (1.0 if _reduced else 0.92)
	set_process(true)


func close_view() -> void:
	if not visible or _closing:
		return
	_closing = true


# 5.93.1: diagnostico do fechamento (teste nao le campo privado).
func is_closing() -> bool:
	return _closing


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	var target_a := 0.0 if _closing else 1.0
	# 5.93.1: fade independente de fps (antes durava 0,10-0,34 s conforme o ritmo).
	modulate.a = lerpf(modulate.a, target_a, 1.0 - exp(-10.0 * delta))
	if _card_root != null and not _reduced:
		var s := lerpf(_card_root.scale.x, 1.0, 1.0 - exp(-8.0 * delta))
		_card_root.scale = Vector2.ONE * s
		# Inclinacao lenta e continua: a luz varre a pintura com o cursor parado.
		var tilt := Vector2(sin(_t * 0.55) * 0.45, cos(_t * 0.42) * 0.28)
		if _art_mat != null:
			_art_mat.set_shader_parameter("tilt", tilt)
		if _frame_mat != null:
			_frame_mat.set_shader_parameter("tilt", tilt)
	if _closing and modulate.a < 0.03:
		visible = false
		_closing = false
		set_process(false)
		closed.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		close_view()
		accept_event()
