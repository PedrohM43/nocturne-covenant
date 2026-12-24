extends "res://scripts/ui/StoryControls.gd"
## Primeira passagem por Véspera, sem encerrar a expedição nem iniciar outro combate.
const Stage := preload("res://scripts/ui/ForgeStage.gd")
const Text := preload("res://scripts/ui/FirstVisitText.gd")
const AFTER := {"tavern": "tower", "tower": "order", "report": "nina", "nina": "forge",
	"forge": "garden", "garden": "recorded", "passage": "recorded"}
const SKIP_TO := {"tavern": "order", "tower": "order", "report": "nina", "nina": "forge",
	"forge": "garden", "garden": "recorded", "passage": "recorded"}
const TIMED := ["silence", "strike", "open_plate", "palm"]

var stage: Stage
var chapter := ""
var section := ""
var index := 0
var selected := ""
var seconds := 0.0
var automatic := true
var leaving := false
var confirming := false
var echoes := 0
var heading: Label
var who: Label
var speech: Label
var next: Button
var use_clue: Button
var auto: Button
var skip: Button
var target: Button
var guard: Button
var archive: Button
var dock_icon: Button
var archive_icon: Button
var hint: Label
var prompt: ColorRect
var notice: Label
var yes: Button
var no: Button

func _ready() -> void:
	if not GameState.first_visit_available():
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
	next = _button("Advance", "", Rect2(943, 602, 273, 57), _advance)
	use_clue = _button("UseClue", "", Rect2(943, 632, 273, 54), _answer_with_clue, 22)
	auto = _button("Auto", "", Rect2(970, 24, 148, 41), _toggle_auto, 18)
	skip = _button("Skip", "Pular cena", Rect2(1130, 24, 123, 41), _confirm, 18)
	target = _hotspot("Inspect", Rect2(0, 0, 160, 95), _advance)
	guard = _button("Guard", "Guarda do cais", Stage.GUARD_RECT, _select.bind("guard"), 24)
	archive = _button("Archive", "Arquivo da Ordem", Stage.ARCHIVE_RECT, _select.bind("archive"), 24)
	dock_icon = _hotspot("DockIcon", Rect2(Stage.DOCK - Vector2(56, 56), Vector2(112, 112)), _select.bind("guard"))
	archive_icon = _hotspot("ArchiveIcon", Rect2(Stage.ARCHIVE - Vector2(56, 56), Vector2(112, 112)), _select.bind("archive"))
	hint = _label(Rect2(899, 598, 331, 89), 22, GOLD)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.text = "Escolha um destino\n1   Guarda       ·       2   Arquivo"
	dock_icon.mouse_entered.connect(_preview.bind(guard))
	dock_icon.mouse_exited.connect(_preview.bind(null))
	archive_icon.mouse_entered.connect(_preview.bind(archive))
	archive_icon.mouse_exited.connect(_preview.bind(null))
	for option in [guard, archive]:
		option.mouse_entered.connect(_preview.bind(option))
		option.mouse_exited.connect(_preview.bind(null))
		option.focus_entered.connect(_preview.bind(option))
		option.focus_exited.connect(_preview.bind(null))
	prompt = ColorRect.new()
	prompt.color = Color("040816ef")
	add_child(prompt)
	prompt.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	notice = _label(Rect2(160, 248, 960, 128), 29, PAPER, false, prompt)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	yes = _button("Yes", "Confirmar", Rect2(654, 391, 245, 54), _accept, 21, prompt)
	no = _button("No", "Voltar", Rect2(381, 391, 245, 54), _cancel, 21, prompt)
	prompt.hide()
	_enter()
	if GameState.save_error != "":
		_modal(false)

func _hotspot(id: String, rect: Rect2, callback: Callable) -> Button:
	var area := _button(id, "", rect, callback)
	area.focus_mode = FOCUS_NONE
	for state in ["normal", "hover", "focus", "pressed"]:
		area.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	return area

func _exit_tree() -> void:
	if not chapter.is_empty():
		AudioManager.stop_city_ambience()

func _enter() -> void:
	chapter = GameState.prologue_stage
	if chapter == "recorded":
		leaving = true
		var council := GameState.council_available()
		get_tree().change_scene_to_file("res://scenes/Council.tscn" if council else "res://scenes/RunScene.tscn")
		return
	section = GameState.watch_order if chapter == "report" else chapter
	index = 0
	if chapter == "passage" and not GameState.lantern_reply.is_empty():
		# A resposta já foi escolhida e salva. Reproduzir sua consequência ao retomar.
		index = Text.LINES.passage.find_custom(func(line: Array) -> bool: return line[0] == "signal")
	AudioManager.play_city_ambience(Text.AMBIENCE[section])
	_show_line()

func _show_line() -> void:
	var line: Array = Text.LINES[section][index]
	var shot: String = line[0]
	seconds = line[3]
	stage.set_shot(shot)
	var book := "Capítulo I" if chapter in ["nina", "forge", "garden", "passage"] else "A última chama"
	heading.text = book + "     ·     " + Text.TITLES[section]
	who.text = line[1]
	speech.text = line[2]
	if shot == "bench":
		speech.text = Text.BENCH[GameState.watch_order]
	elif shot == "glass" and index == 1:
		speech.text = Text.GLASS_MEMORY[GameState.watch_order]
	elif shot == "signal":
		speech.text = Text.SIGNAL[GameState.lantern_reply]
	elif shot == "echo":
		who.text = Text.ECHO[GameState.lantern_reply][0]
		speech.text = Text.ECHO[GameState.lantern_reply][1]
	stage.speaker = who.text
	who.add_theme_color_override("font_color", BLUE if shot in ["answer", "vow", "hand"] or who.text == "Sera" else GOLD)
	var choosing := chapter == "order"
	guard.visible = choosing
	archive.visible = choosing
	dock_icon.visible = choosing
	archive_icon.visible = choosing
	hint.visible = choosing
	auto.visible = not choosing
	skip.visible = not choosing
	auto.text = "Auto ligado" if automatic else "Auto desligado"
	next.visible = not choosing and shot not in TIMED
	use_clue.visible = shot == "touch"
	next.position.y = 565 if use_clue.visible else 602
	if use_clue.visible:
		use_clue.text = Text.GLASS_ACTION[GameState.watch_order]
	next.text = line[4] if line.size() > 4 else "Avançar   ›"
	target.visible = shot in ["tap", "again", "room", "chart", "copper", "ringing", "touch", "raise"] and seconds <= 0
	stage.cue = target.visible
	stage.queue_redraw()
	match shot:
		"tap", "again": target.position = Stage.TABLE - target.size * 0.5
		"room": target.position = Stage.LAMP - target.size * 0.5
		"chart": target.position = Stage.POOL - target.size * 0.5
		"copper", "ringing": target.position = Stage.RIVET - target.size * 0.5
		"touch": target.position = Stage.PALM - target.size * 0.5
		"raise": target.position = Stage.SEAL - target.size * 0.5
		"vow":
			if index == 2:
				AudioManager.play("cutin", 0.0)
		"scraps", "back":
			if index == 3 or shot == "back":
				AudioManager.play("card_draw", 0.0)
	if choosing:
		guard.grab_focus()
	elif next.visible:
		next.grab_focus()

func _preview(button: Button) -> void:
	if chapter != "order" or prompt.visible:
		return
	stage.hovered = "" if button == null else ("guard" if button == guard else "archive")
	stage.queue_redraw()

func _select(order: String) -> void:
	if leaving or prompt.visible or chapter != "order" or order not in GameState.WATCH_ORDERS:
		return
	selected = order
	hint.hide()
	stage.select_order(order)
	speech.text = Text.BRIEF[order]
	next.text = Text.ORDERS[order]
	next.show()
	next.grab_focus()
	AudioManager.play("ui_click", 0.0)

func _process(delta: float) -> void:
	if leaving or prompt.visible or seconds <= 0:
		return
	var silence := stage.shot == "silence"
	if not automatic and stage.shot not in TIMED:
		return
	seconds -= delta
	if silence:
		while echoes < 2 and seconds <= 1.13 - echoes * 0.45:
			_echo()
	if seconds <= 0:
		_advance()

func _echo() -> void:
	echoes += 1
	stage.knock(true)
	who.text = "Debaixo da mesa"
	speech.text = "Toc." if echoes == 1 else "Toc.   Toc."

func _toggle_auto() -> void:
	automatic = not automatic
	auto.text = "Auto ligado" if automatic else "Auto desligado"
	if next.visible:
		next.grab_focus()

func _advance() -> void:
	if leaving or prompt.visible:
		return
	if stage.shot == "touch":
		_choose_reply("touch")
		return
	if chapter == "order":
		if selected in GameState.WATCH_ORDERS:
			_move_to("report")
		return
	if stage.shot in TIMED and seconds > 0:
		return
	if stage.shot in ["tap", "again"]:
		stage.knock(false)
	if index + 1 < Text.LINES[section].size():
		index += 1
		_show_line()
	else:
		_move_to(AFTER[chapter])

func _answer_with_clue() -> void:
	_choose_reply(GameState.watch_order)

func _choose_reply(id: String) -> void:
	if leaving or prompt.visible or stage.shot != "touch" or chapter != "passage":
		return
	if not GameState.first_visit_available() or not GameState.lantern_reply.is_empty():
		return
	GameState.lantern_reply = id
	if GameState.save_checkpoint():
		index += 1
		_show_line()
	else:
		_modal(false)

func _move_to(destination: String) -> void:
	# Ordem e consequência vão para o mesmo checkpoint. Um retry só regrava.
	if not GameState.first_visit_available() or chapter != GameState.prologue_stage:
		return
	if destination == "report":
		if chapter != "order" or selected not in GameState.WATCH_ORDERS:
			return
		GameState.watch_order = selected
	if chapter == "garden" and destination == "recorded":
		GameState.lantern_stage = "lit"
	elif chapter == "passage" and destination == "recorded":
		GameState.lantern_stage = "seen"
		GameState.council_stage = "brief"
	GameState.prologue_stage = destination
	if GameState.save_checkpoint():
		_enter()
	else:
		_modal(false)

func _confirm() -> void:
	if leaving or prompt.visible or not SKIP_TO.has(chapter):
		return
	_modal(true)

func _modal(allow_cancel: bool) -> void:
	confirming = allow_cancel
	if confirming:
		match chapter:
			"tavern", "tower": notice.text = "Pular até a primeira ordem?\nVocê ainda vai escolher a quem procurar."
			"report": notice.text = "Ir direto ao banco do cais?\nA pista continuará no caderno do Vigia."
			"nina": notice.text = "Pular o encontro com Nina e ir à Forja de Bram?"
			"forge": notice.text = "Pular até o Jardim do Véu?\nA janela gravada na alça será mostrada a Sera."
			"garden": notice.text = "Voltar à expedição?\nNo próximo combate, cada carta acenderá um vidro."
			"passage": notice.text = "Ir direto ao conselho?\nA pista da Cisterna ficará no caderno do Vigia."
	else:
		notice.text = GameState.save_error
	yes.text = "Pular cena" if confirming else "Tentar gravar"
	no.visible = confirming
	prompt.show()
	stage.set_process(false)
	for b in [next, use_clue, auto, skip, target, guard, archive, dock_icon, archive_icon]:
		b.disabled = true
	(no if confirming else yes).grab_focus()

func _close_modal() -> void:
	prompt.hide()
	stage.set_process(true)
	for b in [next, use_clue, auto, skip, target, guard, archive, dock_icon, archive_icon]:
		b.disabled = false
	if next.visible:
		next.grab_focus()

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
		_move_to(SKIP_TO[chapter])
	elif GameState.retry_save():
		_close_modal()
		_enter()
	else:
		_modal(false)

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
				(guard if selected == "guard" else archive).grab_focus()
				selected = ""
				stage.select_order("")
				speech.text = Text.LINES.order[0][2]
				hint.show()
				next.hide()
		else:
			_confirm()
	elif prompt.visible:
		return
	elif stage.shot == "touch":
		if event.keycode in [KEY_1, KEY_2]:
			_choose_reply("touch" if event.keycode == KEY_1 else GameState.watch_order)
		else:
			return
	elif chapter == "order" and event.keycode in [KEY_LEFT, KEY_RIGHT, KEY_1, KEY_2]:
		_select("guard" if event.keycode in [KEY_LEFT, KEY_1] else "archive")
	elif event.keycode == KEY_SPACE and next.visible and chapter != "order":
		_advance()
	else:
		return
	viewport.set_input_as_handled()
