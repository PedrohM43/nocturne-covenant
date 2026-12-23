# GDScript | scripts/ui/CardPhysics.gd | Fase 5.12
# Mola amortecida para posicao/rotacao/escala das cartas: peso, inercia e
# acomodacao natural, independente do FPS (integracao semi-implicita com
# substeps limitados). Sem elasticidade exagerada: amortecimento proximo do
# critico, com leve overshoot apenas no assentamento.
class_name CardPhysics
extends RefCounted

# Integra um passo de mola 2D. state = {pos, vel}; devolve novo estado.
# stiffness ~ rigidez (1/s^2), damping = razao de amortecimento (1 = critico).
static func spring_step(pos: Vector2, vel: Vector2, target: Vector2,
		dt: float, stiffness: float, damping_ratio: float) -> Dictionary:
	if dt <= 0.0:
		return {"pos": pos, "vel": vel}
	var steps := clampi(int(ceil(dt / (1.0 / 240.0))), 1, 8)
	var h := dt / float(steps)
	var c := 2.0 * damping_ratio * sqrt(maxf(1.0, stiffness))
	var p := pos
	var v := vel
	for _i in range(steps):
		var acc := (target - p) * stiffness - v * c
		v += acc * h
		p += v * h
	return {"pos": p, "vel": v}


static func spring_step_f(value: float, vel: float, target: float,
		dt: float, stiffness: float, damping_ratio: float) -> Dictionary:
	if dt <= 0.0:
		return {"value": value, "vel": vel}
	var steps := clampi(int(ceil(dt / (1.0 / 240.0))), 1, 8)
	var h := dt / float(steps)
	var c := 2.0 * damping_ratio * sqrt(maxf(1.0, stiffness))
	var x := value
	var v := vel
	for _i in range(steps):
		var acc := (target - x) * stiffness - v * c
		v += acc * h
		x += v * h
	return {"value": x, "vel": v}


# Parametros por contexto: arrastar segue firme (conectado a mao), hover
# assenta com vida, retorno a mao tem peso sem balancar.
static func params_for(context: String) -> Dictionary:
	match context:
		"drag":
			return {"stiffness": 340.0, "damping": 0.92}
		"hover":
			return {"stiffness": 210.0, "damping": 0.86}
		"return":
			return {"stiffness": 150.0, "damping": 0.88}
		_:
			return {"stiffness": 180.0, "damping": 0.90}
