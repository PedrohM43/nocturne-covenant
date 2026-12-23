# GDScript | scripts/ui/ThemeUI.gd | Camada de tema do Nocturne Covenant.
# Um papel por superficie (panel, card, card_selected, card_enemy, card_suprema,
# button, button_primary, chip) e um LabelSettings por papel de texto. Nenhuma
# cor nasce aqui: tudo vem de UITokens para existir uma unica fonte.
class_name ThemeUI
extends RefCounted

# Aliases legados: telas antigas leem ThemeUI.COL_* e passam a herdar o token.
static var COL_BG := UITokens.PLANE_VOID
static var COL_PANEL := UITokens.PLANE_CHROME
static var COL_PANEL_DARK := UITokens.PLANE_CHROME
static var COL_BORDER := Color(UITokens.TEXT_3.r, UITokens.TEXT_3.g, UITokens.TEXT_3.b, 0.45)
static var COL_ACCENT := UITokens.HP_ENEMY
static var COL_CYAN := UITokens.ARCANE
static var COL_GOLD := UITokens.ACCENT
static var COL_TEXT := UITokens.TEXT
static var COL_MUTED := UITokens.TEXT_2

const FONT_BODY := "res://assets/fonts/ebgaramond.ttf"
const FONT_TITLE := "res://assets/fonts/cinzel.ttf"
const FONT_BLACK := "res://assets/fonts/pirata.ttf"

static var _title_font: Font
static var _black_font: Font
static var _body_font: Font
static var _ls_cache: Dictionary = {}
static var _desat_shader: Shader


# Fonte de titulo (Cinzel, peso alto) para nomes proprios, cabecalhos e botoes.
static func title_font() -> Font:
	if _title_font == null and ResourceLoader.exists(FONT_TITLE):
		var fv := FontVariation.new()
		fv.base_font = load(FONT_TITLE)
		fv.variation_embolden = 0.55
		fv.spacing_glyph = 1
		_title_font = fv
	return _title_font


# Fonte de display (Pirata One) para titulos grandes e faixas de evento.
static func black_font() -> Font:
	if _black_font == null and ResourceLoader.exists(FONT_BLACK):
		_black_font = load(FONT_BLACK)
	return _black_font


static func body_font() -> Font:
	if _body_font == null:
		_body_font = load_tex_font_safe(FONT_BODY)
	return _body_font


static func install_theme(root: Node) -> void:
	if root == null:
		return
	var th := Theme.new()
	var body := body_font()
	if body != null:
		th.default_font = body
	th.default_font_size = UITokens.FONT_BODY
	var tf := title_font()
	if tf != null:
		th.set_font("font", "Button", tf)
	# 5.76: barra de rolagem e tooltip no tema do jogo (antes cinza padrao
	# do Godot vazando em baralho/pilhas/loja e nos tooltips de relquia).
	var scroll_bg := make_panel_style(UITokens.PLANE_VOID, Color(UITokens.TEXT_3.r, UITokens.TEXT_3.g, UITokens.TEXT_3.b, 0.25), UITokens.RADIUS, UITokens.BORDER)
	scroll_bg.content_margin_left = 5
	scroll_bg.content_margin_right = 5
	scroll_bg.content_margin_top = 2
	scroll_bg.content_margin_bottom = 2
	var grab := make_panel_style(Color(UITokens.ACCENT.r, UITokens.ACCENT.g, UITokens.ACCENT.b, 0.55), Color(UITokens.ACCENT.r, UITokens.ACCENT.g, UITokens.ACCENT.b, 0.55), UITokens.RADIUS, UITokens.BORDER)
	grab.content_margin_left = 5
	grab.content_margin_right = 5
	grab.content_margin_top = 2
	grab.content_margin_bottom = 2
	var grab_hi := make_panel_style(UITokens.ACCENT, UITokens.ACCENT, UITokens.RADIUS, UITokens.BORDER)
	grab_hi.content_margin_left = 5
	grab_hi.content_margin_right = 5
	grab_hi.content_margin_top = 2
	grab_hi.content_margin_bottom = 2
	for bar_type in ["VScrollBar", "HScrollBar"]:
		th.set_stylebox("scroll", bar_type, scroll_bg)
		th.set_stylebox("scroll_focus", bar_type, focus_ring())
		th.set_stylebox("grabber", bar_type, grab)
		th.set_stylebox("grabber_highlight", bar_type, grab_hi)
		th.set_stylebox("grabber_pressed", bar_type, grab_hi)
	var tip := make_panel_style(Color(UITokens.PLANE_CHROME.r, UITokens.PLANE_CHROME.g, UITokens.PLANE_CHROME.b, 0.96), Color(UITokens.ACCENT.r, UITokens.ACCENT.g, UITokens.ACCENT.b, 0.65), UITokens.RADIUS, UITokens.BORDER)
	tip.content_margin_left = 10
	tip.content_margin_right = 10
	tip.content_margin_top = 7
	tip.content_margin_bottom = 7
	th.set_stylebox("panel", "TooltipPanel", tip)
	th.set_color("font_color", "TooltipLabel", UITokens.TEXT)
	th.set_font_size("font_size", "TooltipLabel", UITokens.FONT_META)
	root.theme = th


static func load_tex_font_safe(path: String) -> Font:
	if ResourceLoader.exists(path):
		return load(path) as Font
	return null


# --- Tipografia por papel --------------------------------------------------
# Quatro degraus, dois pesos: serifada em nome proprio e titulo, sans no numero.
static func label_settings_for(role: String) -> LabelSettings:
	if _ls_cache.has(role):
		return _ls_cache[role]
	var ls := LabelSettings.new()
	ls.font = body_font()
	ls.font_size = UITokens.FONT_BODY
	ls.font_color = UITokens.TEXT
	match role:
		"title":
			ls.font = title_font()
			ls.font_size = UITokens.FONT_TITLE
			ls.font_color = UITokens.TEXT
		"unit_name":
			ls.font = title_font()
			ls.font_size = UITokens.FONT_UNIT
			ls.font_color = UITokens.TEXT
			ls.outline_size = 3
			ls.outline_color = Color(UITokens.PLANE_VOID.r, UITokens.PLANE_VOID.g, UITokens.PLANE_VOID.b, 0.85)
		"body":
			ls.font_size = UITokens.FONT_BODY
			ls.font_color = UITokens.TEXT
		"meta":
			ls.font_size = UITokens.FONT_META
			ls.font_color = UITokens.TEXT_2
		"num_critical":
			# Numero de leitura critica (HP, PA, custo) no degrau de unidade:
			# glifo grosso o bastante para sobreviver a reducao e a antialiasing.
			ls.font = title_font()
			ls.font_size = UITokens.FONT_UNIT
			ls.font_color = UITokens.TEXT
			ls.outline_size = 3
			ls.outline_color = Color(UITokens.PLANE_VOID.r, UITokens.PLANE_VOID.g, UITokens.PLANE_VOID.b, 0.9)
		_:
			pass
	_ls_cache[role] = ls
	return ls


# Aplica o papel tipografico; a cor extra serve para estado (dano, colapso).
static func apply_label(lbl: Label, role: String, color: Color = Color(0, 0, 0, 0)) -> void:
	if lbl == null:
		return
	var settings := label_settings_for(role)
	if color.a > 0.0:
		# LabelSettings vence theme override: sem duplicar, a cor passada pelo
		# chamador nunca aparecia (custo de carta ilegal nao escurecia).
		settings = settings.duplicate()
		settings.font_color = color
	lbl.label_settings = settings


# Mantido para as chamadas antigas: cabecalho serifado no degrau mais proximo.
static func header(lbl: Label, size: int, color: Color = UITokens.ACCENT) -> void:
	if lbl == null:
		return
	var step := UITokens.font_step(size)
	lbl.label_settings = label_settings_for("unit_name" if step >= UITokens.FONT_UNIT else "body")
	lbl.add_theme_font_size_override("font_size", step)
	lbl.add_theme_color_override("font_color", color)


# Troca a face do Label para Cinzel sem tocar na cor ja definida.
static func apply_title_face(lbl: Label, size: int) -> void:
	if lbl == null:
		return
	var tf := title_font()
	if tf != null:
		lbl.add_theme_font_override("font", tf)
	lbl.add_theme_font_size_override("font_size", UITokens.font_step(size))


# Puxa acentos de personagem para tons de estandarte/veludo, longe do neon.
# Matizes frios (ciano/azul/roxo) sao remapeados para ferro, vinho e oxblood:
# manter o matiz original deixaria a interface medieval com bordas neon.
static func heraldic(c: Color) -> Color:
	var h := c.h
	var s := minf(c.s, 0.50)
	var v := clampf(c.v, 0.46, 0.82)
	if h > 0.40 and h <= 0.58:
		return Color.from_hsv(0.60, 0.12, clampf(v, 0.50, 0.68))
	if h > 0.58 and h <= 0.72:
		return Color.from_hsv(0.62, 0.24, clampf(v, 0.42, 0.58))
	if h > 0.72 and h <= 0.88:
		return Color.from_hsv(0.92, 0.38, clampf(v, 0.40, 0.54))
	if h > 0.88:
		return Color.from_hsv(0.985, 0.46, clampf(v, 0.38, 0.52))
	if h > 0.13 and h <= 0.25:
		return Color.from_hsv(0.10, 0.42, clampf(v, 0.52, 0.72))
	if h > 0.25 and h <= 0.40:
		return Color.from_hsv(0.24, 0.30, clampf(v, 0.40, 0.56))
	return Color.from_hsv(h, s, v)


# Recorta uma folha horizontal em N quadros soltos, para quem precisa controlar
# o proprio relogio (idle do heroi so anda quando a carta dele esta em destaque).
# Nao trocar por AnimatedTexture: com AtlasTexture por quadro ela desenha a folha
# inteira esticada no card (aparece como N colunas). Trocar texture no _process e
# o caminho que funciona.
static func sheet_frames(path: String, frames: int) -> Array:
	if frames < 1 or not ResourceLoader.exists(path):
		return []
	var sheet := load(path) as Texture2D
	if sheet == null:
		return []
	# Quadros quadrados: deduz a contagem pela largura/altura quando o chamador
	# nao sabe. Fatiar uma folha 1536x512 em 4 cortava o personagem ao meio.
	if sheet.get_height() > 0 and sheet.get_width() % sheet.get_height() == 0:
		var auto_frames := sheet.get_width() / sheet.get_height()
		if auto_frames >= 1:
			frames = auto_frames
	var fw := float(sheet.get_width()) / float(frames)
	var fh := float(sheet.get_height())
	var out: Array = []
	for i in range(frames):
		var frame := AtlasTexture.new()
		frame.atlas = sheet
		frame.region = Rect2(float(i) * fw, 0.0, fw, fh)
		out.append(frame)
	return out


# --- Forma: uma linguagem so ----------------------------------------------
# Raio e fio sao fixos. Os parametros antigos continuam aceitos para nao quebrar
# chamadas, mas nao alteram a linguagem: card e botao 2 px, painel reto, fio 1 px.
static func make_panel_style(bg: Color = UITokens.PLANE_CHROME, border: Color = COL_BORDER, _radius: int = 2, border_w: int = 1) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(clampi(border_w, UITokens.BORDER, UITokens.BORDER_SELECTED))
	sb.set_corner_radius_all(UITokens.RADIUS)
	sb.content_margin_left = UITokens.PAD
	sb.content_margin_right = UITokens.PAD
	sb.content_margin_top = UITokens.PAD
	sb.content_margin_bottom = UITokens.PAD
	return sb


static func shadowize(sb: StyleBoxFlat) -> StyleBoxFlat:
	sb.shadow_color = UITokens.SHADOW_COLOR
	sb.shadow_size = UITokens.SHADOW_SIZE
	sb.shadow_offset = UITokens.SHADOW_OFFSET
	return sb


# Vidro fumê do chrome. O material vale só para o desenho do próprio controle:
# os filhos (texto, cartas) seguem com o material deles.
static func frost_panel(control: Control, strength: float = 0.78, blur: float = 2.4) -> void:
	if control == null:
		return
	var sh := load_shader_safe("res://assets/fx/frosted_panel.gdshader")
	if sh == null:
		return
	var mat := ShaderMaterial.new()
	mat.shader = sh
	mat.set_shader_parameter("tint", UITokens.PLANE_CHROME)
	mat.set_shader_parameter("strength", strength)
	mat.set_shader_parameter("blur", blur)
	control.material = mat

# Painel: chrome puro, sem sombra. Nao e superficie elevada.
static func role_panel(bg: Color = UITokens.PLANE_CHROME) -> StyleBoxFlat:
	return make_panel_style(bg, Color(UITokens.TEXT_3.r, UITokens.TEXT_3.g, UITokens.TEXT_3.b, 0.35), UITokens.RADIUS, UITokens.BORDER)


# Card: fio neutro no comum, acento claro no selecionado, vermelho no inimigo,
# e a suprema usa o mesmo fio do card comum (o ouro fica reservado ao CTA).
static func role_card(selected: bool = false, enemy: bool = false, suprema: bool = false) -> StyleBoxFlat:
	if enemy:
		return make_panel_style(UITokens.PLANE_CARD, UITokens.HP_ENEMY, UITokens.RADIUS, UITokens.BORDER)
	if selected:
		return make_panel_style(UITokens.PLANE_CARD, UITokens.ACCENT_LIGHT, UITokens.RADIUS, UITokens.BORDER_SELECTED)
	if suprema:
		# Suprema e chip solto sobre o cenario, nao caixa de carvao.
		return make_panel_style(
			UITokens.with_alpha(UITokens.PLANE_CHROME, 0.62),
			Color(UITokens.TEXT_3.r, UITokens.TEXT_3.g, UITokens.TEXT_3.b, 0.30),
			UITokens.RADIUS, UITokens.BORDER)
	return make_panel_style(UITokens.PLANE_CARD, Color(UITokens.TEXT_3.r, UITokens.TEXT_3.g, UITokens.TEXT_3.b, 0.55), UITokens.RADIUS, UITokens.BORDER)


# Botao: chrome no comum, acento no primario. Hover acende a borda e o brilho
# sem mexer no tamanho (mudar tamanho no hover reorganiza a linha inteira).
static func style_button(btn: Button, accent: Color = UITokens.PLANE_CHROME, border: Color = Color(0, 0, 0, 0)) -> void:
	if btn == null:
		return
	var edge := border
	if edge.a <= 0.0:
		edge = Color(UITokens.TEXT_3.r, UITokens.TEXT_3.g, UITokens.TEXT_3.b, 0.55)
	var normal := make_panel_style(accent, edge, UITokens.RADIUS, UITokens.BORDER)
	var hover := make_panel_style(accent.lightened(0.06), edge.lerp(UITokens.TEXT, 0.25), UITokens.RADIUS, UITokens.BORDER_SELECTED)
	var pressed := make_panel_style(accent.darkened(0.10), edge.lerp(UITokens.ACCENT, 0.35), UITokens.RADIUS, UITokens.BORDER_SELECTED)
	var disabled := make_panel_style(UITokens.PLANE_CHROME, Color(UITokens.TEXT_3.r, UITokens.TEXT_3.g, UITokens.TEXT_3.b, 0.25), UITokens.RADIUS, UITokens.BORDER)
	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", focus_ring())
	btn.add_theme_color_override("font_focus_color", UITokens.ACCENT_LIGHT)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", UITokens.TEXT)
	btn.add_theme_color_override("font_hover_color", UITokens.TEXT)
	btn.add_theme_color_override("font_disabled_color", Color(UITokens.TEXT_2.r, UITokens.TEXT_2.g, UITokens.TEXT_2.b, 0.45))
	# 5.78: cursor de maozinha em todo botao do tema (antes seta comum;
	# so hotspot/pilha/esquadrao sinalizavam clique).
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


# 5.73: anel de foco de teclado distinto do hover (dourado vazado por fora);
# antes focus=hover e quem navega por Tab nao sabia onde estava.
static func focus_ring() -> StyleBoxFlat:
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.border_color = UITokens.ACCENT
	focus.set_border_width_all(UITokens.BORDER_SELECTED)
	focus.set_corner_radius_all(UITokens.RADIUS + 2)
	focus.set_expand_margin_all(3.0)
	return focus


# Slider: trilha de carvao, preenchimento dourado e puxador em losango.
# Era o unico controle com o tema padrao cinza/branco do Godot (5.74).
static var _grabber_tex: Texture2D
static var _grabber_hi_tex: Texture2D


static func _diamond_tex(fill: Color) -> Texture2D:
	var n := 24
	var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
	for y in range(n):
		for x in range(n):
			var d := absf(float(x) - 11.5) + absf(float(y) - 11.5)
			if d <= 8.0:
				img.set_pixel(x, y, fill)
			elif d <= 10.5:
				img.set_pixel(x, y, UITokens.PLANE_VOID)
	return ImageTexture.create_from_image(img)


static func style_slider(slider: HSlider) -> void:
	if slider == null:
		return
	var track := make_panel_style(UITokens.PLANE_VOID, Color(UITokens.TEXT_3.r, UITokens.TEXT_3.g, UITokens.TEXT_3.b, 0.45), UITokens.RADIUS, UITokens.BORDER)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	var fill := make_panel_style(UITokens.ACCENT, UITokens.ACCENT, UITokens.RADIUS, UITokens.BORDER)
	fill.content_margin_top = 3
	fill.content_margin_bottom = 3
	var fill_hi := make_panel_style(UITokens.ACCENT_LIGHT, UITokens.ACCENT_LIGHT, UITokens.RADIUS, UITokens.BORDER)
	fill_hi.content_margin_top = 3
	fill_hi.content_margin_bottom = 3
	if _grabber_tex == null:
		_grabber_tex = _diamond_tex(UITokens.ACCENT)
		_grabber_hi_tex = _diamond_tex(UITokens.ACCENT_LIGHT)
	slider.add_theme_stylebox_override("slider", track)
	slider.add_theme_stylebox_override("grabber_area", fill)
	slider.add_theme_stylebox_override("grabber_area_highlight", fill_hi)
	slider.add_theme_icon_override("grabber", _grabber_tex)
	slider.add_theme_icon_override("grabber_highlight", _grabber_hi_tex)
	slider.add_theme_icon_override("grabber_disabled", _grabber_tex)


# Botao primario: o unico lugar onde o ouro vira area de clique.
static func role_button(btn: Button, primary: bool = false) -> void:
	if btn == null:
		return
	if primary:
		style_button(btn, UITokens.PLANE_CARD, UITokens.ACCENT)
		btn.add_theme_color_override("font_color", UITokens.ACCENT_LIGHT)
		btn.add_theme_color_override("font_hover_color", UITokens.ACCENT_LIGHT)
		var normal := btn.get_theme_stylebox("normal") as StyleBoxFlat
		if normal != null:
			shadowize(normal)
	else:
		style_button(btn)


# Chip: metadado curto (custo, escudo, status) sem borda dourada.
static func role_chip() -> StyleBoxFlat:
	var sb := make_panel_style(Color(UITokens.PLANE_VOID.r, UITokens.PLANE_VOID.g, UITokens.PLANE_VOID.b, 0.55), Color(UITokens.TEXT_3.r, UITokens.TEXT_3.g, UITokens.TEXT_3.b, 0.35), UITokens.RADIUS, UITokens.BORDER)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	sb.content_margin_top = 4
	sb.content_margin_bottom = 4
	return sb


# Marca de canto em losango 3x3: substitui a filigrana por um sinal unico.
static func corner_marks(parent: Control, color: Color) -> Control:
	if parent == null:
		return null
	var marks := Control.new()
	marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var halfway := UITokens.CORNER_MARK * 0.5
	marks.draw.connect(func() -> void:
		var s := marks.size
		for p in [Vector2.ZERO, Vector2(s.x, 0.0), Vector2(0.0, s.y), Vector2(s.x, s.y)]:
			var pts := PackedVector2Array([
				p + Vector2(0.0, -halfway),
				p + Vector2(halfway, 0.0),
				p + Vector2(0.0, halfway),
				p + Vector2(-halfway, 0.0)
			])
			marks.draw_colored_polygon(pts, color)
	)
	parent.add_child(marks)
	return marks


# Segmentos de 10% sobre a barra: leitura de quanto falta sem estimar a olho.
static func bar_ticks(segments: int = 10, color: Color = Color(0, 0, 0, 0)) -> Control:
	var ticks := Control.new()
	ticks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ticks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var col := color if color.a > 0.0 else Color(UITokens.PLANE_VOID.r, UITokens.PLANE_VOID.g, UITokens.PLANE_VOID.b, 0.75)
	ticks.draw.connect(func() -> void:
		var sz := ticks.size
		if sz.x <= 0.0:
			return
		for i in range(1, segments):
			var x := sz.x * float(i) / float(segments)
			ticks.draw_line(Vector2(x, 0.0), Vector2(x, sz.y), col, 1.0)
	)
	return ticks


# Base de contato: elipse escura 2 px sob o sprite, para o bicho nao flutuar.
static func contact_shadow(width: float = 32.0, height: float = 12.0) -> Control:
	var base := Control.new()
	base.custom_minimum_size = Vector2(width, height)
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.draw.connect(func() -> void:
		var sz := base.size
		var pts := PackedVector2Array()
		for i in range(24):
			var a := TAU * float(i) / 24.0
			pts.append(Vector2(sz.x * 0.5 + cos(a) * sz.x * 0.5, sz.y * 0.5 + sin(a) * sz.y * 0.5))
		base.draw_colored_polygon(pts, Color(UITokens.PLANE_VOID.r, UITokens.PLANE_VOID.g, UITokens.PLANE_VOID.b, 0.55))
	)
	return base


# Gradiente vertical para escurecer a base dos retratos (nome e barra legiveis).
static func vertical_fade(from: Color, to: Color) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0, from)
	grad.set_color(1, to)
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(0.0, 1.0)
	tex.width = 8
	tex.height = 96
	return tex


# Base de texto sem retangulo: chapada no rodape (onde ficam nome e barras),
# com fade no topo e nas laterais. O gradiente vertical de largura total deixava
# a aresta do card aparecendo como uma faixa preta reta no palco.
static func plate_fade(color: Color, side: float = 0.18, top: float = 0.55) -> ImageTexture:
	var w := 96
	var h := 64
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var v := float(y) / float(h - 1)
		var a_v := smoothstep(0.0, top, v)
		for x in range(w):
			var u := float(x) / float(w - 1)
			var a_h := smoothstep(0.0, side, minf(u, 1.0 - u))
			img.set_pixel(x, y, Color(color.r, color.g, color.b, a_v * a_h * color.a))
	return ImageTexture.create_from_image(img)


# Vinheta radial: centro transparente, bordas escuras. Segura o olho na arena.
static func radial_vignette(edge: Color) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0, Color(edge.r, edge.g, edge.b, 0.0))
	grad.set_color(1, edge)
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.25, 0.5)
	tex.width = 256
	tex.height = 256
	return tex


# Vinheta do palco: so as bordas escurecem. Espalhar o degrade pelo retangulo
# inteiro apagava o campo; aqui o miolo fica limpo e a queda comeca em 60%.
static func stage_vignette(edge: Color) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([
		Color(edge.r, edge.g, edge.b, 0.0),
		Color(edge.r, edge.g, edge.b, 0.0),
		edge
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	# Raio 0.5 (borda da textura) para o miolo ficar limpo ate 55% do campo.
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	return tex


# Halo radial: cor no centro, zero na borda. Usado atras do inimigo, nunca do aliado.
static func radial_glow(color: Color) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.set_color(0, color)
	grad.set_color(1, Color(color.r, color.g, color.b, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 128
	tex.height = 128
	return tex


static func load_tex_safe(path: String) -> Texture2D:
	if ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


static func load_shader_safe(path: String) -> Shader:
	if ResourceLoader.exists(path):
		return load(path) as Shader
	return null


# Material unico de dessaturacao da mao; o uniforme muda por carta.
static func desat_material(amount: float = 0.2) -> ShaderMaterial:
	if _desat_shader == null:
		_desat_shader = load_shader_safe("res://assets/fx/ui_desat.gdshader")
	if _desat_shader == null:
		return null
	var mat := ShaderMaterial.new()
	mat.shader = _desat_shader
	mat.set_shader_parameter("amount", amount)
	return mat


static func act_background(act: int) -> Texture2D:
	var path := "res://assets/backgrounds/spiral_battle.webp" if act >= 2 else "res://assets/backgrounds/town_kurogane.webp"
	var tex := load_tex_safe(path)
	if tex == null:
		tex = load_tex_safe("res://assets/backgrounds/spiral_battle.webp")
	return tex


# Recorta o HUD da area segura do aparelho (notch/barra do Android). No desktop a
# area segura cobre a tela inteira e as margens ficam zero.
static func apply_safe_area(control: Control) -> void:
	if control == null:
		return
	var screen := DisplayServer.screen_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if screen.x <= 0 or screen.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return
	# No Windows o Godot devolve um retangulo fora da tela (bug do backend); nesse
	# caso a area segura nao e confiavel e o HUD deve ficar como esta.
	if safe.position.x < 0 or safe.position.y < 0 or safe.end.x > screen.x or safe.end.y > screen.y:
		return
	var vp := control.get_viewport_rect().size
	if vp.x <= 0.0 or vp.y <= 0.0:
		return
	var sx := vp.x / float(screen.x)
	var sy := vp.y / float(screen.y)
	control.offset_left += maxf(0.0, float(safe.position.x) * sx)
	control.offset_top += maxf(0.0, float(safe.position.y) * sy)
	control.offset_right -= maxf(0.0, float(screen.x - safe.end.x) * sx)
	control.offset_bottom -= maxf(0.0, float(screen.y - safe.end.y) * sy)

# Mesma luz e máscaras no palco da cidade e na Espiral.
const FABRIC_MASKS := {
	"rinne": Vector4(0.88, 0.33, 0.16, 0.15),
	"kaelen": Vector4(0.10, 0.54, 0.26, 0.25),
	"sera": Vector4(0.78, 0.50, 0.18, 0.25),
	"vex": Vector4(0.13, 0.26, 0.22, 0.26)
}


static func hero_material(cid: String, ch: Dictionary, act: int) -> ShaderMaterial:
	return CharacterExpressions.hero_material(cid, ch, act)


const MOODS: Array[String] = CharacterExpressions.MOODS


static func portrait_for(character: Dictionary, mood: String) -> Texture2D:
	return CharacterExpressions.portrait_for(character, mood)
