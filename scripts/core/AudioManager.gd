extends Node

const MIX_RATE := 22050
# Sons locais de uma cena entram na mesma drenagem do mixer ao fechar o jogo.
const SCENE_PLAYERS := &"scene_audio_players"

var muted: bool = false
var master_volume: float = 0.8
var sfx_streams: Dictionary = {}
var sfx_players: Array = []
var amb_player: AudioStreamPlayer
var city_player: AudioStreamPlayer
var city_ambience_kind: String = ""
var _city_fade: Tween
var _sfx_rng := RandomNumberGenerator.new()
var _shutting_down: bool = false


func _ready() -> void:
	_sfx_rng.seed = 0x5EED_A0D1
	# Evitar gerar audio pesado em modo headless puro se nao houver dispositivo, mas AudioStreamWAV em memoria e instantaneo
	_generate_all_streams()
	for _i in range(8):
		var p := AudioStreamPlayer.new()
		p.volume_db = -8.0
		add_child(p)
		sfx_players.append(p)

	amb_player = AudioStreamPlayer.new()
	amb_player.stream = sfx_streams.get("ambient_drone")
	amb_player.volume_db = -17.0
	add_child(amb_player)
	city_player = AudioStreamPlayer.new()
	city_player.volume_db = -60.0
	add_child(city_player)
	if not DisplayServer.get_name().contains("headless"):
		amb_player.play()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE:
		stop_and_release(true)


func _exit_tree() -> void:
	stop_and_release(true)


func _any_playback_active() -> bool:
	if amb_player != null and is_instance_valid(amb_player) and (amb_player.playing or amb_player.has_stream_playback()):
		return true
	if city_player != null and is_instance_valid(city_player) and (city_player.playing or city_player.has_stream_playback()):
		return true
	for player in sfx_players:
		var pl := player as AudioStreamPlayer
		if pl != null and is_instance_valid(pl) and (pl.playing or pl.has_stream_playback()):
			return true
	return false


func stop_and_release(clear_streams: bool = false) -> void:
	_shutting_down = true
	var had_active := _any_playback_active()
	if is_inside_tree():
		for node in get_tree().get_nodes_in_group(SCENE_PLAYERS):
			var local := node as AudioStreamPlayer
			if local != null:
				had_active = had_active or local.playing or local.has_stream_playback()
				local.stop()
				local.stream = null
	if amb_player != null and is_instance_valid(amb_player):
		amb_player.stop()
		amb_player.stream = null
	if city_player != null and is_instance_valid(city_player):
		city_player.stop()
		city_player.stream = null
	city_ambience_kind = ""
	for player in sfx_players:
		var pl := player as AudioStreamPlayer
		if pl != null and is_instance_valid(pl):
			pl.stop()
			pl.stream = null
	if clear_streams:
		sfx_streams.clear()
		if had_active:
			# Aguarda o thread do mixer encerrar o fade-out e soltar AudioStreamPlaybackWAV.
			OS.delay_msec(80)
	AudioServer.lock()
	AudioServer.unlock()


# Somente para o fim dos testes e capturas. Garante liberacao de vozes e referencias antes da saida.
func drain_for_qa() -> void:
	stop_and_release(false)
	# Em headless ou com --fixed-fps, o mixer roda em thread proprio (buffer ~23-46 ms + fade-out).
	# Aguarda ciclos reais de mixagem sem aceitar novos disparos para drenar AudioStreamPlaybackWAV.
	var until := Time.get_ticks_msec() + 500
	var min_until := Time.get_ticks_msec() + 180
	while Time.get_ticks_msec() < until:
		if Time.get_ticks_msec() >= min_until and not _any_playback_active():
			break
		OS.delay_msec(15)
		await get_tree().process_frame
	AudioServer.lock()
	AudioServer.unlock()
	_shutting_down = false


func toggle_mute() -> bool:
	muted = not muted
	AudioServer.set_bus_mute(0, muted)
	return muted


# Volume linear 0..1 no bus Master; nao mexe no mute.
func set_master_volume(v: float) -> void:
	master_volume = clampf(v, 0.0, 1.0)
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_volume, 0.0001)))


# 5.19: anti-sobreposicao — mesmo som nao dispara em rajada (compra
# multipla, floaters simultaneos) nem empilha vozes identicas.
var _last_play_ms: Dictionary = {}
const SFX_VOLUME_DB := {
	"ui_click": -14.0, "hover": -22.0, "card_draw": -13.0,
	"card_play": -9.0, "card_discard": -13.0, "cancel": -14.0,
	"slash": -7.0, "shield": -10.0, "heal": -11.0, "stress": -10.0,
	"breakdown": -6.0, "chime": -11.0, "victory": -8.0,
	"ego_ult": -6.0, "weak_break": -9.0, "epiphany": -9.0,
	"cutin": -8.0, "relic_tap": -12.0,
}

func play(sfx_name: String, pitch_jitter: float = 0.06) -> void:
	if _shutting_down or muted or not sfx_streams.has(sfx_name):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_play_ms.get(sfx_name, -1000)) < 70:
		return
	var same := 0
	for p in sfx_players:
		var pl0: AudioStreamPlayer = p
		if pl0.playing and pl0.stream == sfx_streams[sfx_name]:
			same += 1
	if same >= 3:
		return
	_last_play_ms[sfx_name] = now
	for p in sfx_players:
		var pl: AudioStreamPlayer = p
		if not pl.playing:
			pl.stream = sfx_streams[sfx_name]
			pl.volume_db = float(SFX_VOLUME_DB.get(sfx_name, -10.0))
			pl.pitch_scale = _sfx_rng.randf_range(1.0 - pitch_jitter, 1.0 + pitch_jitter)
			pl.play()
			return
	var first: AudioStreamPlayer = sfx_players[0]
	first.stop()
	first.stream = sfx_streams[sfx_name]
	first.volume_db = float(SFX_VOLUME_DB.get(sfx_name, -10.0))
	first.pitch_scale = 1.0
	first.play()


func _generate_all_streams() -> void:
	sfx_streams["ui_click"] = _synth_tone(0.06, 520.0, 340.0, 0.05, 0.35)
	sfx_streams["card_play"] = _synth_tone(0.11, 310.0, 620.0, 0.18, 0.45)
	sfx_streams["slash"] = _synth_tone(0.18, 420.0, 110.0, 0.65, 0.65)
	sfx_streams["shield"] = _synth_tone(0.22, 260.0, 390.0, 0.04, 0.50)
	sfx_streams["stress"] = _synth_tone(0.26, 155.0, 92.0, 0.25, 0.55)
	sfx_streams["breakdown"] = _synth_chord(0.55, [110.0, 130.81, 155.56], 0.30, 0.70)
	sfx_streams["chime"] = _synth_chord(0.35, [440.0, 554.37, 659.25], 0.02, 0.45)
	sfx_streams["victory"] = _synth_chord(0.65, [293.66, 440.0, 587.33], 0.02, 0.55)
	sfx_streams["ego_ult"] = _synth_chord(0.55, [220.0, 329.63, 440.0, 659.25], 0.12, 0.72)
	sfx_streams["weak_break"] = _synth_chord(0.38, [587.33, 880.0, 1174.66], 0.18, 0.65)
	sfx_streams["epiphany"] = _synth_chord(0.32, [523.25, 659.25, 783.99, 1046.50], 0.02, 0.52)
	sfx_streams["ambient_drone"] = _synth_drone(4.0)
	sfx_streams["cutin"] = _synth_cutin()
	sfx_streams["relic_tap"] = _synth_chord(0.20, [659.25, 987.77], 0.03, 0.42)
	# 5.19: feedbacks que faltavam (compra/descarte/cancelar/cura/hover).
	sfx_streams["card_draw"] = _synth_tone(0.09, 480.0, 720.0, 0.22, 0.32)
	sfx_streams["card_discard"] = _synth_tone(0.10, 620.0, 300.0, 0.25, 0.30)
	sfx_streams["cancel"] = _synth_tone(0.08, 340.0, 240.0, 0.06, 0.30)
	sfx_streams["heal"] = _synth_chord(0.30, [523.25, 659.25, 783.99], 0.02, 0.38)
	sfx_streams["hover"] = _synth_tone(0.04, 700.0, 760.0, 0.03, 0.16)
	# 5.21B: ambientes de Véspera (loops sintetizados, sem áudio externo).
	for kind in ["city", "sea", "wind", "rain", "forge", "tavern"]:
		sfx_streams["amb_" + kind] = _synth_ambience(kind)


# Sweep ascendente com cauda harmonica: assinatura do cut-in de ego.
func _synth_cutin() -> AudioStreamWAV:
	var duration := 0.62
	var samples := int(duration * MIX_RATE)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var phase := 0.0
	for i in range(samples):
		var t := float(i) / float(maxi(1, samples - 1))
		var env := clampf(t / 0.06, 0.0, 1.0) * pow(1.0 - t, 1.4)
		var freq := lerpf(120.0, 520.0, t * t)
		phase += TAU * freq / float(MIX_RATE)
		var wave := sin(phase) * 0.72 + sin(phase * 2.0) * 0.18 + _sfx_rng.randf_range(-1.0, 1.0) * 0.22
		if t > 0.45:
			var ct := (t - 0.45) / 0.55
			var st := float(i) / float(MIX_RATE)
			var chord := (sin(TAU * 329.63 * st) + sin(TAU * 493.88 * st) + sin(TAU * 659.25 * st)) / 3.0
			wave = wave * (1.0 - ct * 0.55) + chord * ct * 0.55
		var val := clampi(int(wave * env * 0.62 * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, val)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _synth_tone(duration: float, f_start: float, f_end: float, noise_mix: float, amp: float) -> AudioStreamWAV:
	var samples := int(duration * MIX_RATE)
	var data := PackedByteArray()
	data.resize(samples * 2)
	var phase := 0.0
	for i in range(samples):
		var t := float(i) / float(maxi(1, samples - 1))
		var env := (1.0 - t) * (1.0 - t)
		if t < 0.08:
			env *= (t / 0.08)
		var freq := lerpf(f_start, f_end, t)
		phase += TAU * freq / float(MIX_RATE)
		var wave := sin(phase) * (1.0 - noise_mix) + _sfx_rng.randf_range(-1.0, 1.0) * noise_mix
		var val := clampi(int(wave * env * amp * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, val)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _synth_chord(duration: float, freqs: Array, noise_mix: float, amp: float) -> AudioStreamWAV:
	var samples := int(duration * MIX_RATE)
	var data := PackedByteArray()
	data.resize(samples * 2)
	for i in range(samples):
		var t := float(i) / float(MIX_RATE)
		var norm := float(i) / float(maxi(1, samples - 1))
		var env := pow(1.0 - norm, 1.6)
		if norm < 0.05:
			env *= (norm / 0.05)
		var sum := 0.0
		for f in freqs:
			sum += sin(TAU * float(f) * t)
		sum /= float(maxi(1, freqs.size()))
		var wave := sum * (1.0 - noise_mix) + _sfx_rng.randf_range(-1.0, 1.0) * noise_mix
		var val := clampi(int(wave * env * amp * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, val)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	return wav


func _synth_drone(duration: float) -> AudioStreamWAV:
	var samples := int(duration * MIX_RATE)
	var data := PackedByteArray()
	data.resize(samples * 2)
	# Frequencias que fecham ciclo inteiro em 4.0s para loop suave (55 Hz, 82.5 Hz, 110.5 Hz)
	for i in range(samples):
		var t := float(i) / float(MIX_RATE)
		var lfo := 0.72 + 0.28 * sin(TAU * 0.25 * t)
		var w := 0.50 * sin(TAU * 55.0 * t) + 0.30 * sin(TAU * 82.5 * t) + 0.20 * sin(TAU * 110.0 * t)
		var val := clampi(int(w * lfo * 0.28 * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, val)
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = samples
	wav.data = data
	return wav


# --- 5.21B: áudio ambiental da cidade -------------------------------------
# Um único player dedicado com crossfade: nunca empilha ambientes.
# Respeita mute/volume do jogador; não mexe no volume do computador.
const CITY_AMBIENCE_DB := {
	"city": -24.0, "sea": -22.0, "wind": -25.0,
	"rain": -26.0, "forge": -23.0, "tavern": -24.0,
}

func play_city_ambience(kind: String) -> void:
	if _shutting_down or city_player == null:
		return
	if DisplayServer.get_name().contains("headless"):
		city_ambience_kind = kind
		return
	var key := "amb_" + kind
	if not sfx_streams.has(key):
		return
	if city_ambience_kind == kind and city_player.playing:
		return
	city_ambience_kind = kind
	if _city_fade != null:
		_city_fade.kill()
	var target_db := float(CITY_AMBIENCE_DB.get(kind, -24.0))
	if city_player.playing and city_player.stream != sfx_streams[key]:
		_city_fade = create_tween()
		_city_fade.tween_property(city_player, "volume_db", -60.0, 0.45)
		_city_fade.tween_callback(func() -> void:
			city_player.stream = sfx_streams[key]
			city_player.play())
		_city_fade.tween_property(city_player, "volume_db", target_db, 0.8)
	else:
		city_player.stream = sfx_streams[key]
		city_player.volume_db = -60.0
		city_player.play()
		_city_fade = create_tween()
		_city_fade.tween_property(city_player, "volume_db", target_db, 0.8)


func stop_city_ambience() -> void:
	city_ambience_kind = ""
	if city_player == null or not is_instance_valid(city_player):
		return
	if _city_fade != null:
		_city_fade.kill()
	if not city_player.playing:
		return
	_city_fade = create_tween()
	_city_fade.tween_property(city_player, "volume_db", -60.0, 0.5)
	_city_fade.tween_callback(func() -> void:
		if is_instance_valid(city_player):
			city_player.stop())


# Loop de ruído filtrado por média móvel; o caráter muda por ambiente:
# mar = swell lento grave, vento = sopro médio, chuva = chiado agudo,
# forja = ronco grave pulsante, taverna = murmúrio quente, cidade = mistura.
func _synth_ambience(kind: String) -> AudioStreamWAV:
	var duration := 4.0
	var frames := int(MIX_RATE * duration)
	var data := PackedByteArray()
	data.resize(frames * 2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 521000 + kind.hash() % 10000
	var smooth := 0.0
	var smooth2 := 0.0
	var alpha := 0.02
	var amp := 0.5
	match kind:
		"sea":
			alpha = 0.012; amp = 0.85
		"wind":
			alpha = 0.030; amp = 0.55
		"rain":
			alpha = 0.35; amp = 0.30
		"forge":
			alpha = 0.008; amp = 0.95
		"tavern":
			alpha = 0.05; amp = 0.45
		_:
			alpha = 0.02; amp = 0.55
	for i in range(frames):
		var t := float(i) / MIX_RATE
		var white := rng.randf_range(-1.0, 1.0)
		smooth += alpha * (white - smooth)
		smooth2 += alpha * 0.4 * (smooth - smooth2)
		var env := 1.0
		match kind:
			"sea":
				env = 0.65 + 0.35 * sin(TAU * t / duration)
			"wind":
				env = 0.55 + 0.45 * sin(TAU * t / duration + 1.3)
			"forge":
				env = 0.75 + 0.25 * sin(TAU * 2.0 * t / duration)
			"tavern":
				env = 0.8 + 0.2 * sin(TAU * 3.0 * t / duration + 0.7)
		var sample := smooth2 * 3.2 * amp * env
		if kind == "rain":
			sample = (white * 0.25 + smooth * 0.9) * amp
		# Crossfade nas pontas para o loop não clicar.
		var edge := mini(i, frames - 1 - i)
		if edge < 2205:
			sample *= float(edge) / 2205.0
		var v := clampi(int(clampf(sample, -1.0, 1.0) * 32767.0), -32768, 32767)
		data.encode_s16(i * 2, v)
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = MIX_RATE
	stream.stereo = false
	stream.data = data
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_begin = 0
	stream.loop_end = frames
	return stream
