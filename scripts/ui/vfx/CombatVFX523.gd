class_name CombatVFX523
extends RefCounted
## Fundacao VFX 5.23: efeitos de combate reutilizaveis com identidade por
## protagonista (forma, ritmo, trajetoria e textura proprios — nunca o mesmo
## efeito so mudando de cor). Somente apresentacao: nao altera calculos,
## resultados, RNG de regras nem estado do jogo.
##
## Uso: BattleView mantem um Array de efeitos; chama spawn_* no instante do
## contato, update(dt) no _process e draw(canvas, fx) dentro do _draw_fx.

const IDENTITIES := {
	"kaelen": {"main": Color(1.0, 0.62, 0.28), "core": Color(1.0, 0.92, 0.75), "dark": Color(0.45, 0.16, 0.05)},
	"sera": {"main": Color(0.72, 0.38, 1.0), "core": Color(1.0, 0.45, 0.62), "dark": Color(0.30, 0.08, 0.45)},
	"rinne": {"main": Color(1.0, 0.78, 0.38), "core": Color(1.0, 0.96, 0.82), "dark": Color(0.55, 0.34, 0.08)},
	"vex": {"main": Color(0.45, 0.85, 0.95), "core": Color(0.92, 0.99, 1.0), "dark": Color(0.05, 0.10, 0.22)},
	"neutral": {"main": Color(0.85, 0.82, 0.75), "core": Color(1.0, 1.0, 1.0), "dark": Color(0.25, 0.24, 0.22)},
}

static func _pal(owner: String) -> Dictionary:
	return IDENTITIES.get(owner, IDENTITIES["neutral"])

static func _rng(seed_v: int) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = seed_v
	return r

## Impacto de ataque no instante do contato. intensity ~0.55..1.8.
static func spawn_impact(fx: Array, owner: String, pos: Vector2, intensity: float, weak: bool, scale_q: float = 1.0) -> void:
	var who := owner if IDENTITIES.has(owner) else "neutral"
	var dur := 0.62
	match who:
		"kaelen": dur = 0.72
		"sera": dur = 0.95
		"rinne": dur = 0.80
		"vex": dur = 0.48
	fx.append({
		"kind": "impact", "owner": who, "pos": pos, "t": 0.0, "dur": dur,
		"intensity": clampf(intensity, 0.4, 2.0), "weak": weak,
		"seed": int(pos.x * 7.0 + pos.y * 13.0) + fx.size() * 101,
		"scale_q": clampf(scale_q, 0.25, 1.0),
	})
	if fx.size() > 40:
		fx.pop_front()

## Barreira de defesa erguida sobre um aliado.
static func spawn_shield(fx: Array, owner: String, pos: Vector2, scale_q: float = 1.0) -> void:
	fx.append({"kind": "shield", "owner": owner if IDENTITIES.has(owner) else "neutral",
		"pos": pos, "t": 0.0, "dur": 0.9, "intensity": 1.0, "weak": false,
		"seed": int(pos.x * 3.0 + pos.y), "scale_q": clampf(scale_q, 0.25, 1.0)})

## Impacto absorvido pelo escudo (rachadura breve).
static func spawn_shield_hit(fx: Array, pos: Vector2, scale_q: float = 1.0) -> void:
	fx.append({"kind": "shield_hit", "owner": "rinne", "pos": pos, "t": 0.0,
		"dur": 0.55, "intensity": 1.0, "weak": false,
		"seed": int(pos.x + pos.y * 5.0), "scale_q": clampf(scale_q, 0.25, 1.0)})

## Cura/suporte: energia ascendente + transferencia opcional entre aliados.
static func spawn_heal(fx: Array, owner: String, pos: Vector2, from_pos: Vector2 = Vector2.INF, scale_q: float = 1.0) -> void:
	fx.append({"kind": "heal", "owner": owner if IDENTITIES.has(owner) else "rinne",
		"pos": pos, "from": from_pos, "t": 0.0, "dur": 1.05, "intensity": 1.0,
		"weak": false, "seed": int(pos.x * 11.0), "scale_q": clampf(scale_q, 0.25, 1.0)})

## Estado negativo aplicado (corrosao, estresse, vulneravel, quebra...).
static func spawn_status(fx: Array, status: String, pos: Vector2, scale_q: float = 1.0) -> void:
	fx.append({"kind": "status", "owner": status, "pos": pos, "t": 0.0,
		"dur": 0.85, "intensity": 1.0, "weak": false,
		"seed": int(pos.x * 17.0 + pos.y), "scale_q": clampf(scale_q, 0.25, 1.0)})

static func update(fx: Array, dt: float) -> void:
	for i in range(fx.size() - 1, -1, -1):
		var delay := float(fx[i].get("delay", 0.0))
		if delay > 0.0:
			fx[i]["delay"] = maxf(0.0, delay - dt)
			continue
		fx[i]["t"] = float(fx[i]["t"]) + dt
		if float(fx[i]["t"]) >= float(fx[i]["dur"]):
			fx.remove_at(i)

static func _ease_out(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)

static func draw(canvas: CanvasItem, fx: Array) -> void:
	for e in fx:
		if float(e.get("delay", 0.0)) > 0.0:
			continue
		var t := clampf(float(e["t"]) / float(e["dur"]), 0.0, 1.0)
		match String(e["kind"]):
			"impact": _draw_impact(canvas, e, t)
			"shield": _draw_shield(canvas, e, t, false)
			"shield_hit": _draw_shield(canvas, e, t, true)
			"heal": _draw_heal(canvas, e, t)
			"status": _draw_status(canvas, e, t)
			"charge": _draw_charge(canvas, e, t)
			"projectile": _draw_projectile(canvas, e, t)

static func _fade(t: float) -> float:
	return sin(clampf(t, 0.0, 1.0) * PI)

static func _draw_impact(canvas: CanvasItem, e: Dictionary, t: float) -> void:
	var pos: Vector2 = e["pos"]
	var inten := float(e["intensity"])
	var pal := _pal(String(e["owner"]))
	var main: Color = pal["main"]
	var core: Color = pal["core"]
	var dark: Color = pal["dark"]
	var fade := _fade(t)
	var rng := _rng(int(e["seed"]))
	# Nucleo de contato: clarão curto e contido (sem flash de tela).
	var core_r := (10.0 + 14.0 * inten) * (1.0 - t * 0.55)
	canvas.draw_circle(pos, core_r, Color(core, 0.55 * fade))
	canvas.draw_circle(pos, core_r * 0.45, Color(1, 1, 1, 0.8 * fade))
	match String(e["owner"]):
		"kaelen":
			# Arco pesado descendente + onda de choque eliptica + brasas com gravidade.
			var sweep := _ease_out(minf(t * 1.7, 1.0))
			var a0 := lerpf(-2.35, -0.55, sweep)
			var rad := 95.0 * inten
			var pts := PackedVector2Array()
			for s in range(15):
				var a := a0 - float(s) / 14.0 * 1.15
				pts.append(pos + Vector2(cos(a), sin(a)) * rad * (1.0 - float(s) / 14.0 * 0.18))
			canvas.draw_polyline(pts, Color(main, 0.85 * fade), 9.0 * inten, true)
			canvas.draw_polyline(pts, Color(core, 0.9 * fade), 3.0, true)
			var ring_r := 26.0 + _ease_out(t) * 120.0 * inten
			canvas.draw_arc(pos + Vector2(0, 34), ring_r, 0.15 * PI, 0.85 * PI, 36,
				Color(main, 0.5 * (1.0 - t)), 4.0, true)
			var n := int(16.0 * float(e["scale_q"]))
			for i in range(n):
				var ang := rng.randf_range(-2.7, -0.45)
				var spd := rng.randf_range(90.0, 300.0) * inten
				var age := float(e["t"])
				var p := pos + Vector2(cos(ang), sin(ang)) * spd * age + Vector2(0, 330.0 * age * age)
				canvas.draw_circle(p, rng.randf_range(1.6, 3.4), Color(main, 0.9 * fade))
		"sera":
			# Fios violeta-carmesim convergindo + veu translucido + fagulhas flutuantes lentas.
			for k in range(6):
				var ang := TAU * float(k) / 6.0 + 0.4
				var start := pos + Vector2(cos(ang), sin(ang)) * 130.0 * inten
				var ctrl := (start + pos) * 0.5 + Vector2(-sin(ang), cos(ang)) * 46.0
				var pts := PackedVector2Array()
				var head := _ease_out(minf(t * 1.9, 1.0))
				for s in range(13):
					var u := head * float(s) / 12.0
					var q := start.lerp(ctrl, u).lerp(ctrl.lerp(pos, u), u)
					pts.append(q)
				var col := main if k % 2 == 0 else core
				canvas.draw_polyline(pts, Color(col, 0.75 * fade), 2.6, true)
			var veil := PackedVector2Array()
			for s in range(25):
				var a := TAU * float(s) / 24.0
				veil.append(pos + Vector2(cos(a) * 78.0, sin(a) * 104.0) * inten * (0.7 + 0.3 * _ease_out(t)))
			canvas.draw_colored_polygon(veil, Color(dark, 0.20 * fade))
			canvas.draw_polyline(veil, Color(main, 0.45 * fade), 1.8, true)
			var n := int(12.0 * float(e["scale_q"]))
			for i in range(n):
				var bx := rng.randf_range(-70.0, 70.0)
				var rise := fmod(rng.randf() + t * 0.55, 1.0)
				var p := pos + Vector2(bx + sin(rise * 9.0 + float(i)) * 9.0, 60.0 - rise * 150.0)
				canvas.draw_circle(p, 2.2, Color(core, 0.7 * fade * (1.0 - rise)))
		"rinne":
			# Fragmentos ambar ascendentes + arco protetor + cinzas brilhantes subindo.
			var arc_r := 62.0 * inten * (0.75 + 0.25 * _ease_out(t))
			canvas.draw_arc(pos, arc_r, PI * 0.95, PI * 2.05, 40, Color(main, 0.8 * fade), 5.0, true)
			canvas.draw_arc(pos, arc_r * 0.8, PI * 1.05, PI * 1.95, 36, Color(core, 0.7 * fade), 2.5, true)
			var n := int(14.0 * float(e["scale_q"]))
			for i in range(n):
				var ang := rng.randf_range(-2.5, -0.65)
				var dist := _ease_out(t) * rng.randf_range(55.0, 125.0) * inten
				var p := pos + Vector2(cos(ang), sin(ang)) * dist + Vector2(0, -26.0 * t)
				var sz := rng.randf_range(3.0, 6.5) * (1.0 - t * 0.5)
				canvas.draw_colored_polygon(PackedVector2Array([
					p + Vector2(0, -sz), p + Vector2(sz * 0.6, 0), p + Vector2(0, sz), p + Vector2(-sz * 0.6, 0)]),
					Color(main, 0.9 * fade))
		"vex":
			# Tres cortes sombrios rapidos em sequencia + fragmentos escuros.
			for k in range(3):
				var local := clampf(t * 2.4 - float(k) * 0.55, 0.0, 1.0)
				if local <= 0.0:
					continue
				var off := Vector2(float(k - 1) * 34.0, float(k - 1) * -20.0)
				var ang := -0.72 + float(k) * 0.5
				var dir := Vector2(cos(ang), sin(ang))
				var len := 120.0 * inten * _ease_out(local)
				var a := pos + off - dir * len * 0.5
				var b := pos + off + dir * len * 0.5
				var lf := sin(local * PI)
				canvas.draw_line(a, b, Color(dark, 0.85 * lf), 11.0, true)
				canvas.draw_line(a, b, Color(main, 0.9 * lf), 3.4, true)
				canvas.draw_line(a, b, Color(core, 0.95 * lf), 1.4, true)
			var n := int(10.0 * float(e["scale_q"]))
			for i in range(n):
				var ang := rng.randf_range(0.0, TAU)
				var p := pos + Vector2(cos(ang), sin(ang)) * _ease_out(t) * rng.randf_range(40.0, 105.0)
				canvas.draw_circle(p, rng.randf_range(1.8, 3.6), Color(dark, 0.9 * fade))
		_:
			var n := int(12.0 * float(e["scale_q"]))
			for i in range(n):
				var ang := rng.randf_range(0.0, TAU)
				var p := pos + Vector2(cos(ang), sin(ang)) * _ease_out(t) * rng.randf_range(45.0, 110.0) * inten
				canvas.draw_line(pos, p, Color(main, 0.65 * fade), 2.4, true)
	if bool(e["weak"]):
		# Quebra de postura: anel duplo expandindo, leitura imediata.
		var rr := 30.0 + _ease_out(t) * 95.0
		canvas.draw_arc(pos, rr, 0, TAU, 44, Color(1.0, 0.85, 0.4, 0.75 * (1.0 - t)), 4.5, true)
		canvas.draw_arc(pos, rr * 0.72, 0, TAU, 40, Color(1, 1, 1, 0.6 * (1.0 - t)), 2.0, true)

static func _draw_shield(canvas: CanvasItem, e: Dictionary, t: float, hit: bool) -> void:
	var pos: Vector2 = e["pos"]
	var pal := _pal(String(e["owner"]))
	var main: Color = pal["main"]
	var core: Color = pal["core"]
	var fade := _fade(t)
	var grow := _ease_out(minf(t * 2.2, 1.0))
	var rx := 74.0 * grow
	var ry := 102.0 * grow
	# Barreira translucida em facetas (arco frontal segmentado).
	var pts := PackedVector2Array()
	for s in range(17):
		var a := lerpf(-1.25, 1.25, float(s) / 16.0)
		pts.append(pos + Vector2(sin(a) * rx, -cos(a) * ry) + Vector2(26, 0))
	canvas.draw_polyline(pts, Color(main, 0.85 * fade), 4.0, true)
	canvas.draw_polyline(pts, Color(core, 0.65 * fade), 1.6, true)
	for k in range(1, 4):
		var a := lerpf(-1.25, 1.25, float(k) / 4.0)
		var edge := pos + Vector2(sin(a) * rx, -cos(a) * ry) + Vector2(26, 0)
		canvas.draw_line(pos + Vector2(26, 0), edge, Color(main, 0.28 * fade), 1.5, true)
	if hit:
		# Rachaduras a partir do ponto de impacto.
		var rng := _rng(int(e["seed"]))
		for k in range(7):
			var ang := rng.randf_range(-1.5, 1.5)
			var len := _ease_out(t) * rng.randf_range(28.0, 68.0)
			var mid := pos + Vector2(52, 0) + Vector2(cos(ang), sin(ang)) * len * 0.55
			var end := pos + Vector2(52, 0) + Vector2(cos(ang + rng.randf_range(-0.5, 0.5)), sin(ang)) * len
			canvas.draw_polyline(PackedVector2Array([pos + Vector2(52, 0), mid, end]),
				Color(1, 1, 1, 0.85 * fade), 1.8, true)

static func _draw_heal(canvas: CanvasItem, e: Dictionary, t: float) -> void:
	var pos: Vector2 = e["pos"]
	var pal := _pal(String(e["owner"]))
	var main: Color = pal["main"]
	var core: Color = pal["core"]
	var fade := _fade(t)
	var rng := _rng(int(e["seed"]))
	# Pulso restaurador + motes ascendentes suaves.
	var rr := 24.0 + _ease_out(t) * 66.0
	canvas.draw_arc(pos + Vector2(0, 30), rr, 0.1 * PI, 0.9 * PI, 36, Color(main, 0.55 * (1.0 - t)), 3.5, true)
	var n := int(18.0 * float(e["scale_q"]))
	for i in range(n):
		var bx := rng.randf_range(-52.0, 52.0)
		var rise := fmod(rng.randf() + t * 0.8, 1.0)
		var p := pos + Vector2(bx + sin(rise * 7.0 + float(i) * 1.7) * 7.0, 56.0 - rise * 165.0)
		canvas.draw_circle(p, rng.randf_range(1.8, 3.6), Color(core, 0.8 * fade * (1.0 - rise)))
	# Transferencia entre aliados: fluxo curvo de particulas.
	var from_pos: Vector2 = e.get("from", Vector2.INF)
	if from_pos != Vector2.INF:
		var ctrl := (from_pos + pos) * 0.5 + Vector2(0, -95)
		for k in range(9):
			var u := fmod(float(k) / 9.0 + t * 1.15, 1.0)
			var p := from_pos.lerp(ctrl, u).lerp(ctrl.lerp(pos, u), u)
			canvas.draw_circle(p, 3.0, Color(main, 0.85 * fade * sin(u * PI)))

static func _draw_status(canvas: CanvasItem, e: Dictionary, t: float) -> void:
	var pos: Vector2 = e["pos"]
	var fade := _fade(t)
	var rng := _rng(int(e["seed"]))
	match String(e["owner"]):
		"corrosion":
			for i in range(10):
				var bx := rng.randf_range(-44.0, 44.0)
				var fall := fmod(rng.randf() + t * 1.3, 1.0)
				var p := pos + Vector2(bx, -58.0 + fall * 118.0)
				canvas.draw_line(p, p + Vector2(0, 13), Color(0.45, 0.95, 0.4, 0.75 * fade), 2.6, true)
				canvas.draw_circle(p + Vector2(0, 15), 2.4, Color(0.6, 1.0, 0.5, 0.8 * fade))
		"stress":
			var rr := 46.0 + sin(t * PI * 3.0) * 7.0
			canvas.draw_arc(pos, rr, 0, TAU, 40, Color(0.72, 0.38, 1.0, 0.55 * fade), 3.5, true)
			for i in range(8):
				var a := TAU * float(i) / 8.0 + t * 2.2
				canvas.draw_circle(pos + Vector2(cos(a), sin(a)) * rr, 2.6, Color(1.0, 0.45, 0.62, 0.8 * fade))
		"vulnerable":
			for k in range(5):
				var ang := -2.4 + float(k) * 0.55
				var a := pos + Vector2(cos(ang), sin(ang)) * 58.0
				var b := pos + Vector2(cos(ang), sin(ang)) * (58.0 - _ease_out(t) * 30.0)
				canvas.draw_line(a, b, Color(1.0, 0.55, 0.3, 0.85 * fade), 3.2, true)
		"break":
			for i in range(14):
				var ang := rng.randf_range(0.0, TAU)
				var p := pos + Vector2(cos(ang), sin(ang)) * _ease_out(t) * rng.randf_range(50.0, 120.0)
				canvas.draw_colored_polygon(PackedVector2Array([
					p + Vector2(0, -5), p + Vector2(4, 4), p + Vector2(-4, 4)]),
					Color(0.65, 0.9, 1.0, 0.9 * fade))
		_:
			var rr := 34.0 + _ease_out(t) * 44.0
			canvas.draw_arc(pos, rr, 0, TAU, 36, Color(0.8, 0.8, 0.85, 0.6 * fade), 3.0, true)

## Antecipacao/preparacao de energia no heroi durante o showcase da carta.
## Pico no fim de `dur` (liberacao), dissipacao curta em seguida.
static func spawn_charge(fx: Array, owner: String, pos: Vector2, dur: float, scale_q: float = 1.0) -> void:
	fx.append({"kind": "charge", "owner": owner if IDENTITIES.has(owner) else "neutral",
		"pos": pos, "t": 0.0, "dur": clampf(dur, 0.15, 1.2), "delay": 0.0,
		"intensity": 1.0, "weak": false,
		"seed": int(pos.x * 19.0 + pos.y * 7.0) + fx.size() * 57,
		"scale_q": clampf(scale_q, 0.25, 1.0)})

## Projetil com cauda do heroi ao alvo; comeca apos `delay` (fim do showcase)
## e chega exatamente no contato (dur = duracao do voo da carta).
static func spawn_projectile(fx: Array, owner: String, from_pos: Vector2, to_pos: Vector2,
		delay: float, dur: float, scale_q: float = 1.0) -> void:
	fx.append({"kind": "projectile", "owner": owner if IDENTITIES.has(owner) else "neutral",
		"pos": to_pos, "from": from_pos, "t": 0.0, "dur": clampf(dur, 0.08, 0.8),
		"delay": maxf(0.0, delay), "intensity": 1.0, "weak": false,
		"seed": int(from_pos.x * 3.0 + to_pos.y * 11.0) + fx.size() * 31,
		"scale_q": clampf(scale_q, 0.25, 1.0)})
	if fx.size() > 48:
		fx.pop_front()

static func _proj_pos(e: Dictionary, u: float) -> Vector2:
	var from_pos: Vector2 = e["from"]
	var to_pos: Vector2 = e["pos"]
	var ctrl: Vector2
	match String(e["owner"]):
		"kaelen": # arco pesado com queda: controle alto, aceleracao tardia
			ctrl = (from_pos + to_pos) * 0.5 + Vector2(0, -120)
			u = u * u * (3.0 - 2.0 * u) * 0.35 + u * u * 0.65
		"sera": # serpenteio violeta: curva em S
			ctrl = (from_pos + to_pos) * 0.5 + Vector2(0, -70) + Vector2(sin(u * PI * 2.0) * 34.0, 0)
		"vex": # dardo direto e rapido
			ctrl = (from_pos + to_pos) * 0.5 + Vector2(0, -26)
			u = 1.0 - pow(1.0 - u, 2.2)
		_: # rinne: fragmento ambar em arco suave ascendente
			ctrl = (from_pos + to_pos) * 0.5 + Vector2(0, -88)
	return from_pos.lerp(ctrl, u).lerp(ctrl.lerp(to_pos, u), u)

static func _draw_charge(canvas: CanvasItem, e: Dictionary, t: float) -> void:
	var pos: Vector2 = e["pos"]
	var pal := _pal(String(e["owner"]))
	var main: Color = pal["main"]
	var core: Color = pal["core"]
	var dark: Color = pal["dark"]
	# Cresce ate a liberacao (~78% da duracao) e dissipa.
	var build := clampf(t / 0.78, 0.0, 1.0)
	var fade := build * (1.0 - clampf((t - 0.78) / 0.22, 0.0, 1.0))
	var rng := _rng(int(e["seed"]))
	var n := int(14.0 * float(e["scale_q"]))
	match String(e["owner"]):
		"kaelen":
			# Brasas convergindo + anel contraindo: peso se acumulando.
			var rr := lerpf(86.0, 30.0, _ease_out(build))
			canvas.draw_arc(pos, rr, 0, TAU, 40, Color(main, 0.55 * fade), 3.5, true)
			for i in range(n):
				var ang := rng.randf_range(0.0, TAU)
				var dist := lerpf(rng.randf_range(70.0, 120.0), 16.0, _ease_out(build))
				var p := pos + Vector2(cos(ang), sin(ang)) * dist + Vector2(0, 14.0 * build)
				canvas.draw_circle(p, rng.randf_range(1.8, 3.6), Color(main, 0.9 * fade))
			canvas.draw_circle(pos, 7.0 + 9.0 * build, Color(core, 0.65 * fade))
		"sera":
			# Fios espiralando para dentro + veu que respira.
			for k in range(5):
				var base_ang := TAU * float(k) / 5.0
				var pts := PackedVector2Array()
				for s in range(11):
					var u := float(s) / 10.0
					var ang := base_ang + u * 2.4 * build + t * 1.6
					var dist := lerpf(105.0, 20.0, u * build)
					pts.append(pos + Vector2(cos(ang), sin(ang) * 1.25) * dist)
				canvas.draw_polyline(pts, Color(main if k % 2 == 0 else core, 0.7 * fade), 2.4, true)
			canvas.draw_circle(pos, 10.0 + 8.0 * build, Color(dark, 0.5 * fade))
			canvas.draw_circle(pos, 5.0 + 5.0 * build, Color(core, 0.8 * fade))
		"rinne":
			# Motes subindo em espiral + arco protetor se formando.
			var arc_r := lerpf(38.0, 64.0, _ease_out(build))
			canvas.draw_arc(pos, arc_r, PI * 0.95, PI * 2.05, 40, Color(main, 0.75 * fade), 4.0, true)
			for i in range(n):
				var ang := rng.randf_range(0.0, TAU) + t * 2.6
				var rise := fmod(rng.randf() + t * 0.9, 1.0)
				var p := pos + Vector2(cos(ang) * lerpf(52.0, 18.0, rise), 48.0 - rise * 118.0)
				canvas.draw_circle(p, rng.randf_range(1.8, 3.4), Color(core, 0.85 * fade * (1.0 - rise * 0.6)))
		"vex":
			# Riscos sombrios curtos piscando ao redor: velocidade contida.
			for i in range(n):
				var ang := rng.randf_range(0.0, TAU)
				var dist := rng.randf_range(34.0, 78.0)
				var c := pos + Vector2(cos(ang), sin(ang)) * dist
				var dir := Vector2(cos(ang + PI * 0.5), sin(ang + PI * 0.5))
				var len := lerpf(8.0, 30.0, build)
				canvas.draw_line(c - dir * len * 0.5, c + dir * len * 0.5,
					Color(dark, 0.85 * fade), 5.0, true)
				canvas.draw_line(c - dir * len * 0.5, c + dir * len * 0.5,
					Color(main, 0.9 * fade), 1.8, true)
			canvas.draw_circle(pos, 4.0 + 5.0 * build, Color(core, 0.85 * fade))
		_:
			var rr := lerpf(70.0, 28.0, _ease_out(build))
			canvas.draw_arc(pos, rr, 0, TAU, 36, Color(main, 0.55 * fade), 3.0, true)
			canvas.draw_circle(pos, 6.0 + 7.0 * build, Color(core, 0.7 * fade))

static func _draw_projectile(canvas: CanvasItem, e: Dictionary, t: float) -> void:
	var pal := _pal(String(e["owner"]))
	var main: Color = pal["main"]
	var core: Color = pal["core"]
	var dark: Color = pal["dark"]
	# Cauda: amostras analiticas das posicoes passadas (sem estado extra).
	var tail := 9 if String(e["owner"]) != "vex" else 6
	var pts := PackedVector2Array()
	for s in range(tail + 1):
		var u := clampf(t - float(tail - s) * 0.028, 0.0, 1.0)
		pts.append(_proj_pos(e, u))
	var head := pts[pts.size() - 1]
	var dir := (head - pts[pts.size() - 2]).normalized() if pts.size() > 1 else Vector2.RIGHT
	match String(e["owner"]):
		"kaelen":
			canvas.draw_polyline(pts, Color(dark, 0.75), 11.0, true)
			canvas.draw_polyline(pts, Color(main, 0.9), 6.0, true)
			canvas.draw_circle(head, 10.0, Color(main, 0.95))
			canvas.draw_circle(head, 5.5, Color(core, 1.0))
			var rng := _rng(int(e["seed"]) + int(t * 40.0))
			for i in range(int(5.0 * float(e["scale_q"]))):
				var p := head - dir * rng.randf_range(6.0, 34.0) + Vector2(rng.randf_range(-9, 9), rng.randf_range(-4, 14))
				canvas.draw_circle(p, rng.randf_range(1.4, 2.8), Color(main, 0.85))
		"sera":
			canvas.draw_polyline(pts, Color(dark, 0.55), 9.0, true)
			canvas.draw_polyline(pts, Color(main, 0.85), 4.0, true)
			canvas.draw_circle(head, 8.0, Color(main, 0.9))
			canvas.draw_circle(head, 4.0, Color(core, 1.0))
			for k in range(3):
				var side := Vector2(-dir.y, dir.x) * sin(t * 22.0 + float(k) * 2.1) * 13.0
				canvas.draw_circle(head - dir * (12.0 + float(k) * 11.0) + side, 2.6, Color(core, 0.8))
		"vex":
			# Dardo sombrio com pos-imagens: tres laminas defasadas.
			for k in range(3):
				var u := clampf(t - float(k) * 0.09, 0.0, 1.0)
				var p := _proj_pos(e, u)
				var a := 0.95 - float(k) * 0.3
				canvas.draw_line(p - dir * 30.0, p + dir * 14.0, Color(dark, a), 8.0 - float(k) * 2.0, true)
				canvas.draw_line(p - dir * 30.0, p + dir * 14.0, Color(main, a), 2.6, true)
			canvas.draw_circle(head + dir * 12.0, 3.2, Color(core, 1.0))
		_:
			canvas.draw_polyline(pts, Color(main, 0.55), 7.0, true)
			canvas.draw_polyline(pts, Color(core, 0.9), 3.0, true)
			var sz := 9.0
			canvas.draw_colored_polygon(PackedVector2Array([
				head + dir * sz, head + Vector2(-dir.y, dir.x) * sz * 0.45,
				head - dir * sz * 0.7, head - Vector2(-dir.y, dir.x) * sz * 0.45]),
				Color(main, 0.95))
			canvas.draw_circle(head, 3.4, Color(core, 1.0))
