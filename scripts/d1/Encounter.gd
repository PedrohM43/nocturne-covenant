extends RefCounted
## Encontro isolado (5.94D.3). O plano da própria BattleView determina custo,
## execução, dano, escudo, Vulnerável e Quebra de Tenacidade; os parâmetros da
## Suprema da Sera vêm de TownDB ("Réquiem do Véu Abissal").
const IDS := ["rinne_beacon_guard", "kaelen_iron_slash", "sera_veil_flame",
	"rinne_calm_breath", "kaelen_execution"]
const PREDATOR_HP := 74
const PARTY_HP := 116
const INTENTS := [12, 16, 10]
const MAX_EP := 7
const START_EP := 2
const REQUIEM_COST := 5
const MAX_STANCE := 4
const PREDATOR_TENACITY := 4
const BREAK_DAMAGE := 10

# Não adicionar a cena de batalha anterior à árvore, evitando seu HUD e _ready.
var rules := preload("res://scripts/ui/BattleView.gd").new()
var hand: Array = []
var deck: Array = []
var discard: Array = []
var turn := 1
var ap := 3
var ep: int = START_EP
var sera_stance: int = 0
var enemy: Dictionary
var pending := {}
var pending_requiem := {}

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and is_instance_valid(rules):
		rules.free()

func _is_legacy_film() -> bool:
	return OS.get_cmdline_user_args().has("--d1-film")

func _sera_ego_skill() -> Dictionary:
	var ch: Dictionary = TownDB.get_character("sera")
	var ego: Variant = ch.get("ego_skill", {})
	return ego if ego is Dictionary else {}

func reset() -> void:
	GameState.reset_campaign()
	GameState.selected_squad = ["rinne", "sera", "kaelen"]
	GameState.squad_hp = PARTY_HP
	GameState.squad_max_hp = PARTY_HP
	GameState.relics.clear()
	for who in GameState.selected_squad:
		GameState.stress[who] = 0
		GameState.potentials[who] = 0
		GameState.breakdown[who] = false
	var legacy_film := _is_legacy_film()
	enemy = {
		"hp": PREDATOR_HP,
		"max_hp": PREDATOR_HP,
		"name": "Predador da Espiral",
		"tenacity": 999 if legacy_film else PREDATOR_TENACITY,
		"max_tenacity": PREDATOR_TENACITY,
		"broken": false,
		"vulnerable": 0,
		"shield": 0,
		"action_cd": 999,
	}
	rules.enemies = [enemy]
	rules.squad_shield = 0
	rules.first_strike_used = false
	rules.turn_strike_used = false
	turn = 1
	ap = 3
	ep = START_EP
	sera_stance = 0
	pending = {}
	pending_requiem = {}
	hand.clear()
	deck.clear()
	discard.clear()
	for copy in 4:
		for id in IDS:
			deck.append(CardDB.make_card(id))
	_deal()
	# Reproduzir a mesma ordem durante a gravação. O jogo segue aleatório.
	var args := OS.get_cmdline_user_args()
	if legacy_film or args.has("--d1-requiem-film"):
		seed(594102)
	deck.shuffle()

func draw_cards(count: int) -> Array:
	var drawn: Array = []
	for _k in range(maxi(0, count)):
		if deck.is_empty():
			if discard.is_empty():
				break
			deck.assign(discard)
			discard.clear()
			deck.shuffle()
		var card: Dictionary = deck.pop_front()
		hand.append(card)
		drawn.append(card)
	return drawn

func _deal() -> void:
	draw_cards(maxi(0, 5 - hand.size()))

func over() -> bool:
	return int(enemy.hp) <= 0 or GameState.squad_hp <= 0

func intent() -> int:
	return INTENTS[(turn - 1) % INTENTS.size()]

func requiem_preview_damage() -> int:
	var ego := _sera_ego_skill()
	return int(ego.get("damage", 25)) + sera_stance * 2

func can_requiem() -> bool:
	if over() or not pending.is_empty() or not pending_requiem.is_empty():
		return false
	if GameState.is_in_breakdown("sera"):
		return false
	var cost := int(_sera_ego_skill().get("cost_ep", REQUIEM_COST))
	return ep >= cost

func state(busy: bool) -> Dictionary:
	var max_ten := int(enemy.get("max_tenacity", PREDATOR_TENACITY))
	var cur_ten := mini(int(enemy.get("tenacity", 0)), max_ten)
	var req_cost := int(_sera_ego_skill().get("cost_ep", REQUIEM_COST))
	return {
		"hp": GameState.squad_hp,
		"max_hp": PARTY_HP,
		"shield": rules.squad_shield,
		"stress": int(GameState.stress.sera),
		"turn": turn,
		"energy": ap,
		"enemy_hp": int(enemy.hp),
		"enemy_max": PREDATOR_HP,
		"intent": intent(),
		"deck": deck.size(),
		"busy": busy or over(),
		"ep": ep,
		"ep_max": MAX_EP,
		"requiem_cost": req_cost,
		"requiem_ready": can_requiem() and not busy,
		"sera_stance": sera_stance,
		"stance_max": MAX_STANCE,
		"requiem_damage_preview": requiem_preview_damage(),
		"enemy_tenacity": cur_ten,
		"enemy_tenacity_max": max_ten,
		"enemy_broken": bool(enemy.get("broken", false)),
		"enemy_vulnerable": int(enemy.get("vulnerable", 0)),
		"discard": discard.size(),
		"hand": hand.size(),
	}

func plan(i: int) -> Dictionary:
	return rules._plan_card(hand[i], 0)

func begin(i: int) -> bool:
	if over() or not pending.is_empty() or not pending_requiem.is_empty() or i < 0 or i >= hand.size():
		return false
	var p := plan(i)
	if ap < int(p.cost):
		return false
	var card: Dictionary = hand.pop_at(i)
	ap -= int(p.cost)
	ep = mini(MAX_EP, ep + 1)
	var owner := String(p.get("owner", card.get("owner", "")))
	if owner == "sera":
		sera_stance = mini(MAX_STANCE, sera_stance + 1)
	p["owner"] = owner
	p["id"] = String(card.get("id", ""))
	discard.append(card)
	pending = p
	return true

func contact() -> Dictionary:
	if pending.is_empty():
		return {}
	var p := pending
	pending = {}
	var prev_hp := int(enemy.hp)
	var legacy_film := _is_legacy_film()
	var broke := false
	var ten_total := 0
	var weak_any := false
	for hit in p.targets:
		var hit_breaks := bool(hit.get("breaks", false))
		var hit_ten := int(hit.get("tenacity", 0))
		if bool(hit.get("weak", false)):
			weak_any = true
		var cur_sh := int(enemy.get("shield", 0))
		if cur_sh > 0:
			var raw_dmg := BREAK_DAMAGE if hit_breaks else 0
			for h in hit.get("hits", []):
				raw_dmg += int(h)
			enemy["shield"] = maxi(0, cur_sh - raw_dmg)
		enemy["hp"] = int(hit.hp_after)
		if not legacy_film:
			if hit_ten > 0 and not bool(enemy.get("broken", false)):
				ten_total += hit_ten
				enemy["tenacity"] = maxi(0, int(enemy["tenacity"]) - hit_ten)
			if hit_breaks:
				enemy["tenacity"] = 0
				enemy["broken"] = true
				broke = true
		rules.first_strike_used = true
		rules.turn_strike_used = true
	rules.squad_shield += int(p.shield)
	var old_stress := int(GameState.stress.sera)
	if int(p.stress) != 0:
		GameState.add_stress(p.owner, int(p.stress))
	if int(p.stress_all) != 0:
		for member in GameState.selected_squad:
			GameState.add_stress(member, int(p.stress_all))
	return {
		"damage": prev_hp - int(enemy.hp),
		"shield": int(p.shield),
		"stress": int(GameState.stress.sera) - old_stress,
		"broke": broke,
		"broken": broke,
		"break_damage": BREAK_DAMAGE if broke else 0,
		"tenacity_dmg": ten_total,
		"weak": weak_any,
	}

func _apply_enemy_damage(amount: int) -> int:
	var cur_sh := int(enemy.get("shield", 0))
	var abs_sh := mini(cur_sh, amount)
	enemy["shield"] = cur_sh - abs_sh
	var hp_dmg := amount - abs_sh
	enemy["hp"] = maxi(0, int(enemy["hp"]) - hp_dmg)
	return hp_dmg

func begin_requiem() -> Dictionary:
	if not can_requiem():
		return {}
	var ego := _sera_ego_skill()
	var cost_ep := int(ego.get("cost_ep", REQUIEM_COST))
	var base_damage := int(ego.get("damage", 25))
	var vulnerable := int(ego.get("vulnerable", 3))
	var tenacity_dmg := int(ego.get("tenacity_dmg", 3))
	var draw_cnt := int(ego.get("draw", 2))
	var pips := sera_stance
	ep = maxi(0, ep - cost_ep)
	sera_stance = 0
	pending_requiem = {
		"name": String(ego.get("name", "Réquiem do Véu Abissal")),
		"cost_ep": cost_ep,
		"pips": pips,
		"base_damage": base_damage,
		"damage": base_damage + pips * 2,
		"vulnerable": vulnerable,
		"tenacity_dmg": tenacity_dmg,
		"draw": draw_cnt,
	}
	return pending_requiem.duplicate()

func resolve_requiem_impact() -> Dictionary:
	if pending_requiem.is_empty():
		return {}
	var r := pending_requiem
	pending_requiem = {}
	var prev_hp := int(enemy.get("hp", 0))
	var vuln_add := int(r.get("vulnerable", 3))
	var ten_req := int(r.get("tenacity_dmg", 3))
	var skill_raw := int(r.get("damage", 25))
	var draw_req := int(r.get("draw", 2))
	var pips := int(r.get("pips", 0))

	var ten_applied := 0
	var broke := false
	var break_dmg := 0
	var skill_dmg := 0
	var vuln_applied := 0

	if prev_hp > 0:
		# Ordem exata de BattleView.gd:3595-3597: Vulnerável -> Tenacidade/Quebra -> Dano da Suprema (sem 1.5x EXPOSTO).
		enemy["vulnerable"] = int(enemy.get("vulnerable", 0)) + vuln_add
		vuln_applied = vuln_add

		if not bool(enemy.get("broken", false)):
			var cur_ten := int(enemy.get("tenacity", 0))
			ten_applied = mini(ten_req, cur_ten)
			enemy["tenacity"] = maxi(0, cur_ten - ten_applied)
			if int(enemy["tenacity"]) == 0 and cur_ten > 0:
				broke = true
				enemy["broken"] = true
				break_dmg = _apply_enemy_damage(BREAK_DAMAGE)

		skill_dmg = _apply_enemy_damage(skill_raw)

	var drawn_cards := draw_cards(draw_req)
	var total_hp_dmg := prev_hp - int(enemy.get("hp", 0))

	return {
		"damage": total_hp_dmg,
		"skill_damage": skill_dmg,
		"break_damage": break_dmg,
		"broke": broke,
		"broken": broke,
		"pips": pips,
		"vulnerable_added": vuln_applied,
		"vulnerable_total": int(enemy.get("vulnerable", 0)),
		"tenacity_dmg": ten_applied,
		"tenacity_after": int(enemy.get("tenacity", 0)),
		"drawn_cards": drawn_cards,
	}

func counter() -> int:
	var amount := maxi(0, intent() - rules.squad_shield)
	rules.squad_shield = 0
	GameState.damage_squad(amount)
	enemy["vulnerable"] = maxi(0, int(enemy.get("vulnerable", 0)) - 1)
	if bool(enemy.get("broken", false)):
		enemy["broken"] = false
		enemy["tenacity"] = int(enemy.get("max_tenacity", PREDATOR_TENACITY))
	return amount

func next_turn() -> void:
	discard.append_array(hand)
	hand.clear()
	turn += 1
	ap = 3
	rules.turn_strike_used = false
	_deal()
