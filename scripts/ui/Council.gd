extends "res://scripts/ui/StoryControls.gd"
## Uma decisão da campanha entre a janela de Bram e o retorno ao mesmo mapa.
const Stage := preload("res://scripts/ui/CouncilStage.gd")
const Text := preload("res://scripts/ui/CouncilText.gd")
const NEXT := {"brief": "order", "order": "answer", "answer": "note", "note": "sealed", "sealed": "done"}
const TIMED := ["ink", "give"]
var stage: Stage
var chapter := ""
var page := ""
var index := 0
var selected := ""
var seconds := 0.0
var automatic := true
var leaving := false
var confirming := false
var heading: Label
var who: Label
var speech: Label
var next: Button
var auto: Button
var skip: Button
var escort: Button
var windows: Button
var images: Array[Button] = []
var target: Button
var hint: Label
var prompt: ColorRect
var notice: Label
var yes: Button
var no: Button
var before_modal: Control

func _ready() -> void:
	if not GameState.council_available():
		leaving = true
		get_tree().call_deferred("change_scene_to_file", "res://scenes/MainMenu.tscn")
		return
	stage = Stage.new()
	add_child(stage)
	stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	heading = _label(Rect2(52, 27, 820, 38), 20, GOLD, true)
	who = _label(Rect2(68, 555, 840, 36), 21, GOLD, true)
	speech = _label(Rect2(66, 601, 863, 103), 28, PAPER)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next = _button("Advance", "Avançar   ›", Rect2(943, 602, 273, 57), _advance)
	auto = _button("Auto", "", Rect2(970, 24, 148, 41), _toggle_auto, 18)
	skip = _button("Skip", "Pular cena", Rect2(1130, 24, 123, 41), _confirm, 18)
	for i in GameState.WATCH_PLANS.size():
		var plan: String = GameState.WATCH_PLANS[i]
		images.append(_hit_area("Plan" + plan.capitalize(), Stage.PLAN_PANELS[i], _select.bind(plan)))
	escort = _button("Escort", "1     Escoltar até a taverna", Stage.ESCORT, _select.bind("escort"), 24)
	windows = _button("Windows", "2     Vigiar das janelas", Stage.WINDOWS, _select.bind("windows"), 24)
	for i in images.size():
		images[i].mouse_entered.connect(_highlight.bind(escort if i == 0 else windows))
		images[i].mouse_exited.connect(_highlight.bind(null))
	for option in [escort, windows]:
		option.mouse_entered.connect(_highlight.bind(option))
		option.mouse_exited.connect(_highlight.bind(null))
		option.focus_entered.connect(_highlight.bind(option))
		option.focus_exited.connect(_highlight.bind(null))
	hint = _label(Rect2(922, 600, 309, 88), 21, GOLD)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.text = "Escolha uma ordem\npara conferir os detalhes."
	target = _hit_area("Inspect", Rect2(0, 0, 160, 104), _advance)
	prompt = ColorRect.new()
	prompt.color = Color("040816ef")
	add_child(prompt)
	prompt.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	notice = _label(Rect2(160, 248, 960, 128), 29, PAPER, false, prompt)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	yes = _button("Yes", "Pular cena", Rect2(654, 391, 245, 54), _accept, 21, prompt)
	no = _button("No", "Voltar", Rect2(381, 391, 245, 54), _cancel, 21, prompt)
	prompt.hide()
	_enter()
	if not GameState.save_error.is_empty():
		_modal(false)

func _hit_area(id: String, box: Rect2, action: Callable) -> Button:
	var area := _button(id, "", box, action)
	area.focus_mode = FOCUS_NONE
	for state in ["normal", "hover", "focus", "pressed", "disabled"]:
		area.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	return area

func _exit_tree() -> void:
	if not chapter.is_empty():
		AudioManager.stop_city_ambience()

func _enter() -> void:
	chapter = GameState.council_stage
	if chapter == "done":
		leaving = true
		var dest := "res://scenes/Cistern.tscn" if GameState.cistern_available() else "res://scenes/RunScene.tscn"
		get_tree().change_scene_to_file(dest)
		return
	page = GameState.watch_plan if chapter == "answer" else chapter
	index = 0
	_show_line()

func _show_line() -> void:
	var line: Array = Text.PAGES[page][index]
	var shot: String = line[0]
	seconds = line[3]
	who.text = line[1]
	speech.text = line[2]
	next.text = line[4] if line.size() > 4 else "Avançar   ›"
	if shot == "table" and who.text == "Rinne":
		speech.text = Text.ANSWERS.get(GameState.lantern_reply, Text.ANSWERS.touch)
	# Em um retorno com outra formação a investigação continua sem substituir o trio.
	if GameState.selected_squad.has("sera"):
		if shot == "stay":
			speech.text = "Eu fico até a Guarda abrir a passagem.\nDepois desço com vocês. A Inês fica de olho na Ordem."
		elif shot == "cuff" and seconds <= 0:
			next.text = "Reunir o trio"
	var at_cistern := GameState.current_floor >= GameState.CISTERN_FLOOR
	if shot == "gate" and at_cistern:
		next.text = "Entrar na Cisterna"
	stage.speaker = who.text
	var previous := stage.place
	stage.set_shot(shot)
	if previous != stage.place:
		AudioManager.play_city_ambience(Text.AMBIENCE.get(stage.place, "rain"))
	var label := "Quem fica"
	if stage.place == "inn":
		label = "A última partida"
	elif chapter == "answer":
		label = Text.TITLES[page]
	elif chapter in ["note", "sealed"]:
		label = "Uma palavra" if shot != "gate" else "Cisterna dos Ecos"
	heading.text = "Capítulo I     ·     " + label
	who.add_theme_color_override("font_color", BLUE if who.text in ["Sera", "Nina"] else GOLD)
	var choosing := chapter == "order"
	for area in images:
		area.visible = choosing
	escort.visible = choosing
	windows.visible = choosing
	hint.visible = choosing
	auto.visible = not choosing and shot not in TIMED
	skip.visible = auto.visible and shot not in ["chart", "written", "gate"]
	skip.text = "Ir ao mapa" if chapter == "sealed" and not at_cistern else "Pular cena"
	auto.text = "Auto ligado" if automatic else "Auto desligado"
	next.visible = not choosing and shot not in TIMED
	target.visible = seconds <= 0 and shot in ["tiles", "chart", "written", "palm"]
	stage.cue = target.visible
	if target.visible:
		var area: Rect2 = Stage.HOTSPOTS[shot]
		target.position = area.position
		target.size = area.size
	if choosing:
		escort.grab_focus()
	elif next.visible:
		next.grab_focus()
	stage.queue_redraw()

func _highlight(button: Button) -> void:
	if chapter != "order" or prompt.visible:
		return
	stage.hovered = "" if button == null else ("escort" if button == escort else "windows")
	stage.queue_redraw()

func _select(plan: String) -> void:
	if leaving or prompt.visible or chapter != "order" or plan not in GameState.WATCH_PLANS:
		return
	selected = plan
	hint.hide()
	stage.select_order(plan)
	speech.text = Text.PLANS[plan]
	next.text = Text.COMMANDS[plan]
	next.show()
	next.grab_focus()
	AudioManager.play("ui_click", 0.0)

func _process(delta: float) -> void:
	if leaving or prompt.visible or seconds <= 0.0:
		return
	if not automatic and stage.shot not in TIMED:
		return
	seconds -= delta
	if seconds <= 0:
		_advance()

func _toggle_auto() -> void:
	automatic = not automatic
	auto.text = "Auto ligado" if automatic else "Auto desligado"
	if next.visible:
		next.grab_focus()

func _advance() -> void:
	if leaving or prompt.visible or (stage.shot in TIMED and seconds > 0):
		return
	if index + 1 < Text.PAGES[page].size():
		index += 1
		_show_line()
	else:
		_move_to(NEXT[chapter])

func _move_to(destination: String) -> void:
	if chapter != GameState.council_stage or not GameState.council_available():
		return
	if chapter == "order":
		if selected not in GameState.WATCH_PLANS or destination != "answer":
			return
		GameState.watch_plan = selected
	GameState.council_stage = destination
	if destination == "done":
		GameState.mark_cistern_entrance()
	if GameState.save_checkpoint():
		_enter()
	else:
		_modal(false)

func _confirm() -> void:
	if leaving or prompt.visible or not skip.visible:
		return
	_modal(true)

func _modal(allow_cancel: bool) -> void:
	before_modal = get_viewport().gui_get_focus_owner()
	confirming = allow_cancel
	if confirming:
		match chapter:
			"brief": notice.text = "Ir à decisão do Vigia?\nA escolha de como proteger o cais continua sendo sua."
			"answer": notice.text = "Ir ao encontro com Sera?\nA ordem já foi enviada e ficará no caderno."
			"note": notice.text = "Ir direto ao mapa de Nina para escrever o bilhete?"
			"sealed": notice.text = "Encerrar a conversa?\nSera guardará seu bilhete."
	else:
		notice.text = GameState.save_error
	yes.text = skip.text if confirming else "Tentar gravar"
	no.visible = confirming
	prompt.show()
	stage.set_process(false)
	for b in [next, auto, skip, target, escort, windows] + images:
		b.disabled = true
	(no if confirming else yes).grab_focus()

func _close_modal() -> void:
	prompt.hide()
	stage.set_process(true)
	for b in [next, auto, skip, target, escort, windows] + images:
		b.disabled = false
	if is_instance_valid(before_modal) and before_modal.is_visible_in_tree():
		before_modal.grab_focus()

func _cancel() -> void:
	if confirming:
		confirming = false
		_close_modal()

func _accept() -> void:
	if not prompt.visible or leaving:
		return
	if confirming:
		confirming = false
		_close_modal()
		if chapter == "note":
			index = Text.PAGES.note.find_custom(func(l: Array) -> bool: return l[0] == "chart")
			_show_line()
		else:
			_move_to(NEXT[chapter])
	elif GameState.retry_save():
		_close_modal()
		_enter()
	else:
		notice.text = GameState.save_error

func _input(event: InputEvent) -> void:
	if leaving or not (event is InputEventKey and event.pressed and not event.echo):
		return
	# O último Espaço pode retirar esta cena da árvore antes do fim do evento.
	var viewport := get_viewport()
	if event.keycode == KEY_ESCAPE:
		if prompt.visible:
			_cancel()
		elif chapter == "order":
			if not selected.is_empty():
				(escort if selected == "escort" else windows).grab_focus()
				selected = ""
				stage.select_order("")
				speech.text = Text.PAGES.order[0][2]
				hint.show()
				next.hide()
		else:
			_confirm()
	elif prompt.visible:
		return
	elif chapter == "order" and event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_1, KEY_2]:
		_select("escort" if event.keycode in [KEY_LEFT, KEY_1] else "windows")
	elif event.keycode == KEY_SPACE and next.visible and chapter != "order":
		_advance()
	else:
		return
	viewport.set_input_as_handled()
