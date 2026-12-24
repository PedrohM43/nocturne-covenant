extends "res://scripts/ui/StoryControls.gd"
## O nó só apresenta as duas saídas. O RunScene continua dono da decisão e das recompensas.
const ABYSS := preload("res://assets/ui/act2_portal.webp")
const CITY := preload("res://assets/city/02_city_master/city_vespera_clean.webp")
const CREAM := Color("f9ebcc")
const CARD := Vector2(496,470)
const LEFT := Vector2(49,158)
const RIGHT := Vector2(575,158)
var descend: Button
var back: Button
var shade := GradientTexture2D.new()
var age := 0.0
var focus_left := 0.0
var focus_right := 0.0
var shore: AudioStreamPlayer

func _ready() -> void:
	clip_contents = true
	shade.fill_to = Vector2(0,1)
	shade.height = 356
	shade.gradient = Gradient.new()
	shade.gradient.set_color(0,Color("070d1c14"))
	shade.gradient.set_color(1,Color("070d1cff"))
	shade.gradient.add_point(0.52,Color("070e1b00"))
	shade.gradient.add_point(0.89,Color("070d1cd6"))
	_text(Rect2(32,4,1056,31),"Ato I       ·       Fenda de Obsidiana",18,GOLD,true)
	_text(Rect2(32,34,1056,67),"O Arauto caiu",43,PAPER,true)
	var memory := "Nina ouviu a mãe. Ainda falta descobrir como trazê-la de volta."
	if GameState.tide_stage!="done":
		memory = "A passagem para o Abismo do Eclipse está aberta."
	_text(Rect2(32,104,1056,35),memory,23,Color("cdddde"))
	_text(Rect2(LEFT+Vector2(13,159),Vector2(470,47)),"Abismo do Eclipse",28,CREAM,true)
	_text(Rect2(RIGHT+Vector2(13,159),Vector2(470,47)),"Véspera",28,CREAM,true)
	_text(Rect2(LEFT+Vector2(23,215),Vector2(450,66)),"Recupere 35% dos PV máximos. Cada aliado perde 30 de Estresse e sai de Colapso.",20,PAPER)
	var reward := ["Coroa do Eclipse","+1 PA máximo por turno. Cada combate começa com +6 de Estresse."]
	if GameState.relics.has("eclipse_crown"):
		if GameState.relics.has("covenant_ring"):
			reward = ["Relíquias completas","Você já tem a Coroa do Eclipse e o Anel do Pacto. Não há nova relíquia."]
		else:
			reward = ["Anel do Pacto","Cada aliado perde 12 de Estresse. O grupo ganha 10 de Escudo no início do combate."]
	_text(Rect2(LEFT+Vector2(15,294),Vector2(466,31)),reward[0],19,BLUE,true)
	_text(Rect2(LEFT+Vector2(21,327),Vector2(454,63)),reward[1],19,PAPER)
	_text(Rect2(RIGHT+Vector2(23,215),Vector2(450,66)),"Encerre a expedição com uma vitória. O Farol ganha Esperança e um novo ciclo começa.",20,PAPER)
	_text(Rect2(RIGHT+Vector2(15,294),Vector2(466,31)),"Levar para casa",19,GOLD,true)
	var gifts := GameState.run_gifts_earned.size()
	var keeps := "%d Cinzas de Memória" % GameState.run_ash_earned
	if gifts>0:
		keeps += " e "+("1 presente" if gifts==1 else "%d presentes"%gifts)
	_text(Rect2(RIGHT+Vector2(21,327),Vector2(454,63)),keeps+".",20,PAPER)
	descend = _action("Descend","DESCER AO ATO 2",LEFT,BLUE)
	back = _action("Return","Retornar Vitorioso",RIGHT,GOLD)
	# O painel recebe o foco inicial para impedir que Enter, ao fechar
	# a praia, também confirme um dos dois destinos.
	focus_mode = FOCUS_ALL
	accessibility_name = "Escolha do próximo ato"
	for item: Control in [self, descend, back]:
		item.focus_neighbor_left = item.get_path_to(descend)
		item.focus_neighbor_right = item.get_path_to(back)
		item.focus_neighbor_top = item.get_path_to(descend)
		item.focus_neighbor_bottom = item.get_path_to(back)
		item.focus_next = item.get_path_to(back if item == descend else descend)
		item.focus_previous = item.get_path_to(descend if item == back else back)
	_text(Rect2(42, 629, 1036, 26), "Use as setas para escolher e Enter para confirmar.", 17, Color("cdddde"))
	if GameState.tide_stage=="done" and DisplayServer.get_name()!="headless":
		shore = AudioStreamPlayer.new()
		add_child(shore)
		shore.add_to_group(AudioManager.SCENE_PLAYERS)
		shore.stream = preload("res://assets/mare/cove.ogg")
		shore.volume_db = -22
		shore.play()
		create_tween().tween_property(shore,"volume_db",-9.0,0.52)


func depart(home: bool) -> void:
	if not is_instance_valid(shore):
		AudioManager.play("ui_click" if home else "card_play")
		return
	# O mar se afasta quando o Vigia guarda o desenho ou atravessa a passagem.
	var fade := create_tween()
	fade.tween_property(shore,"volume_db",-60.0,4.4 if home else 0.9)
	fade.tween_callback(shore.stop)
	if AudioManager.muted:
		return
	var fx := AudioStreamPlayer.new()
	add_child(fx)
	fx.add_to_group(AudioManager.SCENE_PLAYERS)
	fx.stream = preload("res://assets/council/fold.wav") if home else preload("res://assets/mare/undertow.wav")
	fx.volume_db = -4 if home else -9
	fx.finished.connect(fx.queue_free)
	fx.play()


func _exit_tree() -> void:
	if is_instance_valid(shore):
		shore.stop()
		shore.stream = null

func _text(box: Rect2, words: String, px: int, tint: Color, title := false) -> void:
	var label := _label(box,px,tint,title)
	label.text = words
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.mouse_filter = MOUSE_FILTER_IGNORE

func _action(id: String, words: String, point: Vector2, tint: Color) -> Button:
	var button := Button.new()
	add_child(button)
	button.name = id
	button.position = point+Vector2(27,400)
	button.size = Vector2(442,50)
	button.text = words
	button.mouse_default_cursor_shape = CURSOR_POINTING_HAND
	button.add_theme_font_override("font",ThemeUI.title_font())
	button.add_theme_font_size_override("font_size",21)
	for state in ["normal","hover","pressed","focus"]:
		var style := StyleBoxFlat.new()
		style.bg_color = tint.darkened(0.81 if state=="normal" else 0.64)
		style.border_color = tint if state!="normal" else tint.darkened(0.17)
		style.draw_center = state!="focus"
		style.set_border_width_all(2 if state=="focus" else 1)
		style.set_corner_radius_all(3)
		button.add_theme_stylebox_override(state,style)
	button.add_theme_color_override("font_color",PAPER)
	button.add_theme_color_override("font_focus_color",tint)
	button.add_theme_color_override("font_hover_color",tint.lightened(0.44))
	return button

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	var before := Vector3(focus_left,focus_right,age)
	var step := 1.0 if GameState.reduced_motion else delta*4.6
	focus_left = move_toward(focus_left,1.0 if descend.has_focus() or descend.is_hovered() else 0.0,step)
	focus_right = move_toward(focus_right,1.0 if back.has_focus() or back.is_hovered() else 0.0,step)
	age = 1.0 if GameState.reduced_motion else minf(1,age+delta*1.36)
	if before!=Vector3(focus_left,focus_right,age):
		queue_redraw()

func _card(p: Vector2, art: Texture2D, tint: Color, f: float) -> void:
	draw_rect(Rect2(p+Vector2(0,9),CARD),Color("00031064"))
	draw_rect(Rect2(p,CARD),Color("070d1cf5"))
	var panel := Rect2(p,Vector2(496,212))
	var span := art.get_size()
	var zoom := 1.0 if GameState.reduced_motion else 1.0+0.033*f+0.021*(1.0-smoothstep(0.0,1.0,age))
	var sample := panel.size*minf(span.x/panel.size.x,span.y/panel.size.y)/zoom
	draw_texture_rect_region(art,panel,Rect2((span-sample)*Vector2(0.5,0.018),sample))
	draw_texture_rect(shade,panel,false)
	draw_rect(Rect2(p,CARD),Color(tint,0.55+0.42*f),false,1.5,true)
	draw_rect(Rect2(p+Vector2(6,6),CARD-Vector2(12,12)),Color(tint,0.20+0.17*f),false,1.0,true)
	var center := Vector2(p.x+248,p.y+288)
	for side: int in [-1,1]:
		var v := Vector2(side,0)
		draw_line(center+v*13,center+v*(102+58*f),Color(tint,0.55),1.0,true)
		for vside: int in [0,1]:
			var corner := Vector2(p.x+248+side*238,p.y+10+vside*(CARD.y-20))
			draw_line(corner,corner-v*27,tint,1.6,true)
			draw_line(corner,corner+Vector2(0,21*(1-vside*2)),tint,1.6,true)
	draw_set_transform(center,PI/4)
	draw_rect(Rect2(-4,-4,8,8),tint,false,1.1,true)
	draw_set_transform(Vector2.ZERO)

func _draw() -> void:
	_card(LEFT,ABYSS,BLUE,focus_left)
	_card(RIGHT,CITY,GOLD,focus_right)
