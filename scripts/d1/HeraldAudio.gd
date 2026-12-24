extends Node
## Som da nave, limitado ao encontro do Arauto. Cada gesto tem uma única origem.
## A superfície de bronze responde ao impacto visível, inclusive após uma Suprema.
const SOUNDS := {
	"hall":preload("res://assets/mare/nave.ogg"),
	"paper":preload("res://assets/mare/parchment.wav"),
	"wind":preload("res://assets/mare/arc.wav"),
	"blade":preload("res://assets/mare/bronze.wav"),
	"fracture":preload("res://assets/mare/fracture.wav"),
	"toll":preload("res://assets/mare/greatbell.wav"),
	"wave":preload("res://assets/mare/undertow.wav"),
	"wash":preload("res://assets/mare/pool.wav")
}
var voices := {}
var last := {}
var clock := 0.0
var finish := -1.0
var contacts := 0
var quiet := false

func _ready() -> void:
	name = "HeraldAudio"
	quiet = DisplayServer.get_name()=="headless"
	for key in SOUNDS:
		var p := AudioStreamPlayer.new()
		p.stream = SOUNDS[key]
		add_child(p)
		p.add_to_group(AudioManager.SCENE_PLAYERS)
		voices[key] = p
	if not quiet:
		voices.hall.volume_db = -48
		voices.hall.play()

func _exit_tree() -> void:
	for p in voices.values():
		p.stop()
		p.stream = null

func _process(delta: float) -> void:
	clock += delta
	if quiet:
		return
	# O ar sai antes da passagem à praia. Toda a camada passa pelo Master.
	var loss := smoothstep(0.26,1.0,clock-finish) if finish>=0 else 0.0
	voices.hall.volume_db = -13.0 - 35.0*exp(-clock*7.0) - 40.0*loss
	if finish>=0:
		voices.toll.volume_db = -10.0 - loss*39.0
		voices.wave.volume_db = -11.0 - loss*39.0

func _play(key: String, volume: float, pitch: float, interval: float) -> void:
	if quiet or AudioManager.muted or clock-float(last.get(key,-1.0)) < interval:
		return
	var p: AudioStreamPlayer = voices[key]
	if p.stream == null:
		return
	last[key] = clock
	p.volume_db = volume
	p.pitch_scale = pitch
	p.play()

func cue(event: String) -> bool:
	# Um golpe pode emitir som no golpe, na perda de PV e na folha de efeito.
	# Deixar só o contato do ator e a rachadura da arena.
	match event:
		"card_play","epiphany":
			_play("paper",-8.0,0.86,0.058)
		"card_draw":
			_play("paper",-13.0,1.24,0.085)
		"hover","ui_click":
			_play("paper",-20.0,1.5,0.095)
		"shield":
			_play("blade",-13.0,0.61,0.13)
		"cutin":
			_play("wind",-6.0,0.72,0.22)
		"ego_ult":
			_play("wave",-9.5,1.39,0.52)
		"stress","weak_break":
			_play("fracture",-13.5,1.36,0.17)
		"heal","chime":
			_play("wash",-12.0,1.26,0.25)
		"slash","victory":
			return true
		_:
			return false
	return true

func sweep(actor: String) -> void:
	_play("wind",-10.0,1.59 if actor=="vex" else 1.31,0.1)

func impact(actor: String, strong: bool) -> void:
	# O golpe final pode sinalizar a morte e a perda de vida no mesmo quadro.
	if clock-float(last.get("impact",-1.0))<0.068:
		return
	last.impact = clock
	contacts += 1
	var variation := 0.027 if contacts%2==1 else -0.024
	if actor=="sera":
		_play("wash",-8.0,0.76+variation,0.10)
	else:
		var pitch := 1.19 if actor=="vex" else (0.73 if strong else 0.89)
		_play("blade",-7.5 if strong else -9.5,pitch+variation,0.06)

func crack() -> void:
	_play("fracture",-7.5,0.75,0.065)

func release() -> void:
	if finish<0:
		finish = clock
		_play("toll",-10.0,0.65,0.4)
