extends "res://scripts/ui/StoryControls.gd"
## Ato I, V. A ordem das pistas e o ponto de retomada pertencem ao mesmo save da sala.
const Stage := preload("res://scripts/ui/WitnessStage.gd")
const Text := preload("res://scripts/ui/WitnessText.gd")
const NEXT := {"score":"both", "receipt":"both", "both":"match", "match":"people", "people":"cuff", "cuff":"blue", "blue":"done"}
var stage: Stage
var chapter := ""
var page := ""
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
var score: Button
var receipt: Button
var score_area: Button
var receipt_area: Button
var controls: Array[Button] = []
var prompt: ColorRect
var notice: Label
var yes: Button
var no: Button
var prior_focus: Control

func _ready() -> void:
	if not GameState.witness_available():
		leaving = true
		get_tree().call_deferred("change_scene_to_file","res://scenes/MainMenu.tscn")
		return
	stage = Stage.new()
	add_child(stage)
	stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	heading = _label(Rect2(52,27,851,38),20,GOLD,true)
	who = _label(Rect2(68,556,849,36),21,GOLD,true)
	speech = _label(Rect2(66,600,854,105),28,PAPER)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next = _button("Advance","",Rect2(940,604,278,56),_advance)
	auto = _button("Auto","",Rect2(963,24,153,41),_toggle_auto,18)
	skip = _button("Skip","Pular cena",Rect2(1129,24,124,41),_confirm,18)
	score = _button("Score","1    Ver o placar",Rect2(940,574,278,52),_choose.bind("score"),22)
	receipt = _button("Receipt","2    Ler o recibo",Rect2(940,637,278,52),_choose.bind("receipt"),22)
	score.focus_neighbor_bottom = receipt.get_path()
	receipt.focus_neighbor_top = score.get_path()
	score_area = _area("ScoreArea",Stage.SCORE,_choose.bind("score"))
	receipt_area = _area("ReceiptArea",Stage.RECEIPT,_choose.bind("receipt"))
	target = _area("Inspect",Stage.SCORE,_advance)
	controls = [next,auto,skip,score,receipt,score_area,receipt_area,target]
	prompt = ColorRect.new()
	prompt.color = Color("040816ef")
	add_child(prompt)
	prompt.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	notice = _label(Rect2(160,248,960,128),29,PAPER,false,prompt)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	yes = _button("Yes","Pular cena",Rect2(654,391,245,54),_accept,21,prompt)
	no = _button("No","Voltar",Rect2(381,391,245,54),_cancel,21,prompt)
	prompt.hide()
	AudioManager.play_city_ambience("rain")
	_enter()
	if not GameState.save_error.is_empty():
		_modal(false)

func _area(id: String, box: Rect2, action: Callable) -> Button:
	var area := _button(id,"",box,action)
	area.focus_mode = FOCUS_NONE
	for state in ["normal","hover","pressed","focus","disabled"]:
		area.add_theme_stylebox_override(state,StyleBoxEmpty.new())
	return area

func _exit_tree() -> void:
	if not chapter.is_empty():
		AudioManager.stop_city_ambience()

func _enter() -> void:
	chapter = GameState.witness_stage
	if chapter=="done":
		leaving = true
		get_tree().change_scene_to_file("res://scenes/Tide.tscn" if GameState.tide_available() else "res://scenes/RunScene.tscn")
		return
	page = chapter
	if chapter=="both":
		page = "receipt" if GameState.witness_first=="score" else "score"
	index = 0
	_show_line()

func _show_line() -> void:
	var line: Array = Text.PAGES[page][index]
	var shot: String = line[0]
	seconds = line[3]
	heading.text = "Capítulo I     ·     "+Text.TITLES[page]
	who.text = line[1]
	speech.text = line[2]
	next.text = line[4] if line.size()>4 else "Avançar   ›"
	if shot=="source" and "sera" in GameState.selected_squad:
		speech.text = "Inês me trouxe o livro de rações. E um recado pra Vex.\nA janela de cima range mesmo."
	if shot=="maren" and "sera" in GameState.selected_squad:
		speech.text = "O vermelho é meu. Quem me disser por que a Inês\nprecisou de uma escada ganha uma fatia de bolo."
	if shot in ["supper","name"]:
		if chapter=="both":
			next.text = "Comparar as letras"
		else:
			next.text = "Ler o recibo" if page=="score" else "Ver o placar"
	if GameState.reduced_motion and shot in Text.WAIT:
		seconds = 1.1 if shot=="turn" else 0.58
	who.add_theme_color_override("font_color",BLUE if who.text in ["Sera","Rinne","Vex"] else GOLD)
	stage.set_shot(shot)
	var choosing := shot=="choose"
	for button in [score,receipt,score_area,receipt_area]:
		button.visible = choosing
	var locked := shot in Text.WAIT
	target.visible = shot in Stage.AREAS
	if target.visible:
		var rect: Rect2 = Stage.AREAS[shot]
		target.position = rect.position
		target.size = rect.size
	target.tooltip_text = next.text
	next.visible = not locked and not choosing
	auto.visible = not locked and not choosing
	auto.text = "Auto ligado" if automatic else "Auto desligado"
	skip.visible = not locked and not choosing and index+1<Text.PAGES[page].size() and shot not in ["compare","open","word"]
	if choosing:
		score.grab_focus()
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
	if leaving or prompt.visible or not next.visible or stage.shot in Text.WAIT:
		return
	_forward()

func _forward() -> void:
	if index+1<Text.PAGES[page].size():
		index += 1
		_show_line()
	elif chapter in NEXT:
		_save_step(NEXT[chapter])

func _choose(id: String) -> void:
	if leaving or prompt.visible or chapter!="table" or stage.shot!="choose" or id not in ["score","receipt"]:
		return
	_save_step(id)

func _save_step(dest: String) -> void:
	if leaving or chapter!=GameState.witness_stage or not GameState.witness_available():
		return
	if chapter=="table":
		GameState.witness_first = dest
	GameState.witness_stage = dest
	if dest=="done":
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
	notice.text = Text.PASSES[page] if confirming else GameState.save_error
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
		index = Text.PAGES[page].size()-1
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
	elif stage.shot=="choose" and event.keycode in [KEY_1,KEY_2]:
		_choose("score" if event.keycode==KEY_1 else "receipt")
	elif next.visible and event.keycode in [KEY_1,KEY_SPACE]:
		_advance()
	else:
		return
	viewport.set_input_as_handled()
