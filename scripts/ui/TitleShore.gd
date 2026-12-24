extends Control
## A costa é a mesma em todos os perfis. Apenas o texto da partida muda.
## A água, o ar e o feixe do farol não deformam os retratos.
const IMAGE := preload("res://assets/mare/horizon.png")
const BEAM := preload("res://assets/mare/beacon.gdshader")
const MID := 252.0
const FOIL := Color("e1b677")
const LIT := Color("fff1c9")
const INK := Color("080d1b")
const PALE := Color("a6dee8")
var _clock := 0.0
var _paint := ShaderMaterial.new()
var _type := FontVariation.new()
var _legend := FontVariation.new()
var _cinders: CPUParticles2D

func _ready() -> void:
	name = "Vespera"
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	var landscape := TextureRect.new()
	add_child(landscape)
	landscape.name = "Horizon"
	landscape.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	landscape.show_behind_parent = true
	landscape.mouse_filter = MOUSE_FILTER_IGNORE
	landscape.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	landscape.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	landscape.texture = IMAGE
	_paint.shader = BEAM
	landscape.material = _paint
	_type.base_font = preload("res://assets/fonts/cinzel.ttf")
	_type.spacing_glyph = 2
	_type.variation_embolden = 0.53
	_legend.base_font = _type.base_font
	_legend.spacing_glyph = 3
	_legend.variation_embolden = 0.36
	_cinders = CPUParticles2D.new()
	_cinders.name = "Maresia"
	_cinders.amount = 27
	_cinders.lifetime = 8.2
	_cinders.preprocess = 6.2
	_cinders.position = Vector2(836,720)
	_cinders.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_cinders.emission_rect_extents = Vector2(334,23)
	_cinders.direction = Vector2(-0.62,-1.0)
	_cinders.spread = 28.0
	_cinders.initial_velocity_min = 50.0
	_cinders.initial_velocity_max = 115.0
	_cinders.gravity = Vector2(-3.0,4.0)
	_cinders.angular_velocity_min = -50.0
	_cinders.angular_velocity_max = 56.0
	_cinders.scale_amount_min = 0.9
	_cinders.scale_amount_max = 2.6
	var ramp := Gradient.new()
	ramp.set_color(0,Color(FOIL,0.0))
	ramp.set_color(1,Color(PALE,0.0))
	ramp.add_point(0.22,Color(FOIL,0.8))
	ramp.add_point(0.64,Color(PALE,0.43))
	_cinders.color_ramp = ramp
	add_child(_cinders)
	set_motion(not GameState.reduced_motion)

# A máscara é transitória, não captura comandos e não retém a cena anterior.
static func first_light(holder: Control) -> TextureRect:
	var shore := TextureRect.new()
	var beam := ShaderMaterial.new()
	beam.shader = BEAM
	beam.set_shader_parameter("movement", 0.0)
	shore.material = beam
	shore.texture = IMAGE
	shore.name = "FirstLight"
	shore.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shore.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	shore.mouse_filter = MOUSE_FILTER_IGNORE
	holder.add_child(shore)
	shore.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var transition := shore.create_tween()
	transition.tween_method(func(t: float) -> void: beam.set_shader_parameter("depart", t), 0.0, 1.0, 0.73)
	transition.tween_callback(shore.queue_free)
	return shore


func set_motion(enabled: bool) -> void:
	set_process(enabled)
	_paint.set_shader_parameter("movement",1.0 if enabled else 0.0)
	_cinders.emitting = enabled
	_cinders.visible = enabled

func _process(delta: float) -> void:
	_clock += delta
	_paint.set_shader_parameter("seconds",_clock)

func _draw() -> void:
	# Rosa dos ventos do mapa do Vigia.
	var mark := Vector2(MID,75)
	for direction in [-1.0,1.0]:
		var vector := Vector2.RIGHT * float(direction)
		_threads(self,mark+vector*27.0,vector,118.0,0.70)
		for i in 3:
			_gem(self,mark+vector*(34+i*10),3.0 if i==0 else 1.6,FOIL)
	draw_arc(mark,16,0,TAU,52,Color(FOIL,0.77),1.0,true)
	for i in 8:
		var p := Vector2.UP.rotated(i*PI/4)
		var q := p.orthogonal()
		var apex := mark + p*(33.0 if i%4==0 else (23.0 if i%2==0 else 14.0))
		var shoulder := mark+p*4.4
		draw_colored_polygon(PackedVector2Array([mark,apex,shoulder+q*3.2]),FOIL)
		draw_colored_polygon(PackedVector2Array([mark,apex,shoulder-q*3.2]),Color("805331"))
	draw_circle(mark,4.8,INK)
	_gem(self,mark,3.8,LIT)
	# O título usa a mesma família tipográfica das cartas.
	_line("NOCTURNE",177,66,LIT)
	_line("COVENANT",245,66,LIT)
	var chapter := "ECOS DA MARÉ ZERO"
	var span := _legend.get_string_size(chapter,HORIZONTAL_ALIGNMENT_LEFT,-1,17).x
	draw_string(_legend,Vector2(MID-span*0.5,290),chapter,HORIZONTAL_ALIGNMENT_LEFT,-1,17,FOIL)
	for d in [-1.0,1.0]:
		var pin:=Vector2(MID+d*(span*0.5+15),284)
		_gem(self,pin,3.5,FOIL)
		_threads(self,pin,Vector2(d,0.0),62,0.81)

func _line(word: String, baseline: float, px: int, tone: Color) -> void:
	var w := _type.get_string_size(word,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
	var xy := Vector2(roundf(MID-w*0.5),baseline)
	draw_string_outline(_type,xy+Vector2(1,4),word,HORIZONTAL_ALIGNMENT_LEFT,-1,px,9,Color(INK,0.50))
	draw_string(_type,xy+Vector2(0,2),word,HORIZONTAL_ALIGNMENT_LEFT,-1,px,Color("835333"))
	draw_string(_type,xy,word,HORIZONTAL_ALIGNMENT_LEFT,-1,px,tone)

static func _threads(c: CanvasItem, start: Vector2, direction: Vector2, length: float, strength: float) -> void:
	var end := start+direction*length
	var width := Vector2(0,0.8)
	c.draw_polygon(PackedVector2Array([start-width,start+width,end+width*0.4,end-width*0.4]),
			PackedColorArray([Color(FOIL,strength),Color(FOIL,strength),Color(FOIL,0),Color(FOIL,0)]))

static func _gem(c: CanvasItem, at: Vector2, r: float, tint: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array([at-Vector2(0,r),at+Vector2(r*0.74,0),
			at+Vector2(0,r),at-Vector2(r*0.74,0)]),tint)

static func _choice_art(bg: Control, b: Button, primary: bool) -> void:
	var h := b.size.y*0.5
	var x := b.size.x*0.5
	var focus := b.has_focus() and not b.disabled
	var selected := focus or (b.is_hovered() and not b.disabled)
	if not selected and not primary:
		return
	var a := 0.95 if selected else 0.52
	var p := PackedVector2Array([Vector2(11,h),Vector2(39,4),Vector2(x*2-39,4),
			Vector2(x*2-11,h),Vector2(x*2-39,h*2-4),Vector2(39,h*2-4),Vector2(11,h)])
	var wash := Color("7e4f23") if b.button_pressed else (Color("3b2b21") if primary else Color("192c3d"))
	bg.draw_colored_polygon(p.slice(0,6),Color(wash,a*0.80))
	bg.draw_polyline(p,Color(FOIL if primary else PALE,a*0.91),1.2,true)
	for d in [-1.0,1.0]:
		for y in [6.8,h*2-6.8]:
			_threads(bg,Vector2(x+d*(x-40),y),Vector2(-d,0),x*0.74,a)
		var r := Vector2(x+d*(x-12),h)
		_gem(bg,r,8.0,FOIL if primary else PALE)
		_gem(bg,r,4.2,INK)
		if focus:
			_gem(bg,r,2.1,LIT)
			_gem(bg,r+Vector2(-d*12,0),3.0,LIT)

func style_choice(b: Button, primary: bool, detail: String = "") -> void:
	var h := 78 if not detail.is_empty() else (66 if primary else 53)
	b.custom_minimum_size = Vector2(400,h)
	b.mouse_default_cursor_shape = CURSOR_ARROW if b.disabled else CURSOR_POINTING_HAND
	b.add_theme_font_override("font",ThemeUI.title_font())
	b.add_theme_font_size_override("font_size",23 if primary else 20)
	for state in ["normal","pressed","hover","focus","disabled","hover_pressed"]:
		var style:=StyleBoxEmpty.new()
		if not detail.is_empty():
			style.content_margin_bottom=22
		b.add_theme_stylebox_override(state,style)
	b.add_theme_color_override("font_color",LIT if primary else Color("ebdfc9"))
	b.add_theme_color_override("font_hover_color",Color.WHITE)
	b.add_theme_color_override("font_focus_color",LIT if primary else PALE)
	b.add_theme_color_override("font_pressed_color",FOIL)
	b.add_theme_color_override("font_disabled_color",Color("aaa4a2"))
	b.add_theme_color_override("font_outline_color",Color("070b14"))
	b.add_theme_constant_override("outline_size",4)
	# O filete fica atrás da tipografia do botão nativo.
	var bg:=Control.new()
	bg.name="Engraving"
	b.add_child(bg)
	bg.show_behind_parent = true
	bg.mouse_filter=MOUSE_FILTER_IGNORE
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.draw.connect(_choice_art.bind(bg,b,primary))
	for change in [b.mouse_entered,b.mouse_exited,b.focus_entered,b.focus_exited,b.button_down,b.button_up]:
		change.connect(bg.queue_redraw)
	if not detail.is_empty():
		var caption := Label.new()
		b.add_child(caption)
		caption.name="Checkpoint"
		caption.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
		caption.mouse_filter=MOUSE_FILTER_IGNORE
		caption.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		caption.offset_top=-35
		caption.offset_bottom=-10
		caption.add_theme_font_override("font",ThemeUI.body_font())
		caption.add_theme_font_size_override("font_size",18)
		caption.add_theme_color_override("font_color",Color("f1d5a9"))
		caption.add_theme_color_override("font_outline_color",INK)
		caption.add_theme_constant_override("outline_size",3)
		caption.text=detail
	b.accessibility_name=b.text if detail.is_empty() else b.text+" · "+detail
