# GDScript | scripts/ui/CardInteractionController.gd | Fase 5.12
# Maquina de estados explicita da interacao com cartas + classificacao pura
# das zonas de soltura. Sem cena, sem assets: testavel isolado.
#
# Ciclo obrigatorio (correcao da auditoria 5.10, clique perdido):
#   IDLE -> HOVER -> PRESSED -> DRAGGING -> CONFIRMED/CANCELLED -> IDLE
# Toda transicao encerra o estado anterior; nenhum gesto termina com o
# botao "pressionado" residual nem com flag de consumo pendente.
class_name CardInteractionController
extends RefCounted

const ST_IDLE := 0
const ST_HOVER := 1
const ST_PRESSED := 2
const ST_DRAGGING := 3
const ST_CONFIRMED := 4
const ST_CANCELLED := 5

const STATE_NAMES := ["idle", "hover", "pressed", "dragging", "confirmed", "cancelled"]

# Zonas de soltura (5.12): soltar fora de zona valida CANCELA.
const ZONE_CANCEL := 0    # HUD, bordas, vazio sem indicacao, mao
const ZONE_ENEMY := 1     # carta direcionada sobre inimigo valido
const ZONE_AREA := 2      # carta de area sobre a zona dos inimigos
const ZONE_SQUAD := 3     # defensiva/suporte sobre a zona do esquadrao

var state: int = ST_IDLE
var card_idx: int = -1
var history: Array[String] = []


func state_name() -> String:
	return STATE_NAMES[state]


func _go(next: int, idx: int = -2) -> void:
	state = next
	if idx != -2:
		card_idx = idx
	history.append(STATE_NAMES[next])
	if history.size() > 32:
		history.pop_front()


func hover(idx: int) -> void:
	if state == ST_IDLE or state == ST_HOVER:
		_go(ST_HOVER, idx)


func unhover() -> void:
	if state == ST_HOVER:
		_go(ST_IDLE, -1)


func press(idx: int) -> void:
	# Um novo pressionar sempre comeca um gesto limpo, mesmo se o anterior
	# tiver sido cancelado: nada de estado residual entre gestos.
	_go(ST_PRESSED, idx)


func begin_drag() -> bool:
	if state != ST_PRESSED:
		return false
	_go(ST_DRAGGING)
	return true


# Encerra o arraste. Retorna true se confirmou. O chamador NAO deve consumir
# o evento de liberacao: ele precisa chegar ao botao para fechar o gesto
# (button_up/pressed suprimido), senao o controle fica pressionado e o
# proximo clique e perdido (bug click2 da auditoria).
func finish_drag(confirmed: bool) -> bool:
	_go(ST_CONFIRMED if confirmed else ST_CANCELLED)
	_go(ST_IDLE, -1)
	return confirmed


# Clique simples (sem arrastar): PRESSED -> CONFIRMED -> IDLE.
func finish_click() -> void:
	if state == ST_PRESSED or state == ST_HOVER:
		_go(ST_CONFIRMED)
	_go(ST_IDLE, -1)


func reset() -> void:
	_go(ST_IDLE, -1)


func is_dragging() -> bool:
	return state == ST_DRAGGING


# Classifica a soltura. enemy_rects/hero_rects em coordenadas globais do
# viewport; devolve {zone, enemy} com enemy = indice ou -1.
# - Dano/debuff direcionado: so confirma sobre um inimigo vivo destacado.
# - Area (aoe): confirma sobre qualquer inimigo ou dentro da zona explicita
#   que envolve os inimigos (a mesma desenhada durante o arraste).
# - Sem dano (defesa/suporte/cura/compra): confirma sobre a zona do
#   esquadrao (beneficiarios destacados).
# - Qualquer outro lugar (HUD, vida, menus, bordas, vazio, mao): cancela.
static func classify_drop(card: Dictionary, pos: Vector2,
		enemy_rects: Array, hero_rects: Array,
		area_zone: Rect2, squad_zone: Rect2) -> Dictionary:
	var dmg := int(card.get("damage", 0))
	var debuff := int(card.get("corrosion", 0)) > 0 or int(card.get("vulnerable", 0)) > 0
	var aoe := bool(card.get("aoe", false))
	if dmg > 0 or debuff:
		for ei in range(enemy_rects.size()):
			var r: Rect2 = enemy_rects[ei]
			if r.size.x > 0.0 and r.grow(14.0).has_point(pos):
				return {"zone": ZONE_ENEMY, "enemy": ei}
		if aoe and area_zone.size.x > 0.0 and area_zone.has_point(pos):
			return {"zone": ZONE_AREA, "enemy": -1}
		return {"zone": ZONE_CANCEL, "enemy": -1}
	for hr in hero_rects:
		var r2: Rect2 = hr
		if r2.size.x > 0.0 and r2.grow(14.0).has_point(pos):
			return {"zone": ZONE_SQUAD, "enemy": -1}
	if squad_zone.size.x > 0.0 and squad_zone.has_point(pos):
		return {"zone": ZONE_SQUAD, "enemy": -1}
	return {"zone": ZONE_CANCEL, "enemy": -1}


# Zona explicita que envolve um conjunto de retangulos (desenhada no arraste
# e usada na classificacao: o que o jogador ve e o que confirma).
static func zone_of(rects: Array, pad: float) -> Rect2:
	var out := Rect2()
	var first := true
	for r in rects:
		var rr: Rect2 = r
		if rr.size.x <= 0.0:
			continue
		if first:
			out = rr
			first = false
		else:
			out = out.merge(rr)
	if first:
		return Rect2()
	return out.grow(pad)


# Limite visual do arraste: o centro da carta (ja escalada/rotacionada) fica
# dentro da area segura do viewport. O cursor logico pode ir alem; a carta
# visual nao sai da tela (bug empty.png da auditoria).
static func clamp_drag_center(center: Vector2, card_size: Vector2,
		scale_v: Vector2, rotation_deg: float, viewport: Vector2,
		margin: float = 6.0) -> Vector2:
	var half := Vector2(absf(card_size.x * scale_v.x), absf(card_size.y * scale_v.y)) * 0.5
	# Caixa envolvente da carta rotacionada.
	var th := deg_to_rad(absf(rotation_deg))
	var ext := Vector2(
		half.x * cos(th) + half.y * sin(th),
		half.x * sin(th) + half.y * cos(th))
	var lo := ext + Vector2(margin, margin)
	var hi := viewport - ext - Vector2(margin, margin)
	if hi.x < lo.x:
		hi.x = lo.x
	if hi.y < lo.y:
		hi.y = lo.y
	return Vector2(clampf(center.x, lo.x, hi.x), clampf(center.y, lo.y, hi.y))
