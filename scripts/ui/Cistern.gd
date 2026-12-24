extends "res://scripts/ui/StoryControls.gd"
## Capítulo I, IV. Não cria nós no mapa nem resolve recompensas.
const Stage := preload("res://scripts/ui/CisternStage.gd")
const Text := preload("res://scripts/ui/CisternText.gd")
const NEXT := {"glass": "supper", "supper": "signal", "signal": "voice", "voice": "name", "name": "flood", "flood": "done"}
const SKIP := {
	"glass": "Ir direto ao vidro coberto de sal?",
	"supper": "Seguir a mão do pescador até debaixo da mesa?",
	"signal": "Pular a resposta? O trio devolverá as duas batidas.",
	"voice": "Perguntar o nome do pescador agora?",
	"name": "Ir direto à xícara para anotar o pedido do pescador?",
	"flood": "Encerrar a visita à Cisterna? O registro ficará no caderno."
}
var stage: Stage
var chapter := ""
var index := 0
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
var target: Button
var spoon: Button
var extra: Button
var prompt: ColorRect
var notice: Label
var yes: Button
var no: Button
var before_modal: Control

func _ready() -> void:
	if not GameState.cistern_available():
		leaving = true
		get_tree().call_deferred("change_scene_to_file", "res://scenes/MainMenu.tscn")
		return
	stage = Stage.new()
	add_child(stage)
	stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	heading = _label(Rect2(52, 27, 866, 38), 20, GOLD, true)
	who = _label(Rect2(68, 555, 840, 36), 21, GOLD, true)
	speech = _label(Rect2(66, 601, 863, 103), 28, PAPER)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next = _button("Advance", "", Rect2(943, 604, 273, 56), _advance)
	extra = _button("Look", "", Rect2(943, 637, 273, 50), _extra, 21)
	auto = _button("Auto", "", Rect2(970, 24, 148, 41), _toggle_auto, 18)
	skip = _button("Skip", "Pular cena", Rect2(1130, 24, 123, 41), _confirm, 18)
	target = _area("Inspect", Stage.SPOON, _advance)
	spoon = _area("Spoon", Stage.SPOON, _extra)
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

func _area(id: String, box: Rect2, action: Callable) -> Button:
	var area := _button(id, "", box, action)
	area.focus_mode = FOCUS_NONE
	for state in ["normal", "hover", "focus", "pressed", "disabled"]:
		area.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	return area

func _exit_tree() -> void:
	if not chapter.is_empty():
		AudioManager.stop_city_ambience()

func _enter() -> void:
	chapter = GameState.cistern_stage
	if chapter == "done":
		leaving = true
		var dest := "res://scenes/Witness.tscn" if GameState.witness_available() else "res://scenes/RunScene.tscn"
		get_tree().change_scene_to_file(dest)
		return
	index = 0
	_show_line()

func _show_line() -> void:
	var line: Array = Text.PAGES[chapter][index]
	var shot: String = line[0]
	seconds = line[3]
	if GameState.reduced_motion:
		if shot == "wipe":
			seconds = 0.39
		elif shot == "ink":
			seconds = 1.65
	who.text = line[1]
	speech.text = line[2]
	next.text = line[4] if line.size() > 4 else "Avançar   ›"
	stage.set_shot(shot)
	match shot:
		"trace": speech.text = Text.TRACE[GameState.watch_plan]
		"salt":
			if not stage.has_scout:
				who.text = "Vigia"
				speech.text = Text.QUIET
		"reply":
			if not stage.has_blade:
				who.text = "Vigia"
				speech.text = "Igual àquelas duas na taverna. Respondam."
		"still":
			if not stage.has_guard:
				speech.text = "Vou pedir à Rinne que escute isso quando voltarmos."
			if GameState.current_floor >= GameState.WITNESS_FLOOR and GameState.witness_stage.is_empty():
				next.text = "Voltar à taverna"
			elif GameState.run_pending_act2:
				next.text = "Decidir o próximo ato"
	if shot == "pipe":
		AudioManager.stop_city_ambience()
	elif stage.place != "pipe":
		AudioManager.play_city_ambience("rain" if stage.place in ["face", "kitchen", "wood"] else "sea")
	heading.text = "Capítulo I     ·     " + Text.TITLES[chapter]
	who.add_theme_color_override("font_color", BLUE if who.text in ["Bento", "Pescador", "Rinne", "Vex", "Sob a mesa", "Entre os canos"] else GOLD)
	var locked := shot in Text.WAIT
	next.visible = not locked
	auto.visible = not locked
	auto.text = "Auto ligado" if automatic else "Auto desligado"
	skip.visible = not locked and shot not in ["salt", "cup", "paper", "still"]
	skip.text = "Pular cena"
	target.visible = Stage.HOTSPOTS.has(shot)
	if target.visible:
		var box: Rect2 = Stage.HOTSPOTS[shot]
		target.position = box.position
		target.size = box.size
	spoon.visible = shot == "watch"
	extra.visible = shot in ["watch", "still"]
	extra.text = "Olhar a colher" if spoon.visible else "Ouvir outra vez"
	extra.disabled = false
	_layout()

func _layout() -> void:
	next.position.y = 573 if extra.visible else 604
	next.size.y = 50 if extra.visible else 56
	if next.visible:
		next.grab_focus()
	stage.queue_redraw()

func _process(delta: float) -> void:
	if leaving or prompt.visible:
		return
	if stage.shot == "reply":
		if stage.heard_both():
			_forward()
		return
	if seconds <= 0.0 or (not automatic and stage.shot not in Text.WAIT):
		return
	seconds -= delta
	if seconds <= 0:
		_forward()

func _toggle_auto() -> void:
	automatic = not automatic
	auto.text = "Auto ligado" if automatic else "Auto desligado"
	next.grab_focus()

func _extra() -> void:
	if leaving or prompt.visible or not extra.visible:
		return
	if stage.shot == "still":
		stage.hear_again()
		next.grab_focus()
	elif stage.shot == "watch":
		stage.set_shot("spoon")
		speech.text = Text.SPOON
		spoon.hide()
		target.hide()
		extra.hide()
		_layout()

func _advance() -> void:
	if leaving or prompt.visible or stage.shot in Text.WAIT:
		return
	if stage.shot == "reply":
		if stage.respond():
			if stage.sent.size() == 1:
				next.text = "Bater outra vez"
				who.text = "Vigia"
				speech.text = "Mais uma."
			else:
				next.hide()
				target.hide()
				skip.hide()
				auto.hide()
				who.text = ""
				speech.text = ""
		return
	_forward()

func _forward() -> void:
	if chapter == "flood" and stage.shot == "pipe" and not stage.has_guard:
		# A formação pode ter mudado entre expedições. Ninguém é convocado para a cena.
		index = Text.PAGES.flood.size() - 1
		_show_line()
	elif index + 1 < Text.PAGES[chapter].size():
		index += 1
		_show_line()
	else:
		_move_on()

func _move_on() -> void:
	if leaving or chapter != GameState.cistern_stage or not GameState.cistern_available():
		return
	GameState.cistern_stage = NEXT[chapter]
	if GameState.cistern_stage == "done":
		GameState.mark_witness_entrance()
	if GameState.save_checkpoint():
		_enter()
	else:
		_modal(false)

func _confirm() -> void:
	if leaving or prompt.visible or not skip.visible:
		return
	_modal(true)

func _modal(can_cancel: bool) -> void:
	before_modal = get_viewport().gui_get_focus_owner()
	confirming = can_cancel
	notice.text = SKIP[chapter] if confirming else GameState.save_error
	yes.text = "Pular cena" if confirming else "Tentar gravar"
	no.visible = confirming
	prompt.show()
	stage.set_process(false)
	stage.pause_sounds(true)
	for b in [next, auto, skip, target, spoon, extra]:
		b.disabled = true
	(no if confirming else yes).grab_focus()

func _close_modal() -> void:
	confirming = false
	prompt.hide()
	stage.set_process(true)
	stage.pause_sounds(false)
	for b in [next, auto, skip, target, spoon, extra]:
		b.disabled = false
	if is_instance_valid(before_modal) and before_modal.is_visible_in_tree():
		before_modal.grab_focus()

func _cancel() -> void:
	if confirming:
		_close_modal()

func _accept() -> void:
	if not prompt.visible or leaving:
		return
	if confirming:
		_close_modal()
		if chapter in ["glass", "name"]:
			var id := "salt" if chapter == "glass" else "cup"
			index = Text.PAGES[chapter].find_custom(func(l: Array) -> bool: return l[0] == id)
			_show_line()
		else:
			_move_on()
	elif GameState.retry_save():
		_close_modal()
		_enter()
	else:
		notice.text = GameState.save_error

func _input(event: InputEvent) -> void:
	if leaving or not (event is InputEventKey and event.pressed and not event.echo):
		return
	# Avançar a última fala remove este Control da árvore no próprio callback.
	var viewport := get_viewport()
	if event.keycode == KEY_ESCAPE:
		if prompt.visible:
			_cancel()
		else:
			_confirm()
	elif prompt.visible:
		return
	elif event.keycode == KEY_2 and extra.visible:
		_extra()
	elif event.keycode in [KEY_SPACE, KEY_1] and next.visible:
		_advance()
	else:
		return
	viewport.set_input_as_handled()
