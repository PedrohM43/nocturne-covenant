# GDScript | scripts/ui/CardLayerProfile.gd | Fases 5.13/5.14
# Perfis multicamadas orientados por dados. Cada camada declara textura,
# ordem, offset, escala, rotacao, pivot, opacidade, profundidade, parallax,
# mascara, blend, velocidade, fase, curva, sequencia, intensidade e reacao
# de ativacao. Sem arquivo -> fallback para a pintura original (5.12).
class_name CardLayerProfile
extends RefCounted

const ROOT := "res://assets/cards_layered"
const TRANSITIONS := "res://assets/fx/transitions514"

# Classificacao A-E das 38 artes (15 da especificacao).
const CLASS_A := ["sera_veil_flame", "rinne_beacon_guard", "kaelen_iron_slash", "vex_quick_dagger"]
const CLASS_E := ["extra_spare", "kaelen_spare", "rinne_spare", "sera_spare", "vex_spare"]
const CLASS_B := ["sera_abyss_pact", "sera_crimson_eclipse", "kaelen_execution", "kaelen_final_verdict",
	"rinne_immortal_aegis", "rinne_ash_bastion", "vex_shadow_dance", "vex_thousand_fangs",
	"syn_double_eclipse", "syn_ash_oath", "syn_anchored_blade"]
const CLASS_D := ["rinne_calm_breath", "kaelen_cold_stance", "sera_occult_cloak", "vex_toxic_smile"]
# 5.18: classe C (14) com animacao intermediaria individualizada.
const CLASS_C := ["curse_nightmare_echo", "dark_tide_whisper", "kaelen_blood_vow",
	"kaelen_crimson_sweep", "kaelen_dark_cleave", "rinne_anchor_pulse",
	"rinne_contain_strike", "rinne_scarlet_counter", "sera_ash_rite",
	"sera_dark_surge", "sera_nightmare_lance", "vex_broken_feint",
	"vex_venom_fan", "vex_zero_edge"]

static func classify(card_id: String) -> String:
	if card_id in CLASS_A: return "A"
	if card_id in CLASS_E: return "E"
	if card_id in CLASS_B: return "B"
	if card_id in CLASS_D: return "D"
	return "C"

static func is_layered(card_id: String) -> bool:
	# 5.18: todas as 33 jogaveis (A4+B11+C14+D4); reservas E fora.
	return card_id in CLASS_A or card_id in CLASS_B or card_id in CLASS_C or card_id in CLASS_D

static func playable_ids() -> Array:
	return CLASS_A + CLASS_B + CLASS_C + CLASS_D

# 5.19: personalidade de movimento individual por carta. Ritmo,
# amplitude e intensidade variam por classe, dono e semente estavel
# do id — nenhuma carta compartilha exatamente o mesmo ciclo, e a
# mao nao vira um conjunto de efeitos competindo (D discreta, A rica).
static func motion_personality(card_id: String) -> Dictionary:
	var cls := classify(card_id)
	var seedv := float(abs(hash(card_id)) % 1000) / 1000.0
	var freq := 0.85 + seedv * 0.45
	var amp := 0.85 + float(abs(hash(card_id + "a")) % 1000) / 1000.0 * 0.4
	var inten := 0.9 + float(abs(hash(card_id + "i")) % 1000) / 1000.0 * 0.3
	match cls:
		"A": freq *= 1.05; amp *= 1.1; inten *= 1.1
		"B": freq *= 0.95
		"C": freq *= 0.88; amp *= 0.92; inten *= 0.95
		"D": freq *= 0.62; amp *= 0.55; inten *= 0.7
		"E": freq *= 0.7; amp *= 0.7; inten *= 0.8
	# Direcao tematica: Vex agil, Rinne estavel, Kaelen pesado, Sera fluido.
	if card_id.begins_with("vex_"): freq *= 1.18
	elif card_id.begins_with("rinne_"): freq *= 0.82; amp *= 0.9
	elif card_id.begins_with("kaelen_"): freq *= 0.9; amp *= 1.12
	elif card_id.begins_with("sera_"): freq *= 0.97; inten *= 1.05
	elif card_id.begins_with("syn_"): freq *= 0.94; inten *= 1.12
	return {"freq": freq, "amp": amp, "intensity": inten,
		"cycle_secs": 12.0 / maxf(freq, 0.01), "class": cls}

# 5.16: configuracao individual das 11 classe B (cor de luz, origem da
# energia na ilustracao, curva do loop, donos p/ sinergias de dupla origem).
const CLASS_B_CFG := {
	"sera_abyss_pact": {"owner": "sera", "origin": Vector2(0.58, 0.52), "color": Color(0.55, 0.30, 0.95), "curve": "flame", "loop": "energy_loop"},
	"sera_crimson_eclipse": {"owner": "sera", "origin": Vector2(0.50, 0.38), "color": Color(0.85, 0.25, 0.55), "curve": "pulse", "loop": "energy_loop"},
	"kaelen_execution": {"owner": "kaelen", "origin": Vector2(0.55, 0.45), "color": Color(1.0, 0.40, 0.20), "curve": "flame", "loop": "energy_loop"},
	"kaelen_final_verdict": {"owner": "kaelen", "origin": Vector2(0.48, 0.42), "color": Color(1.0, 0.50, 0.25), "curve": "pulse", "loop": "energy_loop"},
	"rinne_immortal_aegis": {"owner": "rinne", "origin": Vector2(0.50, 0.48), "color": Color(0.45, 0.85, 0.95), "curve": "pulse", "loop": "energy_loop"},
	"rinne_ash_bastion": {"owner": "rinne", "origin": Vector2(0.45, 0.55), "color": Color(0.95, 0.75, 0.40), "curve": "rise", "loop": "energy_loop"},
	"vex_shadow_dance": {"owner": "vex", "origin": Vector2(0.55, 0.50), "color": Color(0.55, 1.0, 0.40), "curve": "flame", "loop": "energy_loop"},
	"vex_thousand_fangs": {"owner": "vex", "origin": Vector2(0.50, 0.45), "color": Color(0.65, 0.95, 0.45), "curve": "rise", "loop": "energy_loop"},
	"syn_double_eclipse": {"owner": "sera", "owner2": "rinne", "origin": Vector2(0.38, 0.42), "origin2": Vector2(0.62, 0.42), "color": Color(0.70, 0.45, 1.0), "curve": "pulse", "loop": "energy_loop"},
	"syn_ash_oath": {"owner": "kaelen", "owner2": "rinne", "origin": Vector2(0.40, 0.55), "origin2": Vector2(0.60, 0.48), "color": Color(1.0, 0.65, 0.35), "curve": "rise", "loop": "energy_loop"},
	"syn_anchored_blade": {"owner": "kaelen", "owner2": "vex", "origin": Vector2(0.42, 0.50), "origin2": Vector2(0.60, 0.52), "color": Color(0.80, 0.90, 0.45), "curve": "flame", "loop": "energy_loop"},
}

# 5.18: configuracao individual classe C/D (dono, origem da energia na
# ilustracao, cor de luz, curva do loop). D = discreta/elegante (calm).
const CLASS_CD_CFG := {
	"curse_nightmare_echo": {"owner": "sera", "origin": Vector2(0.682, 0.523), "color": Color(0.35, 0.85, 0.85), "curve": "flame"},
	"dark_tide_whisper": {"owner": "rinne", "origin": Vector2(0.358, 0.386), "color": Color(0.30, 0.80, 0.80), "curve": "pulse"},
	"kaelen_blood_vow": {"owner": "kaelen", "origin": Vector2(0.483, 0.707), "color": Color(0.95, 0.25, 0.30), "curve": "rise"},
	"kaelen_crimson_sweep": {"owner": "kaelen", "origin": Vector2(0.216, 0.531), "color": Color(1.0, 0.30, 0.25), "curve": "flame"},
	"kaelen_dark_cleave": {"owner": "kaelen", "origin": Vector2(0.324, 0.568), "color": Color(0.85, 0.35, 0.45), "curve": "flame"},
	"rinne_anchor_pulse": {"owner": "rinne", "origin": Vector2(0.523, 0.528), "color": Color(0.40, 0.85, 0.95), "curve": "pulse"},
	"rinne_contain_strike": {"owner": "rinne", "origin": Vector2(0.498, 0.599), "color": Color(0.45, 0.85, 0.95), "curve": "flame"},
	"rinne_scarlet_counter": {"owner": "rinne", "origin": Vector2(0.634, 0.671), "color": Color(1.0, 0.35, 0.30), "curve": "flame"},
	"sera_ash_rite": {"owner": "sera", "origin": Vector2(0.626, 0.434), "color": Color(0.55, 0.45, 1.0), "curve": "pulse"},
	"sera_dark_surge": {"owner": "sera", "origin": Vector2(0.504, 0.371), "color": Color(0.65, 0.30, 1.0), "curve": "flame"},
	"sera_nightmare_lance": {"owner": "sera", "origin": Vector2(0.344, 0.485), "color": Color(0.70, 0.35, 1.0), "curve": "flame"},
	"vex_broken_feint": {"owner": "vex", "origin": Vector2(0.55, 0.439), "color": Color(0.55, 1.0, 0.40), "curve": "flame"},
	"vex_venom_fan": {"owner": "vex", "origin": Vector2(0.707, 0.657), "color": Color(0.60, 1.0, 0.45), "curve": "rise"},
	"vex_zero_edge": {"owner": "vex", "origin": Vector2(0.304, 0.702), "color": Color(0.65, 1.0, 0.50), "curve": "flame"},
	"rinne_calm_breath": {"owner": "rinne", "origin": Vector2(0.564, 0.44), "color": Color(0.45, 0.85, 0.95), "curve": "pulse", "calm": true},
	"kaelen_cold_stance": {"owner": "kaelen", "origin": Vector2(0.631, 0.796), "color": Color(0.55, 0.75, 0.95), "curve": "pulse", "calm": true},
	"sera_occult_cloak": {"owner": "sera", "origin": Vector2(0.618, 0.203), "color": Color(0.60, 0.40, 1.0), "curve": "pulse", "calm": true},
	"vex_toxic_smile": {"owner": "vex", "origin": Vector2(0.557, 0.773), "color": Color(0.55, 1.0, 0.40), "curve": "pulse", "calm": true},
}

static func card_cfg(card_id: String) -> Dictionary:
	if CLASS_B_CFG.has(card_id):
		return CLASS_B_CFG[card_id]
	return CLASS_CD_CFG.get(card_id, {})

static func synergy_owners(card_id: String) -> Array:
	var cfg: Dictionary = CLASS_B_CFG.get(card_id, {})
	if cfg.has("owner2"):
		return [String(cfg["owner"]), String(cfg["owner2"])]
	return []

# Origem localizada da energia na ilustracao (UV), nao o centro geometrico.
static func energy_origin(card_id: String) -> Vector2:
	match card_id:
		"sera_veil_flame": return Vector2(0.66, 0.60)
		"rinne_beacon_guard": return Vector2(0.22, 0.42)
		"kaelen_iron_slash": return Vector2(0.50, 0.80)
		"vex_quick_dagger": return Vector2(0.62, 0.55)
	var cfg: Dictionary = card_cfg(card_id)
	if cfg.has("origin"):
		return cfg["origin"]
	return Vector2(0.5, 0.45)

static func _layer(name: String, file: String, order: int, blend: String, depth: float,
		parallax: float, speed: float, phase: float, opacity: float, intensity: float,
		curve: String = "sine", seq_dir: String = "", seq_frames: int = 0, seq_fps: float = 10.0) -> Dictionary:
	return {"name": name, "file": file, "order": order, "blend": blend, "depth": depth,
		"parallax": parallax, "speed": speed, "phase": phase, "opacity": opacity,
		"intensity": intensity, "curve": curve, "offset": Vector2.ZERO, "scale": Vector2.ONE,
		"rotation": 0.0, "pivot": Vector2(0.5, 0.5), "mask": "", "seq_dir": seq_dir,
		"seq_frames": seq_frames, "seq_fps": seq_fps, "loop": true, "activation": 1.6}

static func profile(card_id: String) -> Dictionary:
	var base := ROOT + "/" + card_id + "/"
	var layers: Array = []
	match card_id:
		"sera_veil_flame":
			layers = [
				_layer("background", base+"01_background.webp", 1, "alpha", 0.0, 2.0, 0.05, 0.0, 1.0, 0.3),
				_layer("back_mist", base+"09_back_mist.webp", 2, "screen", 0.15, 4.0, 0.11, 1.3, 0.55, 0.5),
				_layer("character", base+"02_character.webp", 3, "alpha", 0.35, 1.0, 0.0, 0.0, 1.0, 0.0),
				_layer("hand", base+"03_hand.webp", 4, "alpha", 0.45, 0.6, 0.0, 0.0, 1.0, 0.0),
				_layer("flame_base", base+"04_flame_base.webp", 5, "alpha", 0.55, 2.5, 0.9, 0.0, 0.85, 0.8, "flame"),
				_layer("flame_loop", "", 6, "add", 0.62, 3.0, 1.0, 0.7, 0.65, 1.05, "flame", base+"flame_loop", 16, 11.0),
				_layer("flame_middle", base+"05_flame_middle.webp", 7, "alpha", 0.68, 3.5, 1.3, 2.1, 0.7, 0.9, "flame"),
				_layer("flame_tips", base+"06_flame_tips.webp", 8, "alpha", 0.74, 4.5, 1.7, 4.0, 0.6, 0.8, "flame"),
				_layer("magic_threads", base+"07_magic_threads.webp", 9, "screen", 0.8, 5.0, 0.6, 0.4, 0.8, 0.85),
				_layer("foreground_mist", base+"08_foreground_mist.webp", 10, "screen", 0.9, 6.0, 0.14, 2.6, 0.4, 0.4),
			]
		"rinne_beacon_guard":
			layers = [
				_layer("background", base+"01_background.webp", 1, "alpha", 0.0, 2.0, 0.04, 0.0, 1.0, 0.3),
				_layer("atmosphere", base+"09_atmosphere.webp", 2, "screen", 0.12, 5.0, 0.08, 1.0, 0.55, 0.5),
				_layer("architecture", base+"02_architecture.webp", 3, "alpha", 0.25, 1.5, 0.0, 0.0, 1.0, 0.0),
				_layer("shield", base+"03_shield.webp", 4, "alpha", 0.45, 1.0, 0.0, 0.0, 1.0, 0.1),
				_layer("shield_loop", "", 5, "add", 0.55, 2.0, 0.8, 0.0, 0.55, 0.9, "pulse", base+"shield_loop", 12, 9.0),
				_layer("shield_refraction", base+"04_shield_refraction.webp", 6, "screen", 0.6, 2.5, 0.5, 1.8, 0.45, 0.75),
				_layer("magic_runes", base+"05_magic_runes.webp", 7, "screen", 0.68, 3.0, 0.45, 0.6, 0.85, 0.9, "pulse"),
				_layer("energy_ring", base+"06_energy_ring.webp", 8, "add", 0.74, 3.5, 0.6, 3.1, 0.38, 0.8, "pulse"),
				_layer("light_beam", base+"07_light_beam.webp", 9, "screen", 0.82, 4.0, 0.35, 0.2, 0.75, 0.85),
				_layer("foreground_dust", base+"08_foreground_dust.webp", 10, "screen", 0.92, 6.0, 0.2, 2.2, 0.45, 0.4),
			]
		"kaelen_iron_slash":
			layers = [
				_layer("background", base+"01_background.webp", 1, "alpha", 0.0, 2.0, 0.04, 0.0, 1.0, 0.3),
				_layer("back_smoke", base+"05_back_smoke.webp", 2, "screen", 0.15, 4.0, 0.12, 0.8, 0.5, 0.45),
				_layer("main_subject", base+"02_main_subject.webp", 3, "alpha", 0.4, 1.0, 0.0, 0.0, 1.0, 0.0),
				_layer("energy_fissures", base+"09_energy_fissures.webp", 4, "emission", 0.5, 1.5, 0.9, 0.0, 0.95, 1.1, "pulse"),
				_layer("crimson_energy", base+"04_crimson_energy.webp", 5, "screen", 0.58, 2.5, 1.1, 1.4, 0.7, 1.0, "flame"),
				_layer("ember_loop", "", 6, "add", 0.66, 3.5, 1.0, 0.3, 0.65, 1.1, "rise", base+"ember_loop", 12, 10.0),
				_layer("embers_far", base+"07_embers_far.webp", 7, "add", 0.72, 4.5, 0.7, 2.0, 0.6, 0.7, "rise"),
				_layer("metal_reflection", base+"03_metal_reflection.webp", 8, "screen", 0.8, 3.0, 0.55, 0.9, 0.9, 1.0),
				_layer("embers_near", base+"08_embers_near.webp", 9, "add", 0.88, 6.0, 1.4, 3.3, 0.85, 0.95, "rise"),
				_layer("blade_glint", base+"13_blade_glint.webp", 11, "screen", 0.9, 2.0, 0.7, 1.1, 0.85, 1.0, "pulse"),
				_layer("front_smoke", base+"06_front_smoke.webp", 10, "screen", 0.94, 6.5, 0.18, 1.7, 0.4, 0.4),
			]
		"vex_quick_dagger":
			layers = [
				_layer("background", base+"01_background.webp", 1, "alpha", 0.0, 2.0, 0.04, 0.0, 1.0, 1.18),
				_layer("back_smoke", base+"05_back_smoke.webp", 2, "screen", 0.15, 4.0, 0.13, 1.1, 0.5, 0.9),
				_layer("shadow_veil", base+"04_shadow_veil.webp", 3, "multiply", 0.3, 3.0, 0.5, 0.0, 0.30, 0.6),
				_layer("main_subject", base+"02_main_subject.webp", 4, "alpha", 0.4, 1.0, 0.0, 0.0, 1.0, 1.22),
				_layer("spectral_energy", base+"03_spectral_energy.webp", 5, "screen", 0.58, 2.5, 1.0, 0.5, 0.8, 1.1, "flame"),
				_layer("shadow_loop", "", 6, "add", 0.66, 3.5, 1.0, 1.9, 0.62, 1.1, "flame", base+"shadow_loop", 12, 10.0),
				_layer("spectral_fragments", base+"07_spectral_fragments.webp", 7, "add", 0.74, 5.0, 0.8, 2.8, 0.85, 0.9, "rise"),
				_layer("light_streaks", base+"08_light_streaks.webp", 8, "screen", 0.82, 4.0, 0.7, 0.2, 0.9, 1.0),
				_layer("magic_dust", base+"09_magic_dust.webp", 9, "add", 0.88, 5.5, 0.6, 3.6, 0.8, 0.85, "rise"),
				_layer("front_smoke", base+"06_front_smoke.webp", 10, "screen", 0.94, 6.5, 0.16, 2.4, 0.35, 0.8),
				_layer("dagger_glint", base+"13_dagger_glint.webp", 11, "screen", 0.9, 2.0, 0.8, 0.4, 0.95, 1.1, "pulse"),
			]
	if layers.is_empty() and (card_id in CLASS_B or card_id in CLASS_C or card_id in CLASS_D):
		# 5.16/5.18: camadas individuais por carta (ver NOTAS.md nos
		# assets); loop 12 quadros. Classe D: ritmo/opacidade discretos.
		var bcfg: Dictionary = card_cfg(card_id)
		var bcurve := String(bcfg.get("curve", "pulse"))
		var calm := bool(bcfg.get("calm", false))
		var spd := 0.45 if calm else 1.0
		var lop := 0.45 if calm else 0.70
		# 5.19: loops desenhados novos com opacidade calibrada por carta
		# (inspecao em staging): blood_vow massa forte, thousand_fangs
		# veus luminosos, execution esparso.
		match card_id:
			"kaelen_blood_vow": lop = 0.40
			"vex_thousand_fangs": lop = 0.62
			"kaelen_execution": lop = 0.85
		layers = [
			_layer("background", base+"01_background.webp", 1, "alpha", 0.0, 2.0, 0.04, 0.0, 1.0, 0.3),
			_layer("back_atmosphere", base+"02_back_atmosphere.webp", 2, "screen", 0.15, 4.0, 0.10 * spd, 0.9, 0.55, 0.6),
			_layer("main_subject", base+"03_main_subject.webp", 3, "alpha", 0.4, 1.0, 0.0, 0.0, 1.0, 0.0),
			_layer("energy_loop", "", 4, "add", 0.62, 3.0, spd, 0.4, lop, 1.05, bcurve, base+"energy_loop", 12, 6.0 if calm else 10.0),
			_layer("energy_glow", base+"04_energy_glow.webp", 5, "screen", 0.72, 3.5, 0.8, 1.6, 0.75, 0.95, bcurve),
			_layer("foreground", base+"05_foreground.webp", 6, "screen", 0.9, 6.0, 0.16 * spd, 2.4, 0.30 if calm else 0.45, 0.5),
			_layer("accent_glint", base+"06_accent_glint.webp", 7, "screen", 0.92, 2.0, 0.7, 0.2, 0.9, 1.0, "pulse"),
		]
	var light := {"light_color": Color(0.62, 0.35, 1.0), "light_strength": 0.5, "emission_strength": 0.45}
	match card_id:
		"sera_veil_flame":
			light = {"light_color": Color(0.62, 0.35, 1.0), "light_strength": 0.62, "emission_strength": 0.5}
		"rinne_beacon_guard":
			light = {"light_color": Color(0.45, 0.85, 0.95), "light_strength": 0.55, "emission_strength": 0.5}
		"kaelen_iron_slash":
			light = {"light_color": Color(1.0, 0.42, 0.22), "light_strength": 0.68, "emission_strength": 0.6}
		"vex_quick_dagger":
			light = {"light_color": Color(0.55, 1.0, 0.35), "light_strength": 0.72, "emission_strength": 0.55}
	if card_id in CLASS_B or card_id in CLASS_C or card_id in CLASS_D:
		var bcfg2: Dictionary = card_cfg(card_id)
		light = {"light_color": bcfg2.get("color", Color(0.62, 0.35, 1.0)),
			"light_strength": 0.6, "emission_strength": 0.55}
	var out := {"card_id": card_id, "layers": layers, "origin": energy_origin(card_id),
		"light_mask": base + "10_light_mask.webp", "emission_mask": base + "11_emission_mask.webp",
		"depth_map": base + "12_depth_map.webp", "class": classify(card_id)}
	out.merge(light)
	return out
