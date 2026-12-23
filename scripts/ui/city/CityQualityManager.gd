class_name CityQualityManager
extends RefCounted
## Níveis de qualidade da cidade (5.21B): alto / médio / baixo / reduzido.
## "reduzido" acompanha o Movimento Reduzido das configurações.

const LEVELS: Array[String] = ["alto", "medio", "baixo", "reduzido"]
const LABELS := {"alto": "Alto", "medio": "Médio", "baixo": "Baixo", "reduzido": "Mov. reduzido"}

var level: String = "alto"


static func normalize(v: String) -> String:
	var s := v.strip_edges().to_lower()
	return s if s in LEVELS else "alto"


func set_level(v: String) -> void:
	level = normalize(v)


func next_level() -> String:
	var i := LEVELS.find(level)
	return LEVELS[(i + 1) % LEVELS.size()]


func reduced() -> bool:
	return level == "reduzido" or GameState.reduced_motion


func particle_scale() -> float:
	match level:
		"alto":
			return 1.0
		"medio":
			return 0.55
		"baixo":
			return 0.25
		_:
			return 0.12


func population_count() -> int:
	match level:
		"alto":
			return 26
		"medio":
			return 16
		"baixo":
			return 8
		_:
			return 6


func fog_planes() -> int:
	match level:
		"alto":
			return 4
		"medio":
			return 3
		"baixo":
			return 2
		_:
			return 1


func rain_enabled() -> bool:
	return level == "alto" or level == "medio"


func reflections_enabled() -> bool:
	return level == "alto" or level == "medio"


func parallax_enabled() -> bool:
	return level != "reduzido"


func inertia_enabled() -> bool:
	return not reduced()
