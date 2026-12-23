extends RefCounted
## Uma única trilha para os braços, o tronco, os apoios e a capa.
## A amostra 19 (0,38 s) coincide com o relógio de contato do combate.
const Bake = preload("res://scripts/d1/RinneProjection.gd")
const GUARD := "rinne_beacon_guard"
const BASH := "rinne_contain_strike"
const COUNTER := "rinne_scarlet_counter"
const KEYS := {GUARD: 0, BASH: 1, COUNTER: 2}
const PLANT := {GUARD: 0.27, BASH: 0.34, COUNTER: 0.32}

static func phase(id: String, t: float) -> String:
	match id:
		GUARD:
			return "guard_raise" if t < 0.28 else ("guard_hold" if t < 0.65 else "guard_recover")
		BASH:
			return "bash_load" if t < 0.25 else ("bash_drive" if t < 0.44 else "bash_recover")
		_:
			return "counter_parry" if t < 0.24 else ("counter_cut" if t < 0.50 else "counter_recover")

static func pose(id: String, t: float) -> Dictionary:
	var track: Array = Bake.CLIPS[KEYS[id]]
	var frame := clampf(t * 50.0, 0.0, float(track.size() - 1))
	var i := mini(floori(frame), track.size() - 2)
	var a: Array = track[i]
	var b: Array = track[i+1]
	var f := frame - i
	var values := PackedFloat32Array()
	values.resize(a.size())
	for j in a.size():
		values[j] = lerpf(a[j],b[j],f)
	var cloth := PackedVector2Array()
	for k in range(13, values.size(), 2):
		cloth.append(Vector2(values[k],values[k+1]))
	return {
		"body": Vector3(values[0],values[1],values[2]),
		"shield": Vector3(values[3],values[4],values[5]),
		"sword": Vector3(values[6],values[7],values[8]),
		"step": Vector2(values[9],values[10]),
		"turn": Vector2(values[11],values[12]),
		"cloth": cloth,
		"plant": PLANT[id],
		"phase": phase(id,t)
	}
