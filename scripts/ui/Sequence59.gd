# GDScript | scripts/ui/Sequence59.gd | Fase 5.9 — sequencias cinematograficas orientadas por dados.
# Registra, para os 4 protagonistas, as categorias ATTACK/DAMAGE/DEFENSE/CAST/
# ULTIMATE/EXHAUSTION/VICTORY/DEFEAT usando os 108 quadros integrados da
# ProducaoVisual57 (assets/portraits/motion/<cid>/seq/...) intercalados, no
# ataque, com as 5 poses ofensivas originais. Nenhum asset e carregado aqui:
# o registro e apenas metadado; as texturas entram sob demanda via
# CharacterExpressions.resolve_sequence_frame() com cache LRU limitado.
class_name Sequence59
extends RefCounted

const HEROES: Array[String] = ["rinne", "kaelen", "sera", "vex"]

# Duracao total (s, velocidade 1x) por heroi/categoria: personalidade no ritmo.
# Rinne firme/pesada, Kaelen incisivo, Sera fluida/ritualistica, Vex veloz.
const TOTALS := {
	"rinne":  {"attack": 0.60, "damage": 0.46, "defense": 0.52, "cast": 0.62, "ultimate": 1.05, "exhaustion": 0.70, "victory": 0.95, "defeat": 1.15},
	"kaelen": {"attack": 0.54, "damage": 0.40, "defense": 0.44, "cast": 0.52, "ultimate": 0.95, "exhaustion": 0.62, "victory": 0.85, "defeat": 1.05},
	"sera":   {"attack": 0.64, "damage": 0.50, "defense": 0.56, "cast": 0.72, "ultimate": 1.15, "exhaustion": 0.78, "victory": 1.05, "defeat": 1.20},
	"vex":    {"attack": 0.50, "damage": 0.36, "defense": 0.40, "cast": 0.48, "ultimate": 0.88, "exhaustion": 0.55, "victory": 0.80, "defeat": 1.00},
}

# Pesos de duracao por quadro (timing nao uniforme: antecipacao e contato
# seguram mais; transicoes passam rapido). Principio: spacing > contagem.
const WEIGHTS := {
	"attack": [0.70, 1.15, 0.65, 0.80, 0.60, 1.50, 0.85, 0.95, 0.80, 1.10],
	"damage": [0.55, 1.15, 1.20],
	"defense": [0.90, 1.60, 1.10],
	"cast": [0.90, 1.25, 1.15, 0.90],
	"ultimate": [1.15, 1.30, 1.25, 0.95],
	"exhaustion": [1.00, 1.70],
	"victory": [0.85, 1.50, 1.15],
	"defeat": [0.80, 1.05, 1.80],
}

# Quadros novos por categoria (nomes de arquivo sem extensao, em ordem).
const SEQ_FRAMES := {
	"damage": ["01_reaction", "02_recoil", "03_recover"],
	"defense": ["01_prepare", "02_guard", "03_release"],
	"cast": ["01_prepare", "02_gather", "03_release", "04_recover"],
	"ultimate": ["01_focus", "02_charge", "03_release", "04_recover"],
	"exhaustion": ["01_tired", "02_critical"],
	"victory": ["01_relax", "02_pose", "03_settle"],
	"defeat": ["01_weaken", "02_collapse", "03_down"],
}
# Fase 5.15: quadros intermediarios DESENHADOS (gerados com referencias dos
# vizinhos, inspecionados em folha de contato) inseridos apos o indice dado.
# Arquivos em assets/portraits/motion/<cid>/seq515/<nome>.webp; se um arquivo
# faltar, a sequencia cai no comportamento 5.14 (fallback sem erro).
const MID515 := {
	"cast": [{"after": 1, "name": "cast_mid_raise"}, {"after": 2, "name": "cast_mid_lower"}],
	"damage": [{"after": 0, "name": "damage_mid_recoil"}, {"after": 1, "name": "damage_mid_return"}],
	"defense": [{"after": 0, "name": "defense_mid_close"}],
	"ultimate": [{"after": 1, "name": "ultimate_mid_release"}],
	"victory": [{"after": 0, "name": "victory_mid_rise"}],
	"defeat": [{"after": 1, "name": "defeat_mid_fall"}],
}

# Fase 5.17: segundo conjunto de intermediarios DESENHADOS (14/heroi =
# 56 quadros), arquivos em seq517/. "after" = indice do quadro-base apos o
# qual entra (ataque: indice 0..9 da sequencia de 10). Ausente = fallback.
const MID517 := {
	"attack": [{"after": 1, "name": "attack_mid_prep2"}, {"after": 3, "name": "attack_mid_drive2"},
		{"after": 6, "name": "attack_mid_follow2"}],
	"cast": [{"after": 0, "name": "cast_mid_prepare"}, {"after": 1, "name": "cast_mid_surge"}],
	"damage": [{"after": 0, "name": "damage_mid_hit"}, {"after": 1, "name": "damage_mid_recover2"}],
	"defense": [{"after": 0, "name": "defense_mid_raise"}, {"after": 1, "name": "defense_mid_hold"}],
	"ultimate": [{"after": 0, "name": "ultimate_mid_focus2"}, {"after": 1, "name": "ultimate_mid_charge2"}],
	"victory": [{"after": 1, "name": "victory_mid_pose2"}],
	"defeat": [{"after": 0, "name": "defeat_mid_weaken2"}],
	"exhaustion": [{"after": 0, "name": "exhaustion_mid"}],
}

# Fase 5.18: terceiro conjunto de intermediarios desenhados (retorno,
# recuperacao, dissipacao), arquivos em seq518/. Ausente = fallback.
const MID518 := {
	"attack": [{"after": 8, "name": "attack_mid_return"}],
	"cast": [{"after": 2, "name": "cast_mid_return"}],
	"damage": [{"after": 1, "name": "damage_mid_settle"}],
	"defense": [{"after": 1, "name": "defense_mid_recover"}],
	"ultimate": [{"after": 2, "name": "ultimate_mid_dissipate"}],
	"victory": [{"after": 1, "name": "victory_mid_breathe"}],
	"defeat": [{"after": 1, "name": "defeat_mid_settle"}],
	"exhaustion": [{"after": 0, "name": "exhaustion_mid_breathe"}],
}

static func mid518_path(cid: String, frame_name: String) -> String:
	return "res://assets/portraits/motion/%s/seq518/%s.webp" % [cid, frame_name]

static func mid518_count(cid: String) -> int:
	var n := 0
	for category in MID518.keys():
		for m in MID518[category]:
			if ResourceLoader.exists(mid518_path(cid, String(m["name"]))):
				n += 1
	return n

static func mid517_path(cid: String, frame_name: String) -> String:
	return "res://assets/portraits/motion/%s/seq517/%s.webp" % [cid, frame_name]

static func mid517_count(cid: String) -> int:
	var n := 0
	for category in MID517.keys():
		for m in MID517[category]:
			if ResourceLoader.exists(mid517_path(cid, String(m["name"]))):
				n += 1
	return n

static func mid515_path(cid: String, frame_name: String) -> String:
	return "res://assets/portraits/motion/%s/seq515/%s.webp" % [cid, frame_name]

static func mid515_count(cid: String) -> int:
	var n := 0
	for category in MID515.keys():
		for m in MID515[category]:
			if ResourceLoader.exists(mid515_path(cid, String(m["name"]))):
				n += 1
	return n

const ATTACK_NEW := [
	"01_rest_to_prepare", "02_prepare_to_drive", "03_drive_to_contact",
	"04_contact_to_follow", "05_follow_to_recover",
]
const ATTACK_OLD := ["01_prepare", "02_drive", "03_contact", "04_follow", "05_recover"]
const ATTACK_PHASES := [
	"prep", "prep", "drive", "drive", "drive",
	"contact", "follow", "follow", "recover", "recover",
]

# Indice do quadro de contato/evento principal por categoria.
const CONTACT_INDEX := {
	"attack": 5, "damage": 1, "defense": 1, "cast": 2,
	"ultimate": 2, "exhaustion": 1, "victory": 1, "defeat": 2,
}
const EVENT_NAMES := {
	"attack": "contact", "damage": "recoil", "defense": "guard", "cast": "release",
	"ultimate": "release", "exhaustion": "critical", "victory": "pose", "defeat": "down",
}

# Escala artistica sutil por quadro de destaque (impacto/respiracao da pose).
const FRAME_SCALE := {
	"attack": [1.0, 1.0, 1.005, 1.01, 1.015, 1.028, 1.018, 1.01, 1.005, 1.0],
	"damage": [1.01, 0.995, 1.0],
	"defense": [1.0, 1.02, 1.0],
	"cast": [1.0, 1.012, 1.025, 1.0],
	"ultimate": [1.0, 1.018, 1.045, 1.005],
	"exhaustion": [1.0, 0.995],
	"victory": [1.0, 1.025, 1.0],
	"defeat": [1.0, 1.01, 1.03],
}

# Rotacao artistica (graus) por quadro fora do ataque; no ataque a rotacao
# vem da curva cinetica individual (ACTION_MOTION_CURVES) via "phase".
const FRAME_ROT := {
	"damage": [-1.2, -2.0, -0.4],
	"defense": [0.6, 0.9, 0.2],
	"cast": [-0.4, -0.7, 0.5, 0.0],
	"ultimate": [-0.5, -0.8, 1.0, 0.2],
	"exhaustion": [-0.6, -1.0],
	"victory": [0.4, 0.8, 0.0],
	"defeat": [-0.8, -1.2, -0.6],
}

# Deslocamento artistico extra (px da arte) alem do alinhamento medido:
# recuo do dano para tras, avanco da guarda/liberacao, afundamento da derrota.
const FRAME_DX := {
	"damage": [-6.0, -12.0, -3.0],
	"defense": [2.0, 7.0, 2.0],
	"cast": [-2.0, -3.0, 6.0, 0.0],
	"ultimate": [-3.0, -5.0, 9.0, 2.0],
	"exhaustion": [0.0, -2.0],
	"victory": [0.0, 3.0, 0.0],
	"defeat": [-2.0, -3.0, 0.0],
}
const FRAME_DY := {
	"damage": [2.0, 5.0, 1.0],
	"defense": [1.0, -2.0, 0.0],
	"cast": [0.0, -4.0, -7.0, 0.0],
	"ultimate": [2.0, -3.0, -8.0, 0.0],
	"exhaustion": [2.0, 5.0],
	"victory": [0.0, -5.0, 0.0],
	"defeat": [3.0, 7.0, 10.0],
}

# Aliases de eventos reais do combate -> categoria 5.9.
const ALIASES := {
	"aoe": "attack",
	"support": "cast",
	"block": "defense",
	"hp_loss": "damage",
	"stress": "exhaustion",
	"ego": "ultimate",
}

static var _registered := false


static func seq_path(cid: String, category: String, frame_name: String) -> String:
	return "res://assets/portraits/motion/%s/seq/%s/%s.webp" % [cid, category, frame_name]


static func _align_offset(cid: String, category: String, frame_name: String) -> Vector2:
	var by_hero: Dictionary = ALIGN.get(cid, {})
	var by_cat: Dictionary = by_hero.get(category, {})
	return Vector2(by_cat.get(frame_name, Vector2.ZERO))


static func _build_spec(cid: String, category: String) -> Dictionary:
	var total := float(TOTALS[cid][category])
	var weights: Array = WEIGHTS[category]
	var wsum := 0.0
	for w in weights:
		wsum += float(w)
	var frames: Array = []
	if category == "attack":
		var atk_entries: Array = []
		for i in range(10):
			atk_entries.append({"src": i, "mid": ""})
			for m517 in MID517.get("attack", []):
				if int(m517["after"]) == i and ResourceLoader.exists(mid517_path(cid, String(m517["name"]))):
					atk_entries.append({"src": i, "mid": String(m517["name"])})
			for m518 in MID518.get("attack", []):
				if int(m518["after"]) == i and ResourceLoader.exists(mid518_path(cid, String(m518["name"]))):
					atk_entries.append({"src": i, "mid": String(m518["name"]), "dir518": true})
		var awsum := 0.0
		for e517 in atk_entries:
			awsum += 0.7 if String(e517["mid"]) != "" else float(weights[int(e517["src"])])
		for e517 in atk_entries:
			var i := int(e517["src"])
			var mid_name := String(e517["mid"])
			if mid_name != "":
				var j := mini(i + 1, 9)
				frames.append({
					"name": "atk517_%s" % mid_name,
					"path": mid518_path(cid, mid_name) if bool(e517.get("dir518", false)) else mid517_path(cid, mid_name),
					"dur": total * 0.7 / awsum,
					"offset": Vector2.ZERO,
					"scale": lerpf(float(FRAME_SCALE["attack"][i]), float(FRAME_SCALE["attack"][j]), 0.5),
					"pivot": Vector2(0.5, 0.72),
					"rot": 0.0,
					"phase": String(ATTACK_PHASES[i]),
					"contact": false,
					"event": "",
				})
				continue
			var is_new := i % 2 == 0
			var fname: String = ATTACK_NEW[i / 2] if is_new else ATTACK_OLD[i / 2]
			var path := seq_path(cid, "attack", fname) if is_new \
				else CharacterExpressions.action_pose_path(cid, fname)
			var off := _align_offset(cid, "attack", fname) if is_new \
				else Vector2(CharacterExpressions.action_pose_profile(cid, fname).get("offset", Vector2.ZERO))
			frames.append({
				"name": "atk59_%s" % fname,
				"path": path,
				"dur": total * float(weights[i]) / awsum,
				"offset": off,
				"scale": float(FRAME_SCALE["attack"][i]),
				"pivot": Vector2(0.5, 0.72),
				"rot": 0.0,
				"phase": String(ATTACK_PHASES[i]),
				"contact": i == int(CONTACT_INDEX["attack"]),
				"event": "contact" if i == int(CONTACT_INDEX["attack"]) else "",
			})
	else:
		var names: Array = SEQ_FRAMES[category]
		# Monta a lista expandida com os intermediarios 5.15 existentes.
		var entries: Array = []  # {name, path, src_idx, is_mid}
		for i in range(names.size()):
			entries.append({"name": String(names[i]),
				"path": seq_path(cid, category, String(names[i])),
				"src_idx": i, "is_mid": false})
			for m in MID515.get(category, []):
				if int(m["after"]) == i:
					var mp := mid515_path(cid, String(m["name"]))
					if ResourceLoader.exists(mp):
						entries.append({"name": String(m["name"]), "path": mp,
							"src_idx": i, "is_mid": true})
			for m517b in MID517.get(category, []):
				if int(m517b["after"]) == i:
					var mp517 := mid517_path(cid, String(m517b["name"]))
					if ResourceLoader.exists(mp517):
						entries.append({"name": String(m517b["name"]), "path": mp517,
							"src_idx": i, "is_mid": true})
			for m518b in MID518.get(category, []):
				if int(m518b["after"]) == i:
					var mp518 := mid518_path(cid, String(m518b["name"]))
					if ResourceLoader.exists(mp518):
						entries.append({"name": String(m518b["name"]), "path": mp518,
							"src_idx": i, "is_mid": true})
		var contact_src := int(CONTACT_INDEX[category])
		var wsum2 := 0.0
		for e in entries:
			wsum2 += 0.8 if bool(e["is_mid"]) else float(weights[int(e["src_idx"])])
		for e in entries:
			var i := int(e["src_idx"])
			var is_mid := bool(e["is_mid"])
			var j := mini(i + 1, names.size() - 1)
			var w := 0.8 if is_mid else float(weights[i])
			var off := _align_offset(cid, category, String(names[i])) \
				+ Vector2(float(FRAME_DX[category][i]), float(FRAME_DY[category][i]))
			var sc := float(FRAME_SCALE[category][i])
			var rot := float(FRAME_ROT[category][i])
			if is_mid:
				off = off.lerp(_align_offset(cid, category, String(names[j]))
					+ Vector2(float(FRAME_DX[category][j]), float(FRAME_DY[category][j])), 0.5)
				sc = lerpf(sc, float(FRAME_SCALE[category][j]), 0.5)
				rot = lerpf(rot, float(FRAME_ROT[category][j]), 0.5)
			var is_contact := not is_mid and i == contact_src
			frames.append({
				"name": "%s515_%s" % [category, String(e["name"])] if is_mid else "%s59_%s" % [category, String(e["name"])],
				"path": String(e["path"]),
				"dur": total * w / wsum2,
				"offset": off,
				"scale": sc,
				"pivot": Vector2(0.5, 0.72),
				"rot": rot,
				"phase": category,
				"contact": is_contact,
				"event": String(EVENT_NAMES[category]) if is_contact else "",
			})
	return {
		"return_to_state": "rest",
		"hold_last": category in ["exhaustion", "victory", "defeat"],
		"loop": false,
		"priority": _priority(category),
		"frames": frames,
	}


static func _priority(category: String) -> int:
	match category:
		"ultimate", "victory", "defeat":
			return 90
		"attack":
			return 70
		"cast", "defense":
			return 60
		"damage":
			# Dano real interrompe defesa/conjuracao (reacao imediata),
			# mas nao ataque/Suprema/vitoria/derrota.
			return 65
		"exhaustion":
			return 40
	return 30


static func register_all() -> void:
	if _registered:
		return
	_registered = true
	for cid in HEROES:
		for category in TOTALS[cid].keys():
			var spec := _build_spec(cid, String(category))
			CharacterExpressions.register_action_sequence(cid, String(category), spec)
		for alias in ALIASES.keys():
			var target := String(ALIASES[alias])
			CharacterExpressions.register_action_sequence(cid, String(alias), _build_spec(cid, target))


static func duration(cid: String, kind: String) -> float:
	register_all()
	return CharacterExpressions.sequence_duration(cid, kind)


static func contact_time(cid: String, kind: String) -> float:
	register_all()
	return CharacterExpressions.sequence_contact_time(cid, kind)


static func priority(kind: String) -> int:
	var category := String(ALIASES.get(kind, kind))
	return _priority(category)
# Gerado a partir de build/Muse59/relatorios/alinhamento_seq59.json (bbox + centro de massa).
# Offsets em px no espaco da arte (600x800/804), amortecidos e suavizados por categoria.
const ALIGN := {
	"rinne": {
		"attack": {"01_rest_to_prepare": Vector2(3.5, 0.0), "02_prepare_to_drive": Vector2(5.1, 0.0), "03_drive_to_contact": Vector2(1.0, 0.0), "04_contact_to_follow": Vector2(-0.7, 0.0), "05_follow_to_recover": Vector2(1.9, 0.0)},
		"damage": {"01_reaction": Vector2(0.4, 0.0), "02_recoil": Vector2(2.5, 0.0), "03_recover": Vector2(4.2, 0.0)},
		"defense": {"01_prepare": Vector2(1.1, 0.0), "02_guard": Vector2(1.1, 0.0), "03_release": Vector2(1.7, 0.0)},
		"ultimate": {"01_focus": Vector2(1.7, 0.0), "02_charge": Vector2(2.9, 0.0), "03_release": Vector2(4.3, 0.0), "04_recover": Vector2(8.3, 0.0)},
		"cast": {"01_prepare": Vector2(-7.1, 0.0), "02_gather": Vector2(-6.1, 0.0), "03_release": Vector2(-2.3, 0.0), "04_recover": Vector2(0.4, 0.0)},
		"exhaustion": {"01_tired": Vector2(0.7, 0.0), "02_critical": Vector2(2.0, 0.0)},
		"victory": {"01_relax": Vector2(6.4, 0.0), "02_pose": Vector2(2.5, 0.0), "03_settle": Vector2(0.3, 0.0)},
		"defeat": {"01_weaken": Vector2(-1.1, 0.0), "02_collapse": Vector2(0.6, 0.0), "03_down": Vector2(1.7, 0.0)},
	},
	"kaelen": {
		"attack": {"01_rest_to_prepare": Vector2(9.7, 0.0), "02_prepare_to_drive": Vector2(5.8, 0.0), "03_drive_to_contact": Vector2(0.2, 0.0), "04_contact_to_follow": Vector2(-1.9, 0.0), "05_follow_to_recover": Vector2(1.9, 0.0)},
		"damage": {"01_reaction": Vector2(9.0, 0.0), "02_recoil": Vector2(5.0, 0.0), "03_recover": Vector2(3.1, 0.0)},
		"defense": {"01_prepare": Vector2(7.2, 0.0), "02_guard": Vector2(7.8, 0.0), "03_release": Vector2(9.9, 0.0)},
		"ultimate": {"01_focus": Vector2(8.6, 0.0), "02_charge": Vector2(7.3, 0.0), "03_release": Vector2(7.6, 0.0), "04_recover": Vector2(9.5, 0.0)},
		"cast": {"01_prepare": Vector2(6.0, 0.0), "02_gather": Vector2(4.9, 0.0), "03_release": Vector2(4.6, 0.0), "04_recover": Vector2(5.7, 0.0)},
		"exhaustion": {"01_tired": Vector2(0.4, 0.0), "02_critical": Vector2(1.6, 0.0)},
		"victory": {"01_relax": Vector2(5.8, 0.0), "02_pose": Vector2(4.5, 0.0), "03_settle": Vector2(1.5, 0.0)},
		"defeat": {"01_weaken": Vector2(7.0, 0.0), "02_collapse": Vector2(5.8, 0.0), "03_down": Vector2(2.7, 0.0)},
	},
	"sera": {
		"attack": {"01_rest_to_prepare": Vector2(-1.6, 0.0), "02_prepare_to_drive": Vector2(0.4, 0.0), "03_drive_to_contact": Vector2(3.5, 0.0), "04_contact_to_follow": Vector2(7.6, 0.0), "05_follow_to_recover": Vector2(8.6, 0.0)},
		"damage": {"01_reaction": Vector2(2.7, 0.0), "02_recoil": Vector2(1.0, 0.0), "03_recover": Vector2(-1.5, 0.0)},
		"defense": {"01_prepare": Vector2(2.5, 0.0), "02_guard": Vector2(2.0, 0.0), "03_release": Vector2(1.0, 0.0)},
		"ultimate": {"01_focus": Vector2(-0.5, 0.0), "02_charge": Vector2(-0.4, 0.0), "03_release": Vector2(1.4, 0.0), "04_recover": Vector2(3.3, 0.0)},
		"cast": {"01_prepare": Vector2(-2.3, 0.0), "02_gather": Vector2(-1.2, 0.0), "03_release": Vector2(-0.8, 0.0), "04_recover": Vector2(-1.7, 0.0)},
		"exhaustion": {"01_tired": Vector2(2.6, 0.0), "02_critical": Vector2(2.6, 0.0)},
		"victory": {"01_relax": Vector2(0.2, 0.0), "02_pose": Vector2(0.2, 0.0), "03_settle": Vector2(0.1, 0.0)},
		"defeat": {"01_weaken": Vector2(-2.4, 0.0), "02_collapse": Vector2(-1.1, 0.0), "03_down": Vector2(-0.9, 0.0)},
	},
	"vex": {
		"attack": {"01_rest_to_prepare": Vector2(-8.8, 0.0), "02_prepare_to_drive": Vector2(-6.7, 0.0), "03_drive_to_contact": Vector2(-6.5, 0.0), "04_contact_to_follow": Vector2(-3.6, 0.0), "05_follow_to_recover": Vector2(-0.4, 0.0)},
		"damage": {"01_reaction": Vector2(-7.2, 0.0), "02_recoil": Vector2(-3.8, 0.0), "03_recover": Vector2(0.5, 0.0)},
		"defense": {"01_prepare": Vector2(1.7, 0.0), "02_guard": Vector2(1.2, 0.0), "03_release": Vector2(-1.7, 0.0)},
		"ultimate": {"01_focus": Vector2(-4.7, 0.0), "02_charge": Vector2(-8.9, 0.0), "03_release": Vector2(-8.8, 0.0), "04_recover": Vector2(-4.5, 0.0)},
		"cast": {"01_prepare": Vector2(-1.2, 0.0), "02_gather": Vector2(-4.5, 0.0), "03_release": Vector2(-5.1, 0.0), "04_recover": Vector2(-2.4, 0.0)},
		"exhaustion": {"01_tired": Vector2(-1.6, 0.0), "02_critical": Vector2(-5.0, 0.0)},
		"victory": {"01_relax": Vector2(-0.5, 0.0), "02_pose": Vector2(-2.3, 0.0), "03_settle": Vector2(-2.1, 0.0)},
		"defeat": {"01_weaken": Vector2(-9.7, 0.0), "02_collapse": Vector2(-10.1, 0.2), "03_down": Vector2(-10.7, 0.7)},
	},
}
