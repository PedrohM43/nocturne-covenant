# GDScript | scripts/ui/CardMotionProfiles.gd | Fases 5.10/5.11 — cartas vivas.
# Perfis orientados por dados (materialidade, perspectiva, ilustracao viva)
# e matematica pura de movimento, testavel sem cena. Nenhum asset e carregado
# aqui. TITLE_LUM/ENERGY_CENTER foram medidos das folhas-mestre das 38 artes
# (luminancia da faixa do titulo e centroide da energia saturada/brilhante).
class_name CardMotionProfiles
extends RefCounted

const PILOTS: Array[String] = ["rinne_beacon_guard", "kaelen_iron_slash", "sera_veil_flame", "vex_quick_dagger"]

const ALL_CARD_IDS: Array[String] = [
	"curse_nightmare_echo",
	"dark_tide_whisper",
	"extra_spare",
	"kaelen_blood_vow",
	"kaelen_cold_stance",
	"kaelen_crimson_sweep",
	"kaelen_dark_cleave",
	"kaelen_execution",
	"kaelen_final_verdict",
	"kaelen_iron_slash",
	"kaelen_spare",
	"rinne_anchor_pulse",
	"rinne_ash_bastion",
	"rinne_beacon_guard",
	"rinne_calm_breath",
	"rinne_contain_strike",
	"rinne_immortal_aegis",
	"rinne_scarlet_counter",
	"rinne_spare",
	"sera_abyss_pact",
	"sera_ash_rite",
	"sera_crimson_eclipse",
	"sera_dark_surge",
	"sera_nightmare_lance",
	"sera_occult_cloak",
	"sera_spare",
	"sera_veil_flame",
	"syn_anchored_blade",
	"syn_ash_oath",
	"syn_double_eclipse",
	"vex_broken_feint",
	"vex_quick_dagger",
	"vex_shadow_dance",
	"vex_spare",
	"vex_thousand_fangs",
	"vex_toxic_smile",
	"vex_venom_fan",
	"vex_zero_edge",
]

# Modos de ilustracao viva (uniform "mode" de card_living_art.gdshader).
const MODE_BEAM := 0    # Rinne: feixe/escudo, reflexo metalico, runas
const MODE_EMBER := 1   # Kaelen: brasas subindo, fissuras, fumaca
const MODE_FLAME := 2   # Sera: chama/nevoa ritualistica fluida
const MODE_WISP := 3    # Vex: veus espectrais, fragmentos, dissipacao
const MODE_ARCANE := 4  # Sinergia/neutro: filamentos arcanos
const MODE_ECHO := 5    # Maldicao/eco: instabilidade, glitch sutil

const HERO_PROFILES := {
	"rinne": {"mode": MODE_BEAM, "energy": Color(1.0, 0.82, 0.45), "tilt_deg": Vector2(7.0, 5.0),
		"lift": 40.0, "hover_scale": 1.26, "draw_dur": 0.40, "showcase": 0.24, "particle": "rinne",
		"living": 0.85, "flow": Vector2(0.35, -0.25), "sfx_hover": "chime"},
	"kaelen": {"mode": MODE_EMBER, "energy": Color(1.0, 0.36, 0.22), "tilt_deg": Vector2(8.0, 5.5),
		"lift": 44.0, "hover_scale": 1.28, "draw_dur": 0.34, "showcase": 0.20, "particle": "kaelen",
		"living": 1.0, "flow": Vector2(0.12, -1.0), "sfx_hover": "relic_tap"},
	"sera": {"mode": MODE_FLAME, "energy": Color(0.72, 0.45, 1.0), "tilt_deg": Vector2(9.0, 6.5),
		"lift": 48.0, "hover_scale": 1.30, "draw_dur": 0.42, "showcase": 0.27, "particle": "sera",
		"living": 1.15, "flow": Vector2(0.22, -0.85), "sfx_hover": "chime"},
	"vex": {"mode": MODE_WISP, "energy": Color(0.45, 1.0, 0.62), "tilt_deg": Vector2(10.0, 7.0),
		"lift": 46.0, "hover_scale": 1.29, "draw_dur": 0.30, "showcase": 0.17, "particle": "vex",
		"living": 0.95, "flow": Vector2(0.85, -0.35), "sfx_hover": "ui_click"},
	"neutral": {"mode": MODE_ARCANE, "energy": Color(0.65, 0.85, 1.0), "tilt_deg": Vector2(8.0, 6.0),
		"lift": 42.0, "hover_scale": 1.26, "draw_dur": 0.36, "showcase": 0.22, "particle": "neutral",
		"living": 0.8, "flow": Vector2(0.3, -0.6), "sfx_hover": "ui_click"},
}

# Pilotos e cartas com regiao protegida/foco proprios (UV 0..1 da arte).
# protect = Rect2(x, y, w, h) onde o deslocamento vivo e anulado
# (rostos, maos, anatomia, elementos rigidos).
const CARD_OVERRIDES := {
	"rinne_beacon_guard": {"focus": Vector2(0.24, 0.42), "protect": Rect2(0.34, 0.30, 0.34, 0.55), "living": 1.05, "effect": "feixe do farol varre + escudo ciano respira"},
	"kaelen_iron_slash": {"focus": Vector2(0.50, 0.78), "protect": Rect2(0.42, 0.05, 0.16, 0.62), "living": 1.10, "effect": "brasas sobem + fissuras do solo pulsam + glint na lamina"},
	"sera_veil_flame": {"focus": Vector2(0.64, 0.44), "protect": Rect2(0.02, 0.02, 0.46, 0.62), "living": 1.30, "effect": "chama violeta ondula sobre a mao protegida"},
	"vex_quick_dagger": {"focus": Vector2(0.72, 0.55), "protect": Rect2(0.30, 0.02, 0.52, 0.40), "living": 1.10, "effect": "veus verdes fluem ao longo da adaga + glint viaja"},
	"sera_occult_cloak": {"protect": Rect2(0.55, 0.02, 0.42, 0.45), "effect": "nevoa na barra do manto, rosto protegido"},
	"rinne_calm_breath": {"effect": "luz calma pulsa em ondas concentricas"},
	"kaelen_execution": {"effect": "brasas densas e fissura emissiva central"},
	"vex_shadow_dance": {"effect": "fragmentos espectrais dissipam nas bordas"},
	"curse_nightmare_echo": {"mode": MODE_ECHO, "energy": Color(0.85, 0.35, 1.0), "effect": "eco instavel com deslocamento fantasma"},
	"dark_tide_whisper": {"mode": MODE_ECHO, "energy": Color(0.4, 0.7, 1.0), "effect": "mare escura ondula em fluxo horizontal"},
}

const TITLE_LUM := {
	"curse_nightmare_echo": 0.126,
	"dark_tide_whisper": 0.114,
	"extra_spare": 0.165,
	"kaelen_blood_vow": 0.072,
	"kaelen_cold_stance": 0.075,
	"kaelen_crimson_sweep": 0.075,
	"kaelen_dark_cleave": 0.081,
	"kaelen_execution": 0.175,
	"kaelen_final_verdict": 0.083,
	"kaelen_iron_slash": 0.035,
	"kaelen_spare": 0.067,
	"rinne_anchor_pulse": 0.125,
	"rinne_ash_bastion": 0.270,
	"rinne_beacon_guard": 0.390,
	"rinne_calm_breath": 0.216,
	"rinne_contain_strike": 0.299,
	"rinne_immortal_aegis": 0.270,
	"rinne_scarlet_counter": 0.175,
	"rinne_spare": 0.166,
	"sera_abyss_pact": 0.080,
	"sera_ash_rite": 0.139,
	"sera_crimson_eclipse": 0.100,
	"sera_dark_surge": 0.093,
	"sera_nightmare_lance": 0.126,
	"sera_occult_cloak": 0.123,
	"sera_spare": 0.084,
	"sera_veil_flame": 0.070,
	"syn_anchored_blade": 0.163,
	"syn_ash_oath": 0.253,
	"syn_double_eclipse": 0.074,
	"vex_broken_feint": 0.071,
	"vex_quick_dagger": 0.053,
	"vex_shadow_dance": 0.023,
	"vex_spare": 0.041,
	"vex_thousand_fangs": 0.039,
	"vex_toxic_smile": 0.134,
	"vex_venom_fan": 0.079,
	"vex_zero_edge": 0.022,
}

const ENERGY_CENTER := {
	"curse_nightmare_echo": Vector2(0.703, 0.396),
	"dark_tide_whisper": Vector2(0.430, 0.229),
	"extra_spare": Vector2(0.681, 0.619),
	"kaelen_blood_vow": Vector2(0.498, 0.728),
	"kaelen_cold_stance": Vector2(0.532, 0.760),
	"kaelen_crimson_sweep": Vector2(0.194, 0.485),
	"kaelen_dark_cleave": Vector2(0.461, 0.572),
	"kaelen_execution": Vector2(0.500, 0.500),
	"kaelen_final_verdict": Vector2(0.454, 0.509),
	"kaelen_iron_slash": Vector2(0.406, 0.807),
	"kaelen_spare": Vector2(0.484, 0.418),
	"rinne_anchor_pulse": Vector2(0.496, 0.525),
	"rinne_ash_bastion": Vector2(0.434, 0.373),
	"rinne_beacon_guard": Vector2(0.235, 0.460),
	"rinne_calm_breath": Vector2(0.535, 0.426),
	"rinne_contain_strike": Vector2(0.463, 0.658),
	"rinne_immortal_aegis": Vector2(0.536, 0.306),
	"rinne_scarlet_counter": Vector2(0.618, 0.677),
	"rinne_spare": Vector2(0.525, 0.361),
	"sera_abyss_pact": Vector2(0.487, 0.225),
	"sera_ash_rite": Vector2(0.598, 0.459),
	"sera_crimson_eclipse": Vector2(0.515, 0.407),
	"sera_dark_surge": Vector2(0.488, 0.435),
	"sera_nightmare_lance": Vector2(0.408, 0.541),
	"sera_occult_cloak": Vector2(0.541, 0.422),
	"sera_spare": Vector2(0.556, 0.485),
	"sera_veil_flame": Vector2(0.637, 0.469),
	"syn_anchored_blade": Vector2(0.451, 0.560),
	"syn_ash_oath": Vector2(0.427, 0.640),
	"syn_double_eclipse": Vector2(0.427, 0.247),
	"vex_broken_feint": Vector2(0.530, 0.402),
	"vex_quick_dagger": Vector2(0.749, 0.548),
	"vex_shadow_dance": Vector2(0.618, 0.625),
	"vex_spare": Vector2(0.552, 0.527),
	"vex_thousand_fangs": Vector2(0.538, 0.595),
	"vex_toxic_smile": Vector2(0.562, 0.748),
	"vex_venom_fan": Vector2(0.765, 0.696),
	"vex_zero_edge": Vector2(0.284, 0.628),
}


static func profile_for(card_id: String, owner: String, card_type: String = "") -> Dictionary:
	var key := owner if HERO_PROFILES.has(owner) else "neutral"
	var p: Dictionary = (HERO_PROFILES[key] as Dictionary).duplicate()
	p["owner"] = key
	p["card_id"] = card_id
	p["focus"] = ENERGY_CENTER.get(card_id, Vector2(0.5, 0.45))
	p["protect"] = Rect2(0.30, 0.02, 0.40, 0.34)
	p["title_lum"] = float(TITLE_LUM.get(card_id, 0.12))
	p["effect"] = ""
	if card_type == "curse":
		p["mode"] = MODE_ECHO
	var ov: Dictionary = CARD_OVERRIDES.get(card_id, {})
	for k in ov.keys():
		p[k] = ov[k]
	if p["effect"] == "":
		match int(p["mode"]):
			MODE_BEAM: p["effect"] = "reflexo metalico e pulso de escudo/runas"
			MODE_EMBER: p["effect"] = "brasas e fissuras emissivas"
			MODE_FLAME: p["effect"] = "chama/nevoa ritualistica"
			MODE_WISP: p["effect"] = "veus espectrais e fragmentos"
			MODE_ECHO: p["effect"] = "eco instavel"
			_: p["effect"] = "filamentos arcanos"
	return p


# Forca do gradiente localizado atras do titulo a partir da luminancia medida.
# Cartas claras/douradas (Guarda do Farol 0,39) recebem faixa forte; cartas
# escuras quase nada. Nunca e uma camada escura global sobre a ilustracao.
static func title_shade_alpha(card_id: String) -> float:
	var lum := float(TITLE_LUM.get(card_id, 0.12))
	return clampf(0.62 + (lum - 0.08) * 1.15, 0.62, 0.92)


static func bezier(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	var it := 1.0 - t
	return a * (it * it) + b * (2.0 * it * t) + c * (t * t)


static func bezier_tangent(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	return (b - a) * (2.0 * (1.0 - t)) + (c - b) * (2.0 * t)


static func ease_out_cubic(t: float) -> float:
	return 1.0 - pow(1.0 - clampf(t, 0.0, 1.0), 3.0)


static func ease_in_out(t: float) -> float:
	t = clampf(t, 0.0, 1.0)
	return t * t * (3.0 - 2.0 * t)


# Overshoot controlado de acomodacao (compra/hover): passa do alvo e assenta.
static func ease_out_back(t: float, strength: float = 1.35) -> float:
	t = clampf(t, 0.0, 1.0)
	var u := t - 1.0
	return 1.0 + (strength + 1.0) * u * u * u + strength * u * u


# Inclinacao alvo (graus) a partir da posicao normalizada do cursor na carta
# (-1..1). Saturada e suave nas bordas para nao tremer nem inverter.
static func tilt_degrees(rel: Vector2, max_deg: Vector2) -> Vector2:
	var sx := tanh(clampf(rel.x, -1.4, 1.4) * 1.25)
	var sy := tanh(clampf(rel.y, -1.4, 1.4) * 1.25)
	return Vector2(sx * max_deg.x, sy * max_deg.y)


# Transformacao projetiva de UV usada pelo shader (espelho p/ testes):
# o lado inclinado para longe comprime; o proximo expande.
static func perspective_uv(uv: Vector2, tilt: Vector2) -> Vector2:
	var c := uv - Vector2(0.5, 0.5)
	var denom := 1.0 + tilt.x * c.x * 0.55 + tilt.y * c.y * 0.55
	return Vector2(0.5, 0.5) + c / maxf(0.55, denom)


# Leque da mao: rotacao (graus) e queda em arco por posicao normalizada.
static func fan_rotation_deg(norm: float, count: int) -> float:
	if count < 2:
		return 0.0
	var spread := clampf(2.2 + float(count) * 0.55, 3.0, 6.5)
	return clampf(norm, -1.0, 1.0) * spread


static func fan_arc_y(norm: float, count: int) -> float:
	if count < 2:
		return 0.0
	return norm * norm * clampf(6.0 + float(count) * 1.6, 8.0, 18.0)


# Cadencia de compra multipla: duracao individual e stagger limitados para
# a mao cheia nao travar (compra 260-420 ms, stagger 55-95 ms nominais).
static func draw_timing(count: int, base_dur: float) -> Dictionary:
	var stagger := 0.075
	if count > 4:
		stagger = maxf(0.045, 0.34 / float(count))
	return {"dur": clampf(base_dur, 0.26, 0.44), "stagger": stagger,
		"total": clampf(base_dur, 0.26, 0.44) + stagger * float(maxi(0, count - 1))}


# Rotacao do arrastar proporcional a velocidade horizontal (inercia visual).
static func drag_rotation_deg(velocity_x: float) -> float:
	return clampf(velocity_x * 0.016, -13.0, 13.0)


# Dissolucao da exaustao: limiar direcional 0..1 com borda emissiva.
static func dissolve_threshold(t: float) -> float:
	return ease_in_out(t) * 1.15 - 0.05


# Retencao do quadro final (correcao 5.10 da auditoria 5.9): derrotados e
# vitoriosos nao voltam ao repouso enquanto a transicao nao acontece.
static func hold_final_pose(act_kind: String, defeat_pending: bool, victory_delay: float) -> bool:
	if act_kind == "defeat" and defeat_pending:
		return true
	if act_kind == "victory" and victory_delay > 0.0:
		return true
	return false


# Escala de hover legivel sem sair da tela: 1,20-1,45x conforme espaco livre.
static func hover_scale(profile_scale: float, free_h: float, card_h: float) -> float:
	var fit := free_h / maxf(1.0, card_h)
	return clampf(minf(profile_scale, fit), 1.0, 1.45)
