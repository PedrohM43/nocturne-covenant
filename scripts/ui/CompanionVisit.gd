extends "res://scripts/ui/StoryControls.gd"
## O retrato fica no lado esquerdo. Nenhuma ação do ciclo é consumida ao abrir ou sair.
signal chosen(index: int)
signal dismissed
const ART := {
	"kaelen": preload("res://assets/companions/kaelen.png"),
	"rinne": preload("res://assets/companions/rinne.png"),
	"vex": preload("res://assets/companions/vex.png"),
	"sera": preload("res://assets/companions/sera.png")
}
const BASE := Vector2(1248, 616)
var actor: String
var phase := 0.0
var guest: TextureRect
var acting: CharacterPresentation
var paint: TextureRect
var options: Array[Button] = []
var busy := false
var replying := false
var glow: Color
var reading: Label
var situation: Label
var title: Label
var dismiss: Button
var panel: Control
var wash: Control

func build(id: String, page: Dictionary, evening: bool, response: String, expression: String) -> void:
	name = "CompanionVisit"
	mouse_filter = MOUSE_FILTER_STOP
	actor = id
	var ch: Dictionary = TownDB.get_character(id)
	glow = Color(ch.accent).lightened(0.48)
	replying = not response.is_empty()
	clip_contents = true
	resized.connect(_fit)
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	panel = Control.new()
	panel.mouse_filter = MOUSE_FILTER_IGNORE
	panel.size = BASE
	add_child(panel)
	_fit()
	paint = TextureRect.new()
	paint.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	paint.stretch_mode = TextureRect.STRETCH_SCALE
	paint.size = Vector2(1110, 625)
	paint.position.y = -4
	paint.texture = ART[id]
	paint.mouse_filter = MOUSE_FILTER_IGNORE
	paint.set_meta("mood",expression)
	panel.add_child(paint)
	wash = Control.new()
	wash.size = BASE
	wash.mouse_filter = MOUSE_FILTER_IGNORE
	wash.draw.connect(_paint_light)
	panel.add_child(wash)
	var kind := "Encontro" if evening else "Conversa"
	_line(Rect2(644,31,558,31),16,GOLD,kind+"     ·     "+str(page.place),true)
	title = _line(Rect2(644,74,579,64),32,PAPER,page.title)
	_line(Rect2(42,548,510,46),27,PAPER,ch.short,true)
	if replying:
		_eyes(ch,expression, str(page.mood))
		var parts := response.split("\n\n", false, 1)
		reading = _line(Rect2(644,285,552,132),24,PAPER,parts[0])
		reading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		if parts.size() > 1:
			situation = _line(Rect2(645,431,554,88),18,BLUE,parts[1])
		dismiss = _button("Done","Continuar",Rect2(915,530,282,53),_dismiss,22,panel)
		dismiss.grab_focus()
	else:
		guest = paint
		situation = _line(Rect2(645,132,551,61),19,Color("d4c7b2"),page.action)
		reading = _line(Rect2(644,201,560,116),25,PAPER,"“"+str(page.prompt)+"”")
		_line(Rect2(645,321,380,27),15,glow,"Resposta do Vigia",true)
		dismiss = _button("Leave","Voltar",Rect2(1059,21,140,41),_dismiss,18,panel)
		dismiss.tooltip_text = "Sair sem gastar a ação do ciclo (Esc)"
		for i in 3:
			var choice: Dictionary = page.choices[i]
			var b := _button("Answer"+str(i),str(i+1)+"    "+choice.label,Rect2(644,362+i*77,554,66),_choose.bind(i),20,panel)
			b.set_meta("dialogue_choice", i)
			b.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			b.mouse_default_cursor_shape = CURSOR_POINTING_HAND
			for state in ["normal","hover","pressed","focus"]:
				var style := b.get_theme_stylebox(state) as StyleBoxFlat
				style.content_margin_left = 17
				style.content_margin_right = 12
				style.border_color = Color(glow,0.46) if state=="normal" else GOLD
				style.bg_color = Color("171825ce") if state=="normal" else Color("362832f7")
			options.append(b)
		options[0].grab_focus()
		options[0].focus_neighbor_top = dismiss.get_path()
		dismiss.focus_neighbor_bottom = options[0].get_path()
		for i in 2:
			options[i].focus_neighbor_bottom = options[i+1].get_path()
			options[i+1].focus_neighbor_top = options[i].get_path()
	wash.queue_redraw()

func _fit() -> void:
	if is_instance_valid(panel) and size.x>0 and size.y>0:
		panel.scale = size / BASE

func _line(box: Rect2, px: int, tint: Color, value: String, use_title := false) -> Label:
	var l := _label(box,px,tint,use_title,panel)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.text = value
	return l

func _eyes(ch: Dictionary, mood: String, first: String) -> void:
	var mask := Control.new()
	panel.add_child(mask)
	mask.position=Vector2(644,148)
	mask.size=Vector2(554,117)
	mask.clip_contents=true
	mask.mouse_filter = MOUSE_FILTER_IGNORE
	guest=TextureRect.new()
	guest.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	guest.stretch_mode=TextureRect.STRETCH_SCALE
	guest.mouse_filter = MOUSE_FILTER_IGNORE
	guest.texture=ThemeUI.portrait_for(ch,mood)
	guest.material=CharacterExpressions.portrait_material(actor,mood)
	guest.size=Vector2(554,554)
	var cfg := CharacterExpressions.get_config(actor)
	guest.position.y = 59.0 - 554.0*float(cfg.eye_center.y)/float(cfg.cell_size.y)
	mask.add_child(guest)
	acting=CharacterPresentation.new()
	mask.add_child(acting)
	acting.setup(actor,guest,"portrait",maxi(0,TownDB.CHAR_ORDER.find(actor)))
	acting.set_mood(first,true)
	acting.set_mood(mood,GameState.reduced_motion)
	var edge := Control.new()
	mask.add_child(edge)
	edge.size=mask.size
	edge.mouse_filter = MOUSE_FILTER_IGNORE
	edge.draw.connect(func():
		edge.draw_rect(Rect2(Vector2.ZERO,edge.size),Color(GOLD,0.76),false,1.3)
		for i in 42:
			var c := Color("090b16")
			c.a=0.78*pow(1.0-i/42.0,2.0)
			edge.draw_rect(Rect2(i,0,1,117),c)
			edge.draw_rect(Rect2(553-i,0,1,117),c))

func _choose(i: int) -> void:
	if busy or not is_visible_in_tree() or is_queued_for_deletion() or replying:
		return
	busy=true
	chosen.emit(i)

func _dismiss() -> void:
	if busy or not is_visible_in_tree() or is_queued_for_deletion():
		return
	busy=true
	dismissed.emit()

func _unhandled_key_input(event: InputEvent) -> void:
	if busy or not is_visible_in_tree() or is_queued_for_deletion() or not (event is InputEventKey and event.pressed and not event.echo):
		return
	var view := get_viewport()
	if event.keycode==KEY_ESCAPE:
		_dismiss()
	elif not replying and event.keycode in [KEY_1,KEY_2,KEY_3]:
		_choose(event.keycode-KEY_1)
	else:
		return
	view.set_input_as_handled()

func _process(delta: float) -> void:
	if not is_visible_in_tree() or not is_instance_valid(wash):
		return
	var reduced := GameState.reduced_motion
	phase += delta
	if not reduced:
		var k := 1.0-pow(1.0-clampf(phase/1.35,0.0,1.0),3.0)
		# Deslocamento da câmera, sem alterar anatomia ou mover a UI com a pintura.
		paint.pivot_offset = Vector2(326,232)
		paint.scale = Vector2.ONE*(1.014+0.014*k+(0.032 if replying else 0.0))
		wash.queue_redraw()
	elif paint.scale!=Vector2.ONE:
		paint.scale=Vector2.ONE
		wash.queue_redraw()

func _paint_light() -> void:
	var t := 0.0 if GameState.reduced_motion else phase
	var pt := Vector2(84,511) if actor=="kaelen" else Vector2(391,322)
	var piv := Vector2(326,232)
	pt=piv+(pt-piv)*paint.scale.x
	if actor in ["kaelen","rinne"]:
		# Filetes de vapor da caneca. As pontas perdem densidade ao subir.
		for j in 3:
			var last := pt
			for i in range(1,34):
				var u := float(i)/33.0
				var p := pt+Vector2((j-1)*15+sin(6.3*u-1.7*t+j)*u*14+sin(t+u*2.3)*9*u,-107*u)
				var heat := 0.8+0.2*sin(1.74*t-6*u+j*2.4)
				wash.draw_line(last,p,Color(0.95,0.89,0.8,0.096*heat*sin(PI*u)),3+7*u,true)
				last=p
	elif actor=="sera":
		var p := piv+(Vector2(43,435)-piv)*paint.scale.x
		for j in 10:
			wash.draw_circle(p,12+7*j,Color(1.0,0.72,0.27,(0.014+0.006*sin(6*t)+0.003*sin(15*t))*(1-j/11.0)))
	else:
		var p := piv+(Vector2(293,239)-piv)*paint.scale.x
		var glint := pow(maxf(0.0,cos(1.97*t+1.8)),18.0)
		for v in [Vector2(1,0.18),Vector2(-0.18,1)]:
			wash.draw_line(p-v*glint*12,p+v*glint*12,Color(GOLD,0.88*glint),1.4,true)
	for i in 29:
		var pos := Vector2(13+fposmod(183.1*i+13*sin(t*0.44+i),581),fposmod(i*51.93-t*(6+i%6),616))
		if Rect2(160,46,307,291).has_point(pos):
			continue
		wash.draw_circle(pos,0.58+0.32*(i%4),Color(GOLD,(0.19+0.16*sin(t+i*4.2))*sin(PI*pos.y/616)))
	var dark := Color("080c18")
	wash.draw_rect(Rect2(1020,0,228,616),dark)
	for i in 138:
		var a := smoothstep(0.0,0.56,i/138.0)
		wash.draw_rect(Rect2(468+4*i,0,4,616),Color(dark,a*(0.95+0.05*i/138.0)))
	for i in 68:
		wash.draw_rect(Rect2(0,480+i*2,655,2),Color(dark,pow(i/68.0,1.6)*0.86))
	wash.draw_rect(Rect2(1,1,1246,614),Color(GOLD,0.50),false,1.0)
	wash.draw_line(Vector2(46,540),Vector2(221,540),glow,1.0,true)
	wash.draw_line(Vector2(644,120),Vector2(1196,120),Color(GOLD,0.5),1.0)
