extends "res://scripts/ui/StoryControls.gd"
## O sapato esquerdo e Uma coisa que aconteceu depois.
## Os dois momentos usam a mesma expedição e nunca liquidam salas ou prêmios.
const Stage := preload("res://scripts/ui/TideStage.gd")
const Text := preload("res://scripts/ui/TideText.gd")
const NEXT := {"arrival":"thread","thread":"name","name":"ring","ring":"trail",
	"sand":"star","star":"question","question":"answer","answer":"done"}
const SHORT_WAIT := {"open":0.28,"tug":0.46,"toll":2.0,"pencil":0.8,"ink":0.7,"listen":1.26}
var chapter := ""
var rows: Array = []
var index := 0
var seconds := 0.0
var automatic := true
var leaving := false
var confirming := false
var stage: Stage
var heading: Label
var who: Label
var speech: Label
var next: Button
var auto: Button
var skip: Button
var target: Button
var primary: Button
var secondary: Button
var controls: Array[Button] = []
var prompt: ColorRect
var notice: Label
var yes: Button
var no: Button
var prior_focus: Control

func _ready() -> void:
	if not GameState.tide_available():
		leaving = true
		get_tree().call_deferred("change_scene_to_file","res://scenes/MainMenu.tscn")
		return
	stage = Stage.new()
	add_child(stage)
	stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	heading = _label(Rect2(52,27,891,38),20,GOLD,true)
	who = _label(Rect2(68,556,849,36),21,GOLD,true)
	speech = _label(Rect2(66,600,833,105),28,PAPER)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next = _button("Advance","",Rect2(922,604,297,56),_advance)
	auto = _button("Auto","",Rect2(963,24,153,41),_toggle_auto,18)
	skip = _button("Skip","Pular cena",Rect2(1129,24,124,41),_confirm,18)
	primary = _button("First","",Rect2(922,574,297,52),_choose.bind(0),22)
	secondary = _button("Second","",Rect2(922,637,297,52),_choose.bind(1),22)
	primary.focus_neighbor_bottom = secondary.get_path()
	secondary.focus_neighbor_top = primary.get_path()
	target = _button("Inspect","",Rect2(),_advance)
	target.focus_mode = FOCUS_NONE
	for state in ["normal","hover","pressed","focus","disabled"]:
		target.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	controls = [next,auto,skip,primary,secondary,target]
	prompt = ColorRect.new()
	prompt.color = Color("040816f2")
	add_child(prompt)
	prompt.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	notice = _label(Rect2(180,243,920,135),29,PAPER,false,prompt)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	yes = _button("Yes","Pular cena",Rect2(654,391,245,54),_accept,21,prompt)
	no = _button("No","Voltar",Rect2(381,391,245,54),_cancel,21,prompt)
	prompt.hide()
	_enter()
	if not GameState.save_error.is_empty():
		_modal(false)

func _enter() -> void:
	var prior := chapter
	chapter = GameState.tide_stage
	if chapter in ["trail","done"]:
		leaving = true
		get_tree().change_scene_to_file("res://scenes/RunScene.tscn")
		return
	if prior.is_empty() or (prior == "ring" and chapter == "sand"):
		stage.ambience(chapter in GameState.BEACH_STEPS)
	index = 0
	rows = Text.lines(chapter, GameState.tide_reply, GameState.watch_plan, GameState.run_pending_act2)
	_show_line()

func _show_line() -> void:
	var line: Array = rows[index]
	var shot: String = line[0]
	seconds = SHORT_WAIT.get(shot,line[3]) if GameState.reduced_motion else line[3]
	heading.text = "Capítulo I     ·     " + Text.TITLES[chapter]
	who.text = line[1]
	speech.text = line[2]
	next.text = line[4] if line.size()>4 else "Avançar   ›"
	who.add_theme_color_override("font_color", BLUE if who.text in ["Nina","Voz na água","Rinne","Sera"] else GOLD)
	if shot == "nina":
		who.add_theme_color_override("font_color",Color("ffe0a3"))
	speech.add_theme_font_size_override("font_size", 35 if shot=="nina" else 28)
	stage.set_shot(shot)
	var choosing := shot in ["choice","ask"]
	var locked := shot in Text.WAIT
	heading.visible = not locked
	primary.text = "1    Dizer o nome" if shot=="choice" else "1    O nome do caranguejo"
	secondary.text = "2    Mostrar o mapa" if shot=="choice" else "2    O chapéu novo"
	primary.visible = choosing
	secondary.visible = choosing
	target.visible = shot in Stage.AREAS
	if target.visible:
		var box: Rect2 = Stage.AREAS[shot]
		target.position = box.position
		target.size = box.size
		target.tooltip_text = next.text
	next.visible = not choosing and not locked
	auto.visible = not locked and not choosing and shot != "end"
	auto.text = "Auto ligado" if automatic else "Auto desligado"
	# Um salto nunca responde pelo Vigia, nem ultrapassa a primeira resposta de Nina.
	skip.visible = auto.visible and chapter in Text.SKIPS and index+1 < rows.size() \
			and (chapter != "question" or shot=="hat") and shot not in ["nina","come"] \
			and (chapter != "ring" or shot in ["show","first","twice","mother"]) \
			and (chapter != "arrival" or shot in ["entry","hello","seat","window"])
	if choosing:
		primary.grab_focus()
	elif next.visible:
		next.grab_focus()

func _process(delta: float) -> void:
	if leaving or prompt.visible or seconds<=0.0:
		return
	if not automatic and stage.shot not in Text.WAIT:
		return
	seconds -= delta
	if seconds<=0.0:
		_forward()

func _toggle_auto() -> void:
	automatic = not automatic
	auto.text = "Auto ligado" if automatic else "Auto desligado"
	next.grab_focus()

func _advance() -> void:
	if not leaving and not prompt.visible and next.visible:
		_forward()

func _forward() -> void:
	if index+1 < rows.size():
		index += 1
		_show_line()
	else:
		_store_step()

func _choose(which: int) -> void:
	if leaving or prompt.visible or not primary.visible or which not in [0,1]:
		return
	if stage.shot == "choice":
		GameState.tide_reply = GameState.TIDE_REPLIES[which]
		_store_step()
	elif stage.shot == "ask":
		# É possível ouvir a lembrança do cais. Ela não comprova que Nina ainda ouve.
		if which==0:
			for i in Text.ECHO.size():
				rows.insert(index+1+i,Text.ECHO[i])
		_forward()

func _store_step() -> void:
	if leaving or chapter!=GameState.tide_stage or not GameState.tide_available():
		return
	GameState.tide_stage = NEXT[chapter]
	if chapter == "ring":
		GameState.mark_tide_entrance()
	if GameState.save_checkpoint():
		_enter()
	else:
		_modal(false)

func _confirm() -> void:
	if not leaving and not prompt.visible and skip.visible:
		_modal(true)

func _modal(can_cancel: bool) -> void:
	prior_focus = get_viewport().gui_get_focus_owner()
	confirming = can_cancel
	notice.text = Text.SKIPS[chapter] if confirming else GameState.save_error
	yes.text = "Pular cena" if confirming else "Tentar gravar"
	no.visible = can_cancel
	prompt.show()
	stage.set_process(false)
	stage.pause_sounds(true)
	for control in controls:
		control.disabled = true
	(no if confirming else yes).grab_focus()

func _close_modal() -> void:
	confirming = false
	prompt.hide()
	stage.set_process(true)
	stage.pause_sounds(false)
	for control in controls:
		control.disabled = false
	if is_instance_valid(prior_focus) and prior_focus.is_visible_in_tree():
		prior_focus.grab_focus()

func _cancel() -> void:
	if confirming:
		_close_modal()

func _accept() -> void:
	if not prompt.visible or leaving:
		return
	if confirming:
		_close_modal()
		# Pular uma introdução mantém a descoberta, o sino e a pergunta jogáveis.
		match chapter:
			"arrival": index = 4
			"ring": index = rows.size()-6
			"question": index += 1
			_: index = rows.size()-1
		_show_line()
	elif GameState.retry_save():
		_close_modal()
		_enter()
	else:
		notice.text = GameState.save_error

func _input(event: InputEvent) -> void:
	if leaving or not (event is InputEventKey and event.pressed and not event.echo):
		return
	var viewport := get_viewport()
	if event.keycode==KEY_ESCAPE:
		if prompt.visible:
			_cancel()
		else:
			_confirm()
	elif prompt.visible:
		return
	elif primary.visible and event.keycode in [KEY_1,KEY_2]:
		_choose(0 if event.keycode==KEY_1 else 1)
	elif next.visible and event.keycode in [KEY_1,KEY_SPACE]:
		_advance()
	else:
		return
	viewport.set_input_as_handled()
