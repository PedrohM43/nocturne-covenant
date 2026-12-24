extends Control
## Falas curtas do trio. Nenhuma escolha de texto consome a semente da sala.
## O palco continua responsável pelo contato e o combate pelo resultado.
const EXCHANGES := [
	["kaelen", "Eu vou na frente.", "vex", "Me avisa quando me alcançar."],
	["sera", "A sua fivela está solta.", "rinne", "Puxa. Isso. Obrigada."],
	["rinne", "Se eu levantar o escudo…", "kaelen", "Eu abaixo a cabeça. Aprendi."],
	["vex", "Se a gente voltar cedo…", "sera", "Eu já guardei seu lugar."],
	["kaelen", "O que o livro diz?", "sera", "Que o autor saiu correndo."],
	["rinne", "Vex, fica onde eu possa te ver.", "vex", "Que tal bem aqui?"],
	["kaelen", "A costura aguentou?", "rinne", "A sua? Sempre."],
	["vex", "Quer apostar o café de amanhã?", "kaelen", "Prefiro fazer o café."],
	["sera", "Avise quando for saltar.", "vex", "Antes ou durante?"],
	["rinne", "Sua mão está fria.", "sera", "A sua também. Pode soltar."],
	["sera", "Lembra do que combinamos?", "kaelen", "Voltar inteiro. Estou tentando."],
	["vex", "Cobre minha saída?", "rinne", "E a sua volta."],
]
const AFTER_CISTERN := [
	["rinne", "Vocês ainda ouvem o assobio?", "kaelen", "Só o vento. Fica perto."],
	["vex", "Rinne? Fala comigo.", "rinne", "Estou aqui. Eu ouvi."],
	["sera", "Uma noite. Ele disse uma.", "kaelen", "O Vigia anotou."],
	["vex", "Não gosto desse silêncio.", "sera", "Então me conta a do bule."],
]
const AT_BELL := [
	["rinne", "É a voz da menina.", "kaelen", "Não responda ainda."],
	["vex", "Nina? Aqui embaixo?", "sera", "Escuta. É sempre a mesma frase."],
	["kaelen", "Escuta. Outra vez.", "vex", "O sino aprendeu a falar."],
	["sera", "O sino só repete.", "rinne", "Então vamos fazê-lo calar."],
]
const REACTIONS := {
	"kaelen": ["Segurou. Agora é comigo.", "Depois eu costuro.", "Agora. Eu abri caminho."],
	"rinne": ["Ainda cabe mais um aqui.", "De pé. Olhem pra mim.", "Vi a abertura!"],
	"vex": ["Nem despenteou.", "Ai. Essa eu senti.", "Achei a fresta!"],
	"sera": ["Nem um risco na página.", "Ainda consigo escrever.", "Ali. Bem na emenda."],
}
const START := 0.48
const GAP := 0.21
var speaker := ""
var phrase := ""
var exchange: Array = []
var response_used := false
var _index := 0
var _age := 0.0
var _duration := 0.0
var _wait := START
var _name := ""
var _tint := Color.WHITE
var _backing := GradientTexture2D.new()

func _ready() -> void:
	name = "CompanionCue"
	mouse_filter = MOUSE_FILTER_IGNORE
	z_index = 9
	visible = false
	_backing.width = 512
	_backing.gradient = Gradient.new()
	_backing.gradient.set_color(0, Color("0b101b00"))
	_backing.gradient.set_color(1, Color("0b101b00"))
	_backing.gradient.add_point(0.10, Color("0b101be6"))
	_backing.gradient.add_point(0.50, Color("080c13f5"))
	_backing.gradient.add_point(0.90, Color("0b101be6"))
	var floor_id := GameState.current_floor
	var after := GameState.current_act == 1 and floor_id == GameState.WITNESS_FLOOR \
			and GameState.cistern_stage == "done" and GameState.witness_stage.is_empty()
	var pool := AFTER_CISTERN if after else EXCHANGES
	if GameState.current_act==1 and GameState.tide_stage=="trail" \
			and GameState.get_node_by_id(GameState.current_node_id).get("type","")=="boss":
		pool = AT_BELL
	var pairs: Array = []
	for pair: Array in pool:
		if _can_speak(pair[0]) and _can_speak(pair[2]):
			pairs.append(pair)
	if not pairs.is_empty():
		var offset := 0 if after else (floor_id + GameState.cycle + 3 * (GameState.current_act - 1))
		exchange = pairs[offset % pairs.size()]

func _can_speak(cid: String) -> bool:
	return cid in REACTIONS and cid in GameState.selected_squad and not GameState.is_in_breakdown(cid)

func _say(cid: String, words: String) -> void:
	var hero: Dictionary = TownDB.get_character(cid)
	speaker = cid
	phrase = words
	_name = hero.short
	_tint = Color(hero.accent).lightened(0.54)
	_age = 0.0
	_duration = maxf(2.18, 0.94 + 0.060 * words.length())
	queue_redraw()

func advance(delta: float, obscured: bool, ended: bool) -> void:
	if ended:
		visible = false
		speaker = ""
		exchange = []
		response_used = true
		return
	if obscured:
		visible = false
		return
	if speaker.is_empty():
		if _wait > 0.0:
			_wait -= delta
		if _wait > 0.0 or _index >= exchange.size():
			return
		var cid: String = exchange[_index]
		if not _can_speak(cid) or (_index == 0 and not _can_speak(exchange[2])):
			exchange = []
			return
		_say(cid,exchange[_index+1])
		_index += 2
	_age += delta
	if _age >= _duration or not _can_speak(speaker):
		visible = false
		speaker = ""
		_wait = GAP if _index < exchange.size() else 1.05
		return
	visible = true
	modulate.a = 1.0 if GameState.reduced_motion else smoothstep(0,0.16,_age) * smoothstep(0,0.26,_duration - _age)

func react(cid: String, kind: int) -> void:
	# Uma única reação, no evento que a motivou. Nunca enfileirar um golpe antigo.
	if response_used or _wait > 0.0 or _index < exchange.size() or not speaker.is_empty():
		return
	if not _can_speak(cid) or GameState.squad_hp <= 0:
		return
	response_used = true
	_say(cid,REACTIONS[cid][kind])

func _draw() -> void:
	if speaker.is_empty():
		return
	var font := ThemeUI.body_font()
	var w := maxf(255, font.get_string_size(phrase, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x + 98)
	var anchor := 166.0 + 157.0 * GameState.selected_squad.find(speaker)
	var x := clampf(anchor, w * 0.5, 664.0 - w * 0.5)
	var a := x - w * 0.5
	draw_texture_rect(_backing, Rect2(a,16,w,59),false)
	for side in [-1,1]:
		var edge: float = x + side * (w * 0.5 - 44)
		draw_line(Vector2(x+side*60,32),Vector2(edge,32),Color(_tint,0.51),1,true)
		draw_line(Vector2(anchor,75),Vector2(x+side*(w*0.5-45),75),Color(_tint,0.43),1,true)
	draw_string(ThemeUI.title_font(),Vector2(a,38),_name,HORIZONTAL_ALIGNMENT_CENTER,w,16,_tint)
	draw_string(font,Vector2(a,62),phrase,HORIZONTAL_ALIGNMENT_CENTER,w,19,Color("fff4de"))
	draw_colored_polygon(PackedVector2Array([Vector2(anchor-4,75),Vector2(anchor,72),Vector2(anchor+4,75),Vector2(anchor,81)]),_tint)
