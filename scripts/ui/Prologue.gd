extends "res://scripts/ui/StoryControls.gd"

const Stage := preload("res://scripts/ui/PrologueStage.gd")
const RUN := preload("res://scenes/RunScene.tscn")
const TITLES := {
	"kitchen": "Véspera   /   03h07", "shore": "Praia das Cinzas",
	"street": "A rua repetida", "lucia": "O forno de Véspera"
}
# Plano, voz, fala, segundos de leitura automática, ação obrigatória (opcional).
const SCRIPT := {
	"kitchen": [
		["kitchen", "Menina", "Se ele demorar, eu posso comer a parte dele?", 4.1],
		["kitchen", "Mãe", "Pergunta a ele quando chegar.", 2.8],
		["kitchen", "Menina", "Mas aí ele come.", 2.2],
		["flash", "", "", 1.85],
		["cup", "Uma voz", "Você viu quem estava sentado aí?", 0, "Examinar a xícara"],
		["steam", "Vigia", "Ainda está quente.", 2.15]
	],
	"shore": [
		["shore", "Mateus", "Cheia de água até a alça… Como a chama ainda está acesa?", 0, "Erguer a lanterna"],
		["shore_held", "Vigia", "É a de Alden. Ele trocou o fecho de prata\npor um botão de casaco.", 4.5],
		["shore_held", "Mateus", "Por que o velho Vigia faria isso?", 2.7],
		["shore_held", "Vigia", "Porque eu perdi o fecho de prata.", 2.8],
		["letter", "Vigia", "As gotas estão subindo… Tem um bilhete no vidro.", 3.5],
		["letter", "Alden", "“Antes de aceitar, volte para casa pela rua mais comprida.”", 0, "Seguir o bilhete"]
	],
	"street": [
		["fisher", "Vigia", "Em Véspera, a rua mais comprida é uma escada.", 3.6],
		["fisher", "Vigia", "O velho me ensinou esse nó. Nunca consegui fazer\ncom a esquerda, como ele.", 4.5],
		["street", "Rinne", "Segurem o portão! Faz vinte minutos que eles descem\ne ninguém chega ao cais.", 4.2],
		["street", "Vex", "Achei minha própria pegada por dentro da bota.\nAchei prudente vir embora.", 4.0],
		["street", "Kaelen", "Duas escadas. Eu abro caminho.\nVigia, levante a lanterna.", 3.3],
		["street", "Sera", "Daqui de cima dá pra ver as duas ruas.\nOlhe as mãos do pescador.", 3.9],
		["choice", "Sera", "Qual das duas ruas leva ao cais de verdade?", 0, "Escolher"],
		["fisher", "Vigia", "Ele é canhoto. Na outra rua, até o nó está ao contrário.", 3.6],
		["sentinel", "Rinne", "A rua falsa está cedendo! Tem alguma coisa saindo da fenda.\nVigia, mantenha a luz em nós!", 0, "Enfrentar a Sentinela"]
	],
	"lucia": [
		["bakery", "Uma voz no cais", "Pão quente! As pontas queimadas saem pela metade!", 4.2],
		["bakery", "Rinne", "Conheço essa voz.", 2.5],
		["bakery", "Vigia", "É a Lúcia, filha do padeiro. Ela sempre guardava duas pra mim.", 4.2],
		["bakery", "Rinne", "O padeiro é meu vizinho. Ele mora sozinho.", 3.6],
		["bakery", "Kaelen", "Desde quando?", 2.6],
		["bakery", "Rinne", "Desde… Eu não sei.", 3.2],
		["bakery", "Sera", "Anote o nome. Agora. Antes que você também esqueça.", 0, "Anotar no mapa"],
		["bakery", "Margem do mapa", "Lúcia, do forno. Duas pontas queimadas, pela metade.", 0, "Voltar a Véspera"]
	]
}
var stage := Stage.new()
var chapter := ""
var index := 0
var seconds := 0.0
var automatic := true
var leaving := false
var retrying := false
var confirming := false
var ticks := 0
var heading: Label
var who: Label
var speech: Label
var next: Button
var skip: Button
var auto: Button
var left: Button
var right: Button
var target: Button
var prompt: ColorRect
var notice: Label
var coast: TextureRect
var yes: Button
var no: Button

func _ready() -> void:
	add_child(stage)
	stage.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	heading = _label(Rect2(49, 25, 745, 33), 19, GOLD, true)
	who = _label(Rect2(66, 543, 860, 36), 21, GOLD, true)
	speech = _label(Rect2(64, 590, 883, 116), 29, PAPER)
	speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	next = _button("Advance", "", Rect2(939, 602, 278, 56), _advance)
	left = _button("West", "1    Rua da esquerda", Rect2(198, 458, 280, 54), _wrong)
	right = _button("East", "2    Rua da direita", Rect2(802, 458, 280, 54), _advance)
	target = _button("Inspect", "", Rect2(0, 0, 144, 112), _advance)
	target.flat = true
	target.focus_mode = FOCUS_NONE
	for state in ["normal", "pressed", "hover", "focus"]:
		target.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	auto = _button("Auto", "", Rect2(886, 24, 133, 40), _toggle_auto, 18)
	skip = _button("Skip", "Pular cena", Rect2(1146, 24, 109, 40), _confirm, 18)
	prompt = ColorRect.new()
	prompt.color = Color("040816ee")
	add_child(prompt)
	prompt.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	notice = _label(Rect2(140, 249, 1000, 120), 29, PAPER, false, prompt)
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	yes = _button("Yes", "Confirmar", Rect2(654, 391, 238, 54), _accept, 21, prompt)
	no = _button("No", "Voltar", Rect2(388, 391, 238, 54), _cancel, 21, prompt)
	prompt.hide()
	chapter = GameState.prologue_stage
	if not SCRIPT.has(chapter):
		# Abrir esta cena diretamente no editor nunca deve substituir uma campanha.
		get_tree().call_deferred("change_scene_to_file", "res://scenes/MainMenu.tscn")
		leaving = true
		return
	_show_line()
	if GameState.save_error != "":
		_save_failed()
	elif chapter == "kitchen" and not GameState.reduced_motion:
		coast = preload("res://scripts/ui/TitleShore.gd").first_light(self)
		seconds += 0.52

func _exit_tree() -> void:
	AudioManager.stop_city_ambience()

func _finish_arrival() -> void:
	if is_instance_valid(coast):
		coast.hide()
		coast.queue_free()
		coast = null


func _show_line() -> void:
	_finish_arrival()
	var line: Array = SCRIPT[chapter][index]
	seconds = float(line[3])
	var shot: String = line[0]
	stage.set_shot(shot, line[1])
	heading.text = "A última chama     ·     " + TITLES[chapter]
	who.text = line[1]
	speech.text = line[2]
	if index == 0:
		AudioManager.play_city_ambience({"kitchen":"rain", "shore":"sea", "street":"wind", "lucia":"tavern"}[chapter])
	match shot:
		"flash": AudioManager.play("breakdown", 0.0)
		"steam", "sentinel": AudioManager.play("cutin", 0.0)
		"letter", "shore_held":
			if index in [1, 4]:
				AudioManager.play("chime", 0.0)
	var choice := shot == "choice"
	left.visible = choice
	right.visible = choice
	target.visible = shot in ["cup", "shore"]
	target.position = Vector2(733, 412) if shot == "cup" else Vector2(425, 305)
	next.visible = not choice and shot not in ["flash", "steam"]
	next.text = line[4] if line.size() > 4 else "Avançar   ›"
	auto.text = "Auto ligado" if automatic else "Auto desligado"
	if choice:
		left.grab_focus()
	elif next.visible:
		next.grab_focus()

func _process(delta: float) -> void:
	if leaving or prompt.visible:
		return
	if chapter == "kitchen" and ticks < 3 and stage.place_time >= ticks + 0.3:
		ticks += 1
		AudioManager.play("relic_tap", 0.0)
	if seconds > 0 and (automatic or not next.visible):
		seconds -= delta
		if seconds <= 0:
			_advance()

func _input(event: InputEvent) -> void:
	if leaving or not (event is InputEventKey and event.pressed and not event.echo):
		return
	# O último Espaço pode retirar esta cena da árvore antes do fim do evento.
	var viewport := get_viewport()
	match event.keycode:
		KEY_ESCAPE:
			if prompt.visible:
				_cancel()
			else:
				_confirm()
		KEY_1, KEY_2:
			if prompt.visible or not left.visible or not right.visible:
				return
			if event.keycode == KEY_1:
				_wrong()
			else:
				_advance()
		KEY_SPACE:
			if prompt.visible or not next.visible:
				return
			_advance()
		_:
			return
	viewport.set_input_as_handled()

func _toggle_auto() -> void:
	_finish_arrival()
	automatic = not automatic
	auto.text = "Auto ligado" if automatic else "Auto desligado"
	if next.visible:
		next.grab_focus()

func _wrong() -> void:
	AudioManager.play("cancel")
	speech.text = "A chama se apaga. Lembre do nó. O pescador segura a agulha\ncom a mão esquerda dele, à sua direita."
	right.grab_focus()

func _advance() -> void:
	if leaving or prompt.visible:
		return
	if index + 1 < SCRIPT[chapter].size():
		index += 1
		if chapter == "lucia" and index == SCRIPT[chapter].size() - 1:
			AudioManager.play("chime", 0.0)
			GameState.prologue_stage = "tavern"
			if not GameState.save_checkpoint():
				_save_failed(true)
				return
		_show_line()
	elif chapter in ["kitchen", "shore"]:
		chapter = "shore" if chapter == "kitchen" else "street"
		index = 0
		GameState.prologue_stage = chapter
		_show_line()
		if not GameState.save_game():
			_save_failed()
	else:
		_depart()

func _confirm() -> void:
	if leaving or prompt.visible:
		return
	confirming = true
	notice.text = "Pular os diálogos e anotar o nome de Lúcia no mapa?" if chapter == "lucia" else "Pular a abertura e enfrentar a Sentinela Oca?"
	yes.text = "Pular cena"
	no.show()
	_modal()

func _modal() -> void:
	_finish_arrival()
	prompt.show()
	stage.set_process(false)
	for b in [next, left, right, auto, skip, target]:
		b.disabled = true
	(no if confirming else yes).grab_focus()

func _cancel() -> void:
	if not confirming:
		return
	confirming = false
	_close_modal()

func _close_modal() -> void:
	prompt.hide()
	stage.set_process(true)
	for b in [next, left, right, auto, skip, target]:
		b.disabled = false
	if left.visible:
		left.grab_focus()
	elif next.visible:
		next.grab_focus()
	else:
		auto.grab_focus()

func _save_failed(depart_after_retry := false) -> void:
	confirming = false
	retrying = depart_after_retry
	notice.text = GameState.save_error
	no.hide()
	yes.text = "Tentar gravar"
	_modal()

func _accept() -> void:
	if confirming:
		confirming = false
		_close_modal()
		_depart()
	elif GameState.retry_save():
		_close_modal()
		if retrying:
			_open_run()
	else:
		_save_failed(retrying)

func _depart() -> void:
	if leaving:
		return
	if chapter == "lucia":
		if GameState.prologue_stage != "tavern":
			GameState.prologue_stage = "tavern"
			if not GameState.save_checkpoint():
				_save_failed(true)
				return
	elif not GameState.enter_prologue_battle():
		_save_failed(true)
		return
	_open_run()

func _open_run() -> void:
	leaving = true
	if GameState.first_visit_available():
		get_tree().change_scene_to_file("res://scenes/FirstOrder.tscn")
	else:
		get_tree().change_scene_to_packed(RUN)
