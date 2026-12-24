extends "res://scripts/ui/StoryControls.gd"
## A escada do cais. A lembrança e os controles leem o resultado já liquidado.
## O RunScene é responsável por confirmar nova entrada e por sair da cena.
signal requested_retry
signal requested_city
signal requested_save

const MEMORY := preload("res://assets/prologue/fisher.png")
const BOX := Rect2(0,0,1064,552)
const PORTRAIT := Rect2(0,0,595,552)
const INK := Color("080f1e")
const FRAME := Color("c59a64")
var _across := GradientTexture2D.new()
var _bottom := GradientTexture2D.new()
var _retry: Button
var _city: Button
var _caption: Label
var _saving := false
var _age := 0.0

func _ready() -> void:
	custom_minimum_size = BOX.size
	mouse_filter = MOUSE_FILTER_STOP
	clip_contents = true
	_across.width = 256
	_across.gradient = Gradient.new()
	_across.gradient.set_color(0, Color(INK,0.0))
	_across.gradient.set_color(1, INK)
	_bottom.height = 256
	_bottom.gradient = Gradient.new()
	_bottom.fill_to = Vector2(0,1)
	_bottom.gradient.set_color(0, Color(INK,0.0))
	_bottom.gradient.set_color(1, INK)
	_bottom.gradient.add_point(0.49, Color(INK,0.88))
	set_process(not GameState.reduced_motion)


func present(retreated: bool, ash: int, gift_count: int) -> void:
	_label(Rect2(44,361,447,28),17,GOLD,true).text = "Vigia"
	_label(Rect2(44,399,480,62),22,PAPER).text = "Quando eu errava, o velho desfazia o nó\ncom os dentes."
	_label(Rect2(44,469,489,46),24,GOLD).text = "“De novo. Eu tenho a noite inteira.”"
	_label(Rect2(556,47,467,28),17,GOLD,true).text = "Prólogo     ·     " + ("Retirada" if retreated else "Derrota")
	_label(Rect2(554,85,469,53),34,PAPER,true).text = "A escada do cais"
	var advice := _label(Rect2(556,169,469,74),22,PAPER)
	if retreated:
		advice.text = "Você já sabe qual é a rua certa.\nA Sentinela Oca ainda guarda a escada."
	else:
		advice.text = "Veja o dano que a Sentinela Oca prepara.\nUse Escudo antes de encerrar o turno."
	_label(Rect2(556,260,466,32),19,BLUE,true).text = "Ciclo %d     ·     Esperança  %d/100" % [GameState.cycle,GameState.beacon_hope]
	var news := _label(Rect2(556,295,467,33),20,PAPER)
	if retreated:
		news.text = "Vínculos e ações da cidade preservados."
	elif ash == 0 and gift_count == 0:
		news.text = "O trio voltou com vida. O ciclo avançou."
	else:
		var gifts := "1 presente" if gift_count == 1 else "%d presentes" % gift_count
		news.text = "Trio resgatado    ·    +%d Cinzas    ·    %s" % [ash,gifts]
	_caption = _label(Rect2(556,341,467,40),19,GOLD)
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_caption.text = "Se voltar a Véspera, a próxima expedição começa aqui."
	_retry = _button("RetrySentinel","Tentar de novo",Rect2(555,391,461,53),_pressed_retry,23)
	_city = _button("ReturnToCity","Retornar à Cidade-Farol",Rect2(555,458,461,50),_pressed_city,21)
	ThemeUI.role_button(_retry,true)
	for node in [_retry,_city]:
		var other: Button = _city if node == _retry else _retry
		var path: NodePath = node.get_path_to(other)
		node.focus_neighbor_top = path
		node.focus_neighbor_bottom = path
		node.focus_neighbor_left = path
		node.focus_neighbor_right = path
		node.focus_next = path
		node.focus_previous = path
	var prior := get_viewport().gui_get_focus_owner()
	if prior:
		prior.release_focus()
	if not GameState.save_error.is_empty():
		show_record_error()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode not in [KEY_TAB,KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		return
	var focus := get_viewport().gui_get_focus_owner()
	if focus == _retry or focus == _city:
		return
	get_viewport().set_input_as_handled()
	if not _city.disabled and (event.keycode in [KEY_UP,KEY_LEFT] or event.shift_pressed):
		_city.grab_focus()
	else:
		_retry.grab_focus()


func _pressed_retry() -> void:
	if _saving:
		requested_save.emit()
	else:
		requested_retry.emit()


func _pressed_city() -> void:
	if not _saving:
		requested_city.emit()


func show_record_error() -> void:
	_saving = true
	_city.disabled = true
	_retry.text = "Tentar gravar"
	_caption.text = "A gravação falhou. Tente gravar antes de sair."


func record_ok() -> void:
	_saving = false
	_city.disabled = false
	_retry.text = "Tentar de novo"
	_caption.text = "Progresso guardado. A próxima luta será na escada."
	_retry.release_focus()


func _process(delta: float) -> void:
	_age += delta
	queue_redraw()


func _draw() -> void:
	draw_rect(BOX, INK)
	var span := MEMORY.get_size()
	var area := PORTRAIT.size * span.y / PORTRAIT.size.y
	draw_texture_rect_region(MEMORY,PORTRAIT,Rect2(Vector2(0,0),area))
	draw_texture_rect(_across,Rect2(355,0,240,552),false)
	draw_texture_rect(_bottom,Rect2(0,252,594,300),false)
	# A agulha ainda está na mão esquerda. Movimento reduzido mantém o brilho fixo.
	var glow := 0.65 if GameState.reduced_motion else 0.66 + 0.23 * sin(_age * 2.2)
	var needle := Vector2(421,207)
	for k in range(5,0,-1):
		draw_circle(needle,6.0*k,Color(GOLD,glow*0.037))
	draw_line(Vector2(44,351),Vector2(154,351),Color(FRAME,0.7),1.0,true)
	draw_line(Vector2(557,142),Vector2(1015,142),Color(FRAME,0.52),1.0,true)
	draw_line(Vector2(557,330),Vector2(1015,330),Color(FRAME,0.38),1.0,true)
	draw_rect(BOX.grow(-2),Color(GOLD,0.82),false,1.5,true)
	draw_rect(BOX.grow(-9),Color(FRAME,0.38),false,1.0,true)
	for point in [Vector2(14,14),Vector2(1050,14),Vector2(14,538),Vector2(1050,538)]:
		draw_colored_polygon(PackedVector2Array([point+Vector2(-4,0),point+Vector2(0,-4),point+Vector2(4,0),point+Vector2(0,4)]),GOLD)
