extends Control

signal battle_finished(won: bool)
signal hud_dirty

var room_type: String = "combat" # "combat", "elite", "boss"
const LanternCue := preload("res://scripts/ui/LanternCue.gd")
var lantern: LanternCue
const CompanionCue := preload("res://scripts/ui/CompanionCue.gd")
var companions: CompanionCue

const SeraStage := preload("res://scripts/ui/SeraStage594B.gd")
const CAMPAIGN_STAGE_PATH := "res://scripts/d1/CampaignStage.gd"
const EGO_HOTKEYS := ["Q", "W", "E"]
var _sera_stage: SeraStage
var _campaign_stage_clip: Control = null
var _campaign_stage: Node = null
var _campaign_stage_last_view: Vector2 = Vector2.ZERO
var _campaign_stage_last_hero_xs: Array = []
var _campaign_stage_last_enemy_xs: Array = []
var _campaign_stage_anchors_ready: bool = false
var _suppress_legacy_cutin: bool = false
var _was_suprema_playing: bool = false
var _pending_stage_victory: bool = false
var _suprema_defer_hits: bool = false
var _suprema_impact_timer: float = 0.0
var _pending_suprema_hits: Array = []
# A Suprema ofensiva do trio usa a mesma apresentação diferida de uma carta.
var _suprema_contact: Dictionary = {}
const SUPREMA_VALUE_LAYER := 60
var _in_enemy_action: bool = false
var _enemy_hits: Array[Dictionary] = []
var _unshown_hits: Array[Dictionary] = []

const VFX523 := preload("res://scripts/ui/vfx/CombatVFX523.gd")
const AMBIENCE529 := preload("res://scripts/ui/vfx/ScenarioAmbience529.gd") # 5.29: atmosfera do cenario # 5.23: fundacao VFX com identidade
const MAX_HAND_LIMIT := 8
const BASE_DRAW := 5
const COMBO_MAX := 4
const MAX_EP := 7
# Dano fixo da quebra de Tenacidade (nao recebe o multiplicador de WEAK).
const BREAK_DAMAGE := 10
# === Tempos afinaveis da animacao de cartas (Etapa 5.2) ===
const CARD_DRAW_DUR := 0.36        # 5.10: compra material 300-420 ms por perfil
const CARD_DRAW_STAGGER := 0.075   # 5.10: cadencia 55-95 ms entre cartas compradas
const CARD_DRAW_MAX_TOTAL := 0.55  # Teto para maos grandes nao travarem
const CARD_HOVER_DUR := 0.11       # 5.10: resposta imediata 80-150 ms
const CARD_REFLOW_DUR := 0.19      # 5.10: retorno/acomodacao 140-230 ms
const CARD_PLAY_PREP := 0.21       # 5.10: showcase da carta real antes do trajeto
const CARD_PLAY_FLIGHT := 0.26     # 5.10: trajeto ate o contato da sequencia do heroi
const CARD_DISCARD_DUR := 0.34     # 5.10: carta real curva ate a pilha de descarte
const CARD_EXHAUST_DUR := 0.52     # 5.10: dissolucao shader na carta real exausta
const CARD_DRAG_THRESHOLD := 14.0  # px para virar arrastar (clique preservado)
const CARD_RESHUFFLE_DUR := 0.26   # Transferencia visual descarte -> compra
const CARD_DENY_DUR := 0.24        # Recusa por PA insuficiente

# Perfis adaptativos de iluminacao para as 38 ilustracoes (Etapa 5.7).
const DARK_CARD_IDS := {
	"vex_thousand_fangs": true, "vex_zero_edge": true, "kaelen_blood_vow": true,
	"vex_quick_dagger": true, "vex_spare": true, "vex_shadow_dance": true,
	"kaelen_spare": true, "dark_tide_whisper": true,
}
const BRIGHT_CARD_IDS := {
	"rinne_contain_strike": true, "rinne_calm_breath": true,
	"rinne_anchor_pulse": true, "rinne_ash_bastion": true,
}

var draw_pile: Array = []
var hand: Array = []
var discard_pile: Array = []
var exhaust_pile: Array = []

var enemies: Array = []
var energy: int = 3
var max_energy: int = 3
var ego_points: int = 2
var squad_shield: int = 0
var turn: int = 1
var combo: int = 0
var actions_used: int = 0
var turn_atk_bonus: int = 0
# Postura da Nevoa Negra (Kaelen pot3): +4 uma vez, no primeiro ataque.
var posture_strike_bonus: int = 0
# Consome uma unica vez por combate o bonus da Lanterna do Tumulo.
var first_strike_used: bool = false
# Consome uma unica vez por turno o bonus do Calice Rachado.
var turn_strike_used: bool = false
# Impactos com atraso dão cadencia visual aos golpes multiplos.
var impact_fx: Array = []
var vfx523_fx: Array = [] # 5.23: efeitos de identidade (impacto/escudo/cura/estados)
func _vfx523_q() -> float:
	return 0.35 if GameState.reduced_motion else 1.0
var hit_fx_window: float = 0.0
var hit_fx_idx: int = 0
var hit_shake_cd: float = 0.0
var auto_played: bool = false
var last_card_owner: String = ""
var selected_target: int = 0
var selected_card_idx: int = 0
var hovered_card_idx: int = -1
# Toque longo (mobile) ou pressao continua: mostra a postura de ataque sem jogar.
var _press_card_idx: int = -1
var _press_time: float = 0.0
var _press_previewed: bool = false
# Personagem em destaque: a carta sob o cursor acende o dono dela.
var _last_hover_owner: String = ""
var battle_over: bool = false
var syn_info: Dictionary = {}

# Pips de postura por personagem (0..4) e descontos de Ego pos-Reconstrucao Mental
var stance_pips: Dictionary = {}
var breakdown_echoes_needed: Dictionary = {}
var ego_discount: Dictionary = {}

# Acumulador de dano estilo CZN (fita vermelha inclinada no canto superior direito)
var combo_dmg_total: int = 0
var combo_dmg_timer: float = 0.0
var combo_dmg_pop: float = 0.0

# Cut-in de anime & Banner lateral de habilidade
var cutin_life: float = 0.0
var cutin_max_life: float = 0.72
# Congela o cut-in no pico para o print de QA (--cutin).
var cutin_hold: bool = false
var cutin_tex: Texture2D = null
var ego_seal_tex: Texture2D = null
var cutin_title: String = ""
var cutin_sub: String = ""
var cutin_owner_short: String = ""
var cutin_owner_id: String = ""
var cutin_accent: Color = UITokens.HP_ENEMY
# 5.26: cut-in dual de sinergia (segundo protagonista + convergencia).
var cutin_tex2: Texture2D = null
var cutin_accent2: Color = UITokens.HP_ENEMY
var cutin_owner_short2: String = ""
var cutin_canvas: Control = null
var _cutin_was_visible: bool = false
var _sheet_was_active: bool = false
var _shake_tween: Tween = null
var _hitstop_t: float = 0.0

var skill_cast_banner: String = ""
var _vertical_cue := false
var skill_cast_owner := ""
var skill_cast_color: Color = Color.CYAN
var skill_cast_life: float = 0.0

# UI Tuck-away durante animacoes de impacto
var ui_tuck_amount: float = 0.0
var anim_time: float = 0.0

# Nodes da interface
var top_hp_bar: ProgressBar
var top_hp_lbl: Label
var top_stress_bar: ProgressBar
var shield_lbl: Label
var syn_lbl: Label
var speed_btn: Button
var ep_val_lbl: Label
var ep_pips_box: HBoxContainer
var ego_btns_box: HBoxContainer
const Gothic := preload("res://scripts/d1/GothicBattleArt.gd")
var ap_center_lbl: Label
var hand_count_lbl: Label
var draw_gauge: PileGauge
var discard_gauge: PileGauge
var banner_lbl: Label
var hero_boxes: Array = []
var enemy_boxes: Array = []
var hand_area: Control
var card_nodes: Array = []
var bot_bar_root: Control
var left_ego_root: Control
var end_turn_btn: Button
var reward_modal: PanelContainer
var epiphany_modal: PanelContainer
var help_modal: PanelContainer
var modal_shade: ColorRect
var fx_canvas: Control
var _caption_canvas: Control
var _had_captions := false

# Particulas e VFX procedurais
var floaters: Array = []
var slash_fx: Array = []
var ring_fx: Array = []
var proj_fx: Array = []
var card_flash_fx: Array = []
var dust_particles: Array = []
var banner_life: float = 0.0
# VFX de execucao das cartas: cada familia e uma folha horizontal do Muse,
# carregada sob demanda e compartilhada entre os golpes.
const CARD_VFX := {
	"slash_ember": {"path": "res://assets/fx/slash_ember_sheet.webp", "frames": 6, "secs": 0.45, "size": 250.0},
	"slash_void": {"path": "res://assets/fx/card_slash_void.webp", "frames": 6, "secs": 0.52, "size": 260.0},
	"execute": {"path": "res://assets/fx/card_execute.webp", "frames": 6, "secs": 0.60, "size": 290.0},
	"blood": {"path": "res://assets/fx/card_blood.webp", "frames": 6, "secs": 0.55, "size": 270.0},
	"fire": {"path": "res://assets/fx/card_fire.webp", "frames": 6, "secs": 0.80, "size": 280.0},
	"void": {"path": "res://assets/fx/card_void.webp", "frames": 6, "secs": 0.78, "size": 280.0},
	"toxic": {"path": "res://assets/fx/card_toxic.webp", "frames": 6, "secs": 0.70, "size": 265.0},
	"dagger": {"path": "res://assets/fx/card_dagger.webp", "frames": 6, "secs": 0.50, "size": 245.0},
	"aegis": {"path": "res://assets/fx/card_aegis.webp", "frames": 6, "secs": 0.90, "size": 250.0},
	"mend": {"path": "res://assets/fx/card_mend.webp", "frames": 6, "secs": 0.90, "size": 245.0},
	# Morte do inimigo: carmesim no Ato 1, vazio no Ato 2. Sem a folha, o golpe
	# final continua sendo o corte de aco.
	"death_crimson": {"path": "res://assets/fx/death_crimson.webp", "frames": 6, "secs": 0.95, "size": 270.0},
	"death_abyss": {"path": "res://assets/fx/death_abyss.webp", "frames": 6, "secs": 0.95, "size": 270.0},
	# Ego skill: uma folha por personagem, no lugar da familia generica.
	"ego_kaelen": {"path": "res://assets/fx/ego_kaelen.webp", "frames": 6, "secs": 0.95, "size": 320.0},
	"ego_sera": {"path": "res://assets/fx/ego_sera.webp", "frames": 6, "secs": 0.95, "size": 320.0},
	"ego_rinne": {"path": "res://assets/fx/ego_rinne.webp", "frames": 6, "secs": 0.95, "size": 320.0},
	"ego_vex": {"path": "res://assets/fx/ego_vex.webp", "frames": 6, "secs": 0.95, "size": 320.0},
	# Tenacidade zerada: o selo dourado quebra antes do dano bonus.
	"break_seal": {"path": "res://assets/fx/break_seal.webp", "frames": 6, "secs": 0.75, "size": 360.0},
	# Vitoria: raios dourados abrindo atras do painel de recompensa.
	"victory_rays": {"path": "res://assets/fx/victory_rays.webp", "frames": 6, "secs": 1.10, "size": 560.0},
	# Derrota: o esquadrao vira cinzas antes da tela de resultado entrar.
	"defeat_ash": {"path": "res://assets/fx/defeat_ash.webp", "frames": 6, "secs": 1.15, "size": 560.0},
	# Epifania: o selo dourado racha antes do modal de escolha abrir.
	"epiphany": {"path": "res://assets/fx/epiphany.webp", "frames": 6, "secs": 0.95, "size": 520.0},
	# Chefe: coluna de luz e anel de choque, mais lento que a morte comum.
	"boss_death": {"path": "res://assets/fx/boss_death.webp", "frames": 6, "secs": 1.40, "size": 380.0},
	# Efeitos 5.4 de cartas (carregados sob demanda quando presentes em assets/fx/cards54).
	"card54_draw": {"path": "res://assets/fx/cards54/draw_glint.webp", "frames": 6, "secs": 0.22, "size": 150.0},
	"card54_dispatch": {"path": "res://assets/fx/cards54/dispatch.webp", "frames": 6, "secs": 0.19, "size": 150.0},
	"card54_contact": {"path": "res://assets/fx/cards54/contact.webp", "frames": 6, "secs": 0.24, "size": 210.0},
	"card54_discard": {"path": "res://assets/fx/cards54/discard.webp", "frames": 6, "secs": 0.20, "size": 140.0},
	"card54_exhaust": {"path": "res://assets/fx/cards54/exhaust.webp", "frames": 6, "secs": 0.36, "size": 180.0},
	# Efeitos 5.9 de cartas: 6 sequencias x 8 quadros integradas da ProducaoVisual57.
	"card59_manifest": {"path": "res://assets/fx/cards59/card_manifest_sheet.webp", "frames": 8, "secs": 0.42, "size": 190.0},
	"card59_activation": {"path": "res://assets/fx/cards59/card_activation_sheet.webp", "frames": 8, "secs": 0.36, "size": 200.0},
	"card59_disintegrate": {"path": "res://assets/fx/cards59/card_disintegrate_sheet.webp", "frames": 8, "secs": 0.40, "size": 170.0},
	"card59_exhaust": {"path": "res://assets/fx/cards59/card_exhaust_sheet.webp", "frames": 8, "secs": 0.46, "size": 190.0},
	"card59_rare": {"path": "res://assets/fx/cards59/card_rare_reveal_sheet.webp", "frames": 8, "secs": 0.55, "size": 230.0},
	"card59_combo": {"path": "res://assets/fx/cards59/card_combo_sheet.webp", "frames": 8, "secs": 0.44, "size": 210.0},
}
# Som por familia. As folhas dividem os streams sintetizados do AudioManager;
# sem entrada a familia fica muda e o som do golpe continua sendo o de sempre.
const VFX_SFX := {
	"slash_ember": "slash",
	"slash_void": "slash",
	"execute": "slash",
	"dagger": "slash",
	"blood": "slash",
	"fire": "stress",
	"void": "stress",
	"toxic": "stress",
	"aegis": "shield",
	"mend": "chime",
	"death_crimson": "stress",
	"death_abyss": "stress",
	"boss_death": "victory",
	"break_seal": "weak_break",
	"ego_kaelen": "ego_ult",
	"ego_sera": "ego_ult",
	"ego_rinne": "ego_ult",
	"ego_vex": "ego_ult",
}
# Mapa carta -> familia de VFX. Sem entrada, cai no tipo (ataque = corte, suporte = aegis).
const CARD_FX := {
	"kaelen_iron_slash": "slash_ember",
	"kaelen_crimson_sweep": "slash_ember",
	"rinne_contain_strike": "slash_ember",
	"rinne_scarlet_counter": "slash_ember",
	"syn_anchored_blade": "slash_ember",
	"kaelen_execution": "execute",
	"kaelen_final_verdict": "execute",
	"kaelen_blood_vow": "blood",
	"kaelen_dark_cleave": "slash_void",
	"dark_tide_whisper": "slash_void",
	"sera_veil_flame": "fire",
	"sera_ash_rite": "fire",
	"sera_crimson_eclipse": "fire",
	"sera_nightmare_lance": "void",
	"sera_dark_surge": "void",
	"sera_abyss_pact": "void",
	"vex_toxic_smile": "toxic",
	"vex_broken_feint": "toxic",
	"vex_venom_fan": "toxic",
	"vex_thousand_fangs": "toxic",
	"vex_shadow_dance": "toxic",
	"syn_double_eclipse": "toxic",
	"curse_nightmare_echo": "void",
	"vex_quick_dagger": "dagger",
	"vex_zero_edge": "dagger",
	"kaelen_cold_stance": "aegis",
	"sera_occult_cloak": "aegis",
	"rinne_beacon_guard": "aegis",
	"rinne_ash_bastion": "aegis",
	"rinne_immortal_aegis": "aegis",
	"syn_ash_oath": "aegis",
	"rinne_calm_breath": "mend",
	"rinne_anchor_pulse": "mend",
}
var vfx_cache: Dictionary = {}
var vfx_dbg_done: bool = false
# Ultimo disparo de som por familia: AOE spawna a mesma folha varias vezes no
# mesmo frame e sem isso o stream empilharia.
var vfx_sfx_at: Dictionary = {}
var sheet_fx: Array = []
var fly_canvas: Control
var _turns_qa_done: int = 0
# Carta jogada voando da mao ate o alvo: cada carta carrega a propria arte.
var card_fly: Array = []
# Somente apresentação. As regras já foram aplicadas por play_card.
var _contact: Dictionary = {}

var card_art_cache: Dictionary = {}
var card_back_tex: Texture2D = null
var focus_border_tex: Texture2D = null
var foil_mask_tex: Texture2D = null
var deny_cost_tex: Texture2D = null
var _card_uid_seq: int = 0
var _card_node_by_uid: Dictionary = {}
var _newly_drawn_uids: Dictionary = {}
var _rest_slot_rects: Array = []
var _hover_from_mouse: bool = false
var _ap_deny_t: float = 0.0
var _draw_gauge_pulse: float = 0.0
var _discard_gauge_pulse: float = 0.0
# Vitoria em duas partes: primeiro o clarão dourado, depois o painel/saida da sala.
var victory_delay: float = 0.0
var victory_is_boss: bool = false
# Derrota: mesma logica da vitoria — o VFX de cinzas toca antes da tela final.
var defeat_pending: bool = false
var defeat_delay: float = 0.0
var defeat_sent: bool = false
# 5.93.1 (D07): recompensa/epifania/fim de batalha exatamente uma vez.
var _reward_granted: bool = false
var _reward_claimed: bool = false
var _epiphany_claimed: bool = false
var _battle_finish_sent: bool = false
# PV da passada anterior: o palco reage a queda sem entrar na logica de dano.
var _last_squad_hp := -1
# Epifania: o selo racha no campo antes do modal de escolha abrir.
var _epiphany_pending: Dictionary = {}
var _epiphany_delay: float = 0.0
var sheet_canvas: Control
var card_frame_tex: Texture2D
var enemy_dais_tex: Texture2D
var turn_lbl: Label
var chain_pips: Array = []
var pile_overlay: Control
var pile_panel: PanelContainer
var pile_title_lbl: Label
var pile_hint_lbl: Label
var pile_grid: GridContainer
var pile_empty_lbl: Label
var pile_is_draw: bool = true

var _screenshot_done: bool = false
var _pile_qa_done: bool = false
var _frame_cnt: int = 0

# Palco chapado atras do campo; o retangulo acompanha a linha do meio.
var stage_layer: Control = null
var stage_glow: ColorRect = null
var _mid_row: HBoxContainer = null
# Ritmo em rad/s, amplitude da respiração, avanço e inclinação ao preparar.
const HERO_POSES := {
	"rinne":  Vector4(1.58, 1.8,  6.0, -1.0),
	"kaelen": Vector4(1.26, 2.0,  9.0,  2.2),
	"sera":   Vector4(1.42, 3.4,  5.0, -2.0),
	"vex":    Vector4(1.96, 2.4, 11.0,  3.2)
}
var _portrait_time := 0.0
var _portrait_rng := RandomNumberGenerator.new()
var _formation_shadow: TextureRect
var _heroes_row: HBoxContainer = null
var _enemies_row: HBoxContainer = null
var _stage_rect: Rect2 = Rect2()
var _battle_intro_t: float = 1.1
# Fase 5.9: Suprema em destaque (escurece os demais) e liberacao sincronizada.
var _ultimate_owner: String = ""
var _ultimate_release_t: float = -1.0
var _ultimate_kind: String = ""
# Fase 5.9: caches de molduras/overlays/particulas de carta (sob demanda).
var _card59_tex_cache: Dictionary = {}
# QA 5.9 (driver deterministico de cenarios/performance; somente apresentacao).
var _qa59: Dictionary = {}
var _qa59_frame_times: Array = []
var _qa59_last_usec: int = 0
var _victory_mood_active: bool = false
var _defeat_mood_active: bool = false
# Fases 5.10/5.11: arrastar, sombras/espessura, audio de hover e QA510.
var _drag_idx: int = -1
var _drag_active: bool = false
var _drag_start: Vector2 = Vector2.ZERO
var _drag_pos: Vector2 = Vector2.ZERO
var _drag_vel: Vector2 = Vector2.ZERO
var _drag_target_enemy: int = -1
var _drag_consumed_click: bool = false
var _suprema_cancelled_press := false
# Fase 5.12: maquina de estados, zonas de soltura, inspecao e fisica.
var _card_ctrl := CardInteractionController.new()
var _drag_zone: int = CardInteractionController.ZONE_CANCEL
var _inspect_view: CardInspectionView = null
var _inspect_idx: int = -1
var _last_hover_owner512: String = ""
var _card_shadow_by_uid: Dictionary = {}
var _hover_sfx_cd: float = 0.0
var _last_hover_sfx_idx: int = -1
var _qa510: Dictionary = {}
var _qa510_frame_times: Array = []
var _qa510_last_usec: int = 0
var _qa510_cursor: Vector2 = Vector2(-9999, -9999) # cursor sintetico do QA510
var _qa510_dragging: bool = false


func _ready() -> void:
	Sequence59.register_all()
	ego_seal_tex = ThemeUI.load_tex_safe("res://assets/ui/ego_seal.webp")
	card_frame_tex = ThemeUI.load_tex_safe("res://assets/ui/card_frame.webp")
	card_back_tex = ThemeUI.load_tex_safe("res://assets/ui/card_back.webp")
	focus_border_tex = ThemeUI.load_tex_safe("res://assets/ui/cards54/focus_border.png")
	foil_mask_tex = ThemeUI.load_tex_safe("res://assets/ui/cards54/foil_mask.png")
	deny_cost_tex = ThemeUI.load_tex_safe("res://assets/ui/cards54/deny_cost.png")
	enemy_dais_tex = ThemeUI.load_tex_safe("res://assets/ui/enemy_dais.webp")
	syn_info = GameState.get_squad_synergy_summary()
	for cid in GameState.selected_squad:
		var k := String(cid)
		var pot_lvl := GameState.get_potential_level(k)
		stance_pips[k] = 2 if (k == "kaelen" and pot_lvl >= 3) else 0
		breakdown_echoes_needed[k] = GameState.breakdown_echoes_remaining(k)
		ego_discount[k] = 0
	_setup_enemies()
	_setup_deck()
	_build_ui()
	if GameState.in_lantern_battle():
		lantern = LanternCue.new()
		add_child(lantern)
		lantern.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	elif not GameState.in_prologue_battle() and is_instance_valid(_campaign_stage):
		companions = CompanionCue.new()
		add_child(companions)
		companions.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_build_pile_modal()
	_inspect_view = CardInspectionView.new()
	_inspect_view.z_index = 55
	add_child(_inspect_view)
	_inspect_view.closed.connect(func(): _inspect_idx = -1)
	# Pre-aquecimento enxuto: apenas folhas leves de carta e familias do baralho ativo.
	# Folhas pesadas de Suprema (ego_*) carregam sob demanda para economizar VRAM.
	var warm_keys: Dictionary = {
		"card54_draw": true, "card54_dispatch": true, "card54_contact": true,
		"card54_discard": true, "card54_exhaust": true, "aegis": true,
	}
	for c_init in draw_pile:
		warm_keys[_card_vfx_key(c_init)] = true
	for fk in warm_keys.keys():
		_vfx_frames(String(fk))
	_start_battle()
	_qa59_setup()
	_qa510_setup()


func _process(delta: float) -> void:
	_frame_cnt += 1
	_qa59_tick(delta)
	_qa510_tick(delta)
	_sync_stage()
	_sync_campaign_stage_layout()
	var suprema_active := _is_suprema_blocking_input()
	if lantern != null:
		lantern.visible = not suprema_active
	if companions != null:
		companions.advance(delta, suprema_active or _speech_covered(), battle_over or defeat_pending or GameState.squad_hp <= 0)
	if _suprema_impact_timer > 0.0:
		_suprema_impact_timer = maxf(0.0, _suprema_impact_timer - delta)
		if _suprema_impact_timer <= 0.0:
			_flush_pending_suprema_hits()
	if suprema_active:
		ui_tuck_amount = 1.0
		_was_suprema_playing = true
	elif _was_suprema_playing:
		_was_suprema_playing = false
		_suppress_legacy_cutin = false
		_flush_pending_suprema_hits()
		if is_instance_valid(_caption_canvas):
			_caption_canvas.z_index = 0
		if _pending_stage_victory:
			_pending_stage_victory = false
			if _campaign_stage != null and _campaign_stage.has_method("play_victory"):
				_campaign_stage.call("play_victory")
				_hold_bell_release()
	# Toque longo: abre a inspecao ampliada sem jogar a carta ao soltar.
	if _press_card_idx >= 0 and not _press_previewed and not _drag_active:
		_press_time += delta
		if _press_time >= 0.35:
			_press_previewed = true
			if _press_card_idx < hand.size() and not battle_over:
				hovered_card_idx = _press_card_idx
				_open_inspection(_press_card_idx)
	if OS.get_cmdline_args().has("--ui-dump") and (_frame_cnt == 16 or _frame_cnt == 24):
		_dump_ui_geometry()
	if GameState.cli_hover_card >= 0 and _frame_cnt >= 6 and hovered_card_idx != GameState.cli_hover_card:
		if GameState.cli_hover_card < hand.size():
			hovered_card_idx = GameState.cli_hover_card
	if GameState.cli_open_pile != "" and not _pile_qa_done and _frame_cnt >= 8:
		_pile_qa_done = true
		_open_pile_modal(GameState.cli_open_pile == "draw")
	if GameState.cli_play_first and not auto_played and _frame_cnt >= 24:
		auto_played = true
		var forced_id := GameState.cli_force_card
		for i in range(hand.size()):
			if _effective_card_cost(hand[i]) > energy:
				continue
			if forced_id != "":
				if String(hand[i].get("id", "")) == forced_id:
					play_card(i)
					break
			elif int(hand[i].get("damage", 0)) > 0:
				play_card(i)
				break
	if GameState.cli_show_reward and not auto_played and _frame_cnt >= 24:
		auto_played = true
		_on_victory()
	if OS.get_cmdline_args().has("--kill-first") and not auto_played and _frame_cnt >= 24:
		auto_played = true
		if not enemies.is_empty():
			_deal_enemy_damage(0, int(enemies[0]["hp"]) + int(enemies[0]["shield"]), false)
	# QA de morte de chefe: marca o alvo como boss e mata com o pipeline normal.
	if OS.get_cmdline_args().has("--boss-qa") and not auto_played and _frame_cnt >= 24:
		auto_played = true
		if not enemies.is_empty():
			enemies[0]["tier"] = "boss"
			_deal_enemy_damage(0, int(enemies[0]["hp"]) + int(enemies[0]["shield"]), false)
	# QA generica de folha: --fx <chave> isola o VFX sem passar pela carta.
	# Dispara cedo (frame 4) para a captura em 40 cair no meio do efeito.
	if GameState.cli_fx_key != "" and not auto_played and _frame_cnt >= 4:
		auto_played = true
		var fx_at := _enemy_anchor(0) if not enemies.is_empty() else Vector2(640, 300)
		_spawn_card_vfx(GameState.cli_fx_key, fx_at + Vector2(0, -6), 290.0)
	# QA de turno: encerra N turnos (um a cada 24 frames) para ver telegrafia/acoes.
	if GameState.cli_end_turns > _turns_qa_done and not battle_over and _frame_cnt >= 24 * (_turns_qa_done + 1):
		_turns_qa_done += 1
		end_turn()
	# QA de derrota: derruba o esquadrao para capturar o veu e as cinzas.
	if OS.get_cmdline_args().has("--defeat-qa") and not auto_played and _frame_cnt >= 24:
		auto_played = true
		GameState.squad_hp = 0
		_on_defeat()
	# QA do dano: tira PV do esquadrao para ver o tranco e o clarao.
	if OS.get_cmdline_args().has("--squad-hit-qa") and not auto_played and _frame_cnt >= 24:
		auto_played = true
		GameState.squad_hp = maxi(1, int(GameState.squad_hp) - 30)
	# QA do guia: abre o painel de ajuda pautado sobre o palco.
	if OS.get_cmdline_args().has("--help-qa") and not auto_played and _frame_cnt >= 24:
		auto_played = true
		_set_help_visible(true)
	# QA de epifania: racha o selo no campo e abre o modal em seguida.
	if OS.get_cmdline_args().has("--epiphany-qa") and not auto_played and _frame_cnt >= 24:
		auto_played = true
		if not hand.is_empty():
			_epiphany_pending = hand[0]
			_epiphany_delay = 0.10
			_spawn_card_vfx("epiphany", Vector2(size.x * 0.5, size.y * 0.45), 520.0)
	# QA visual: contador de acao antecipada em 1 para a telegrafia aparecer.
	if GameState.cli_wind_up and _frame_cnt >= 6:
		for e_wind in enemies:
			if int(e_wind["hp"]) > 0:
				e_wind["action_cd"] = 1
	if GameState.cli_cutin and not auto_played and _frame_cnt >= 4:
		auto_played = true
		if OS.get_cmdline_user_args().has("--cutin-synergy"):
			_trigger_anime_cutin("kaelen", "Juramento das Cinzas", "SINERGIA", "determined", 0.85, "rinne")
		else:
			_trigger_anime_cutin("kaelen", "MANIFESTAÇÃO DO EGO", "CARDEAL DO AÇO") # QA 5.65: portugues, sem nome duplicado
		cutin_life = cutin_max_life * 0.55
		cutin_hold = true
	var spd: float = GameState.battle_speed
	var dt: float = delta * spd
	anim_time += dt

	# Vitoria: espera o clarao dourado (e eventual Suprema letal) terminar antes de abrir painel ou sair da sala.
	if victory_delay > 0.0:
		if GameState.cli_selftest_target == "" and (_is_suprema_blocking_input() or not _latest_cue().is_empty()):
			victory_delay = maxf(0.25 * maxf(spd, 0.5), victory_delay - dt)
		else:
			victory_delay = maxf(0.0, victory_delay - dt)
			if victory_delay <= 0.0:
				if victory_is_boss:
					_emit_battle_finished_once(true)
				else:
					_open_reward_modal()

	# Derrota: as cinzas assentam antes da tela de resultado entrar.
	if defeat_pending:
		defeat_delay = maxf(0.0, defeat_delay - dt)
		if defeat_delay <= 0.0 and not defeat_sent:
			defeat_sent = true
			_emit_battle_finished_once(false)

	# Epifania: espera o selo rachar antes de abrir o modal de escolha.
	if _epiphany_delay > 0.0 and not _epiphany_pending.is_empty():
		_epiphany_delay = maxf(0.04 if not _latest_cue().is_empty() else 0.0, _epiphany_delay - dt)
		if _epiphany_delay <= 0.0:
			var pending_card := _epiphany_pending
			_epiphany_pending = {}
			_open_epiphany_choice(pending_card)

	if banner_life > 0.0:
		banner_life = maxf(0.0, banner_life - dt)
		if banner_life <= 0.0 and banner_lbl != null:
			banner_lbl.visible = false

	if combo_dmg_timer > 0.0 and _suprema_contact.is_empty():
		combo_dmg_timer = maxf(0.0, combo_dmg_timer - dt)
		if combo_dmg_timer <= 0.0:
			combo_dmg_total = 0
	if combo_dmg_pop > 0.0:
		combo_dmg_pop = maxf(0.0, combo_dmg_pop - dt * 4.5)

	if cutin_life > 0.0 and not cutin_hold:
		cutin_life = maxf(0.0, cutin_life - dt)
	# Hitstop visual localizado (24-58 ms): congela brevemente apenas poses/recuo/folhas de impacto,
	# sem travar entrada, audio, RNG, timers de regras ou voos de cartas.
	var vis_dt := dt
	if _hitstop_t > 0.0:
		_hitstop_t = maxf(0.0, _hitstop_t - delta)
		if not GameState.reduced_motion:
			vis_dt = 0.0
	if skill_cast_life > 0.0:
		skill_cast_life = maxf(0.0, skill_cast_life - dt)
	if _ultimate_release_t >= 0.0:
		_ultimate_release_t -= dt
		if _ultimate_release_t < 0.0 and _ultimate_owner != "":
			_trigger_hitstop(0.05)
			_shake_screen(7.0 if _ultimate_kind == "support" else 11.0)
			_spawn_card59_particles(_hero_anchor(_ultimate_owner), _ultimate_owner, 18, 1.5)
			_ultimate_owner = ""
	if ui_tuck_amount > 0.0:
		ui_tuck_amount = maxf(0.0, ui_tuck_amount - dt * 2.8)

	# Respiração independente do multiplicador de velocidade da batalha.
	_portrait_time += delta
	_battle_intro_t = maxf(0.0, _battle_intro_t - delta)
	var red_motion := GameState.reduced_motion
	var stage_paused := not is_visible_in_tree()
	var hover_owner := ""
	if not battle_over and hovered_card_idx >= 0 and hovered_card_idx < hand.size():
		var hc: Dictionary = hand[hovered_card_idx]
		var owner := String(hc.get("owner", "neutral"))
		if energy >= _effective_card_cost(hc) and GameState.selected_squad.has(owner):
			hover_owner = owner
	if hover_owner != _last_hover_owner:
		_last_hover_owner = hover_owner
		if hover_owner != "" and hover_owner != "neutral":
			_animate_hero_highlight(hover_owner)
		if _campaign_stage != null and _campaign_stage.has_method("set_hero_focus"):
			_campaign_stage.call("set_hero_focus", hover_owner)
	_hover_sfx_cd = maxf(0.0, _hover_sfx_cd - delta)
	if hovered_card_idx != _last_hover_sfx_idx:
		_last_hover_sfx_idx = hovered_card_idx
		if hovered_card_idx >= 0 and hovered_card_idx < hand.size() and _hover_sfx_cd <= 0.0 and not red_motion:
			var hprof := CardMotionProfiles.profile_for(String(hand[hovered_card_idx].get("id", "")),
				String(hand[hovered_card_idx].get("owner", "neutral")))
			_battle_sound(String(hprof.get("sfx_hover", "ui_click")))
			_hover_sfx_cd = 0.22
	var hp_now := visible_hp()
	var squad_hit := _last_squad_hp >= 0 and hp_now < _last_squad_hp
	_last_squad_hp = hp_now
	var lead := 1
	var lead_weight := 0.0
	for idx in range(hero_boxes.size()):
		var hb: Dictionary = hero_boxes[idx]
		var cid := String(hb["cid"])
		var dash_x := float(hb.get("dash_x", 0.0))
		hb["dash_x"] = move_toward(dash_x, 0.0, dt * 620.0)
		var hold := maxf(0.0, float(hb.get("atk_hold", 0.0)) - dt)
		hb["atk_hold"] = hold
		var focus_t := 1.0 if (cid == hover_owner or hold > 0.0) else 0.0
		var glow := lerpf(float(hb.get("glow", 0.0)), focus_t, clampf(dt * 9.0, 0.0, 1.0))
		hb["glow"] = glow
		if glow > maxf(0.1, lead_weight):
			lead = idx
			lead_weight = glow
		var port: TextureRect = hb.get("port")
		var idle_frames: Array = hb.get("idle_frames", [])
		if port != null:
			port.pivot_offset = Vector2(port.size.x * 0.5, port.size.y)
			# Fallback sem cutout: flipbook antigo, so com o dono em foco.
			if not idle_frames.is_empty():
				var idle_on := cid == hover_owner or hold > 0.0
				if idle_on != bool(hb.get("idle_on", false)):
					hb["idle_on"] = idle_on
					hb["idle_t"] = 0.0
					hb["idle_idx"] = 0
					port.texture = idle_frames[0]
				if idle_on:
					hb["idle_t"] = float(hb.get("idle_t", 0.0)) + delta
					if float(hb["idle_t"]) >= 0.25:
						hb["idle_t"] = float(hb["idle_t"]) - 0.25
						hb["idle_idx"] = (int(hb.get("idle_idx", 0)) + 1) % idle_frames.size()
						port.texture = idle_frames[int(hb["idle_idx"])]
		if port != null:
			var stance_target := 1.0 if (cid == hover_owner or hold > 0.0) else 0.0
			var stance := lerpf(float(hb.get("stance", 0.0)), stance_target, clampf(dt * 11.0, 0.0, 1.0))
			var stance_d := absf(stance - float(hb.get("stance_prev", stance)))
			hb["stance_prev"] = stance
			hb["echo"] = lerpf(float(hb.get("echo", 0.0)), clampf(stance_d * 6.0, 0.0, 0.22), clampf(dt * 26.0, 0.0, 1.0))
			hb["stance"] = stance
			var cue := hb["cue"] as TextureRect
			cue.modulate.a = stance * (0.45 if _campaign_stage != null else 1.0)
			var mbadge: Control = hb.get("mark_badge", null)
			if mbadge != null and mbadge.visible:
				mbadge.modulate.a = 1.0 if red_motion else (0.86 + 0.14 * sin(anim_time * 5.2))
			var hit := maxf(0.0, float(hb.get("hit", 0.0)) - dt * 3.4)
			var stress_now := int(GameState.stress.get(cid, 0))
			var stress_seen := int(hb.get("stress_seen", stress_now))
			if stress_now > stress_seen:
				hit = maxf(hit, 0.55)
			hb["stress_seen"] = stress_now
			if squad_hit:
				hit = 1.0
			hb["hit"] = hit
			var dim_target := 1.0
			if hover_owner != "" and cid != hover_owner and hold <= 0.0:
				dim_target = 0.78
			if _ultimate_owner != "" and cid != _ultimate_owner:
				dim_target = minf(dim_target, 0.52)
			# Exaustao persistente 5.9: estresse critico/colapso em repouso
			# mostra a postura cansada (sem travar cartas nem regras).
			if not battle_over and (stress_now >= 85 or GameState.is_in_breakdown(cid)) \
					and String(hb.get("act_state", "rest")) in ["rest", "focus"] \
					and hover_owner != cid:
				_set_hero_act(hb, "reaction", "exhaustion", Sequence59.duration(cid, "exhaustion") * 1.6)
			var dim := lerpf(float(hb.get("dim", 1.0)), dim_target, clampf(dt * 8.0, 0.0, 1.0))
			hb["dim"] = dim

			var pain := maxf(0.0, float(hb.get("pain", 0.0)) - delta)
			if squad_hit:
				pain = CharacterExpressions.hurt_duration(cid)
			hb["pain"] = pain
			var rec_t := maxf(0.0, float(hb.get("recovery_t", 0.0)) - delta)
			var epi_t := maxf(0.0, float(hb.get("epiphany_t", 0.0)) - delta)
			var fric_t := maxf(0.0, float(hb.get("friction_t", 0.0)) - delta)
			hb["recovery_t"] = rec_t
			hb["epiphany_t"] = epi_t
			hb["friction_t"] = fric_t
			var acting := focus_t > 0.0 or (skill_cast_life > 0.0 and skill_cast_owner == cid)
			var mood := CharacterExpressions.resolve_combat_mood(cid, pain, acting, {
				"intro": _battle_intro_t,
				"recovery": rec_t,
				"epiphany": epi_t,
				"friction": fric_t,
				"victory": _victory_mood_active,
				"defeat": _defeat_mood_active,
			})
			hb["mood"] = mood
			var pres: CharacterPresentation = hb.get("pres") as CharacterPresentation
			if pres != null:
				pres.set_mood(mood, false)
				pres.step(delta, stance, clampf(float(stress_now) / 100.0, 0.0, 1.0), stage_paused, idle_frames.is_empty())

			var act_state := String(hb.get("act_state", "rest"))
			var act_dur := maxf(0.05, float(hb.get("act_dur", 0.35)))
			var act_t := float(hb.get("act_t", 1.0))
			if act_state != "rest" and act_state != "focus":
				act_t += vis_dt / act_dur
				if act_t >= 1.0:
					# Correcao 5.10 (auditoria 5.9): o quadro final de derrota/
					# vitoria e retido ate a transicao; ninguem volta ao repouso
					# com defeat_pending ativo ou victory_delay correndo.
					if CardMotionProfiles.hold_final_pose(String(hb.get("act_kind", "")), defeat_pending, victory_delay):
						hb["act_t"] = 0.999
					else:
						hb["act_state"] = "focus" if cid == hover_owner else "rest"
						hb["act_t"] = 0.0
						hb["act_kind"] = ""
						hb["act_priority"] = 0
				else:
					hb["act_t"] = act_t
			else:
				hb["act_state"] = "focus" if cid == hover_owner else "rest"
			hb["block_t"] = maxf(0.0, float(hb.get("block_t", 0.0)) - dt)
			hb["stress_t"] = maxf(0.0, float(hb.get("stress_t", 0.0)) - dt)

			var pmat := port.material as ShaderMaterial
			var flash_val := clampf(hit * 0.45, 0.0, 0.62)
			if float(hb.get("block_t", 0.0)) > 0.0:
				flash_val = maxf(flash_val, 0.22 * (float(hb["block_t"]) / 0.34))
			if pmat != null and idle_frames.is_empty():
				pmat.set_shader_parameter("focus", stance)
				pmat.set_shader_parameter("dim", dim)
				pmat.set_shader_parameter("flash", flash_val)
				# Um único relógio para o gesto, o desenho de ação e o impacto.
				var gesture := Vector3.ZERO
				var uses_motion_assets := pres != null and (pres.rig_active or CharacterExpressions.has_action_poses(cid))
				if not red_motion and not uses_motion_assets and hb.get("act_state", "") == "action" and mood == "determined":
					var t := float(hb["act_t"])
					var strength := sin(t * PI)
					var tilt := -0.065 if cid == "sera" else (0.095 if cid == "vex" else 0.055)
					gesture.x = tilt * sin(t * TAU) * strength
					gesture.y = sin((t - 0.12) * TAU) * strength
					if hb["act_kind"] == "attack" and port.has_meta("action_art"):
						gesture.z = smoothstep(0.09, 0.31, t) * (1.0 - smoothstep(0.68, 0.96, t))
				pmat.set_shader_parameter("gesture", gesture)
			else:
				port.modulate = Color(dim, dim, dim, 1.0)
			_pose_hero(hb, idx, stance, dash_x, hit)
			var legacy_alpha := 0.0 if _campaign_stage != null else 1.0
			if pres != null and idle_frames.is_empty():
				pres.sync_stage_state(
					String(hb.get("act_state", "rest")),
					String(hb.get("act_kind", "")),
					float(hb.get("act_t", 0.0)),
					act_dur,
					dim,
					flash_val,
					stance,
					legacy_alpha
				)
			if _campaign_stage != null:
				port.self_modulate.a = 0.0
				if pmat != null:
					pmat.set_shader_parameter("alpha_mul", 0.0)
				if pres != null:
					pres.modulate.a = 0.0
			var backlight: TextureRect = hb.get("backlight")
			if backlight != null:
				if _campaign_stage != null:
					backlight.visible = false
				else:
					var life := 1.0 if red_motion else (1.0 + 0.14 * sin(anim_time * 0.9 + float(idx) * 2.1))
					backlight.modulate = Color(1, 1, 1,
						(1.0 + 0.70 * stance) * life * lerpf(0.55, 1.0, dim))
			var after: TextureRect = hb.get("after")
			if after != null:
				if _campaign_stage != null:
					after.visible = false
				else:
					# Rastro atras, menor em alfa: le como o corpo passando (desligado em Movimento Reduzido).
					var trail := 0.0 if red_motion else maxf(float(hb.get("echo", 0.0)), float(hb.get("act_echo", 0.0)))
					after.visible = trail > 0.01
					after.pivot_offset = port.pivot_offset
					var trail_dx := -18.0 * maxf(stance, float(hb.get("act_echo", 0.0)) * 3.0)
					after.position = port.position + Vector2(trail_dx, 0.0)
					after.rotation = port.rotation
					after.scale = port.scale
					var ac: Color = hb.get("accent", UITokens.ACCENT)
					var amat := after.material as ShaderMaterial
					if amat != null:
						amat.set_shader_parameter("tint", ac)
						amat.set_shader_parameter("alpha_mul", trail * dim)
					else:
						after.modulate = Color(ac.r, ac.g, ac.b, trail * dim)
			if cid == "sera" and _sera_stage != null:
				_sera_stage.place(hb["figure"].size, red_motion, stance, dim, flash_val, squad_hit)
				port.visible = not _sera_stage.visible
				if pres != null:
					pres.visible = port.visible
				if after != null and not port.visible:
					after.hide()

	# Ordenar só a arte, sem alterar o trio, os atalhos ou a camada dos modais.
	if lead < hero_boxes.size():
		var front: Control = hero_boxes[lead]["figure"]
		if front.get_index() != hero_boxes.size() - 1:
			front.move_to_front()

	for idx in range(enemy_boxes.size()):
		var eb: Dictionary = enemy_boxes[idx]
		var tex: Control = eb["tex"]
		var alive := int(enemies[idx]["hp"]) > 0
		if not alive and not red_motion:
			eb["death_t"] = minf(1.0, float(eb.get("death_t", 0.0)) + vis_dt / 0.9)
			var dth := float(eb["death_t"])
			tex.position.y = dth * 16.0
			tex.rotation = dth * 0.06
			tex.modulate = Color(0.55, 0.6, 0.78, 1.0 - dth * 0.72)
		if alive:
			# 5.18: idle ancorado na base; 5.19: personalidade por
			# inimigo (tier + semente do id) — chefe lento e pesado,
			# elite tenso, normal leve; sem animacao generica igual.
			var tier519 := String(enemies[idx].get("tier", "normal"))
			var seed519 := float(abs(hash(String(enemies[idx].get("tex", idx)))) % 100) / 100.0
			var freq519 := (0.85 if tier519 == "boss" else (1.85 if tier519 == "elite" else 1.45)) * (0.9 + seed519 * 0.25)
			var amp519 := 4.6 if tier519 == "boss" else (3.0 if tier519 == "elite" else 3.4)
			var phase518 := anim_time * freq519 + float(idx) * 1.9 + seed519 * 6.28
			var sway := 0.0 if red_motion else sin(phase518) * amp519
			var knock := float(eb.get("knock_x", 0.0))
			eb["knock_x"] = move_toward(knock, 0.0, vis_dt * 180.0)
			var anticipate := 0.0
			if not red_motion and idx < enemies.size() and int(enemies[idx].get("action_cd", 99)) <= 1 \
					and not bool(enemies[idx].get("broken", false)):
				anticipate = -5.0 + sin(anim_time * 7.0) * 1.2
			# 5.27: postura de quebra gradual (afunda, inclina, dessatura),
			# telegrafia pulsante da intencao e entrada dramatica de chefe.
			var brk_target := 1.0 if bool(enemies[idx].get("broken", false)) else 0.0
			eb["break_blend"] = lerpf(float(eb.get("break_blend", 0.0)), brk_target, 1.0 - exp(-3.0 * vis_dt))
			var brk := float(eb["break_blend"])
			eb["entry_t"] = minf(1.0, float(eb.get("entry_t", 0.0)) + vis_dt / (1.1 if tier519 == "boss" else 0.55))
			var entry := smoothstep(0.0, 1.0, float(eb["entry_t"]))
			var entry_off := (1.0 - entry) * (46.0 if tier519 == "boss" else 18.0)
			tex.position.x = knock + sway + anticipate + entry_off
			tex.position.y = (0.0 if red_motion else -absf(sin(phase518 * 0.5)) * (2.2 if tier519 == "boss" else 1.6)) + brk * 7.0
			tex.rotation = (0.0 if red_motion else sin(phase518 * 0.8) * (0.005 if tier519 == "boss" else 0.008) + anticipate * 0.0016) + brk * 0.045
			var breath519 := 0.018 if tier519 == "boss" else 0.012
			tex.scale = Vector2.ONE if red_motion else Vector2(1.0 + sin(phase518) * breath519, 1.0 - sin(phase518) * breath519 * 0.85)
			tex.scale.y *= 1.0 - brk * 0.05
			var lift534 := Color(1.95, 1.70, 1.55, entry) if tier519 == "boss" else Color(1.0, 1.0, 1.0, entry) # 5.34: arte do chefe legivel
			tex.modulate = lift534.lerp(Color(0.80, 0.86, 1.05, entry) if tier519 == "boss" else Color(0.62, 0.68, 0.85, entry), brk)
			var intent_lbl527 := eb.get("intent") as Label
			if intent_lbl527 != null:
				var tele := 1.0 if red_motion or int(enemies[idx].get("action_cd", 99)) > 1 or brk > 0.5 else 0.72 + 0.28 * sin(anim_time * 6.0)
				intent_lbl527.modulate.a = tele
			tex.pivot_offset = Vector2(tex.size.x * 0.5, tex.size.y)
			var ef: Array = eb.get("idle_frames", [])
			if not ef.is_empty():
				eb["idle_t"] = float(eb.get("idle_t", 0.0)) + dt
				if float(eb["idle_t"]) >= 0.25:
					eb["idle_t"] = float(eb["idle_t"]) - 0.25
					eb["idle_idx"] = (int(eb.get("idle_idx", 0)) + 1) % ef.size()
					(eb["tex"] as TextureRect).texture = ef[int(eb["idle_idx"])]

	# Animacao suave do leque de cartas (hover zoom + elevacao + UI tuck)
	_update_fanned_cards(dt)

	if left_ego_root != null:
		left_ego_root.modulate.a = lerpf(1.0, 0.35, clampf(ui_tuck_amount, 0.0, 1.0))

	# Atualizar VFX (floaters com fisica pop/bounce, slashes X, aneis orbitais, projeteis, poeira/pixels)
	for i in range(floaters.size() - 1, -1, -1):
		var f: Dictionary = floaters[i]
		f["life"] -= dt * 0.95
		f["vy"] = float(f["vy"]) + dt * (0.0 if f.has("caption") else 95.0)
		f["x"] = float(f["x"]) + float(f["vx"]) * dt
		f["y"] = float(f["y"]) + float(f["vy"]) * dt
		f["pop"] = maxf(0.0, float(f.get("pop", 0.0)) - dt * 5.0)
		if float(f["life"]) <= 0.0:
			floaters.remove_at(i)

	VFX523.update(vfx523_fx, dt)
	for i in range(slash_fx.size() - 1, -1, -1):
		slash_fx[i]["life"] = float(slash_fx[i]["life"]) - dt * 3.1
		if float(slash_fx[i]["life"]) <= 0.0:
			slash_fx.remove_at(i)

	for i in range(impact_fx.size() - 1, -1, -1):
		var im: Dictionary = impact_fx[i]
		if float(im["delay"]) > 0.0:
			im["delay"] = float(im["delay"]) - dt
			continue
		im["life"] = float(im["life"]) - dt * 2.6
		if float(im["life"]) <= 0.0:
			impact_fx.remove_at(i)

	hit_fx_window = maxf(0.0, hit_fx_window - dt)
	if hit_fx_window <= 0.0:
		hit_fx_idx = 0
	hit_shake_cd = maxf(0.0, hit_shake_cd - dt)

	for i in range(ring_fx.size() - 1, -1, -1):
		ring_fx[i]["life"] = float(ring_fx[i]["life"]) - dt * 2.0
		ring_fx[i]["r"] = float(ring_fx[i]["r"]) + dt * 210.0
		if float(ring_fx[i]["life"]) <= 0.0:
			ring_fx.remove_at(i)

	for i in range(proj_fx.size() - 1, -1, -1):
		proj_fx[i]["t"] = float(proj_fx[i]["t"]) + dt * 4.5
		if float(proj_fx[i]["t"]) >= 1.0:
			proj_fx.remove_at(i)

	for i in range(card_flash_fx.size() - 1, -1, -1):
		card_flash_fx[i]["life"] = float(card_flash_fx[i]["life"]) - dt * 3.4
		if float(card_flash_fx[i]["life"]) <= 0.0:
			card_flash_fx.remove_at(i)

	for i in range(sheet_fx.size() - 1, -1, -1):
		var dly := float(sheet_fx[i].get("delay", 0.0))
		if dly > 0.0:
			sheet_fx[i]["delay"] = maxf(0.0, dly - dt)
			continue
		var dur := float(sheet_fx[i].get("dur", 0.34))
		sheet_fx[i]["life"] = float(sheet_fx[i]["life"]) - vis_dt / maxf(dur, 0.05)
		if float(sheet_fx[i]["life"]) <= 0.0:
			sheet_fx.remove_at(i)

	# Pulso de PA insuficiente e pulsos discretos dos medidores de pilha.
	if _ap_deny_t > 0.0:
		_ap_deny_t = maxf(0.0, _ap_deny_t - dt)
		if ap_center_lbl != null:
			var p := _ap_deny_t / CARD_DENY_DUR
			ap_center_lbl.modulate = UITokens.HP_ENEMY.lerp(Color.WHITE, 1.0 - p)
			ap_center_lbl.scale = Vector2.ONE if red_motion else Vector2.ONE * (1.0 + 0.14 * sin(p * PI))
			ap_center_lbl.pivot_offset = ap_center_lbl.size * 0.5
			if _ap_deny_t <= 0.0:
				ap_center_lbl.modulate = Color.WHITE
				ap_center_lbl.scale = Vector2.ONE
	if _draw_gauge_pulse > 0.0:
		_draw_gauge_pulse = maxf(0.0, _draw_gauge_pulse - dt)
		if draw_gauge != null:
			draw_gauge.pivot_offset = draw_gauge.size * 0.5
			var dp := clampf(_draw_gauge_pulse / 0.28, 0.0, 1.0)
			draw_gauge.scale = Vector2.ONE if red_motion else Vector2.ONE * (1.0 + 0.08 * sin(dp * PI))
			if _draw_gauge_pulse <= 0.0:
				draw_gauge.scale = Vector2.ONE
	if _discard_gauge_pulse > 0.0:
		_discard_gauge_pulse = maxf(0.0, _discard_gauge_pulse - dt)
		if discard_gauge != null:
			discard_gauge.pivot_offset = discard_gauge.size * 0.5
			var dsp := clampf(_discard_gauge_pulse / 0.28, 0.0, 1.0)
			discard_gauge.scale = Vector2.ONE if red_motion else Vector2.ONE * (1.0 + 0.08 * sin(dsp * PI))
			if _discard_gauge_pulse <= 0.0:
				discard_gauge.scale = Vector2.ONE

	# Guarda de hover do mouse: evita piscar enquanto a carta sobe e expande.
	if _hover_from_mouse and hovered_card_idx >= 0:
		if hovered_card_idx >= card_nodes.size() or battle_over or _ui_locked():
			hovered_card_idx = -1
			_hover_from_mouse = false
		elif hand_area != null and hovered_card_idx < _rest_slot_rects.size():
			var mp := _hand_pointer()
			var hbtn: Control = card_nodes[hovered_card_idx]
			var in_rest := (_rest_slot_rects[hovered_card_idx] as Rect2).grow(6.0).has_point(mp)
			var in_curr := is_instance_valid(hbtn) and Rect2(Vector2.ZERO, hbtn.size).grow(6.0).has_point(hbtn.get_transform().affine_inverse() * mp)
			if not in_rest and not in_curr:
				hovered_card_idx = -1
				_hover_from_mouse = false

	var contacts: Array = []
	var was_flying := not card_fly.is_empty()
	for i in range(card_fly.size() - 1, -1, -1):
		var fl: Dictionary = card_fly[i]
		if fl.has("after_cue"):
			if not fl.after_cue.arrived:
				continue
			fl.erase("after_cue")
			if is_instance_valid(_campaign_stage) and not defeat_pending and not _is_suprema_blocking_input():
				_campaign_stage.call("play_card_action",fl.owner59,fl.queued_card,fl.queued_targets,fl)
			fl.erase("queued_card")
			fl.erase("queued_targets")
			if not fl.cue.has("duration"):
				fl.cue.arrived = true
				fl.erase("cue")
				if fl.has("strikes"):
					while not fl.strikes.is_empty():
						var pending: Dictionary = fl.strikes.pop_back()
						fl.effects = pending.effects+fl.effects
					fl.erase("strikes")
		var delay := float(fl.get("delay", 0.0))
		if delay > 0.0:
			fl["delay"] = maxf(0.0, delay - dt)
			continue
		if fl.has("cue") and not fl.cue.arrived and is_instance_valid(_campaign_stage):
			_campaign_stage.call("sample_card",fl.cue,dt)
			if fl.has("strikes"):
				_advance_strikes(fl)
		var phase := String(fl.get("phase", "flight"))
		var dur := maxf(0.04, float(fl.get("dur", CARD_PLAY_FLIGHT)))
		var elapsed := float(fl.get("t", 0.0)) * dur + dt
		fl["t"] = elapsed / dur
		if float(fl["t"]) >= 1.0:
			if phase == "prep":
				fl["phase"] = "flight"
				fl["dur"] = float(fl.get("flight_dur", CARD_PLAY_FLIGHT))
				fl["t"] = maxf(0.0, (elapsed - dur) / float(fl["dur"]))
				fl["from"] = Vector2(fl["prep_pos"])
				phase = "flight"
				if fl.has("hero_call"):
					(fl["hero_call"] as Callable).call()
					fl.erase("hero_call")
				_spawn_card59_particles(Vector2(fl["from"]), String(fl.get("owner59", "neutral")), 8, 1.0)
			if phase == "flight":
				if float(fl["t"]) < 1.0:
					_move_card_face(fl)
					continue
				fl["contact_point"] = fl["to"]
				contacts.push_front(fl)
				var dest := String(fl.get("dest", "discard"))
				if dest == "exhaust":
					fl["phase"] = "exhaust"
					fl["t"] = 0.0
					fl["dur"] = CARD_EXHAUST_DUR
					fl["from"] = Vector2(fl["to"])
					_battle_sound("stress")
					_spawn_exhaust_embers(Vector2(fl["to"]), Color(fl.get("col", UITokens.HP_ENEMY)))
					if not _vfx_frames("card54_exhaust").is_empty():
						_spawn_card_vfx("card54_exhaust", Vector2(fl["to"]), 180.0)
					_spawn_card_vfx("card59_exhaust", Vector2(fl["to"]), 200.0, false, 0.04)
					_spawn_card59_particles(Vector2(fl["to"]), "ash_fragment", 10, 1.0)
				else:
					fl["phase"] = "discard"
					fl["t"] = 0.0
					fl["dur"] = CARD_DISCARD_DUR
					var d_from := Vector2(fl["to"])
					var d_to := _pile_center_in_fx(discard_gauge)
					fl["from"] = d_from
					fl["to"] = d_to
					var safe_ctrl := _pick_clean_discard_control(d_from, d_to, fl.get("size", Vector2(120, 164)) * 0.24)
					if safe_ctrl.is_finite():
						fl["discard_dissolve"] = false
						fl["discard_ctrl"] = safe_ctrl
					else:
						# Espaco insuficiente sem cruzar PV/intencao/mao/botao:
						# dissolve localmente junto a borda livre e sinaliza chegada na pilha.
						fl["discard_dissolve"] = true
						fl["dissolve_to"] = d_from + Vector2(34.0, 10.0)
						fl["discard_pinged"] = false
			elif phase == "discard":
				if not bool(fl.get("discard_pinged", false)):
					fl["discard_pinged"] = true
					_spawn_discard_arrival_ping()
				_discard_gauge_pulse = maxf(_discard_gauge_pulse, 0.26)
				_free_flight_face(fl)
				card_fly.remove_at(i)
			elif phase == "discard_sweep":
				_discard_gauge_pulse = maxf(_discard_gauge_pulse, 0.24)
				_free_flight_face(fl)
				card_fly.remove_at(i)
			elif phase == "exhaust":
				_free_flight_face(fl)
				card_fly.remove_at(i)
			elif phase == "reshuffle":
				_draw_gauge_pulse = maxf(_draw_gauge_pulse, 0.24)
				card_fly.remove_at(i)
			else:
				card_fly.remove_at(i)
		if fl.has("face_node"):
			_move_card_face(fl)
	# Atualiza a pose no mesmo tick em que o voo entrega os efeitos pendentes.
	if _sera_stage != null:
		_sera_stage.advance(dt)
	for arrival in contacts:
		_present_contact(arrival)
		_on_card_flight_impact(arrival)
	if fly_canvas != null and (not card_fly.is_empty() or was_flying or _drag_active):
		fly_canvas.queue_redraw()
	for i in range(dust_particles.size() - 1, -1, -1):
		var dp: Dictionary = dust_particles[i]
		dp["life"] = float(dp["life"]) - dt * 1.8
		dp["x"] = float(dp["x"]) + float(dp["vx"]) * dt
		dp["y"] = float(dp["y"]) + float(dp["vy"]) * dt
		if float(dp["life"]) <= 0.0:
			dust_particles.remove_at(i)

	# 5.15.1: canvas de FX redesenha a 60 Hz com efeito ativo/hover/arraste
	# e a ~30 Hz em repouso (pulsos ambientais), reduzindo custo de CPU.
	var fx_active := not vfx523_fx.is_empty() or not dust_particles.is_empty() or not card_fly.is_empty() \
		or hovered_card_idx >= 0 or _drag_active or defeat_pending or banner_life > 0.0
	if fx_canvas != null and (fx_active or _frame_cnt % 2 == 0):
		fx_canvas.queue_redraw()
	if is_instance_valid(_caption_canvas) and (_had_captions or not floaters.is_empty()):
		_caption_canvas.queue_redraw()
		_had_captions = not floaters.is_empty()
	var sheet_active := not sheet_fx.is_empty() or not card_fly.is_empty()
	if sheet_canvas != null and (sheet_active or _sheet_was_active):
		sheet_canvas.queue_redraw()
	_sheet_was_active = sheet_active
	var cutin_active := cutin_life > 0.0
	if cutin_canvas != null and (cutin_active or _cutin_was_visible):
		cutin_canvas.queue_redraw()
	_cutin_was_visible = cutin_active

	var shot_frame := 90 # 5.59: combate comum assentado apos a compra, nao no meio dela
	if GameState.cli_fx_key != "":
		# Meio da folha: com battle_speed 1.8 a captura em 40 ja pegava o efeito apagado.
		shot_frame = 20
	elif GameState.cli_play_first or OS.get_cmdline_args().has("--kill-first"):
		shot_frame = 40
	elif GameState.cli_cutin:
		shot_frame = 20
	elif GameState.cli_show_reward:
		# Painel abre depois do clarao dourado (victory_delay), entao a captura espera.
		shot_frame = 420 # 5.57: delay+fades assentados mesmo acima de 60 fps
	elif OS.get_cmdline_args().has("--defeat-qa"):
		# Pico das cinzas ~15 frames depois do gatilho (battle_speed 1,8).
		shot_frame = 42
	elif OS.get_cmdline_args().has("--epiphany-qa"):
		# 5.56: modal assentado apos selo+fade, nao no meio da entrada.
		shot_frame = 90
	elif OS.get_cmdline_args().has("--boss-qa"):
		# Coluna de luz no pico do quadro 3, ~18 frames depois do golpe.
		shot_frame = 42
	elif GameState.cli_end_turns > 0:
		shot_frame = 24 * (GameState.cli_end_turns + 1) + 16
	elif GameState.cli_wind_up or GameState.cli_enemy_status or GameState.cli_hover_card >= 0 or OS.get_cmdline_args().has("--hand8-qa"):
		# 5.56: estados persistentes capturados apos a compra assentar.
		shot_frame = 90
	if GameState.cli_screenshot_target != "" and not _screenshot_done and _frame_cnt >= shot_frame:
		_screenshot_done = true
		_capture_screenshot()
	elif OS.get_cmdline_args().has("--hand8-qa") and _frame_cnt == 20:
		# QA visual da mao cheia: 8 cartas e o limite real do leque.
		if hand.size() < MAX_HAND_LIMIT:
			_draw_cards(MAX_HAND_LIMIT - hand.size())
			_refresh_ui()
	elif OS.get_cmdline_args().has("--debug-hand") and _frame_cnt == 20:
		print("HAND area=", hand_area.size, " gpos=", hand_area.global_position,
			" card=", card_nodes[0].position if not card_nodes.is_empty() else Vector2.ZERO,
			" bar=", bot_bar_root.size)
	elif OS.get_cmdline_args().has("--debug-hover") and _frame_cnt == 28:
		var glows := []
		var idles := []
		for hb in hero_boxes:
			glows.append("%s=%.2f" % [hb["cid"], float(hb.get("glow", 0.0))])
			idles.append("%s=%d/%d" % [hb["cid"], int(hb.get("idle_idx", 0)), int(hb.get("idle_frames", []).size())])
		print("HOVER idx=", hovered_card_idx, " sel=", selected_card_idx,
			" card0z=", (card_nodes[0].z_index if not card_nodes.is_empty() else -9),
			" card0scale=", (card_nodes[0].scale if not card_nodes.is_empty() else Vector2.ZERO),
			" glows=", glows, " idles=", idles, " hover_owner=", _last_hover_owner)


# =============================================================================
# QA 5.9 — driver deterministico de cenarios (somente apresentacao/QA).
# Uso: --qa59 <cenario> [--qa59-out <json>] [--qa59-shots <dir>] [--qa59-speed=0.35]
# Cenarios: rinne|kaelen|sera|vex|attacks|reactions|ultimates|cards|victory|
#           defeat|combat|perf|idle
# Nao altera regras: apenas joga cartas/usa Ego pelos caminhos reais e dispara
# reacoes pelos mesmos gatilhos do combate, com semente fixa e perfil isolado.
# =============================================================================
const QA59_CARDS := {
	"rinne": {"attack": "rinne_contain_strike", "defense": "rinne_ash_bastion", "cast": "rinne_anchor_pulse"},
	"kaelen": {"attack": "kaelen_iron_slash", "defense": "kaelen_cold_stance", "cast": "kaelen_cold_stance"},
	"sera": {"attack": "sera_veil_flame", "defense": "sera_occult_cloak", "cast": "sera_dark_surge"},
	"vex": {"attack": "vex_quick_dagger", "defense": "vex_shadow_dance", "cast": "vex_shadow_dance"},
}


func _qa59_setup() -> void:
	if GameState.cli_qa59 == "":
		return
	seed(59059)
	GameState.battle_speed = GameState.cli_qa59_speed
	energy = 9
	max_energy = 9
	ego_points = 7
	for e in enemies:
		e["hp"] = 400
		e["max_hp"] = 400
	var scenario := GameState.cli_qa59
	var events: Array = []
	var dur := 6.0
	if scenario in ["rinne", "kaelen", "sera", "vex"]:
		# Kaelen/Sera/Vex: defesa real vem da reacao de bloqueio (sem carta de
		# escudo puro); Postura Fria do Kaelen e CAST (bonus ativo).
		var def_ev: Array = [2.6, "block", ""] if scenario in ["kaelen", "sera", "vex"] \
			else [2.6, "play_kind", scenario + ":defense"]
		var cast_ev: Array = [4.0, "play_kind", scenario + ":cast"]
		events = [
			[0.6, "hover_owner", scenario], [1.1, "play_kind", scenario + ":attack"],
			def_ev, cast_ev,
			[5.4, "squad_hit", ""], [6.6, "ultimate", scenario], [8.6, "shot", scenario + "_fim"],
		]
		dur = 9.2
	elif scenario == "attacks":
		events = [[0.7, "play_kind", "rinne:attack"], [2.0, "play_kind", "kaelen:attack"],
			[3.3, "play_kind", "sera:attack"], [4.6, "play_kind", "vex:attack"],
			[5.9, "shot", "ataques_fim"]]
		dur = 6.6
	elif scenario == "reactions":
		events = [[0.7, "squad_hit", ""], [2.0, "block", ""], [3.3, "cast_all", ""],
			[4.8, "stress_all", ""], [6.2, "shot", "reacoes_fim"]]
		dur = 6.9
	elif scenario == "ultimates":
		events = [[0.7, "ultimate", "rinne"], [2.6, "ultimate", "kaelen"],
			[4.5, "ultimate", "sera"], [6.4, "ultimate", "vex"], [8.3, "shot", "supremas_fim"]]
		dur = 9.0
	elif scenario == "cards":
		events = [[0.6, "hover_idx", "0"], [1.4, "hover_idx", "2"], [2.2, "hover_idx", "4"],
			[3.0, "play_first_attack", ""], [4.4, "play_exhaust", ""], [5.8, "draw3", ""],
			[7.0, "end_turn", ""], [8.6, "shot", "cartas_fim"]]
		dur = 9.3
	elif scenario == "victory":
		events = [[0.8, "kill_all", ""], [2.2, "shot", "vitoria"]]
		dur = 3.4
	elif scenario == "defeat":
		events = [[0.8, "defeat", ""], [2.0, "shot", "derrota"]]
		dur = 3.2
	elif scenario == "combat":
		events = [[0.7, "play_first_attack", ""], [2.0, "play_first_attack", ""],
			[3.3, "play_first_defense", ""], [4.6, "ultimate_first", ""],
			[6.6, "end_turn", ""], [8.4, "play_first_attack", ""],
			[9.8, "kill_all", ""], [11.2, "shot", "combate_fim"]]
		dur = 12.0
	elif scenario == "perf":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		events = [[1.0, "play_first_attack", ""], [2.5, "play_first_attack", ""],
			[4.0, "ultimate_first", ""], [6.0, "squad_hit", ""], [7.5, "draw3", ""],
			[9.0, "play_first_attack", ""]]
		dur = 11.0
	elif scenario.begins_with("chars_"):
		# 5.15: sequencias do personagem (cast/defense/damage/ultimate/victory/defeat)
		var hero515 := scenario.substr(6)
		_qa510_set_hand(QA510_PILOT_HANDS.get("pilot_" + hero515, QA510_PILOT_HANDS["pilot_sera"]))
		events = [[0.6, "hero_seq", hero515 + ":cast"], [2.2, "hero_seq", hero515 + ":defense"],
			[3.8, "hero_seq", hero515 + ":damage"], [5.4, "hero_seq", hero515 + ":attack"],
			[7.2, "hero_seq", hero515 + ":ultimate"], [9.4, "hero_seq", hero515 + ":victory"],
			[11.4, "hero_seq", hero515 + ":defeat"], [13.6, "shot", scenario + "_fim"]]
		dur = 14.4
	elif scenario == "light515":
		_qa510_set_hand(["sera_veil_flame", "kaelen_iron_slash", "vex_quick_dagger", "rinne_beacon_guard"])
		events = [[0.5, "inspect_idx", "0"], [4.2, "close_inspect", ""], [4.7, "inspect_idx", "1"],
			[8.4, "close_inspect", ""], [8.9, "inspect_idx", "2"], [12.6, "close_inspect", ""],
			[13.1, "inspect_idx", "3"], [16.8, "close_inspect", ""], [17.3, "shot", "luz_fim"]]
		dur = 18.0
	elif scenario == "parallax515":
		_qa510_set_hand(QA510_PILOT_HANDS["pilot_sera"])
		events = [[0.5, "hover_idx", "0"], [0.7, "sweep", "2.6"], [3.6, "hover_idx", "3"],
			[3.8, "sweep", "2.6"], [6.8, "hover_idx", "1"], [7.0, "sweep", "2.6"],
			[10.0, "hover_idx", "2"], [10.2, "sweep", "2.6"], [13.2, "shot", "parallax_fim"]]
		dur = 13.8
	elif scenario == "victory_defeat515":
		events = [[0.7, "victory", ""], [3.4, "shot", "vitoria_hold"], [4.2, "defeat", ""],
			[7.4, "shot", "derrota_hold515"]]
		dur = 8.2
	elif scenario == "interact515":
		_qa510_set_hand(["kaelen_iron_slash", "sera_veil_flame", "vex_quick_dagger", "rinne_beacon_guard"])
		events = [[0.5, "hover_idx", "0"], [0.7, "sweep", "1.2"], [2.2, "drag_cancel", "0"],
			[4.2, "inspect_idx", "2"], [6.6, "close_inspect", ""], [7.2, "drag_play", "0"],
			[9.6, "hover_idx", "0"], [10.2, "play_idx", "0"], [12.6, "shot", "interacoes_fim"]]
		dur = 13.4
	elif scenario == "supremas_epi515":
		_qa510_set_hand(["sera_veil_flame", "rinne_beacon_guard", "kaelen_iron_slash", "vex_quick_dagger"])
		events = [[0.6, "ego_idx", "0"], [3.8, "ego_idx", "1"], [7.0, "ego_idx", "2"],
			[10.2, "epiphany", ""], [13.0, "shot", "epifania_modal"]]
		dur = 13.8
	elif scenario.begins_with("classb_"):
		# 5.16: inspecao das cartas classe B do heroi (cursor parado)
		var hands_b := {
			"sera": ["sera_abyss_pact", "sera_crimson_eclipse", "sera_veil_flame"],
			"rinne": ["rinne_immortal_aegis", "rinne_ash_bastion", "rinne_beacon_guard"],
			"kaelen": ["kaelen_execution", "kaelen_final_verdict", "kaelen_iron_slash"],
			"vex": ["vex_shadow_dance", "vex_thousand_fangs", "vex_quick_dagger"],
		}
		_qa510_set_hand(hands_b.get(scenario.substr(7), hands_b["sera"]))
		events = [[0.5, "inspect_idx", "0"], [4.6, "close_inspect", ""], [5.1, "inspect_idx", "1"],
			[9.2, "close_inspect", ""], [9.7, "hover_idx", "0"], [11.0, "hover_idx", "1"],
			[12.3, "shot", scenario + "_fim"]]
		dur = 13.0
	elif scenario == "synergy517":
		_qa510_set_hand(["syn_double_eclipse", "syn_ash_oath", "syn_anchored_blade", "sera_veil_flame"])
		events = [[0.5, "inspect_idx", "0"], [4.4, "close_inspect", ""], [4.9, "inspect_idx", "1"],
			[8.8, "close_inspect", ""], [9.3, "inspect_idx", "2"], [13.2, "close_inspect", ""],
			[13.8, "play_idx", "0"], [16.6, "shot", "sinergia_fim"]]
		dur = 17.4
	elif scenario == "board15":
		_qa510_set_hand(["sera_veil_flame", "rinne_beacon_guard", "kaelen_iron_slash", "vex_quick_dagger",
			"sera_abyss_pact", "rinne_immortal_aegis", "kaelen_execution", "vex_shadow_dance"])
		events = [[0.6, "shot", "board15_a"], [2.4, "hover_idx", "4"], [4.4, "hover_idx", "6"],
			[6.4, "shot", "board15_b"]]
		dur = 7.2
	elif scenario == "idle517":
		events = [[5.0, "shot", "idle_meio"], [10.5, "shot", "idle_fim"]]
		dur = 11.5
	elif scenario == "ambient517":
		_qa510_set_hand(["sera_veil_flame", "rinne_beacon_guard", "kaelen_iron_slash", "vex_quick_dagger"])
		events = [[0.6, "hover_idx", "0"], [3.4, "hover_idx", "1"], [6.2, "hover_idx", "2"],
			[9.0, "hover_idx", "3"], [11.8, "shot", "ambiente_fim"]]
		dur = 12.6
	elif scenario.begins_with("classc_"):
		# 5.18: inspecao das cartas classe C do heroi (cursor parado)
		var hands_c := {
			"sera": ["sera_dark_surge", "sera_nightmare_lance", "sera_ash_rite"],
			"rinne": ["rinne_anchor_pulse", "rinne_contain_strike", "rinne_scarlet_counter"],
			"kaelen": ["kaelen_crimson_sweep", "kaelen_dark_cleave", "kaelen_blood_vow"],
			"vex": ["vex_broken_feint", "vex_venom_fan", "vex_zero_edge"],
		}
		_qa510_set_hand(hands_c.get(scenario.substr(7), hands_c["sera"]))
		events = [[0.5, "inspect_idx", "0"], [4.6, "close_inspect", ""], [5.1, "inspect_idx", "1"],
			[9.2, "close_inspect", ""], [9.7, "hover_idx", "0"], [11.0, "hover_idx", "2"],
			[12.3, "shot", scenario + "_fim"]]
		dur = 13.0
	elif scenario == "classd518":
		_qa510_set_hand(["rinne_calm_breath", "kaelen_cold_stance", "sera_occult_cloak", "vex_toxic_smile"])
		events = [[0.5, "inspect_idx", "0"], [4.2, "close_inspect", ""], [4.7, "inspect_idx", "2"],
			[8.4, "close_inspect", ""], [8.9, "hover_idx", "1"], [10.4, "hover_idx", "3"],
			[11.9, "shot", "classd_fim"]]
		dur = 12.6
	elif scenario == "gallery518":
		# Galeria: maos rotativas com cartas de todas as classes jogaveis.
		_qa510_set_hand(["sera_veil_flame", "rinne_anchor_pulse", "kaelen_crimson_sweep", "vex_venom_fan",
			"syn_double_eclipse", "sera_ash_rite", "rinne_calm_breath", "vex_zero_edge"])
		events = [[0.6, "shot", "galeria_a"], [2.2, "hover_idx", "1"], [4.0, "hover_idx", "3"],
			[5.8, "hover_idx", "4"], [7.6, "hover_idx", "6"], [9.4, "shot", "galeria_b"]]
		dur = 10.2
	elif scenario.begins_with("suprema_"):
		# Suprema individual do heroi (ego) + repeticao em velocidade normal.
		var hero518 := scenario.substr(8)
		_qa510_set_hand(QA510_PILOT_HANDS.get("pilot_" + hero518, QA510_PILOT_HANDS["pilot_sera"]))
		events = [[0.8, "ultimate", hero518], [4.2, "shot", scenario + "_fim"]]
		dur = 5.0
	elif scenario == "enemies518":
		events = [[0.7, "play_first_attack", ""], [2.2, "play_first_attack", ""],
			[3.7, "squad_hit", ""], [5.2, "block", ""], [6.7, "play_first_attack", ""],
			[8.4, "shot", "inimigos_fim"]]
		dur = 9.2
	elif scenario == "ambient518":
		_qa510_set_hand(["sera_veil_flame", "rinne_beacon_guard", "kaelen_iron_slash", "vex_quick_dagger"])
		events = [[3.0, "shot", "ambiente_meio"], [7.0, "hover_idx", "0"], [10.5, "shot", "ambiente_fim"]]
		dur = 11.5
	elif scenario == "transitions518":
		events = [[0.7, "play_first_attack", ""], [2.4, "end_turn", ""], [5.4, "play_first_attack", ""],
			[7.2, "victory", ""], [9.6, "shot", "transicoes_fim"]]
		dur = 10.4
	elif scenario == "idle_expr518":
		events = [[4.0, "cast_all", ""], [7.5, "stress_all", ""], [11.0, "shot", "idle_expr_fim"]]
		dur = 12.0
	elif scenario == "idle":
		events = [[1.5, "shot", "repouso"]]
		dur = 2.5
	_qa59 = {"scenario": scenario, "t": 0.0, "dur": dur, "events": events, "done": {}}
	_qa59_frame_times.clear()
	_qa59_last_usec = Time.get_ticks_usec()
	print("QA59 start scenario=", scenario, " dur=", dur, " squad=", GameState.selected_squad)


func _qa59_play_kind(spec: String) -> void:
	var parts := spec.split(":")
	if parts.size() != 2:
		return
	var cid := String(parts[0])
	if not GameState.selected_squad.has(cid):
		return
	var card_id := String(QA59_CARDS[cid][String(parts[1])])
	hand = [CardDB.make_card(card_id), CardDB.make_card("rinne_calm_breath"),
		CardDB.make_card("kaelen_iron_slash"), CardDB.make_card("sera_veil_flame"),
		CardDB.make_card("vex_quick_dagger")]
	energy = 9
	_refresh_ui()
	_update_fanned_cards(1.0)
	play_card(0)


func _qa59_event(action: String, arg: String) -> void:
	match action:
		"hover_owner":
			for i in range(hand.size()):
				if String(hand[i].get("owner", "")) == arg:
					hovered_card_idx = i
					break
		"hover_idx":
			hovered_card_idx = clampi(int(arg), 0, maxi(0, hand.size() - 1))
		"play_kind":
			_qa59_play_kind(arg)
		"play_first_attack":
			energy = 9
			for i in range(hand.size()):
				if int(hand[i].get("damage", 0)) > 0:
					play_card(i)
					break
		"play_first_defense":
			energy = 9
			for i in range(hand.size()):
				if int(hand[i].get("shield", 0)) > 0 or int(hand[i].get("heal", 0)) > 0:
					play_card(i)
					break
		"play_exhaust":
			hand = [CardDB.make_card("rinne_immortal_aegis"), CardDB.make_card("kaelen_iron_slash"),
				CardDB.make_card("sera_veil_flame"), CardDB.make_card("vex_quick_dagger")]
			energy = 9
			_refresh_ui()
			_update_fanned_cards(1.0)
			play_card(0)
		"squad_hit":
			squad_shield = 0
			_damage_squad_with_shield(14)
		"block":
			squad_shield = 30
			_damage_squad_with_shield(12)
		"cast_one":
			_trigger_hero_action(arg, "cast", _hero_anchor(arg))
		"cast_all":
			for cid in GameState.selected_squad:
				_trigger_hero_action(String(cid), "cast", _hero_anchor(String(cid)))
		"stress_all":
			for cid in GameState.selected_squad:
				GameState.stress[String(cid)] = 90
				_trigger_hero_stress_reaction(String(cid))
		"ultimate":
			if GameState.selected_squad.has(arg):
				ego_points = 7
				use_ego_skill(arg)
		"ultimate_first":
			ego_points = 7
			use_ego_skill(String(GameState.selected_squad[0]))
		"ego_idx":
			ego_points = 7
			use_ego_skill(String(GameState.selected_squad[clampi(int(arg), 0, GameState.selected_squad.size() - 1)]))
		"draw3":
			_draw_cards(3)
			_refresh_ui()
		"end_turn":
			energy = 9
			end_turn()
			energy = 9
		"kill_all":
			for ei in range(enemies.size()):
				if int(enemies[ei]["hp"]) > 0:
					_deal_enemy_damage(ei, int(enemies[ei]["hp"]) + int(enemies[ei]["shield"]), false)
			var all_dead := true
			for e in enemies:
				if int(e["hp"]) > 0:
					all_dead = false
			if all_dead and not battle_over:
				_on_victory()
		"defeat":
			GameState.squad_hp = 0
			_on_defeat()
		"shot":
			_qa59_shot(arg)


func _qa59_shot(name: String) -> void:
	if GameState.cli_qa59_shots == "":
		return
	DirAccess.make_dir_recursive_absolute(GameState.cli_qa59_shots)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(GameState.cli_qa59_shots.path_join(name + ".png"))
		print("QA59 shot ", name)


func _qa59_finish() -> void:
	var seen := {}
	for hb in hero_boxes:
		var pres: CharacterPresentation = hb.get("pres") as CharacterPresentation
		seen[String(hb["cid"])] = pres.seen_action_poses.keys() if pres != null else []
	var times := _qa59_frame_times.duplicate()
	times.sort()
	var perf := {}
	if times.size() > 10:
		var sum := 0.0
		for v in times:
			sum += float(v)
		perf = {
			"frames": times.size(),
			"avg_ms": sum / float(times.size()),
			"p50_ms": float(times[int(times.size() * 0.50)]),
			"p95_ms": float(times[mini(times.size() - 1, int(times.size() * 0.95))]),
			"p99_ms": float(times[mini(times.size() - 1, int(times.size() * 0.99))]),
			"max_ms": float(times.back()),
		}
	var payload := {
		"scenario": String(_qa59.get("scenario", "")),
		"seen_poses": seen,
		"perf": perf,
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"texture_mem_mb": float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576.0,
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"seq_cache": CharacterExpressions.seq_cache_size(),
		"battle_over": battle_over,
	}
	print("QA59 RESULT: ", JSON.stringify(payload))
	if GameState.cli_qa59_out != "":
		var f := FileAccess.open(GameState.cli_qa59_out, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "\t"))
			f.close()
	await AudioManager.drain_for_qa()
	get_tree().quit(0)


func _qa59_tick(delta: float) -> void:
	if _qa59.is_empty():
		return
	var now := Time.get_ticks_usec()
	if _frame_cnt > 45 and _qa59_last_usec > 0:
		_qa59_frame_times.append(float(now - _qa59_last_usec) / 1000.0)
	_qa59_last_usec = now
	_qa59["t"] = float(_qa59["t"]) + delta
	var t := float(_qa59["t"])
	var events: Array = _qa59["events"]
	var done: Dictionary = _qa59["done"]
	for i in range(events.size()):
		if not done.has(i) and t >= float(events[i][0]):
			done[i] = true
			_qa59_event(String(events[i][1]), String(events[i][2]))
	if t >= float(_qa59["dur"]):
		var keep := _qa59
		_qa59 = {}
		_qa59 = keep
		_qa59_finish()
		_qa59 = {}


# =============================================================================
# QA 5.10/5.11 — driver deterministico de cartas vivas (somente apresentacao).
# Uso: --qa510 <cenario> [--qa510-out <json>] [--qa510-shots <dir>]
# Cenarios: pilot_rinne|pilot_kaelen|pilot_sera|pilot_vex|draw|hover3d|drag|
#   activation|discard_exhaust|sync|combat|reduced|victory_defeat|perf_cards|
#   hand8|all38|idle
# Joga pelos caminhos reais (play_card/arrastar/cancelar) com semente fixa.
# =============================================================================
const QA510_PILOT_HANDS := {
	"pilot_rinne": ["rinne_beacon_guard", "kaelen_iron_slash", "sera_veil_flame", "vex_quick_dagger", "rinne_calm_breath"],
	"pilot_kaelen": ["kaelen_iron_slash", "rinne_beacon_guard", "sera_veil_flame", "vex_quick_dagger", "kaelen_cold_stance"],
	"pilot_sera": ["sera_veil_flame", "rinne_beacon_guard", "kaelen_iron_slash", "vex_quick_dagger", "sera_occult_cloak"],
	"pilot_vex": ["vex_quick_dagger", "rinne_beacon_guard", "kaelen_iron_slash", "sera_veil_flame", "vex_shadow_dance"],
}


func _qa510_set_hand(ids: Array) -> void:
	hand.clear()
	for cid in ids:
		# 5.15.1: arte reserva nao e carta jogavel; nao chamar make_card
		# (evita warning "Unknown card id") e sintetizar exibicao direto.
		var c: Dictionary = {}
		if not CardDB.card_def(String(cid)).is_empty():
			c = CardDB.make_card(String(cid))
		if c.is_empty():
			# Arte reserva (sem carta jogavel): sintetiza carta de exibicao
			# para a prancha das 38 sem tocar no CardDB.
			c = CardDB.make_card("rinne_beacon_guard")
			c["id"] = String(cid)
			c["name"] = String(cid)
			c["owner"] = String(cid).split("_")[0]
			c["uid"] = String(cid) + "_qa510"
		hand.append(c)
	energy = 9
	max_energy = 9
	hovered_card_idx = -1
	_refresh_ui()
	_update_fanned_cards(1.0)


func _qa510_setup() -> void:
	if GameState.cli_qa510 == "":
		return
	seed(510511)
	GameState.battle_speed = GameState.cli_qa59_speed
	energy = 9
	max_energy = 9
	ego_points = 7
	for e in enemies:
		e["hp"] = 600
		e["max_hp"] = 600
	var scenario := GameState.cli_qa510
	GameState.reduced_motion = scenario == "reduced" or scenario == "reduced512"
	var events: Array = []
	var dur := 6.0
	if scenario.begins_with("pilot_"):
		_qa510_set_hand(QA510_PILOT_HANDS[scenario])
		events = [
			[0.5, "hover_idx", "0"], [0.7, "sweep", "1.6"],
			[2.6, "drag_cancel", "0"], [4.2, "hover_idx", "0"], [4.5, "sweep", "1.2"],
			[6.0, "play_idx", "0"], [8.2, "shot", scenario + "_fim"],
		]
		dur = 9.0
	elif scenario == "draw":
		_qa510_set_hand(["rinne_beacon_guard"])
		events = [[0.6, "draw_ids", "kaelen_iron_slash,sera_veil_flame,vex_quick_dagger,rinne_calm_breath"],
			[2.4, "hover_idx", "2"], [3.0, "sweep", "1.4"], [5.0, "shot", "compra_fim"]]
		dur = 5.8
	elif scenario == "hover3d":
		_qa510_set_hand(QA510_PILOT_HANDS["pilot_sera"])
		events = [[0.5, "hover_idx", "0"], [0.7, "sweep", "2.2"],
			[3.2, "hover_idx", "1"], [3.5, "sweep", "1.8"],
			[5.6, "hover_idx", "3"], [5.9, "sweep", "1.8"], [8.2, "shot", "hover_fim"]]
		dur = 9.0
	elif scenario == "drag":
		_qa510_set_hand(QA510_PILOT_HANDS["pilot_kaelen"])
		events = [[0.6, "drag_cancel", "0"], [2.6, "drag_play", "0"], [5.2, "shot", "arrastar_fim"]]
		dur = 6.0
	elif scenario == "activation":
		_qa510_set_hand(["sera_veil_flame", "kaelen_iron_slash", "rinne_beacon_guard", "vex_quick_dagger"])
		events = [[0.6, "hover_idx", "0"], [1.2, "play_idx", "0"],
			[3.2, "hover_idx", "0"], [3.8, "play_idx", "0"],
			[5.8, "hover_idx", "0"], [6.4, "play_idx", "0"], [8.8, "shot", "ativacao_fim"]]
		dur = 9.6
	elif scenario == "discard_exhaust":
		_qa510_set_hand(["rinne_immortal_aegis", "kaelen_iron_slash", "sera_veil_flame", "vex_quick_dagger"])
		events = [[0.6, "play_idx", "1"], [2.8, "play_idx", "0"],
			[5.4, "end_turn", ""], [7.6, "shot", "descarte_fim"]]
		dur = 8.4
	elif scenario == "sync":
		_qa510_set_hand(["rinne_beacon_guard", "kaelen_iron_slash", "sera_veil_flame", "vex_quick_dagger"])
		events = [[0.6, "hover_idx", "0"], [1.4, "play_idx", "0"],
			[3.4, "hover_idx", "0"], [4.2, "play_idx", "0"],
			[6.2, "hover_idx", "0"], [7.0, "play_idx", "0"],
			[9.0, "hover_idx", "0"], [9.8, "play_idx", "0"], [12.0, "shot", "sync_fim"]]
		dur = 12.8
	elif scenario == "combat":
		events = [[0.7, "hover_idx", "0"], [1.3, "sweep", "1.0"], [2.6, "play_first_attack", ""],
			[4.4, "play_first_attack", ""], [6.2, "play_first_defense", ""],
			[8.0, "ultimate_first", ""], [10.4, "end_turn", ""],
			[12.2, "hover_idx", "1"], [12.8, "sweep", "1.2"], [14.4, "play_first_attack", ""],
			[16.2, "shot", "combate_fim"]]
		dur = 17.0
	elif scenario == "reduced" or scenario == "reduced512":
		_qa510_set_hand(QA510_PILOT_HANDS["pilot_sera"])
		events = [[0.6, "hover_idx", "0"], [1.6, "play_idx", "0"],
			[3.6, "hover_idx", "0"], [4.4, "play_idx", "0"], [6.6, "shot", "reduzido_fim"]]
		dur = 7.4
	elif scenario == "victory_defeat":
		events = [[0.7, "defeat", ""], [2.4, "shot", "derrota_hold"]]
		dur = 3.4
	elif scenario == "perf_cards":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		_qa510_set_hand(QA510_PILOT_HANDS["pilot_sera"])
		events = [[0.5, "hover_idx", "0"], [0.7, "sweep", "2.0"],
			[3.0, "drag_cancel", "0"], [4.8, "play_idx", "0"],
			[6.8, "hover_idx", "0"], [7.0, "sweep", "1.6"], [9.0, "play_idx", "0"]]
		dur = 11.0
	elif scenario == "hand8":
		_qa510_set_hand(["rinne_beacon_guard", "kaelen_iron_slash", "sera_veil_flame", "vex_quick_dagger",
			"rinne_calm_breath", "kaelen_cold_stance", "sera_occult_cloak", "vex_shadow_dance"])
		events = [[0.6, "shot", "mao8"], [1.2, "hover_idx", "3"], [1.5, "sweep", "1.6"],
			[3.6, "shot", "mao8_hover"]]
		dur = 4.4
	elif scenario == "all38":
		events = []
		var ids := CardMotionProfiles.ALL_CARD_IDS
		var t := 0.5
		for start in range(0, ids.size(), 5):
			var chunk: Array = []
			for k in range(start, mini(start + 5, ids.size())):
				chunk.append(ids[k])
			events.append([t, "hand_shot", ",".join(chunk) + "|" + str(start)])
			t += 1.1
		dur = t + 0.8
	elif scenario.begins_with("closeup_"):
		# 5.12: close-up do piloto com cursor parado (inspecao ampliada).
		var pilot_key := "pilot_" + scenario.substr(8)
		_qa510_set_hand(QA510_PILOT_HANDS.get(pilot_key, QA510_PILOT_HANDS["pilot_sera"]))
		events = [[0.5, "hover_idx", "0"], [1.4, "shot", scenario + "_hover"],
			[1.8, "inspect_idx", "0"], [4.0, "shot", scenario + "_inspecao"],
			[10.2, "close_inspect", ""], [10.9, "play_idx", "0"], [13.2, "shot", scenario + "_fim"]]
		dur = 14.0
	elif scenario == "still512":
		_qa510_set_hand(["sera_veil_flame", "rinne_beacon_guard", "kaelen_iron_slash", "vex_quick_dagger"])
		events = [[0.5, "hover_idx", "0"], [3.8, "hover_idx", "1"], [7.1, "hover_idx", "2"],
			[10.4, "hover_idx", "3"], [13.7, "shot", "cursor_parado_fim"]]
		dur = 14.4
	elif scenario == "inspect512":
		_qa510_set_hand(QA510_PILOT_HANDS["pilot_sera"])
		events = [[0.5, "hover_idx", "0"], [1.4, "inspect_idx", "0"], [3.6, "shot", "inspecao_sera"],
			[5.2, "close_inspect", ""], [5.8, "hover_idx", "1"], [6.4, "inspect_idx", "1"],
			[8.6, "shot", "inspecao_rinne"], [10.0, "close_inspect", ""]]
		dur = 11.0
	elif scenario == "physics512":
		_qa510_set_hand(QA510_PILOT_HANDS["pilot_kaelen"])
		events = [[0.5, "hover_idx", "0"], [0.7, "sweep", "1.4"], [2.4, "drag_cancel", "0"],
			[4.4, "hover_idx", "2"], [4.6, "sweep", "1.6"], [6.6, "drag_play", "2"],
			[9.0, "shot", "fisica_fim"]]
		dur = 9.8
	elif scenario == "bugs512":
		_qa510_set_hand(["kaelen_iron_slash", "sera_veil_flame", "rinne_beacon_guard"])
		events = [[0.5, "hover_idx", "0"], [0.9, "drag_cancel", "0"], [3.0, "hover_idx", "0"],
			[3.8, "play_idx", "0"], [6.2, "hover_idx", "0"], [6.8, "drag_cancel", "0"],
			[9.0, "shot", "bugs_fim"]]
		dur = 9.8
	elif scenario == "chars512":
		_qa510_set_hand(["rinne_beacon_guard", "kaelen_iron_slash", "sera_veil_flame", "vex_quick_dagger"])
		events = [[0.6, "hover_idx", "0"], [1.4, "play_idx", "0"],
			[3.4, "hover_idx", "0"], [4.2, "play_idx", "0"],
			[6.2, "hover_idx", "0"], [7.0, "play_idx", "0"],
			[9.0, "hover_idx", "0"], [9.8, "play_idx", "0"], [12.0, "shot", "personagens_fim"]]
		dur = 12.8
	elif scenario == "perf512":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
		_qa510_set_hand(["rinne_beacon_guard", "kaelen_iron_slash", "sera_veil_flame", "vex_quick_dagger",
			"rinne_calm_breath", "kaelen_cold_stance", "sera_occult_cloak", "vex_shadow_dance"])
		events = [[0.5, "hover_idx", "2"], [0.7, "sweep", "2.0"], [3.0, "drag_cancel", "2"],
			[5.0, "inspect_idx", "2"], [6.6, "close_inspect", ""], [7.2, "play_idx", "2"],
			[9.4, "hover_idx", "0"], [9.6, "sweep", "1.6"], [11.6, "play_idx", "0"]]
		dur = 13.4
	elif scenario == "layers514":
		_qa510_set_hand(["sera_veil_flame", "rinne_beacon_guard", "kaelen_iron_slash", "vex_quick_dagger"])
		events = [[0.5, "inspect_idx", "0"], [3.4, "close_inspect", ""], [3.9, "inspect_idx", "1"],
			[6.8, "close_inspect", ""], [7.3, "inspect_idx", "2"], [10.2, "close_inspect", ""],
			[10.7, "inspect_idx", "3"], [13.6, "close_inspect", ""], [14.1, "shot", "camadas_fim"]]
		dur = 14.8
	elif scenario == "supremas514":
		_qa510_set_hand(["sera_veil_flame", "rinne_beacon_guard", "kaelen_iron_slash", "vex_quick_dagger"])
		events = [[0.6, "ego_idx", "0"], [3.6, "ego_idx", "1"], [6.6, "ego_idx", "2"], [9.6, "shot", "supremas_fim"]]
		dur = 10.6
	elif scenario == "idle":
		_qa510_set_hand(QA510_PILOT_HANDS["pilot_rinne"])
		events = [[0.6, "hover_idx", "0"], [1.2, "shot", "resolucao_hover"]]
		dur = 2.2
	_qa510 = {"scenario": scenario, "t": 0.0, "dur": dur, "events": events, "done": {},
		"sweep_until": -1.0, "drag_until": -1.0, "drag_from": Vector2.ZERO,
		"drag_to": Vector2.ZERO, "drag_release": "", "asserts": {}}
	_qa510_frame_times.clear()
	_qa510_last_usec = Time.get_ticks_usec()
	print("QA510 start scenario=", scenario, " dur=", dur, " squad=", GameState.selected_squad)


func _qa510_card_center_global(idx: int) -> Vector2:
	if idx >= 0 and idx < card_nodes.size() and is_instance_valid(card_nodes[idx]):
		var b: Control = card_nodes[idx]
		return b.get_global_transform() * (b.size * 0.5)
	return Vector2(size.x * 0.5, size.y * 0.85)


func _qa510_event(action: String, arg: String) -> void:
	match action:
		"hover_idx":
			hovered_card_idx = clampi(int(arg), 0, maxi(0, hand.size() - 1))
		"sweep":
			_qa510["sweep_until"] = float(_qa510["t"]) + float(arg)
			_qa510["sweep_from"] = float(_qa510["t"])
		"play_idx":
			energy = 9
			play_card(clampi(int(arg), 0, maxi(0, hand.size() - 1)))
		"play_first_attack":
			energy = 9
			for i in range(hand.size()):
				if int(hand[i].get("damage", 0)) > 0:
					play_card(i)
					break
		"play_first_defense":
			energy = 9
			for i in range(hand.size()):
				if int(hand[i].get("shield", 0)) > 0 or int(hand[i].get("heal", 0)) > 0:
					play_card(i)
					break
		"ultimate_first":
			ego_points = 7
			use_ego_skill(String(GameState.selected_squad[0]))
		"draw_ids":
			for cid in arg.split(","):
				draw_pile.append(CardDB.make_card(String(cid)))
			_draw_cards(arg.split(",").size())
			_refresh_ui()
		"drag_cancel", "drag_play":
			var idx := clampi(int(arg), 0, maxi(0, hand.size() - 1))
			_drag_idx = idx
			_drag_active = true
			hovered_card_idx = idx
			_drag_start = _qa510_card_center_global(idx)
			_drag_pos = _drag_start
			_qa510["drag_until"] = float(_qa510["t"]) + 1.15
			_qa510["drag_from"] = _drag_start
			_qa510["drag_to"] = _enemy_anchor(selected_target) + global_position if action == "drag_play" \
				else _drag_start + Vector2(120, -150)
			_qa510["drag_release"] = action
			_qa510["drag_energy_before"] = energy
			_qa510["drag_hand_before"] = hand.size()
		"end_turn":
			energy = 9
			end_turn()
			energy = 9
		"defeat":
			GameState.squad_hp = 0
			_on_defeat()
		"hand_shot":
			var parts := arg.split("|")
			_qa510_set_hand(parts[0].split(","))
			hovered_card_idx = 0
			_qa510_shot("cartas_" + parts[1])
		"inspect_idx":
			hovered_card_idx = clampi(int(arg), 0, maxi(0, hand.size() - 1))
			_open_inspection(hovered_card_idx)
		"close_inspect":
			if _inspect_view != null:
				_inspect_view.close_view()
		"hero_seq":
			var parts515 := arg.split(":")
			_trigger_hero_action(parts515[0], parts515[1], _enemy_anchor(selected_target))
		"victory":
			_on_victory()
		"epiphany":
			if not hand.is_empty():
				_epiphany_pending = hand[0]
				_epiphany_delay = 0.10
		"shot":
			_qa510_shot(arg)


func _qa510_shot(shot_name: String) -> void:
	if GameState.cli_qa510_shots == "":
		return
	DirAccess.make_dir_recursive_absolute(GameState.cli_qa510_shots)
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(GameState.cli_qa510_shots.path_join(shot_name + ".png"))
		print("QA510 shot ", shot_name)


func _qa510_finish() -> void:
	var times := _qa510_frame_times.duplicate()
	times.sort()
	var perf := {}
	if times.size() > 10:
		var sum := 0.0
		for v in times:
			sum += float(v)
		perf = {"frames": times.size(), "avg_ms": sum / float(times.size()),
			"p50_ms": float(times[int(times.size() * 0.50)]),
			"p95_ms": float(times[mini(times.size() - 1, int(times.size() * 0.95))]),
			"p99_ms": float(times[mini(times.size() - 1, int(times.size() * 0.99))]),
			"max_ms": float(times.back())}
	var hero_states := {}
	for hb in hero_boxes:
		hero_states[String(hb["cid"])] = {"state": String(hb.get("act_state", "")),
			"kind": String(hb.get("act_kind", "")), "t": float(hb.get("act_t", 0.0))}
	var payload := {"scenario": String(_qa510.get("scenario", "")), "perf": perf,
		"asserts": _qa510.get("asserts", {}), "hero_states": hero_states,
		"orphans": int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)),
		"texture_mem_mb": float(Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED)) / 1048576.0,
		"static_mem_mb": float(Performance.get_monitor(Performance.MEMORY_STATIC)) / 1048576.0,
		"draw_calls": int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
		"hand": hand.size(), "flights": card_fly.size(), "battle_over": battle_over,
		"defeat_pending": defeat_pending, "reduced_motion": GameState.reduced_motion}
	print("QA510 RESULT: ", JSON.stringify(payload))
	if GameState.cli_qa510_out != "":
		var f := FileAccess.open(GameState.cli_qa510_out, FileAccess.WRITE)
		if f != null:
			f.store_string(JSON.stringify(payload, "\t"))
			f.close()
	await AudioManager.drain_for_qa()
	get_tree().quit(0)


func _qa510_tick(delta: float) -> void:
	if _qa510.is_empty():
		return
	var now := Time.get_ticks_usec()
	if _qa510_last_usec > 0:
		_qa510_frame_times.append(float(now - _qa510_last_usec) / 1000.0)
	_qa510_last_usec = now
	_qa510["t"] = float(_qa510["t"]) + delta
	var t := float(_qa510["t"])
	# Cursor sintetico varrendo a carta em hover (tilt 3D demonstrado).
	if t <= float(_qa510.get("sweep_until", -1.0)) and hovered_card_idx >= 0:
		var center := _qa510_card_center_global(hovered_card_idx)
		var local_center := hand_area.get_global_transform().affine_inverse() * center
		var ph := (t - float(_qa510.get("sweep_from", 0.0))) * 2.4
		_qa510_cursor = local_center + Vector2(sin(ph) * 52.0, cos(ph * 0.8) * 62.0)
	else:
		_qa510_cursor = Vector2(-9999, -9999)
	# Arrastar sintetico com inercia e soltura real (_finish_drag).
	if _drag_active and t <= float(_qa510.get("drag_until", -1.0)):
		var total := 1.15
		var u := clampf(1.0 - (float(_qa510["drag_until"]) - t) / total, 0.0, 1.0)
		var prev := _drag_pos
		_drag_pos = Vector2(_qa510["drag_from"]).lerp(Vector2(_qa510["drag_to"]),
			CardMotionProfiles.ease_in_out(u)) + Vector2(sin(u * PI) * 26.0, -sin(u * PI) * 40.0)
		_drag_vel = (_drag_pos - prev) / maxf(delta, 0.001)
		_drag_target_enemy = _drag_enemy_at(_drag_pos)
		if u >= 1.0:
			var rel := String(_qa510.get("drag_release", ""))
			var e_before := int(_qa510.get("drag_energy_before", energy))
			var h_before := int(_qa510.get("drag_hand_before", hand.size()))
			if rel == "drag_cancel":
				_finish_drag(_drag_start + Vector2(120, -150))
				_qa510["asserts"]["drag_cancel_no_consume"] = energy == e_before and hand.size() == h_before
			else:
				_finish_drag(_drag_pos)
				_qa510["asserts"]["drag_play_consumed"] = hand.size() == h_before - 1
	for ev in _qa510["events"]:
		var key := str(ev[0]) + ":" + String(ev[1]) + ":" + String(ev[2])
		if t >= float(ev[0]) and not _qa510["done"].has(key):
			_qa510["done"][key] = true
			_qa510_event(String(ev[1]), String(ev[2]))
	if t >= float(_qa510["dur"]):
		var scenario_done := String(_qa510["scenario"])
		_qa510["dur"] = 1e9
		print("QA510 done scenario=", scenario_done)
		_qa510_finish()


func _capture_screenshot() -> void:
	var out := GameState.cli_screenshot_target
	GameState.cli_screenshot_target = ""
	print("SHOT frame=", _frame_cnt, " defeat=", defeat_pending, " delay=", defeat_delay)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(out)
	# Aguarde a liberação das vozes também nas capturas com áudio real.
	await AudioManager.drain_for_qa()
	get_tree().quit()


func _setup_enemies() -> void:
	enemies.clear()
	var act := GameState.current_act
	var floor_scale := maxi(0, GameState.current_floor - 1) + (8 if act >= 2 else 0)
	if room_type == "boss":
		if act >= 2:
			enemies.append(_make_enemy("Soberano do Eclipse", 215, "res://assets/enemies/sovereign_eclipse.png", "boss", 18, 8, 5))
		else:
			enemies.append(_make_enemy("O Arauto da Maré Zero", 135, "res://assets/enemies/arauto_da_mare_zero.png", "boss", 14, 6, 5))
	elif room_type == "elite":
		if act >= 2:
			enemies.append(_make_enemy("Inquisidor do Véu", 105 + floor_scale * 4, "res://assets/enemies/eclipse_inquisitor.png", "elite", 15, 5, 4))
			enemies.append(_make_enemy("Devorador Abissal", 52 + floor_scale * 3, "res://assets/enemies/abyss_devourer.png", "normal", 10, 3, 4))
		elif randf() < 0.5:
			enemies.append(_make_enemy("Cavaleiro Sem Nome", 78 + floor_scale * 4, "res://assets/enemies/cavaleiro_sem_nome.png", "elite", 12, 5, 4))
			enemies.append(_make_enemy("Acólito da Fenda", 34 + floor_scale * 2, "res://assets/enemies/acolito_da_fenda.png", "normal", 7, 3, 3))
		else:
			enemies.append(_make_enemy("Guardião do Abismo", 92 + floor_scale * 5, "res://assets/enemies/guardiao_do_abismo.png", "elite", 13, 5, 4))
	else:
		var roll := 1 if GameState.in_prologue_battle() else randi() % 3
		var prefix := "Abissal " if act >= 2 else ""
		if roll == 0:
			enemies.append(_make_enemy(prefix + "Horror da Maré A", 42 + floor_scale * 4, "res://assets/enemies/abissal_horror_da_mare.png" if act >= 2 else "res://assets/enemies/horror_da_mare.png", "normal", 8 + (3 if act >= 2 else 0), 3, 4))
			enemies.append(_make_enemy(prefix + "Horror da Maré B", 36 + floor_scale * 3, "res://assets/enemies/abissal_horror_da_mare.png" if act >= 2 else "res://assets/enemies/horror_da_mare.png", "normal", 7 + (2 if act >= 2 else 0), 3, 3))
		elif roll == 1:
			enemies.append(_make_enemy(prefix + "Sentinela Oca", 56 + floor_scale * 4, "res://assets/enemies/abissal_sentinela_oca.png" if act >= 2 else "res://assets/enemies/sentinela_oca.png", "normal", 10 + (3 if act >= 2 else 0), 4, 4))
			if not GameState.in_prologue_battle():
				enemies.append(_make_enemy(prefix + "Eco Rastejante", 32 + floor_scale * 3, "res://assets/enemies/abissal_eco_rastejante.png" if act >= 2 else "res://assets/enemies/eco_rastejante.png", "normal", 6 + (2 if act >= 2 else 0), 2, 3))
		else:
			enemies.append(_make_enemy(prefix + "Predador da Espiral", 74 + floor_scale * 5, "res://assets/enemies/abissal_predador_da_espiral.png" if act >= 2 else "res://assets/enemies/predador_da_espiral.png", "normal", 11 + (3 if act >= 2 else 0), 4, 4))

	for i in range(enemies.size()):
		var e: Dictionary = enemies[i]
		e["support"] = act == 2 and i > 0 and room_type == "combat"
		_roll_intent(e, 0)


func _make_enemy(ename: String, hp: int, tex_path: String, tier: String, base_atk: int, max_tenacity: int, base_countdown: int) -> Dictionary:
	return {
		"name": ename,
		"hp": hp,
		"max_hp": hp,
		"shield": 0,
		"base_atk": base_atk,
		"tier": tier,
		"tex": tex_path,
		"corrosion": 0,
		"vulnerable": 0,
		"tenacity": max_tenacity,
		"max_tenacity": max_tenacity,
		"broken": false,
		"action_cd": base_countdown,
		"max_action_cd": base_countdown,
		"intent": {},
		"turn_idx": 0
	}


func _roll_intent(e: Dictionary, t_idx: int) -> void:
	var tier := String(e["tier"])
	var atk := int(e["base_atk"])
	var step := t_idx % 4
	# O Soberano expõe uma marca antes do golpe mental. A vítima permanece
	# a mesma até resolver a intenção, inclusive se o Estresse mudar.
	if tier == "boss" and GameState.current_act == 2 and step == 1:
		var marked := String(GameState.selected_squad[0])
		for cid in GameState.selected_squad:
			if int(GameState.stress[cid]) > int(GameState.stress[marked]):
				marked = String(cid)
		e["intent"] = {"kind": "eclipse", "dmg": 8, "stress": 22, "art": "stress",
			"target": marked, "label": "8 • %s +22 Estresse" % TownDB.get_character(marked)["short"]}
	elif tier == "boss":
		match step:
			0:
				e["intent"] = {"kind": "attack", "dmg": atk, "hits": 1, "art": "attack", "label": "%d" % atk}
			1:
				e["intent"] = {"kind": "stress", "dmg": 8, "stress": 22, "art": "stress", "label": "8 + 22 Estresse"}
			2:
				e["intent"] = {"kind": "multi", "dmg": 7, "hits": 3, "art": "attack", "label": "7×3"}
			3:
				e["intent"] = {"kind": "defend_buff", "shield": 14, "dmg": 10, "art": "shield", "label": "+14 Escudo • 10 dano"}
	elif tier == "elite":
		match step % 3:
			0:
				e["intent"] = {"kind": "attack", "dmg": atk, "hits": 1, "art": "attack", "label": "%d" % atk}
			1:
				e["intent"] = {"kind": "stress", "dmg": 6, "stress": 18, "art": "stress", "label": "6 + 18 Estresse"}
			2:
				var m := maxi(5, int(atk * 0.55))
				e["intent"] = {"kind": "multi", "dmg": m, "hits": 2, "art": "attack", "label": "%d×2" % m}
	else:
		# No Abismo os inimigos de apoio defendem antes da pressão mental.
		# Preserva os mesmos quatro movimentos e separa ataques simultâneos.
		if bool(e.get("support", false)):
			step = [2, 0, 0, 1][step]
		match step % 3:
			0:
				e["intent"] = {"kind": "attack", "dmg": atk, "hits": 1, "art": "attack", "label": "%d" % atk}
			1:
				e["intent"] = {"kind": "stress", "dmg": 4, "stress": 14, "art": "stress", "label": "4 + 14 Estresse"}
			2:
				e["intent"] = {"kind": "defend", "shield": 8, "art": "shield", "label": "+8"}
	e["turn_idx"] = t_idx + 1


func _setup_deck() -> void:
	draw_pile.clear()
	for c in GameState.run_deck:
		draw_pile.append((c as Dictionary).duplicate(true))
	draw_pile.shuffle()
	# QA: a carta forçada vai para o fim da pilha porque a compra usa pop_back.
	# Se ela nao esta no baralho da run, entra uma copia para o teste de VFX.
	if GameState.cli_force_card != "":
		var forced: Dictionary = {}
		for i in range(draw_pile.size()):
			if String((draw_pile[i] as Dictionary).get("id", "")) == GameState.cli_force_card:
				forced = draw_pile[i]
				draw_pile.remove_at(i)
				break
		if forced.is_empty():
			forced = CardDB.make_card(GameState.cli_force_card)
		if not forced.is_empty():
			draw_pile.append(forced)
	hand.clear()
	discard_pile.clear()
	exhaust_pile.clear()


func get_campaign_stage() -> Node:
	return _campaign_stage


func _is_suprema_blocking_input() -> bool:
	return _campaign_stage != null and is_instance_valid(_campaign_stage) \
		and _campaign_stage.has_method("is_suprema_playing") \
		and bool(_campaign_stage.call("is_suprema_playing"))


func _make_gothic_plate(bg_col: Color, border_col: Color, radius: int = 5, pad_x: float = 8.0, pad_y: float = 4.0, border_w: int = 1) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg_col
	st.border_color = border_col
	st.set_border_width_all(border_w)
	st.set_corner_radius_all(radius)
	st.content_margin_left = pad_x
	st.content_margin_right = pad_x
	st.content_margin_top = pad_y
	st.content_margin_bottom = pad_y
	return st


func _build_ui() -> void:
	_sera_stage = null
	_unshown_hits.clear()
	_campaign_stage = null
	_campaign_stage_clip = null
	_campaign_stage_last_view = Vector2.ZERO
	_campaign_stage_last_hero_xs.clear()
	_campaign_stage_last_enemy_xs.clear()
	_campaign_stage_anchors_ready = false
	_suppress_legacy_cutin = false
	_was_suprema_playing = false
	_pending_stage_victory = false

	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.texture = ThemeUI.act_background(GameState.current_act)
	# O fundo ruidoso vira margem: perde cor e valor para o palco claro assumir.
	var backdrop_shader := ThemeUI.load_shader_safe("res://assets/fx/stage_backdrop.gdshader")
	if backdrop_shader != null:
		var bmat := ShaderMaterial.new()
		bmat.shader = backdrop_shader
		bg.material = bmat
	else:
		bg.modulate = UITokens.with_alpha(UITokens.TEXT_3, 1.0)
	add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# O veu chapado apagava o cenario; a profundidade agora vem do shader.
	shade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.06)
	add_child(shade)

	# 5.29: nevoa baixa + brasas do cenario, entre o fundo e o palco.
	var ambience529 = AMBIENCE529.new()
	ambience529.act = GameState.current_act
	add_child(ambience529)

	# Veu do topo: o HUD fica sobre um gradiente unico, nao sobre caixas.
	var top_veil := TextureRect.new()
	top_veil.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	top_veil.offset_bottom = 176
	top_veil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_veil.stretch_mode = TextureRect.STRETCH_SCALE
	top_veil.texture = ThemeUI.vertical_fade(
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.82),
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.0))
	top_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(top_veil)

	# Palco: poca de luz macia atras das unidades, sem retangulo chapado. O
	# fundo continua sendo a arte; o que separa combate de margem e a luz.
	stage_layer = Control.new()
	stage_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage_layer)

	stage_glow = ColorRect.new()
	stage_glow.color = UITokens.PLANE_STAGE
	# Com cenario de verdade o plato chapado virava parede cinza no meio da
	# tela: fica so como luz fraca de piso.
	stage_glow.modulate = Color(1.0, 1.0, 1.0, 0.16)
	stage_glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Queda nas quatro bordas: o palco le como luz de piso, nao como painel.
	var stage_shader := ThemeUI.load_shader_safe("res://assets/fx/stage_light.gdshader")
	if stage_shader != null:
		var smat := ShaderMaterial.new()
		smat.shader = stage_shader
		# Queda longa em y: o plato curto deixava a borda de cima visivel como
		# uma linha reta atravessando a tela.
		smat.set_shader_parameter("edge_x", 0.10)
		smat.set_shader_parameter("edge_y", 0.22)
		stage_glow.material = smat
	stage_layer.add_child(stage_glow)

	# Fase 5.94D.5: palco animado completo (CampaignStage) montado atras de root_vb.
	if ResourceLoader.exists(CAMPAIGN_STAGE_PATH):
		var stage_script: Variant = load(CAMPAIGN_STAGE_PATH)
		if stage_script is Script:
			var st_node: Variant = (stage_script as Script).new()
			if st_node is Node:
				_campaign_stage_clip = Control.new()
				_campaign_stage_clip.name = "CampaignStageClip"
				_campaign_stage_clip.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
				_campaign_stage_clip.clip_contents = true
				_campaign_stage_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
				add_child(_campaign_stage_clip)
				_campaign_stage = st_node as Node
				_campaign_stage.name = "CampaignStage"
				_campaign_stage_clip.add_child(_campaign_stage)
				if _campaign_stage.has_signal("hero_suprema_impact"):
					_campaign_stage.connect("hero_suprema_impact",_on_hero_suprema_impact)
				if _campaign_stage.has_method("setup_encounter"):
					_campaign_stage.call("setup_encounter", GameState.current_act, room_type, GameState.selected_squad, enemies)
				bg.visible = false
				shade.visible = false
				ambience529.visible = false
				stage_glow.visible = false
				top_veil.offset_bottom = 112
				top_veil.modulate.a = 0.72

	var root_vb := VBoxContainer.new()
	root_vb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	root_vb.offset_bottom = -8
	root_vb.add_theme_constant_override("separation", 0)
	add_child(root_vb)

	# === TOP HUD CLUSTER (Estilo CZN: Barra PV Compartilhada + Medidor Rosa de Estresse + Status + Velocidade 1x/2x) ===
	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 8)
	root_vb.add_child(top_hb)

	var hp_cluster := PanelContainer.new()
	hp_cluster.custom_minimum_size = Vector2(540, 46) # 5.47: devolve respiro ao palco
	# Placa gotica translucida no topo: leitura nitida sobre ceu do Ato 1 e Ato 2 sem roubar altura.
	hp_cluster.add_theme_stylebox_override("panel", _make_gothic_plate(
		Color(0.036, 0.026, 0.060, 0.72), Color(0.76, 0.60, 0.36, 0.36), 5, 10.0, 3.0, 1))
	top_hb.add_child(hp_cluster)

	var hp_vb := VBoxContainer.new()
	hp_vb.add_theme_constant_override("separation", 4)
	hp_cluster.add_child(hp_vb)

	var hp_cap_row := HBoxContainer.new()
	hp_cap_row.add_theme_constant_override("separation", 8)
	hp_vb.add_child(hp_cap_row)

	var hp_cap := Label.new()
	hp_cap.text = "VIDA DA COMITIVA"
	ThemeUI.apply_label(hp_cap, "meta", UITokens.TEXT_2)
	hp_cap.add_theme_constant_override("outline_size", 4) # 5.38 legivel sobre o cenario
	hp_cap.add_theme_color_override("font_outline_color", UITokens.with_alpha(UITokens.PLANE_VOID, 0.90))
	hp_cap_row.add_child(hp_cap)

	top_hp_lbl = Label.new()
	top_hp_lbl.text = "117 / 117"
	top_hp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hp_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ThemeUI.apply_label(top_hp_lbl, "num_critical")
	hp_cap_row.add_child(top_hp_lbl)

	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 8)
	hp_vb.add_child(hp_row)

	# Trilho proprio em vez de traco solto: o quanto falta fica evidente.
	var hp_bar_wrap := Control.new()
	hp_bar_wrap.custom_minimum_size = Vector2(250, 16)
	hp_bar_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_bar_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hp_bar_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hp_row.add_child(hp_bar_wrap)

	top_hp_bar = ProgressBar.new()
	top_hp_bar.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	top_hp_bar.show_percentage = false
	top_hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hfill := StyleBoxFlat.new()
	hfill.bg_color = UITokens.HP_ALLY
	hfill.set_corner_radius_all(UITokens.RADIUS)
	var hbg := StyleBoxFlat.new()
	hbg.bg_color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.60)
	hbg.set_corner_radius_all(UITokens.RADIUS)
	top_hp_bar.add_theme_stylebox_override("fill", hfill)
	top_hp_bar.add_theme_stylebox_override("background", hbg)
	hp_bar_wrap.add_child(top_hp_bar)
	hp_bar_wrap.add_child(ThemeUI.bar_ticks(10))

	# Escudo em chip proprio: leitura separada do PV compartilhado.
	var shield_chip := PanelContainer.new()
	shield_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shield_chip.add_theme_stylebox_override("panel", ThemeUI.role_chip())
	hp_row.add_child(shield_chip)

	var shield_hb := HBoxContainer.new()
	shield_hb.add_theme_constant_override("separation", 4)
	shield_chip.add_child(shield_hb)

	var shield_icon := TextureRect.new()
	if ResourceLoader.exists("res://assets/status/shield.webp"):
		shield_icon.custom_minimum_size = Vector2(14, 14)
		shield_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		shield_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		shield_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		shield_icon.texture = ThemeUI.load_tex_safe("res://assets/status/shield.webp")
		shield_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shield_hb.add_child(shield_icon)

	shield_lbl = Label.new()
	ThemeUI.apply_label(shield_lbl, "meta", UITokens.TEXT)
	shield_hb.add_child(shield_lbl)

	var stress_icon := TextureRect.new()
	if ResourceLoader.exists("res://assets/status/stress.webp"):
		stress_icon.custom_minimum_size = Vector2(14, 14)
		stress_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		stress_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		stress_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		stress_icon.texture = ThemeUI.load_tex_safe("res://assets/status/stress.webp")
		stress_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hp_row.add_child(stress_icon)

	top_stress_bar = ProgressBar.new()
	top_stress_bar.custom_minimum_size = Vector2(80, 12)
	top_stress_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top_stress_bar.max_value = 100
	top_stress_bar.show_percentage = false
	top_stress_bar.tooltip_text = "Estresse médio da comitiva"
	var st_fill := StyleBoxFlat.new()
	st_fill.bg_color = UITokens.HP_ENEMY
	st_fill.set_corner_radius_all(UITokens.RADIUS)
	top_stress_bar.add_theme_stylebox_override("fill", st_fill)
	top_stress_bar.add_theme_stylebox_override("background", hbg)
	hp_row.add_child(top_stress_bar)

	var syn_panel := PanelContainer.new()
	syn_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	syn_panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	top_hb.add_child(syn_panel)

	var syn_vb := VBoxContainer.new()
	syn_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	syn_vb.add_theme_constant_override("separation", 0)
	syn_panel.add_child(syn_vb)

	turn_lbl = Label.new()
	turn_lbl.text = "TURNO 1"
	turn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ThemeUI.header(turn_lbl, UITokens.FONT_TITLE, UITokens.TEXT)
	syn_vb.add_child(turn_lbl)

	chain_pips.clear()
	var chain_row := HBoxContainer.new()
	chain_row.alignment = BoxContainer.ALIGNMENT_CENTER
	chain_row.add_theme_constant_override("separation", 8)
	syn_vb.add_child(chain_row)

	var chain_rule_l := ColorRect.new()
	chain_rule_l.custom_minimum_size = Vector2(40, 1)
	chain_rule_l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chain_rule_l.color = UITokens.with_alpha(UITokens.TEXT_3, 0.25)
	chain_row.add_child(chain_rule_l)
	for _ci in range(COMBO_MAX):
		var pip := Label.new()
		pip.text = "◆"
		pip.add_theme_font_size_override("font_size", UITokens.FONT_META)
		pip.add_theme_color_override("font_color", UITokens.TEXT_3)
		chain_row.add_child(pip)
		chain_pips.append(pip)
	var chain_rule_r := ColorRect.new()
	chain_rule_r.custom_minimum_size = Vector2(40, 1)
	chain_rule_r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chain_rule_r.color = UITokens.with_alpha(UITokens.TEXT_3, 0.25)
	chain_row.add_child(chain_rule_r)

	syn_lbl = Label.new()
	syn_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	syn_lbl.clip_text = true
	ThemeUI.apply_label(syn_lbl, "body", UITokens.TEXT)
	syn_vb.add_child(syn_lbl)

	speed_btn = Button.new()
	speed_btn.custom_minimum_size = Vector2(72, 48)
	speed_btn.text = "2x" if GameState.battle_speed > 1.2 else "1x"
	# Sem placa: o botao e o rotulo. O hover acende o texto, nao um retangulo.
	speed_btn.flat = true
	speed_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND # 5.82
	speed_btn.add_theme_stylebox_override("focus", ThemeUI.focus_ring())
	speed_btn.add_theme_color_override("font_focus_color", UITokens.ACCENT_LIGHT)
	speed_btn.add_theme_color_override("font_color", UITokens.TEXT)
	speed_btn.add_theme_color_override("font_hover_color", UITokens.TEXT)
	speed_btn.add_theme_color_override("font_pressed_color", UITokens.TEXT)
	speed_btn.pressed.connect(func():
		if _consume_drag_click():
			return
		_battle_sound("ui_click")
		GameState.battle_speed = 1.0 if GameState.battle_speed > 1.2 else 1.8
		speed_btn.text = "2x" if GameState.battle_speed > 1.2 else "1x"
	)

	var help_btn := Button.new()
	help_btn.custom_minimum_size = Vector2(88, 48)
	help_btn.text = "Guia"
	help_btn.flat = true
	help_btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND # 5.82
	help_btn.add_theme_stylebox_override("focus", ThemeUI.focus_ring())
	help_btn.add_theme_color_override("font_focus_color", UITokens.ACCENT_LIGHT)
	help_btn.add_theme_color_override("font_color", UITokens.TEXT)
	help_btn.add_theme_color_override("font_hover_color", UITokens.TEXT)
	help_btn.add_theme_color_override("font_pressed_color", UITokens.TEXT)
	help_btn.pressed.connect(func():
		if _consume_drag_click():
			return
		_set_help_visible(not help_modal.visible)
	)
	# The campaign header in RunScene owns HP and turn. Keep the combat data
	# bindings for the test harness, and put Guide and Speed by End Turn.
	top_hb.hide()

	# === ARENA PRINCIPAL: EGO SKILLS (ESQUERDA) + 3 HEROIS + INIMIGOS ===
	var mid_hb := HBoxContainer.new()
	mid_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_hb.add_theme_constant_override("separation", 0)
	root_vb.add_child(mid_hb)
	_mid_row = mid_hb

	# The same horizontal slots drive the characters, their hotkeys and stress.
	var wing := Control.new()
	wing.custom_minimum_size.x = 87
	wing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_hb.add_child(wing)
	left_ego_root = Control.new()
	left_ego_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ego_btns_box = HBoxContainer.new()
	ego_btns_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ego_btns_box.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	ego_btns_box.add_theme_constant_override("separation", 10)
	left_ego_root.add_child(ego_btns_box)

	# 3 Herois no Campo Esquerdo
	var heroes_row := HBoxContainer.new()
	heroes_row.custom_minimum_size.x = 470
	heroes_row.alignment = BoxContainer.ALIGNMENT_CENTER
	heroes_row.add_theme_constant_override("separation", 10)
	mid_hb.add_child(heroes_row)
	_heroes_row = heroes_row
	# O HBox distribui as fichas. A camada livre permite que os ombros se
	# sobreponham sem deslocar nomes, barras ou a coluna das Supremas.
	var figures := Node2D.new()
	figures.name = "Formation"
	heroes_row.add_child(figures)
	# Névoa única entre as silhuetas e a tipografia, sem caixas por herói.
	var foot := Node2D.new()
	heroes_row.add_child(foot)
	_formation_shadow = TextureRect.new()
	_formation_shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_formation_shadow.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_formation_shadow.texture = ThemeUI.plate_fade(
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.89), 0.105, 0.54)
	if _campaign_stage != null:
		_formation_shadow.visible = false
	foot.add_child(_formation_shadow)

	hero_boxes.clear()
	for cid in GameState.selected_squad:
		var ch := TownDB.get_character(String(cid))
		# Reserva fixa para as informações. A figura usa a camada livre.
		var hcard := Control.new()
		hcard.custom_minimum_size = Vector2(150, 332)
		hcard.size_flags_vertical = Control.SIZE_SHRINK_END
		hcard.clip_contents = true
		hcard.mouse_filter = Control.MOUSE_FILTER_IGNORE
		heroes_row.add_child(hcard)

		var hvb := VBoxContainer.new()
		hvb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		hvb.add_theme_constant_override("separation", 4)
		hvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hcard.add_child(hvb)

		var slot := Control.new()
		slot.custom_minimum_size = Vector2(0, 196)
		slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hvb.add_child(slot)

		# Selo de vitima da Marca do Soberano do Eclipse (visivel sem mover name_lbl).
		var mark_badge := PanelContainer.new()
		mark_badge.visible = false
		mark_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark_badge.set_anchors_preset(PRESET_CENTER_BOTTOM)
		mark_badge.offset_left = -66
		mark_badge.offset_right = 66
		mark_badge.offset_top = -26
		mark_badge.offset_bottom = -2
		var mark_st := _make_gothic_plate(
			Color(0.24, 0.035, 0.085, 0.94), Color(0.95, 0.72, 0.34, 0.96), 4, 6.0, 2.0, 1)
		mark_badge.add_theme_stylebox_override("panel", mark_st)
		slot.add_child(mark_badge)

		var mark_lbl := Label.new()
		mark_lbl.text = "☽ MARCADO"
		mark_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mark_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		ThemeUI.apply_label(mark_lbl, "meta", Color("ffd88a"))
		mark_lbl.add_theme_constant_override("outline_size", 3)
		mark_lbl.add_theme_color_override("font_outline_color", Color(0.16, 0.02, 0.05, 0.95))
		mark_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark_badge.add_child(mark_lbl)
		var port_wrap := Control.new()
		port_wrap.name = "Figure_" + String(cid)
		port_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		figures.add_child(port_wrap)

		var port := TextureRect.new()
		# Sem moldura a figura ocupa a largura toda: o busto emoldurado em 20 px
		# existia para caber dentro da carta.
		port.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		port.offset_top = 4
		port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		# A arte e 3:4 como o painel: COVERED cortava as laterais sem ganhar
		# altura nenhuma. CENTERED mostra a figura inteira.
		port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		port.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		# Alfa de verdade (assets/portraits/cut, gerado com rembg). O luma_key
		# nao separava o casaco escuro do fundo fotografico: sobrava um retangulo
		# cinza sobre a neblina. Sem cutout, cai na folha de idle com o key antigo.
		var cut_path := "res://assets/portraits/cut/%s.webp" % String(cid)
		var fade_shader := ThemeUI.load_shader_safe("res://assets/fx/hero_fade.gdshader")
		var idle_frames: Array = []
		var after: TextureRect = null
		if ResourceLoader.exists(cut_path):
			port.texture = ThemeUI.load_tex_safe(cut_path)
			if fade_shader != null:
				port.material = ThemeUI.hero_material(String(cid), ch, GameState.current_act)
				var action_path := "res://assets/portraits/%s_attack.webp" % cid
				if port.material != null and ResourceLoader.exists(action_path):
					var action_tex := ThemeUI.load_tex_safe(action_path)
					if action_tex != null:
						(port.material as ShaderMaterial).set_shader_parameter("action_art", action_tex)
						port.set_meta("action_art", true)
			# Rastro de movimento: copia da figura, tingida com o acento do dono.
			# Entra antes do busto para ficar atras dele.
			after = TextureRect.new()
			after.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
			after.offset_top = 4
			after.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			after.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			after.texture = port.texture
			after.mouse_filter = Control.MOUSE_FILTER_IGNORE
			if fade_shader != null:
				var gmat := ShaderMaterial.new()
				gmat.shader = fade_shader
				after.material = gmat
			port_wrap.add_child(after)
		else:
			idle_frames = ThemeUI.sheet_frames("res://assets/anim/heroes/%s_idle.webp" % String(cid), 4)
			port.texture = idle_frames[0] if not idle_frames.is_empty() else ThemeUI.load_tex_safe(ch["portrait"])
			port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			var key_shader := ThemeUI.load_shader_safe("res://assets/fx/luma_key.gdshader")
			if key_shader != null:
				var kmat := ShaderMaterial.new()
				kmat.shader = key_shader
				kmat.set_shader_parameter("frame_fade", 0.04)
				kmat.set_shader_parameter("oval_fade", 0.88)
				port.material = kmat
		# Luar frio atras do busto: a figura se separa do nevoeiro sem moldura.
		var backlight := TextureRect.new()
		backlight.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		backlight.offset_left = -24
		backlight.offset_right = 24
		backlight.offset_top = -16
		backlight.offset_bottom = 8
		backlight.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		backlight.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		backlight.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.TEXT, 0.16))
		backlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
		port_wrap.add_child(backlight)

		port_wrap.add_child(port)

		var pres := CharacterPresentation.new()
		port_wrap.add_child(pres)
		pres.setup(String(cid), port, "stage", hero_boxes.size())
		if cid == "sera" and _campaign_stage == null:
			_sera_stage = SeraStage.new()
			_sera_stage.name = "Sera594B"
			port_wrap.add_child(_sera_stage)
		if _campaign_stage != null:
			port.self_modulate.a = 0.0
			pres.modulate.a = 0.0
			backlight.visible = false
			if after != null:
				after.visible = false
			pres.sync_stage_state("rest", "", 0.0, 0.35, 1.0, 0.0, 0.0, 0.0)
			var pmat_init := port.material as ShaderMaterial
			if pmat_init != null:
				pmat_init.set_shader_parameter("alpha_mul", 0.0)


		var cue := TextureRect.new()
		cue.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		cue.offset_top = -94
		cue.offset_bottom = -36
		cue.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		cue.stretch_mode = TextureRect.STRETCH_SCALE
		cue.texture = ThemeUI.radial_glow(UITokens.with_alpha(ch["accent"], 0.65))
		cue.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cue.modulate.a = 0.0
		hcard.add_child(cue)
		hcard.move_child(cue, 0)

		var info_plate := PanelContainer.new()
		info_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var info_st := _make_gothic_plate(
			Color(0.036, 0.025, 0.058, 0.82), Color(0.74, 0.58, 0.36, 0.42), 5, 6.0, 3.0, 1)
		info_plate.add_theme_stylebox_override("panel", info_st)
		hvb.add_child(info_plate)
		info_plate.visible = _campaign_stage == null
		if _campaign_stage != null:
			slot.custom_minimum_size.y = 232
			mark_badge.offset_top = -80
			mark_badge.offset_bottom = -55

		var info_vb := VBoxContainer.new()
		info_vb.add_theme_constant_override("separation", 2)
		info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_plate.add_child(info_vb)

		var nlbl := Label.new()
		nlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ThemeUI.apply_label(nlbl, "unit_name")
		nlbl.add_theme_constant_override("outline_size", 5)
		nlbl.add_theme_color_override(
			"font_outline_color", UITokens.with_alpha(UITokens.PLANE_VOID, 0.92))
		info_vb.add_child(nlbl)

		var pips_lbl := Label.new()
		pips_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ThemeUI.apply_label(pips_lbl, "meta", UITokens.TEXT_2)
		pips_lbl.add_theme_constant_override("outline_size", 3)
		pips_lbl.add_theme_color_override(
			"font_outline_color", UITokens.with_alpha(UITokens.PLANE_VOID, 0.90))
		info_vb.add_child(pips_lbl)

		# Barra fina: 4 px, sem trilho pesado. O numero ao lado ja diz o valor.
		var sbar := ProgressBar.new()
		sbar.custom_minimum_size = Vector2(0, 4)
		sbar.max_value = 100
		sbar.show_percentage = false
		var sfill := StyleBoxFlat.new()
		sfill.bg_color = UITokens.HP_ENEMY
		sfill.set_corner_radius_all(2)
		var sbg := StyleBoxFlat.new()
		sbg.bg_color = UITokens.with_alpha(UITokens.TEXT_3, 0.42)
		sbg.set_corner_radius_all(2)
		sbar.add_theme_stylebox_override("fill", sfill)
		sbar.add_theme_stylebox_override("background", sbg)
		info_vb.add_child(sbar)

		var slbl := Label.new()
		slbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ThemeUI.apply_label(slbl, "body", UITokens.TEXT)
		slbl.add_theme_constant_override("outline_size", 3)
		slbl.add_theme_color_override(
			"font_outline_color", UITokens.with_alpha(UITokens.PLANE_VOID, 0.90))
		info_vb.add_child(slbl)

		hero_boxes.append({
			"cid": String(cid),
			"panel": hcard,
			"info_plate": info_plate,
			"info_style": info_st,
			"mark_badge": mark_badge,
			"mark_lbl": mark_lbl,
			"mark_style": mark_st,
			"port": port,
			"after": after,
			"backlight": backlight,
			"name_lbl": nlbl,
			"pips_lbl": pips_lbl,
			"bar": sbar,
			"lbl": slbl,
			"accent": ch["accent"],
			"figure": port_wrap,
			"cue": cue,
			"slot": slot,
			"dash_x": 0.0,
			"glow": 0.0,
			"idle_frames": idle_frames,
			"idle_idx": 0,
			"idle_t": 0.0,
			"idle_on": false,
			"pres": pres,
			"mood": "neutral",
			"pain": 0.0,
			"recovery_t": 0.0,
			"epiphany_t": 0.0,
			"friction_t": 0.0
		})

	var space := Control.new()
	space.custom_minimum_size.x = 162.0 if enemies.size() == 1 else 85.0
	space.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mid_hb.add_child(space)
	var enemies_row := HBoxContainer.new()
	enemies_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enemies_row.alignment = BoxContainer.ALIGNMENT_CENTER
	enemies_row.add_theme_constant_override("separation", 18)
	mid_hb.add_child(enemies_row)
	_enemies_row = enemies_row

	enemy_boxes.clear()
	for i in range(enemies.size()):
		var e: Dictionary = enemies[i]
		var btn := Button.new()
		# Figura solta no palco: mais alta que a carta de heroi e assentada na
		# mesma linha de piso, para ler como quem encara a comitiva.
		btn.custom_minimum_size = Vector2(408 if enemies.size()==1 else 282, 390)
		btn.draw.connect(Gothic.enemy.bind(btn))
		btn.resized.connect(btn.queue_redraw)
		btn.size_flags_vertical = Control.SIZE_SHRINK_END
		_style_enemy_btn(btn, i == selected_target, false)
		var idx := i
		btn.pressed.connect(func():
			if _consume_drag_click() or _is_suprema_blocking_input():
				return
			if int(enemies[idx]["hp"]) > 0:
				_battle_sound("ui_click")
				selected_target = idx
				_show_banner("Alvo: %s" % enemies[idx]["name"], 1.0)
				_refresh_ui()
		)
		enemies_row.add_child(btn)

		var evb := VBoxContainer.new()
		evb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		evb.offset_left=8
		evb.offset_right=-8
		evb.offset_top=-16
		evb.offset_bottom=-2
		evb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		evb.add_theme_constant_override("separation", 2)
		btn.add_child(evb)

		# Sombra de palco do inimigo: so atras do nome e das barras. Sem ela o
		# rotulo caia sobre a pedra clara do castelo (3.3:1). Sem aresta, nao
		# vira faixa preta.
		var scrim := TextureRect.new()
		scrim.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
		scrim.offset_top = -112
		scrim.offset_bottom = 0
		scrim.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		scrim.stretch_mode = TextureRect.STRETCH_SCALE
		scrim.texture = ThemeUI.plate_fade(
			UITokens.with_alpha(UITokens.PLANE_VOID, 0.90), 0.24, 0.30)
		scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if _campaign_stage != null:
			scrim.visible = false
		btn.add_child(scrim)
		btn.move_child(scrim, 0)
# Linha de topo do inimigo: Diamante Vermelho de Contagem de Acao + Intencao
		var top_erow := HBoxContainer.new()
		top_erow.alignment = BoxContainer.ALIGNMENT_END if enemies.size() == 1 else BoxContainer.ALIGNMENT_CENTER
		top_erow.add_theme_constant_override("separation", 8)
		top_erow.mouse_filter = Control.MOUSE_FILTER_IGNORE
		evb.add_child(top_erow)

		var cd_badge := PanelContainer.new()
		cd_badge.custom_minimum_size = Vector2(36, 24)
		cd_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var cd_st := _make_gothic_plate(
			Color(0.16, 0.030, 0.062, 0.90), Color(0.90, 0.30, 0.36, 0.72), 4, 6.0, 2.0, 1)
		cd_badge.add_theme_stylebox_override("panel", cd_st)
		top_erow.add_child(cd_badge)

		var cd_lbl := Label.new()
		cd_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ThemeUI.apply_label(cd_lbl, "num_critical", UITokens.HP_ENEMY)
		cd_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cd_badge.add_child(cd_lbl)

		var intent_chip := PanelContainer.new()
		intent_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var intent_st := _make_gothic_plate(
			Color(0.042, 0.028, 0.068, 0.90), Color(0.78, 0.62, 0.38, 0.56), 4, 8.0, 2.0, 1)
		intent_chip.add_theme_stylebox_override("panel", intent_st)
		top_erow.add_child(intent_chip)

		var intent_row := HBoxContainer.new()
		intent_row.alignment = BoxContainer.ALIGNMENT_CENTER
		intent_row.add_theme_constant_override("separation", 4)
		intent_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		intent_chip.add_child(intent_row)

		var intent_icon := TextureRect.new()
		intent_icon.custom_minimum_size = Vector2(16, 16)
		intent_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		intent_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		intent_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		intent_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		intent_row.add_child(intent_icon)

		var intent_lbl := Label.new()
		ThemeUI.apply_label(intent_lbl, "meta", UITokens.TEXT)
		intent_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		intent_row.add_child(intent_lbl)

		# Palco do inimigo: halo hostil atras, base de contato embaixo, arte por cima.
		# O halo e exclusivo do inimigo; aliado nunca recebe.
		var stage := Control.new()
		stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
		stage.mouse_filter = Control.MOUSE_FILTER_IGNORE
		evb.add_child(stage)

		# Luar atras da figura: o corpo do bicho e quase preto e o piso tambem,
		# entao a separacao vem do halo frio, como silhueta contra a lua.
		var backlight := TextureRect.new()
		backlight.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		backlight.offset_left=-48
		backlight.offset_right=48
		backlight.offset_top=-40
		backlight.offset_bottom=8
		backlight.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		backlight.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		backlight.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.TEXT, 0.34 if e["tier"] == "boss" else (0.38 if e["tier"] == "elite" else 0.30))) # 5.34 presenca
		backlight.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(backlight)

		# Poco de sombra: sem carta, o bicho escuro sobre a neblina clara perde
		# a silhueta. O poco escurece o miolo e nao tem aresta.
		var pool := TextureRect.new()
		pool.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		pool.offset_left=-24
		pool.offset_right=24
		pool.offset_top=-16
		pool.offset_bottom=24
		pool.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pool.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		pool.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.PLANE_VOID, 0.86 if e["tier"] == "boss" else 0.74)) # 5.34: poco nao apaga o chefe
		pool.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(pool)

		var halo := TextureRect.new()
		halo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		halo.offset_left=-40
		halo.offset_right=40
		halo.offset_top=-32
		halo.offset_bottom=32
		halo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		halo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		halo.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.HP_ENEMY, 0.50 if e["tier"] == "boss" else 0.22)) # 5.34
		halo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stage.add_child(halo)

		if enemy_dais_tex != null:
			# Selo no piso, achatado em elipse: esticado no card inteiro ele
			# virava um anel vermelho em volta do bicho e comia a silhueta.
			var dais := TextureRect.new()
			dais.set_anchors_preset(PRESET_CENTER_BOTTOM)
			dais.offset_left=-92
			dais.offset_right=92
			dais.offset_top=-52
			dais.offset_bottom=12
			dais.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			dais.stretch_mode = TextureRect.STRETCH_SCALE
			dais.texture = enemy_dais_tex
			dais.mouse_filter = Control.MOUSE_FILTER_IGNORE
			var dmat := CanvasItemMaterial.new()
			dmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
			dais.material = dmat
			dais.modulate = UITokens.with_alpha(UITokens.TEXT, 0.52)
			stage.add_child(dais)

		# Base de contato: elipse escura 2 px sob o sprite, para o bicho nao flutuar.
		var contact := ThemeUI.contact_shadow(116, 18)
		contact.set_anchors_preset(PRESET_CENTER_BOTTOM)
		contact.offset_left=-60
		contact.offset_right=60
		contact.offset_top=-24
		contact.offset_bottom=0
		stage.add_child(contact)

		var tex := TextureRect.new()
		tex.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		# A arte quadrada tem margem embaixo: sem descer o recorte o bicho
		# flutua acima do selo do piso.
		tex.offset_left=8
		tex.offset_right=-8
		tex.offset_top=0
		tex.offset_bottom=20
		tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tex.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var enemy_id := String(e["tex"]).get_file().get_basename()
		# Relogio manual em vez de AnimatedTexture: com AnimatedTexture a folha
		# inteira aparecia esticada dentro do card (o AtlasTexture do quadro era
		# ignorado). Aqui trocamos a textura, igual ao idle dos herois.
		var idle_frames := ThemeUI.sheet_frames("res://assets/anim/enemies/%s_idle.webp" % enemy_id, 4)
		tex.texture = idle_frames[0] if not idle_frames.is_empty() else ThemeUI.load_tex_safe(e["tex"])
		tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var luma_shader := ThemeUI.load_shader_safe("res://assets/fx/luma_key.gdshader")
		if luma_shader != null:
			var lmat := ShaderMaterial.new()
			lmat.shader = luma_shader
			# So o inimigo recebe o corte proprio: a arte dele e fumaca (luma
			# 0.007-0.03) e o fundo passa pelo corte padrao, virando um retangulo
			# escuro no palco. Corte acima do fundo + borda suave de 14%.
			lmat.set_shader_parameter("key_low", 0.002 if e["tier"] == "boss" else 0.008) # 5.53 chefe fumaca nao some no corte
			lmat.set_shader_parameter("key_high", 0.022 if e["tier"] == "boss" else 0.055)
			lmat.set_shader_parameter("frame_fade", 0.0)
			if _campaign_stage != null:
				lmat.set_shader_parameter("alpha_mul", 0.0)
			tex.material = lmat
		if _campaign_stage != null:
			backlight.visible = false
			pool.visible = false
			halo.visible = false
			contact.visible = false
			for sc_node in stage.get_children():
				if sc_node != tex:
					(sc_node as CanvasItem).visible = false
			tex.self_modulate.a = 0.0
		stage.add_child(tex)

		var enemy_plate := PanelContainer.new()
		enemy_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var enemy_plate_st := _make_gothic_plate(
			Color(0.038, 0.026, 0.060, 0.80), Color(0.76, 0.58, 0.36, 0.46), 5, 8.0, 3.0, 1)
		enemy_plate.add_theme_stylebox_override("panel", enemy_plate_st)
		evb.add_child(enemy_plate)
		enemy_plate.hide()

		var plate_vb := VBoxContainer.new()
		plate_vb.add_theme_constant_override("separation", 2)
		plate_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		enemy_plate.add_child(plate_vb)

		var en_lbl := Label.new()
		en_lbl.text = e["name"]
		en_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		en_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		en_lbl.max_lines_visible = 2
		ThemeUI.apply_label(en_lbl, "unit_name")
		en_lbl.add_theme_constant_override("outline_size", 5)
		en_lbl.add_theme_color_override(
			"font_outline_color", UITokens.with_alpha(UITokens.PLANE_VOID, 0.94))
		en_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate_vb.add_child(en_lbl)

		# Numero sempre fora da barra: dentro do trilho ele brigava com o preenchimento.
		var hp_row_wrap := HBoxContainer.new()
		hp_row_wrap.custom_minimum_size = Vector2(0, 18)
		hp_row_wrap.add_theme_constant_override("separation", 6)
		hp_row_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate_vb.add_child(hp_row_wrap)

		var ebar_wrap := Control.new()
		ebar_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ebar_wrap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ebar_wrap.custom_minimum_size = Vector2(0, 8)
		ebar_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hp_row_wrap.add_child(ebar_wrap)

		var ebar := ProgressBar.new()
		ebar.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		ebar.max_value = e["max_hp"]
		ebar.show_percentage = false
		ebar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var efill := StyleBoxFlat.new()
		efill.bg_color = UITokens.HP_ENEMY
		efill.set_corner_radius_all(UITokens.RADIUS)
		var ebg := StyleBoxFlat.new()
		ebg.bg_color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.60)
		ebg.set_corner_radius_all(UITokens.RADIUS)
		ebar.add_theme_stylebox_override("fill", efill)
		ebar.add_theme_stylebox_override("background", ebg)
		ebar_wrap.add_child(ebar)
		ebar_wrap.add_child(ThemeUI.bar_ticks(10))

		# O numero fica no fim da barra, onde o fade lateral do veu chega a zero
		# (5:1). Um chip proprio devolve o contraste sem alargar o veu.
		var num_chip := PanelContainer.new()
		num_chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num_chip.add_theme_stylebox_override("panel", _make_gothic_plate(
			UITokens.with_alpha(UITokens.PLANE_VOID, 0.72), Color(0, 0, 0, 0), 3, 5.0, 1.0, 0))
		hp_row_wrap.add_child(num_chip)

		var hp_num := Label.new()
		hp_num.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		hp_num.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hp_num.custom_minimum_size = Vector2(32, 0)
		ThemeUI.apply_label(hp_num, "num_critical")
		hp_num.mouse_filter = Control.MOUSE_FILTER_IGNORE
		num_chip.add_child(hp_num)

		# Barra Branca/Ciano de Tenacidade (Toughness) estilo CZN
		var tbar := ProgressBar.new()
		tbar.custom_minimum_size = Vector2(0, 6)
		tbar.max_value = e["max_tenacity"]
		tbar.show_percentage = false
		tbar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var tfill := StyleBoxFlat.new()
		tfill.bg_color = UITokens.TEXT
		tfill.set_corner_radius_all(UITokens.RADIUS)
		tbar.add_theme_stylebox_override("fill", tfill)
		tbar.add_theme_stylebox_override("background", ebg)
		plate_vb.add_child(tbar)

		var hp_stat := Label.new()
		hp_stat.visible = false
		hp_stat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ThemeUI.apply_label(hp_stat, "meta", UITokens.HP_ENEMY)
		hp_stat.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate_vb.add_child(hp_stat)

		var status_row := HBoxContainer.new()
		status_row.visible = false
		status_row.alignment = BoxContainer.ALIGNMENT_CENTER
		status_row.add_theme_constant_override("separation", 4)
		status_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate_vb.add_child(status_row)

		enemy_boxes.append({
			"btn": btn,
			"cd_lbl": cd_lbl,
			"cd_badge": cd_badge,
			"intent": intent_lbl,
			"intent_style": intent_st,
			"plate_style": enemy_plate_st,
			"hp_bar": ebar,
			"hp_num": hp_num,
			"ten_bar": tbar,
			"hp_stat": hp_stat,
			"status_row": status_row,
			"intent_icon": intent_icon,
			"tex": tex,
			"idle_frames": idle_frames,
			"idle_idx": 0,
			"idle_t": 0.0,
			"knock_x": 0.0
		})

	# === BOTTOM HUD CZN: PONTOS | LEQUE CURVO DE CARTAS + BANDEJA | DESCARTE + BOTAO ✓ ===
	# The hero controls sit just below the feet, never above a modal.
	add_child(left_ego_root)
	left_ego_root.set_anchors_preset(PRESET_BOTTOM_LEFT)
	left_ego_root.offset_left = 87
	left_ego_root.offset_right = 557
	left_ego_root.offset_top = -308
	left_ego_root.offset_bottom = -255
	bot_bar_root = HBoxContainer.new()
	bot_bar_root.custom_minimum_size = Vector2(0, 246)
	bot_bar_root.add_theme_constant_override("separation", 0)
	bot_bar_root.draw.connect(Gothic.tray.bind(bot_bar_root))
	bot_bar_root.resized.connect(bot_bar_root.queue_redraw)
	root_vb.add_child(bot_bar_root)

	var left_bot := Control.new()
	left_bot.custom_minimum_size = Vector2(198, 0)
	left_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bot_bar_root.add_child(left_bot)
	left_bot.draw.connect(Gothic.orb.bind(left_bot))
	left_bot.resized.connect(left_bot.queue_redraw)
	ap_center_lbl = Label.new()
	_place_hud_label(left_bot, ap_center_lbl, Rect2(23,78,152,64), Gothic.BODY, 50)
	hand_count_lbl = Label.new()
	_place_hud_label(left_bot, hand_count_lbl, Rect2(24,197,150,23),Gothic.TITLE,12)
	ep_val_lbl = Label.new()
	_place_hud_label(left_bot, ep_val_lbl, Rect2(29,22,50,26),Gothic.TITLE,14)
	ep_pips_box = HBoxContainer.new()
	ep_pips_box.add_theme_constant_override("separation",4)
	left_bot.add_child(ep_pips_box)
	ep_pips_box.position = Vector2(83,31)
	for pi in range(7):
		var seg := ColorRect.new()
		seg.custom_minimum_size = Vector2(8,8)
		seg.pivot_offset = Vector2(4,4)
		seg.rotation_degrees = 45
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ep_pips_box.add_child(seg)
	var chain := chain_row
	chain.reparent(left_bot,false)
	chain.position = Vector2(22,217)
	chain.size = Vector2(154,21)
	syn_lbl.reparent(left_bot,false)
	syn_lbl.clip_text = true
	syn_lbl.position = Vector2(10,5)
	syn_lbl.size = Vector2(178,19)
	syn_lbl.add_theme_font_size_override("font_size",11)

	# Area livre para o Leque Curvo (Fanned Hand) com animacao de elevacao e inclinacao
	hand_area = Control.new()
	hand_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hand_area.size_flags_vertical = Control.SIZE_EXPAND_FILL
	# Vidro da bandeja: fica atras do desenho da area (fio) e das cartas.
	bot_bar_root.add_child(hand_area)

	var right_bot := Control.new()
	right_bot.custom_minimum_size = Vector2(218,0)
	bot_bar_root.add_child(right_bot)
	for b in [speed_btn,help_btn]:
		right_bot.add_child(b)
		b.custom_minimum_size = Vector2(72,34)
		b.size = Vector2(72,34)
		b.position = Vector2(31 if b==speed_btn else 115,24)
		b.add_theme_font_override("font",Gothic.TITLE)
		b.add_theme_font_size_override("font_size",14)
		b.add_theme_color_override("font_color",Gothic.GOLD)

	draw_gauge = PileGauge.new()
	discard_gauge = PileGauge.new()
	for gauge in [draw_gauge, discard_gauge]:
		gauge.compact = true
		gauge.is_draw = gauge == draw_gauge
		gauge.caption = "COMPRA" if gauge.is_draw else "DESCARTE"
		gauge.tooltip_text = "Ver cartas da compra" if gauge.is_draw else "Ver cartas descartadas"
		right_bot.add_child(gauge)
		gauge.position = Vector2(9 if gauge.is_draw else 108,190)
		gauge.size = Vector2(99,40)
	end_turn_btn = Button.new()
	end_turn_btn.name = "EncerrarTurno"
	end_turn_btn.tooltip_text = "Encerrar turno  ·  Espaço"
	end_turn_btn.accessibility_name = "Encerrar turno"
	Gothic.clear_button(end_turn_btn)
	end_turn_btn.draw.connect(Gothic.end_turn.bind(end_turn_btn))
	end_turn_btn.pressed.connect(func():
		if _consume_drag_click() or _is_suprema_blocking_input():
			return
		end_turn()
	)
	right_bot.add_child(end_turn_btn)
	end_turn_btn.position = Vector2(5,75)
	end_turn_btn.size = Vector2(208,96)
	draw_gauge.pressed_gauge.connect(func():
		if _consume_drag_click():
			return
		_battle_sound("ui_click")
		_open_pile_modal(true)
	)
	discard_gauge.pressed_gauge.connect(func():
		if _consume_drag_click():
			return
		_battle_sound("ui_click")
		_open_pile_modal(false)
	)

	banner_lbl = Label.new()
	banner_lbl.visible = false
	banner_lbl.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	banner_lbl.offset_top=60
	banner_lbl.offset_bottom=84
	# Alinhado a esquerda: centralizado ele cruzava os chips de intencao que
	# ficam no topo dos inimigos.
	banner_lbl.offset_left = 208
	banner_lbl.offset_right = -660
	banner_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	banner_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ThemeUI.apply_label(banner_lbl, "body", UITokens.TEXT)
	banner_lbl.add_theme_constant_override("outline_size", 4)
	banner_lbl.add_theme_color_override("font_outline_color", UITokens.with_alpha(UITokens.PLANE_VOID, 0.92))
	add_child(banner_lbl)

	fx_canvas = Control.new()
	fx_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	fx_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fx_canvas.draw.connect(_draw_fx)
	add_child(fx_canvas)

	# Camada aditiva: a folha do Muse tem fundo preto, entao so a luz soma no cenario.
	sheet_canvas = Control.new()
	sheet_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	sheet_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sheet_shader := ThemeUI.load_shader_safe("res://assets/fx/sheet_fx.gdshader")
	if sheet_shader != null:
		var smat := ShaderMaterial.new()
		smat.shader = sheet_shader
		sheet_canvas.material = smat
	else:
		var sheet_mat := CanvasItemMaterial.new()
		sheet_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sheet_canvas.material = sheet_mat
	sheet_canvas.draw.connect(_draw_sheet_fx)
	add_child(sheet_canvas)

	# Camada da carta voando: fica acima da mesa (o VFX aditivo continua por cima).
	fly_canvas = Control.new()
	fly_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	fly_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fly_canvas.draw.connect(_draw_card_fly)
	add_child(fly_canvas)

	# As faíscas são aditivas. Desenhar os valores depois delas preserva o contorno.
	_caption_canvas = Control.new()
	_caption_canvas.name = "ImpactValues"
	_caption_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_caption_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caption_canvas.draw.connect(_draw_captions)
	add_child(_caption_canvas)

	# Camada do cut-in cinematografico: sempre acima de sheet_canvas e fly_canvas para
	# impedir qualquer sobreposicao de VFX aditivos sobre o nome e subtitulo da Suprema.
	cutin_canvas = Control.new()
	cutin_canvas.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	cutin_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cutin_canvas.draw.connect(_draw_cutin)
	add_child(cutin_canvas)

	_build_reward_modal()
	_build_epiphany_modal()
	_build_help_modal()


# Curva cinetica individual por protagonista: Rinne (firme/protetora),
# Sera (elevacao arcana), Vex (recuo curto + investida lateral), Kaelen (pausa + golpe pesado).
func _compute_hero_action_offset(cid: String, state: String, t: float, kind: String) -> Dictionary:
	var out := {"pos": Vector2.ZERO, "rot": 0.0, "scale": Vector2.ONE, "echo": 0.0}
	if state == "rest" or state == "focus":
		return out
	var u := clampf(t, 0.0, 1.0)
	if state == "recovery":
		var lift := sin(u * PI)
		out["pos"] = Vector2(0.0, -10.0 * lift)
		out["scale"] = Vector2.ONE * (1.0 + 0.03 * lift)
		return out
	if state == "reaction":
		if kind == "block":
			# Firmeza de bloqueio sem expressao de ferida.
			var brace := sin(u * PI)
			out["pos"] = Vector2(-5.0 * brace, 2.5 * brace)
			out["rot"] = -1.4 * brace
			out["scale"] = Vector2(1.02 * brace + (1.0 - brace), 1.0 - 0.02 * brace)
			return out
		if kind == "stress":
			# Microtremor contido apenas no heroi atingido pelo Estresse.
			var decay := 1.0 - u
			out["pos"] = Vector2(sin(u * 42.0) * 3.8 * decay, 2.0 * decay)
			out["rot"] = sin(u * 36.0) * 1.4 * decay
			return out
		# Perda real de PV do esquadrao: recuo compartilhado.
		var kick := sin(u * PI)
		out["pos"] = Vector2(-11.0 * kick, 3.0 * kick)
		out["rot"] = -3.2 * kick
		return out

	# Estado "action" (ataque, defesa ou suporte): assinatura propria por heroi.
	var is_def := (kind == "defense" or kind == "support")
	match cid:
		"rinne":
			# Base firme, avanco protetor controlado e assentamento solido.
			if u < 0.20:
				var p := u / 0.20
				out["pos"] = Vector2(-4.0 * p, 3.0 * p)
				out["rot"] = -0.8 * p
			elif u < 0.56:
				var p := 1.0 - pow(1.0 - (u - 0.20) / 0.36, 2.4)
				out["pos"] = Vector2(lerpf(-4.0, 16.0 if is_def else 24.0, p), lerpf(3.0, -3.0 if is_def else -1.0, p))
				out["rot"] = lerpf(-0.8, 1.4, p)
				out["scale"] = Vector2.ONE * lerpf(1.0, 1.035, p)
			else:
				var p := (u - 0.56) / 0.44
				var s := 1.0 - pow(1.0 - p, 2.0)
				out["pos"] = Vector2(lerpf(16.0 if is_def else 24.0, 0.0, s), lerpf(-3.0 if is_def else -1.0, 0.0, s))
				out["rot"] = lerpf(1.4, 0.0, s)
				out["scale"] = Vector2.ONE * lerpf(1.035, 1.0, s)
		"sera":
			# Elevacao vertical suave, concentracao arcana no apice e descida gradual.
			var arc := sin(u * PI)
			var rise := pow(maxf(0.0, arc), 0.85)
			out["pos"] = Vector2((8.0 if is_def else 14.0) * arc, -19.0 * rise)
			out["rot"] = -2.8 * rise
			out["scale"] = Vector2.ONE * (1.0 + 0.03 * rise)
			out["echo"] = 0.14 * rise
		"vex":
			# Recuo curto (agachar) -> investida lateral veloz com rastro -> retorno assimetrico.
			if u < 0.18:
				var p := u / 0.18
				out["pos"] = Vector2(-12.0 * p, 6.0 * p)
				out["rot"] = -3.6 * p
				out["scale"] = Vector2(1.03 * p + (1.0 - p), 1.0 - 0.04 * p)
			elif u < 0.48:
				var p := 1.0 - pow(1.0 - (u - 0.18) / 0.30, 3.0)
				out["pos"] = Vector2(lerpf(-12.0, 20.0 if is_def else 36.0, p), lerpf(6.0, -5.0, p))
				out["rot"] = lerpf(-3.6, 5.2, p)
				out["scale"] = Vector2.ONE * lerpf(0.98, 1.045, p)
				out["echo"] = 0.28 * (1.0 - absf(p - 0.5) * 1.4)
			else:
				var p := (u - 0.48) / 0.52
				# Retorno agil com leve overshot assimetrico.
				var settle := 1.0 - pow(1.0 - p, 2.2)
				var bounce := sin(p * PI) * -4.0 * (1.0 - p)
				out["pos"] = Vector2(lerpf(20.0 if is_def else 36.0, 0.0, settle) + bounce, lerpf(-5.0, 0.0, settle))
				out["rot"] = lerpf(5.2, 0.0, settle)
				out["scale"] = Vector2.ONE * lerpf(1.045, 1.0, settle)
		"kaelen":
			# Pausa focada -> avanco pesado e decisivo -> desaceleracao firme.
			if u < 0.24:
				var p := u / 0.24
				out["pos"] = Vector2(-6.0 * p, 4.0 * p)
				out["rot"] = -1.2 * p
				out["scale"] = Vector2(1.02 * p + (1.0 - p), 1.0 - 0.025 * p)
			elif u < 0.52:
				var p := 1.0 - pow(1.0 - (u - 0.24) / 0.28, 3.2)
				out["pos"] = Vector2(lerpf(-6.0, 18.0 if is_def else 30.0, p), lerpf(4.0, -2.0, p))
				out["rot"] = lerpf(-1.2, 3.8, p)
				out["scale"] = Vector2.ONE * lerpf(1.0, 1.05, p)
				out["echo"] = 0.18 * p
			else:
				var p := (u - 0.52) / 0.48
				var decel := 1.0 - pow(1.0 - p, 1.8)
				out["pos"] = Vector2(lerpf(18.0 if is_def else 30.0, 0.0, decel), lerpf(-2.0, 0.0, decel))
				out["rot"] = lerpf(3.8, 0.0, decel)
				out["scale"] = Vector2.ONE * lerpf(1.05, 1.0, decel)
		_:
			var arc2 := sin(u * PI)
			out["pos"] = Vector2(20.0 * arc2, -4.0 * arc2)
			out["rot"] = 2.0 * arc2
	return out


# Os pés da arte ficam presos à base da formação, mesmo ao mudar a janela.
func _pose_hero(hb: Dictionary, idx: int, stance: float, dash: float, hit: float) -> void:
	var slot: Control = hb["slot"]
	var figure: Control = hb["figure"]
	var port: TextureRect = hb["port"]
	var cid := String(hb["cid"])
	var pose: Vector4 = CharacterExpressions.stage_pose(cid)
	var cfg := CharacterExpressions.get_config(cid)
	var center := idx == 1
	var base := slot.global_position - _heroes_row.global_position + slot.size * Vector2(0.5, 1.0)
	var depth := (18.0 if center else 3.0) + float(cfg.get("depth_offset", 0.0))
	var height := (270.0 if center else 245.0) + float(cfg.get("height_offset", 0.0))
	if not (hb["idle_frames"] as Array).is_empty():
		height = 210.0
		depth = 0.0
	# Reserva no topo para o HUD e nas laterais para os dois campos.
	var headroom := base.y + depth + _heroes_row.global_position.y - global_position.y - 70.0
	height = minf(height, maxf(190.0, headroom - 16.0))
	var width := height * 0.75
	figure.size = Vector2(width, height)
	figure.position = base + Vector2(-width * 0.5, depth - height)
	var phase := _portrait_time * pose.x + idx * 2.1
	var red := GameState.reduced_motion
	if red:
		hb["act_echo"] = 0.0
		port.position = Vector2(0.0, 4.0)
		port.rotation = 0.0
		port.scale = Vector2.ONE
		return
	var sway := sin(phase * 0.55) * (1.6 if cid == "sera" else 0.75)
	var hit_shake := sin(anim_time * 52.0) * hit * 1.6
	var act_off := _compute_hero_action_offset(
		cid,
		String(hb.get("act_state", "rest")),
		float(hb.get("act_t", 0.0)),
		String(hb.get("act_kind", ""))
	)
	var act_pos: Vector2 = act_off["pos"]
	var act_rot := float(act_off["rot"])
	var act_sc: Vector2 = act_off["scale"]
	hb["act_echo"] = float(act_off["echo"])
	var push := (dash / 95.0) * 6.0
	var reach := 0.56 if idx == 2 else 0.78
	port.position = Vector2(
		(stance * pose.z + act_pos.x + push) * reach + sway - hit * 3.5,
		4.0 - stance * 3.0 + act_pos.y + hit_shake
	)
	port.rotation = deg_to_rad(pose.w * stance + act_rot - hit * 1.4)
	var zoom := 1.0 + stance * 0.045
	port.scale = Vector2(zoom, zoom) * act_sc


# O palco segue o retangulo da linha do meio (herois + inimigos). Sem esse
# acompanhamento o fundo chapado nao cobre a area do combate em telas 20:9.
func _sync_stage() -> void:
	if _mid_row == null or stage_layer == null:
		return
	if not is_instance_valid(_mid_row):
		return
	if _formation_shadow != null and not hero_boxes.is_empty():
		var first: Control = hero_boxes.front()["panel"]
		var last: Control = hero_boxes.back()["panel"]
		_formation_shadow.position = Vector2(first.position.x - 24.0, first.position.y + first.size.y - 140.0)
		_formation_shadow.size = Vector2(last.position.x + last.size.x - first.position.x + 48.0, 146.0)
	var gr := _mid_row.get_global_rect()
	# Palco = uniao das duas fileiras de unidades: a margem do rail nao entra.
	var stage_g := Rect2()
	var has_stage := false
	for row in [_heroes_row, _enemies_row]:
		if row == null or not is_instance_valid(row):
			continue
		var rr: Rect2 = (row as Control).get_global_rect()
		if rr.size.x < 8.0 or rr.size.y < 8.0:
			continue
		stage_g = rr if not has_stage else stage_g.merge(rr)
		has_stage = true
	if not has_stage:
		return
	gr = stage_g
	if gr.size.x < 32.0 or gr.size.y < 32.0:
		return
	# get_global_rect vem em coordenada de viewport; o palco vive em coordenada
	# local. Sem a conversao o plate descia exatamente o offset do RunScene.
	var local_pos := gr.position - get_global_position()
	# A poca de luz respira para fora das cartas: 64 px em x, 44 em y.
	var r := Rect2(local_pos - Vector2(64.0, 44.0), gr.size + Vector2(128.0, 88.0))
	if r.position.distance_to(_stage_rect.position) > 0.5 or r.size.distance_to(_stage_rect.size) > 0.5:
		_stage_rect = r
		stage_layer.position = r.position
		stage_layer.size = r.size
		if stage_glow != null:
			stage_glow.position = Vector2.ZERO
			stage_glow.size = r.size
		if OS.get_cmdline_args().has("--ui-debug"):
			print("DBG stage r=", r, " layer=", stage_layer.position, "/", stage_layer.size,
				" glow_g=", stage_glow.get_global_rect() if stage_glow != null else Rect2())


func _sync_campaign_stage_layout() -> void:
	if _campaign_stage == null or not is_instance_valid(_campaign_stage):
		return
	if size.x < 32.0 or size.y < 32.0:
		return
	if size.distance_to(_campaign_stage_last_view) > 0.5:
		_campaign_stage_last_view = size
		if _campaign_stage.has_method("set_viewport_size"):
			_campaign_stage.call("set_viewport_size", size)
	var hero_xs: Array = []
	var valid_anchors := true
	for hb in hero_boxes:
		var panel: Control = hb.get("panel", null)
		if panel == null or not is_instance_valid(panel) or panel.size.x < 8.0:
			valid_anchors = false
			break
		hero_xs.append(_to_fx(panel).x + panel.size.x * 0.5)
	var enemy_xs: Array = []
	if valid_anchors:
		for eb in enemy_boxes:
			var ebtn: Control = eb.get("btn", null)
			if ebtn == null or not is_instance_valid(ebtn) or ebtn.size.x < 8.0:
				valid_anchors = false
				break
			enemy_xs.append(_to_fx(ebtn).x + ebtn.size.x * 0.5)
	if not valid_anchors:
		return
	if _campaign_stage.has_method("sync_anchors"):
		# CampaignStage suaviza sync_anchors por lerpf(0.35); no primeiro quadro valido
		# converge imediatamente para alinhar herois e inimigos desde o quadro 1.
		var steps := 12 if not _campaign_stage_anchors_ready else 1
		for _st in range(steps):
			_campaign_stage.call("sync_anchors", hero_xs, enemy_xs)
	_campaign_stage_last_hero_xs = hero_xs.duplicate()
	_campaign_stage_last_enemy_xs = enemy_xs.duplicate()
	_campaign_stage_anchors_ready = true


func _on_hero_suprema_impact() -> void:
	if not _suprema_contact.is_empty():
		# Os clarões do corte chegam a z=58. O valor entra só depois da faixa.
		if is_instance_valid(_caption_canvas):
			_caption_canvas.z_index = SUPREMA_VALUE_LAYER
		_flush_pending_suprema_hits()


func _flush_pending_suprema_hits() -> void:
	_suprema_impact_timer = 0.0
	if not _suprema_contact.is_empty():
		var release := _suprema_contact
		_suprema_contact = {}
		_present_contact(release)
	if _pending_suprema_hits.is_empty():
		return
	var hits := _pending_suprema_hits.duplicate()
	_pending_suprema_hits.clear()
	if _campaign_stage != null and is_instance_valid(_campaign_stage) and _campaign_stage.has_method("trigger_enemy_hit"):
		for h in hits:
			var hd: Dictionary = h
			_campaign_stage.call("trigger_enemy_hit",
				int(hd["ei"]), int(hd["dmg"]), bool(hd["heavy"]),
				bool(hd["broke"]), bool(hd["lethal"]), String(hd["owner"]))
	_sync_campaign_stage_combat_state()


func _queue_or_trigger_stage_enemy_hit(ei: int, damage: int, heavy: bool, broke: bool, lethal: bool, source_owner: String) -> void:
	if _campaign_stage == null or not is_instance_valid(_campaign_stage) or not _campaign_stage.has_method("trigger_enemy_hit"):
		return
	if _suprema_defer_hits:
		_pending_suprema_hits.append({
			"ei": ei, "dmg": damage, "heavy": heavy, "broke": broke,
			"lethal": lethal, "owner": source_owner
		})
		return
	_campaign_stage.call("trigger_enemy_hit", ei, damage, heavy, broke, lethal, source_owner)


func _sync_campaign_stage_combat_state() -> void:
	if _campaign_stage == null or not is_instance_valid(_campaign_stage):
		return
	if not _campaign_stage.has_method("sync_combat_state"):
		return
	var enemies_view: Array = []
	var hold_dead := not _pending_suprema_hits.is_empty()
	for i in range(enemies.size()):
		var ev: Dictionary = _visible_enemy(i)
		if hold_dead and int(ev.get("hp", 0)) <= 0:
			var kept := ev.duplicate(false)
			kept["hp"] = 1
			enemies_view.append(kept)
		else:
			enemies_view.append(ev)
	_campaign_stage.call("sync_combat_state", GameState.stress, GameState.breakdown, enemies_view, selected_target)
	# O sino acompanha o PV visível. As Supremas retêm a pista até o contato.
	if not hold_dead and room_type=="boss" and GameState.current_act==1 \
			and not enemies_view.is_empty() and _campaign_stage.has_method("sync_herald"):
		_campaign_stage.call("sync_herald",int(enemies_view[0].hp),int(enemies_view[0].max_hp))


# Dump de geometria para o auditor visual: cada retangulo medido pelo proprio
# layout, sem depender de pixel do PNG. Roda uma vez, em --ui-dump.
func _dump_ui_geometry() -> void:
	var out := {}
	var allies: Array = []
	for hb in hero_boxes:
		allies.append((hb["figure"] as Control).get_global_rect())
	var foes: Array = []
	for eb in enemy_boxes:
		foes.append((eb["btn"] as Control).get_global_rect())
	var hand_rects: Array = []
	for c in card_nodes:
		if is_instance_valid(c):
			hand_rects.append((c as Control).get_global_rect())
	out["ally"] = allies
	out["enemy"] = foes
	out["hand"] = hand_rects
	out["hand_area"] = hand_area.get_global_rect() if hand_area != null else Rect2()
	out["rail"] = left_ego_root.get_global_rect() if left_ego_root != null else Rect2()
	out["end_turn"] = end_turn_btn.get_global_rect() if end_turn_btn != null else Rect2()
	out["stage"] = _stage_rect
	var labels := {}
	if not hero_boxes.is_empty():
		labels["nome_aliado"] = (hero_boxes[0]["name_lbl"] as Control).get_global_rect()
		labels["estresse"] = (hero_boxes[0]["lbl"] as Control).get_global_rect()
	if not enemy_boxes.is_empty():
		labels["hp_inimigo"] = (enemy_boxes[0]["hp_num"] as Control).get_global_rect()
	if ap_center_lbl != null:
		labels["pa"] = ap_center_lbl.get_global_rect()
	if turn_lbl != null:
		labels["turno"] = turn_lbl.get_global_rect()
	out["labels"] = labels
	# Carta em foco: o auditor desconta esse retangulo da saturacao da mao.
	if hovered_card_idx >= 0 and hovered_card_idx < card_nodes.size():
		var fc: Control = card_nodes[hovered_card_idx]
		if is_instance_valid(fc):
			out["focus"] = fc.get_global_rect()
	var pa := PackedStringArray()
	for key in ["ally", "enemy", "hand"]:
		for r in out[key]:
			pa.append("%s %.1f %.1f %.1f %.1f" % [key, r.position.x, r.position.y, r.size.x, r.size.y])
	for key2 in ["hand_area", "rail", "end_turn", "stage"]:
		var rr: Rect2 = out[key2]
		pa.append("%s %.1f %.1f %.1f %.1f" % [key2, rr.position.x + get_global_position().x, rr.position.y + get_global_position().y, rr.size.x, rr.size.y])
	for key3 in labels.keys():
		var lr: Rect2 = labels[key3]
		pa.append("%s %.1f %.1f %.1f %.1f" % [key3, lr.position.x, lr.position.y, lr.size.x, lr.size.y])
	if out.has("focus"):
		var fr: Rect2 = out["focus"]
		pa.append("focus %.1f %.1f %.1f %.1f" % [fr.position.x, fr.position.y, fr.size.x, fr.size.y])
	print("UIDUMP " + "|".join(pa))


func _start_battle() -> void:
	turn = 1
	GameState.ui_lock = false
	max_energy = 3 + (1 if GameState.relics.has("eclipse_crown") else 0)
	ego_points = 2
	for cid in GameState.selected_squad:
		if String(cid) == "rinne" and GameState.get_potential_level("rinne") >= 3:
			ego_points = mini(MAX_EP, ego_points + 2)

	squad_shield = 8 if bool(syn_info.get("harmony", false)) else 0
	if GameState.relics.has("covenant_ring"):
		squad_shield += 10
		GameState.reduce_all_stress(12, false)
	if GameState.relics.has("eclipse_crown"):
		for cid in GameState.selected_squad:
			GameState.add_stress(String(cid), 6)

	turn_atk_bonus = 0
	posture_strike_bonus = 4 if (GameState.selected_squad.has("kaelen") and GameState.get_potential_level("kaelen") >= 3) else 0
	first_strike_used = false
	turn_strike_used = false
	combo = 0
	actions_used = 0
	last_card_owner = ""
	energy = max_energy + (1 if GameState.relics.has("cold_compass") else 0)
	# Inclui Rosario, Selo de Sal e Manto de Nevoa no turno 1 (antes o Selo so valia do turno 2 em diante).
	squad_shield += GameState.turn_start_shield()

	var has_date_bonus := String(syn_info.get("date_char", "")) != ""
	var draw_cnt := BASE_DRAW + GameState.turn_bonus_draw() + GameState.first_turn_bonus_draw() + (1 if has_date_bonus else 0)
	_draw_cards(draw_cnt)
	# Colapso atravessa telas: repoe os Ecos devidos sem duplicar os que ja
	# estao na mao ou nas pilhas (queda no meio da luta anterior, evento, Coroa).
	_ensure_breakdown_echoes()
	_roll_turn_epiphany()
	if GameState.cli_enemy_status and not enemies.is_empty():
		enemies[0]["shield"] = 6
		enemies[0]["corrosion"] = 3
		enemies[0]["vulnerable"] = 2
	_refresh_ui()


func _ensure_card_uid(c: Dictionary) -> int:
	if not c.has("_uid"):
		_card_uid_seq += 1
		c["_uid"] = _card_uid_seq
	return int(c["_uid"])


func _pile_center_in_hand_area(g: Control) -> Vector2:
	if g != null and is_instance_valid(g) and hand_area != null and is_instance_valid(hand_area):
		return hand_area.get_global_transform().affine_inverse() * (g.get_global_transform() * (g.size * 0.5))
	if hand_area != null:
		return Vector2(42.0, hand_area.size.y * 0.5)
	return Vector2(42.0, 95.0)


func _pile_center_in_fx(g: Control) -> Vector2:
	if g != null and is_instance_valid(g):
		return _to_fx(g) + g.size * 0.5
	return Vector2(size.x - 180.0, size.y - 105.0)


func _clear_transient_card_fx(clear_flights: bool = false) -> void:
	hovered_card_idx = -1
	_hover_from_mouse = false
	_press_card_idx = -1
	_press_previewed = false
	_newly_drawn_uids.clear()
	if clear_flights:
		for flight in card_fly:
			if is_instance_valid(flight.get("face_node")):
				flight["face_node"].queue_free()
		card_fly.clear()
		_card_node_by_uid.clear()


func _exit_tree() -> void:
	if _campaign_stage != null and is_instance_valid(_campaign_stage) and _campaign_stage.is_inside_tree() and _campaign_stage.has_method("stop_suprema"):
		_campaign_stage.call("stop_suprema")
	_clear_transient_card_fx(true)
	CharacterExpressions.clear_motion_cache()


func _trigger_insufficient_energy_fx(idx: int) -> void:
	_ap_deny_t = CARD_DENY_DUR
	if idx >= 0 and idx < card_nodes.size() and is_instance_valid(card_nodes[idx]):
		card_nodes[idx].set_meta("deny_t", CARD_DENY_DUR)
	_battle_sound("ui_click")


func _spawn_reshuffle_fx(card_count: int) -> void:
	_draw_gauge_pulse = 0.35
	_discard_gauge_pulse = 0.25
	if discard_gauge == null or draw_gauge == null:
		return
	var from := _pile_center_in_fx(discard_gauge)
	var to := _pile_center_in_fx(draw_gauge)
	if GameState.reduced_motion:
		ring_fx.append({"pos": to, "r": 18.0, "life": 0.45, "col": UITokens.ARCANE})
		return
	var tokens := clampi(card_count, 2, 5)
	for k in range(tokens):
		card_fly.append({
			"kind": "reshuffle",
			"phase": "reshuffle",
			"from": from + Vector2(_portrait_rng.randf_range(-6.0, 6.0), _portrait_rng.randf_range(-6.0, 6.0)),
			"to": to,
			"delay": float(k) * 0.035,
			"t": 0.0,
			"dur": CARD_RESHUFFLE_DUR,
			"size": Vector2(54.0, 74.0),
			"col": UITokens.ARCANE,
		})


func _draw_cards(count: int) -> void:
	var drawn_now := 0
	var eff_stagger := float(CardMotionProfiles.draw_timing(count, CARD_DRAW_DUR)["stagger"])
	for _i in range(count):
		if hand.size() >= MAX_HAND_LIMIT:
			break
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				break
			_spawn_reshuffle_fx(discard_pile.size())
			draw_pile = discard_pile.duplicate(true)
			discard_pile.clear()
			draw_pile.shuffle()
		var card: Dictionary = draw_pile.pop_back()
		var uid := _ensure_card_uid(card)
		_newly_drawn_uids[uid] = float(drawn_now) * eff_stagger
		drawn_now += 1
		hand.append(card)
	if drawn_now > 0:
		_draw_gauge_pulse = maxf(_draw_gauge_pulse, 0.28)
		if not GameState.reduced_motion:
			_battle_sound("card_draw")
		if not GameState.reduced_motion and draw_gauge != null and draw_gauge.size.x >= 8.0 and not _vfx_frames("card54_draw").is_empty():
			var base_pos := _pile_center_in_fx(draw_gauge)
			if base_pos.y > 120.0:
				# Distribui o brilho de compra em no maximo 3 pulsos espacados para nao estourar a pilha.
				var glint_n := 1 if drawn_now <= 2 else (2 if drawn_now <= 4 else 3)
				for gi in range(glint_n):
					_spawn_card_vfx("card54_draw", base_pos + Vector2(float(gi) * 4.0, -float(gi) * 3.0), 144.0, false, float(gi) * 0.14)
				_spawn_card_vfx("card59_manifest", base_pos, 170.0, false, 0.05)
				_spawn_card59_particles(base_pos, "light_streak", 6, 0.8)


func _echoes_needed_total() -> int:
	var total := 0
	for cid in GameState.selected_squad:
		total += GameState.breakdown_echoes_remaining(String(cid))
	return total


func _echoes_in_play() -> int:
	var total := 0
	for c in hand:
		if String((c as Dictionary).get("id", "")) == "curse_nightmare_echo":
			total += 1
	for pilha in [draw_pile, discard_pile, exhaust_pile]:
		for c in pilha:
			if String((c as Dictionary).get("id", "")) == "curse_nightmare_echo":
				total += 1
	return total


# Garante que cada um dos dois Ecos por Colapso exista de fato. Conta o que ja
# esta em mao/compra/descarte/exaustao: sem isso, um Eco usado antes da luta
# seguinte deixava o heroi travado em Colapso com zero Ecos.
func _ensure_breakdown_echoes() -> void:
	for cid in GameState.selected_squad:
		breakdown_echoes_needed[String(cid)] = GameState.breakdown_echoes_remaining(String(cid))
	var missing := _echoes_needed_total() - _echoes_in_play()
	for _i in range(maxi(0, missing)):
		var eco := CardDB.make_card("curse_nightmare_echo")
		if hand.size() < MAX_HAND_LIMIT:
			hand.append(eco)
		else:
			# pop_back compra do fim: entra no topo da pilha.
			draw_pile.append(eco)


# Sem ninguem em Colapso, Eco restante e only uma maldicao morta no baralho.
func _purge_clear_echoes() -> bool:
	var any_bd := false
	for cid in GameState.selected_squad:
		if GameState.is_in_breakdown(String(cid)):
			any_bd = true
			break
	if any_bd:
		return false
	var before := _echoes_in_play()
	if before == 0:
		return false
	var hand_limpa: Array = []
	for c in hand:
		if String((c as Dictionary).get("id", "")) != "curse_nightmare_echo":
			hand_limpa.append(c)
	hand = hand_limpa
	for pilha in [draw_pile, discard_pile, exhaust_pile]:
		var limpa: Array = []
		for c in pilha:
			if String((c as Dictionary).get("id", "")) != "curse_nightmare_echo":
				limpa.append(c)
		pilha.clear()
		pilha.append_array(limpa)
	return true


func _roll_turn_epiphany() -> void:
	if hand.is_empty():
		return
	var chance := 0.30
	if GameState.selected_squad.has("sera") and GameState.get_potential_level("sera") >= 3:
		chance += 0.20
	if turn == 1 or randf() < chance:
		var valid: Array = []
		for i in range(hand.size()):
			if not bool(hand[i].get("trauma", false)) and not bool(hand[i].get("epiphany", false)):
				valid.append(i)
		if not valid.is_empty():
			var pick: int = int(valid[randi() % valid.size()])
			hand[pick]["epiphany"] = true
			_battle_sound("epiphany")
			var ep_owner := String(hand[pick].get("owner", "neutral"))
			_pulse_hero_emotion(ep_owner, "epiphany_t", 1.4)
			if ep_owner != "neutral" and not hero_boxes.is_empty():
				_spawn_card_vfx("card59_rare", _hero_anchor(ep_owner), 210.0, false)
				_spawn_card59_particles(_hero_anchor(ep_owner), "gold_spark", 10, 1.0)


func _effective_card_cost(c: Dictionary) -> int:
	if bool(c.get("epiphany", false)):
		return 0
	var cost := int(c.get("cost", 1))
	var owner := String(c.get("owner", "neutral"))
	if bool(c.get("cursed", false)) and owner != "neutral" and GameState.get_rivalry(owner) >= 50:
		return 0
	return cost


# Potencial 1 de cada heroi: so Kaelen, Sera e Vex prometem dano. Rinne
# promete apenas +3 Escudo; o +2 generico antigo dava dano que a ficha nao diz.
func _potential_damage_bonus(owner: String, pot_lvl: int) -> int:
	if pot_lvl < 1:
		return 0
	return 2 if (owner == "kaelen" or owner == "sera" or owner == "vex") else 0


func _effective_ego_cost(cid: String) -> int:
	var ch := TownDB.get_character(cid)
	var ego: Dictionary = ch.get("ego_skill", {})
	var base := int(ego.get("cost_ep", 5))
	if GameState.get_potential_level(cid) >= 2:
		base -= 1
	base -= int(ego_discount.get(cid, 0))
	return maxi(1, base)


func use_ego_skill(cid: String) -> bool:
	if _ui_locked() or GameState.is_in_breakdown(cid):
		return false
	var cost := _effective_ego_cost(cid)
	if ego_points < cost:
		_show_banner("EP insuficiente para a Suprema!", 1.1)
		return false
	if selected_target < 0 or selected_target >= enemies.size() or int(enemies[selected_target]["hp"]) <= 0:
		selected_target = _first_alive_enemy()
	if selected_target < 0:
		return false

	# Q/W/E podem ser usados com uma carta na mão. Uma Suprema aceita
	# encerra esse gesto antes de tirar a mão de cena. Soltar não paga a carta.
	if _drag_idx >= 0 or _press_card_idx >= 0:
		_suprema_cancelled_press = true
		_cancel_card_gesture()
		hovered_card_idx = -1
		_hover_from_mouse = false
	ego_points -= cost
	ego_discount[cid] = 0
	var pips := int(stance_pips.get(cid, 0))
	stance_pips[cid] = 0

	var ch := TownDB.get_character(cid)
	var ego: Dictionary = ch.get("ego_skill", {})
	_battle_sound("ego_ult")
	# Suprema cinematografica 5.9: faixa legivel, cenario escurecido nos demais
	# herois, concentracao -> carga -> liberacao sincronizada com a folha ego_*.
	_trigger_anime_cutin(cid, String(ego.get("name", "SUPREMA")), "MANIFESTAÇÃO DO EGO • " + String(ch["short"]).to_upper(), "determined", 0.88)
	ui_tuck_amount = 1.0
	_ultimate_owner = cid
	_ultimate_release_t = 0.0 if GameState.reduced_motion else Sequence59.contact_time(cid, "ultimate")
	_spawn_card59_particles(_hero_anchor(cid), cid, 14, 1.2)
	_trigger_hitstop(0.048)
	_shake_screen(10.0)

	var kind := String(ego.get("kind", "attack"))
	var suprema_targets: Array = []
	var suprema_dmg_preview := 0
	match kind:
		"attack":
			suprema_targets.append(selected_target)
			var e_pre: Dictionary = enemies[selected_target]
			suprema_dmg_preview = int(ego.get("damage", 32)) + pips * 3
			if bool(e_pre.get("broken", false)) or int(e_pre["hp"]) * 2 <= int(e_pre["max_hp"]):
				suprema_dmg_preview += 14
		"aoe_attack":
			suprema_dmg_preview = int(ego.get("damage", 25)) + pips * 2
			for ei_pre in range(enemies.size()):
				if int(enemies[ei_pre]["hp"]) > 0:
					suprema_targets.append(ei_pre)
		"multi_attack":
			suprema_targets.append(selected_target)
			suprema_dmg_preview = int(ego.get("hits", 4)) * (int(ego.get("damage", 7)) + pips)
		"support":
			suprema_dmg_preview = int(ego.get("shield", 28)) + pips * 3

	var suprema_dur := 0.0
	_suprema_defer_hits = false
	if _campaign_stage != null and _campaign_stage.has_method("play_suprema"):
		suprema_dur = float(_campaign_stage.call("play_suprema", cid, suprema_targets, String(ego.get("name", "SUPREMA")), suprema_dmg_preview))
		if suprema_dur > 0.0:
			_suppress_legacy_cutin = true
			_was_suprema_playing = true
			ui_tuck_amount = 1.0
			if GameState.cli_selftest_target == "":
				_suprema_defer_hits = true
				var spd_s := clampf(GameState.battle_speed, 0.5, 2.5)
				var imp_base := (1.45 if GameState.reduced_motion else 3.10) if cid == "sera" else (0.76 if GameState.reduced_motion else 1.32)
				_suprema_impact_timer = imp_base / spd_s
				if cid in ["kaelen","vex"] and kind in ["attack","multi_attack"] and _campaign_stage.has_signal("hero_suprema_impact"):
					# O dano vale desde o clique. O retrato, o PV, o número e a Quebra
					# são revelados juntos pela fase de impacto, mesmo em modo reduzido.
					_suprema_impact_timer = 0.0
					var prior := {}
					prior[selected_target] = enemies[selected_target].duplicate(true)
					_suprema_contact = {"caster":cid,"effects":[],"before":prior}
					_contact = _suprema_contact

	var ego_col: Color = Color(TownDB.get_character(cid).get("accent", UITokens.ARCANE))
	match kind:
		"attack":
			var dmg := int(ego.get("damage", 32)) + pips * 3
			var e_tgt: Dictionary = enemies[selected_target]
			if bool(e_tgt.get("broken", false)) or int(e_tgt["hp"]) * 2 <= int(e_tgt["max_hp"]):
				dmg += 14
			_damage_tenacity(selected_target, int(ego.get("tenacity_dmg", 4)))
			_deal_enemy_damage(selected_target, dmg, true, ego_col)
			if int(ego.get("heal", 0)) > 0:
				var h := GameState.heal_squad(int(ego["heal"]))
				if h > 0:
					_at_contact(_spawn_floater.bind(_hero_anchor(cid), "+%d PV" % h, UITokens.HP_ALLY, false, "heal"))
					_at_contact(func() -> void: VFX523.spawn_heal(vfx523_fx, cid, _hero_anchor(cid), Vector2.INF, _vfx523_q()))
				_at_contact(_battle_sound.bind("heal"))
		"aoe_attack":
			var dmg2 := int(ego.get("damage", 25)) + pips * 2
			for ei in range(enemies.size()):
				if int(enemies[ei]["hp"]) > 0:
					enemies[ei]["vulnerable"] += int(ego.get("vulnerable", 3))
					_damage_tenacity(ei, int(ego.get("tenacity_dmg", 3)))
					_deal_enemy_damage(ei, dmg2, true, ego_col)
			_draw_cards(int(ego.get("draw", 2)))
		"support":
			var sh := int(ego.get("shield", 28)) + pips * 3
			squad_shield += sh
			_spawn_orbital_rings(Vector2(420, 300))
			_spawn_floater(_hero_anchor(cid), "+%d Escudo" % sh, UITokens.ARCANE, false, "shield")
			GameState.heal_squad(int(ego.get("heal", 8)))
			var broken_before: Array = []
			for scid in GameState.selected_squad:
				var sc := String(scid)
				if GameState.is_in_breakdown(sc):
					broken_before.append(sc)
			GameState.reduce_all_stress(int(ego.get("stress_heal", 35)), true)
			for scid in GameState.selected_squad:
				var sc_s := String(scid)
				breakdown_echoes_needed[sc_s] = 0
				if broken_before.has(sc_s):
					_pulse_hero_emotion(sc_s, "recovery_t", 1.8)
		"multi_attack":
			var hits := int(ego.get("hits", 4))
			var per_hit := int(ego.get("damage", 7)) + pips
			_damage_tenacity(selected_target, int(ego.get("tenacity_dmg", 4)))
			for _h in range(hits):
				if int(enemies[selected_target]["hp"]) > 0:
					_deal_enemy_damage(selected_target, per_hit, true, ego_col)
			if int(enemies[selected_target]["hp"]) > 0:
				enemies[selected_target]["corrosion"] += int(ego.get("corrosion", 6))
			energy += int(ego.get("ap_gain", 1))

	_suprema_defer_hits = false
	if not _suprema_contact.is_empty():
		_contact = {}
	# Animacao de atuacao do heroi na Ego Skill: sequencia ultimate 5.9
	# (focus -> charge -> release -> recover) com identidade por personagem.
	_ultimate_kind = kind
	_trigger_hero_action(cid, "ultimate",
		_hero_anchor(cid) if kind == "support" else _enemy_anchor(selected_target))

	# Folha da Suprema entra no quadro de liberacao da pose, apos a faixa sair:
	# a cupula da Rinne nao cobre "Bastiao Eterno de Véspera" (correcao 5.6).
	var ego_fx := _ego_vfx_key(cid)
	var ego_delay := 0.0 if GameState.reduced_motion else Sequence59.contact_time(cid, "ultimate")
	if kind == "attack" or kind == "multi_attack":
		_spawn_card_vfx(ego_fx, _enemy_anchor(selected_target) + Vector2(0, -8), 300.0, false, ego_delay)
	elif kind == "aoe_attack":
		for ei in range(enemies.size()):
			if int(enemies[ei]["hp"]) > 0:
				_spawn_card_vfx(ego_fx, _enemy_anchor(ei) + Vector2(0, -8), 270.0, false, ego_delay)
	else:
		var support_fx := ego_fx if not _vfx_frames(ego_fx).is_empty() else "aegis"
		var is_rinne_ego := support_fx == "ego_rinne"
		_spawn_card_vfx(support_fx, _hero_anchor(cid) + Vector2(0, 10 if is_rinne_ego else 0),
			340.0 if is_rinne_ego else (290.0 if support_fx == ego_fx else 260.0),
			false, ego_delay if is_rinne_ego else (ego_delay * 0.85))

	if _all_enemies_dead():
		_on_victory()
		if suprema_dur > 0.0 and GameState.cli_selftest_target == "":
			victory_delay = maxf(victory_delay, (suprema_dur + 0.25) * maxf(GameState.battle_speed, 0.5))
	else:
		if selected_target < 0 or selected_target >= enemies.size() or int(enemies[selected_target]["hp"]) <= 0:
			selected_target = _first_alive_enemy()
		_refresh_ui()
	return true


func _latest_cue() -> Dictionary:
	for i in range(card_fly.size()-1,-1,-1):
		var cue: Dictionary = card_fly[i].get("cue",{})
		if not cue.is_empty() and not cue.arrived:
			return cue
	return {}


func play_card(idx: int) -> bool:
	if _ui_locked() or idx < 0 or idx >= hand.size():
		return false
	var c: Dictionary = hand[idx]
	var cost := _effective_card_cost(c)
	if energy < cost:
		_trigger_insufficient_energy_fx(idx)
		_show_banner("PA insuficiente!", 1.1)
		return false

	var owner := String(c.get("owner", "neutral"))
	if selected_target < 0 or selected_target >= enemies.size() or int(enemies[selected_target]["hp"]) <= 0:
		selected_target = _first_alive_enemy()
	if selected_target < 0:
		return false
	# Plano calculado antes de qualquer mutacao: a mesma funcao que desenha a
	# previa dita os numeros da execucao (custo, dano, quebra e reacao).
	var plan := _plan_card(c, selected_target)
	var spark_origin := Vector2(size.x * 0.5, size.y - 119)
	if lantern != null and idx < card_nodes.size() and is_instance_valid(card_nodes[idx]):
		var card_view: Control = card_nodes[idx]
		spark_origin = lantern.get_global_transform().affine_inverse() * card_view.get_global_rect().get_center()
	var previous_count := card_fly.size()
	_launch_card_flight(idx, c, owner, plan)
	if card_fly.size() > previous_count and not GameState.reduced_motion:
		_contact = card_fly.back()
		_contact["effects"] = []
		_contact["before"] = {}
		for target in plan["targets"]:
			var idx_enemy := int(target["index"])
			_contact["before"][idx_enemy] = enemies[idx_enemy].duplicate(true)
	# 5.23 ciclo 2: antecipacao no heroi durante o showcase e projetil com
	# cauda chegando exatamente no contato (delay = duracao do showcase).
	if card_fly.size() > previous_count and owner != "neutral" and not GameState.reduced_motion and _campaign_stage == null:
		var animated := owner == "sera" and _sera_stage != null and _sera_stage.begin(String(c.id), _contact)
		var prep_dur := float(_contact.get("dur", 0.3))
		var fly_dur := float(_contact.get("flight_dur", 0.26))
		var origin := _hero_anchor(owner)
		if animated:
			origin = _sera_stage.release_position() - global_position
			_contact["seal_target"] = _enemy_anchor(selected_target) if int(plan.get("base", 0)) > 0 else _hero_anchor(owner)
		else:
			VFX523.spawn_charge(vfx523_fx, owner, origin, prep_dur + 0.12, _vfx523_q())
		if int(plan.get("base", 0)) > 0:
			VFX523.spawn_projectile(vfx523_fx, owner, origin, _enemy_anchor(selected_target), prep_dur, fly_dur, _vfx523_q())
	# A carta sai da mao antes de resolver: com 8 cartas, o Pacto Abissal
	# comprava uma a menos porque a propria carta ainda ocupava a vaga.
	var played: Dictionary = c
	var stage_targets: Array = []
	for tp_s in plan["targets"]:
		stage_targets.append(int(tp_s["index"]))
	if stage_targets.is_empty() and (int(c.get("corrosion", 0)) > 0 or int(c.get("vulnerable", 0)) > 0):
		if bool(c.get("aoe", false)):
			for ei_s in range(enemies.size()):
				if int(enemies[ei_s]["hp"]) > 0:
					stage_targets.append(ei_s)
		elif selected_target >= 0 and selected_target < enemies.size() and int(enemies[selected_target]["hp"]) > 0:
			stage_targets.append(selected_target)
	if _campaign_stage != null and _campaign_stage.has_method("play_card_action"):
		if not _contact.is_empty():
			_contact["planned_damage"] = int(plan["base"])
			# Um alvo frágil pode cair antes do último golpe da carta.
			if owner=="vex" and not plan.targets.is_empty() and int(c.get("hits",1))>1:
				_contact["planned_cuts"] = plan.targets[0].hits.size()
		var prior := _latest_cue()
		if not prior.is_empty() and not _contact.is_empty() and GameState.selected_squad.has(owner):
			# Enfileira só o gesto. Custo, compra e resultado continuam imediatos.
			_contact["after_cue"] = prior
			_contact["queued_card"] = played.duplicate()
			_contact["queued_targets"] = stage_targets
			_contact["cue"] = {"arrived":false,"action":"cast" if owner=="sera" and int(plan.base)>0 else ""}
			_contact.face_node.modulate.a = 0.0
		else:
			_campaign_stage.call("play_card_action",owner,played,stage_targets,_contact)
	hand.remove_at(idx)
	if idx < card_nodes.size():
		card_nodes.remove_at(idx)
	hovered_card_idx = -1
	selected_card_idx = clampi(selected_card_idx, 0, maxi(0, hand.size() - 1))

	var was_epiphany := bool(c.get("epiphany", false))
	c["epiphany"] = false

	energy -= cost
	actions_used += 1
	combo = mini(combo + 1, COMBO_MAX)
	if owner != "neutral":
		_vertical_cue = _is_kaelen_cut(c,owner)
	if combo >= 2 and owner != "neutral":
		# No golpe a mão e a espada cruzam o ponto habitual do combo.
		# Concentrar o pulso junto ao apoio sem tapar o gesto com o vórtice.
		if _vertical_cue:
			_spawn_card_vfx("card59_combo", _hero_anchor(owner)+Vector2(-27,69), 78.0, false, 0.04)
		else:
			_spawn_card_vfx("card59_combo", _hero_anchor(owner), 200.0, false, 0.10)
	ego_points = mini(MAX_EP, ego_points + (2 if was_epiphany else 1))
	_battle_sound("epiphany" if was_epiphany else "card_play")
	if owner != "neutral" and not _vertical_cue:
		_spawn_skill_burst(owner, cost)

	if cost == 0 and owner == "vex" and GameState.get_potential_level("vex") >= 3:
		squad_shield += 2

	# Tensao entre rivais
	if bool(syn_info.get("tension", false)) and last_card_owner != "" and owner != "neutral" and last_card_owner != owner:
		if GameState.get_pair_bond(last_card_owner, owner) <= -20:
			_apply_stress_to_char(last_card_owner, 8)
			_apply_stress_to_char(owner, 8)
			_pulse_hero_emotion(last_card_owner, "friction_t", 1.3)
			_pulse_hero_emotion(owner, "friction_t", 1.3)

	var pot_lvl := GameState.get_potential_level(owner) if owner != "neutral" else 0

	if owner != "neutral":
		last_card_owner = owner
		stance_pips[owner] = mini(4, int(stance_pips.get(owner, 0)) + 1)
		_trigger_skill_banner(owner, String(c["name"]))
		# --debug-vfx isola o VFX da carta: o cut-in cobriria a folha no frame de QA.
		if bool(c.get("synergy", false)) and not OS.get_cmdline_args().has("--debug-vfx"):
			var syn_partner := ""
			var pair_parts := String(syn_info.get("synergy_pair", "")).split("_")
			for pp in pair_parts:
				if pp != owner and pp != "":
					syn_partner = pp
			if syn_partner == "":
				syn_partner = {"syn_ash_oath": "rinne", "syn_double_eclipse": "sera"}.get(String(c.get("id", "")), "vex")
			_trigger_anime_cutin(owner, String(c["name"]), "SINERGIA \u00b7 " + String(TownDB.get_character(owner)["title"]), "determined", 0.85, syn_partner)

	# Se jogou Eco do Pesadelo, conta para Reconstrucao Mental!
	if bool(c.get("trauma", false)):
		_advance_mental_reconstruction()

	# Dano e Tenacidade: aplica o plano calculado no inicio do clique. A mesma
	# conta alimenta a previa, entao Quebra, WEAK e contador nao divergem.
	var base_dmg := int(plan["base"])
	if base_dmg > 0:
		ui_tuck_amount = 0.85
		_defer_hero_call(_animate_hero_dash.bind(owner, _enemy_anchor(selected_target)))
		# Consome os bonus de uma vez so, depois de o plano ler o estado.
		if owner == "kaelen" and posture_strike_bonus > 0:
			posture_strike_bonus = 0
		first_strike_used = true
		turn_strike_used = true
		var fx_col := UITokens.with_alpha(UITokens.PLANE_VOID, 0)
		var atk_key := _card_vfx_key(c)
		if owner != "neutral":
			fx_col = Color(TownDB.get_character(owner).get("accent", UITokens.STATUS_CORROSION))

		for tp in plan["targets"]:
			var ei := int(tp["index"])
			if int(enemies[ei]["hp"]) <= 0:
				continue
			var melee: bool = owner in ["kaelen","vex"] and _contact.get("cue",{}).get("action","") in ["attack","execute","flurry"]
			if not melee:
				_at_contact(_present_strike.bind(ei, atk_key, cost, _contact.get("cue",{})))
			if bool(tp["breaks"]) or int(tp["tenacity"]) > 0:
				_damage_tenacity(ei, int(tp["tenacity"]))
			var hit_count := 0
			for amount in tp["hits"]:
				if int(enemies[ei]["hp"]) <= 0:
					continue
				_deal_enemy_damage(ei, int(amount), bool(tp["weak"]), fx_col)
				hit_count += 1
				if _contact.has("cue") and owner=="vex" and hit_count<tp.hits.size() and int(enemies[ei].hp)>0:
					_queue_dagger_cut(ei,hit_count,tp.hits.size())

	# Escudo & Aneis Orbitais: numero efetivo vem do mesmo plano da previa.
	var sh := int(plan["shield"])
	if sh > 0:
		squad_shield += sh
		if not _contact.is_empty():
			_contact["shield_pending"] = sh
		_at_contact(_present_shield.bind(owner, sh, _contact.get("cue", {})))

	# Debuffs
	var vuln := int(c.get("vulnerable", 0))
	var corr := int(c.get("corrosion", 0))
	if corr > 0 and owner == "vex" and pot_lvl >= 1:
		corr += 1
	if vuln > 0 or corr > 0:
		var dtargets: Array = []
		if bool(c.get("aoe", false)):
			for ei in range(enemies.size()):
				if int(enemies[ei]["hp"]) > 0:
					dtargets.append(ei)
		elif int(enemies[selected_target]["hp"]) > 0:
			dtargets.append(selected_target)
		for ei in dtargets:
			enemies[ei]["vulnerable"] += vuln
			enemies[ei]["corrosion"] += corr
			if corr > 0:
				var offset := Vector2(58,84) if c.get("id","") == "vex_thousand_fangs" and _contact.has("cue") else Vector2(0,28)
				_at_contact(_caption.bind("corrosion"+str(ei),_enemy_anchor(ei)+offset,"+%d Corrosão" % corr,Color("b9ffdb"),17,0))
				_at_contact(func() -> void: VFX523.spawn_status(vfx523_fx, "corrosion", _enemy_anchor(ei), _vfx523_q()))
			if vuln > 0:
				_at_contact(func() -> void: VFX523.spawn_status(vfx523_fx, "vulnerable", _enemy_anchor(ei), _vfx523_q()))

	# Cartas sem dano ganham a animacao de execucao e atuacao propria no heroi que as jogou;
	# se elas apenas marcam o alvo, a magia tambem aparece nele.
	if base_dmg <= 0 and owner != "neutral":
		# Fase 5.9: escudo puro (ou bastiao pesado) = DEFENSE; carta sem dano
		# com efeito ativo (compra/energia/cura/debuff/bonus) = CAST (support).
		var active_fx := int(c.get("draw", 0)) > 0 or int(c.get("energy", 0)) > 0 \
			or int(c.get("heal", 0)) > 0 or vuln > 0 or corr > 0 \
			or int(c.get("next_atk_bonus", 0)) > 0
		var non_dmg_kind := "support" if (active_fx and sh < 15) else "defense"
		_defer_hero_call(_trigger_hero_action.bind(owner, non_dmg_kind, _hero_anchor(owner)))
		_at_contact(_spawn_card_vfx.bind(_card_vfx_key(c), _hero_anchor(owner) + Vector2(0, 2)))
		if vuln > 0 or corr > 0:
			_at_contact(_spawn_card_vfx.bind("toxic" if owner == "vex" else "void", _enemy_anchor(selected_target)))

	if int(c.get("next_atk_bonus", 0)) > 0:
		turn_atk_bonus += int(c["next_atk_bonus"])
	if int(c.get("energy", 0)) > 0:
		energy += int(c["energy"])

	var st := int(c.get("stress", 0))
	if st != 0 and owner != "neutral":
		_apply_stress_to_char(owner, st)
	var st_all := int(c.get("stress_all", 0))
	if st_all != 0:
		for cid in GameState.selected_squad:
			_apply_stress_to_char(String(cid), st_all)

	if int(c.get("draw", 0)) > 0:
		_draw_cards(int(c["draw"]))

	hovered_card_idx = -1
	if bool(played.get("exhaust", false)):
		exhaust_pile.append(played)
	else:
		discard_pile.append(played)
	# Reconstrucao concluida: os Ecos que sobraram perdem a funcao.
	_purge_clear_echoes()
	if lantern != null:
		# Um registro por carta efetivada, após os cortes intermediários da Vex.
		_at_contact(lantern.ignite.bind(spark_origin))
	_contact = {}

	if _all_enemies_dead():
		_rebuild_fanned_hand_nodes()
		_on_victory()
		return true

	# Mecanica CZN: Contador de Acao Antecipada dos inimigos!
	_tick_enemy_action_counters()
	if GameState.squad_hp <= 0:
		_rebuild_fanned_hand_nodes()
		_on_defeat()
		return true

	if was_epiphany and not played.get("trauma", false) and GameState.cli_selftest_target == "" and GameState.cli_screenshot_target == "" and not OS.get_cmdline_args().has("--qa-battle"):
		# O selo racha no campo; o modal entra depois que o estouro dourado aparece.
		_epiphany_pending = played
		_epiphany_delay = 0.55
		_spawn_card_vfx("epiphany", Vector2(size.x * 0.5, size.y * 0.45), 520.0)

	if selected_target < 0 or selected_target >= enemies.size() or int(enemies[selected_target]["hp"]) <= 0:
		selected_target = _first_alive_enemy()
	_refresh_ui()
	return true


# Derrota: fecha a tela em cinzas antes de entregar a cena de resultado.
func _on_defeat() -> void:
	# Uma resolucao por combate, mesmo com sinal atrasado depois da vitoria.
	if defeat_pending or battle_over:
		return
	if OS.get_cmdline_args().has("--defeat-qa"):
		print("DEFEAT frame=", _frame_cnt)
	defeat_pending = true
	_unshown_hits.clear()
	hud_dirty.emit()
	_defeat_mood_active = true
	battle_over = true
	if _campaign_stage != null and _campaign_stage.has_method("play_defeat"):
		_campaign_stage.call("play_defeat")
	for hb in hero_boxes:
		var dcid := String(hb["cid"])
		_set_hero_act(hb, "action", "defeat", Sequence59.duration(dcid, "defeat"))
	_clear_transient_card_fx(false)
	defeat_delay = 1.15
	_battle_sound("stress")
	for cid in GameState.selected_squad:
		var anchor := _hero_anchor(String(cid))
		for _k in range(14):
			dust_particles.append({
				"x": anchor.x + _portrait_rng.randf_range(-46, 46),
				"y": anchor.y + _portrait_rng.randf_range(-64, 24),
				"vx": _portrait_rng.randf_range(-16, 16),
				"vy": _portrait_rng.randf_range(-48, -12),
				"sz": _portrait_rng.randf_range(2.0, 4.6),
				"life": _portrait_rng.randf_range(0.5, 1.1),
				"cyan": true,
				"col": UITokens.TEXT_3.lerp(UITokens.HP_ENEMY, _portrait_rng.randf() * 0.55)
			})
	if CARD_VFX.has("defeat_ash"):
		_spawn_card_vfx("defeat_ash", Vector2(size.x * 0.5, size.y * 0.46), maxf(520.0, minf(size.x, size.y * 1.45) * 0.62))


func _damage_tenacity(ei: int, amount: int) -> void:
	var e: Dictionary = enemies[ei]
	if bool(e.get("broken", false)) or int(e["hp"]) <= 0:
		return
	e["tenacity"] = maxi(0, int(e["tenacity"]) - amount)
	if int(e["tenacity"]) == 0:
		e["broken"] = true
		e["action_cd"] = int(e["action_cd"]) + 2
		_at_contact(_present_break.bind(ei,_contact.get("caster",last_card_owner)))
		_deal_enemy_damage(ei, BREAK_DAMAGE, true)


func _tick_enemy_action_counters() -> void:
	for ei in range(enemies.size()):
		var e: Dictionary = enemies[ei]
		if int(e["hp"]) <= 0:
			continue
		e["action_cd"] = int(e["action_cd"]) - 1
		if int(e["action_cd"]) <= 0:
			e["action_cd"] = int(e["max_action_cd"])
			_show_banner("⚡ Ação Antecipada: %s reage!" % String(e["name"]), 1.4)
			_execute_single_enemy_action(ei)


func _advance_mental_reconstruction() -> void:
	for cid in GameState.selected_squad:
		var k := String(cid)
		if GameState.is_in_breakdown(k):
			var rem := maxi(0, GameState.breakdown_echoes_remaining(k) - 1)
			GameState.breakdown_echoes[k] = rem
			breakdown_echoes_needed[k] = rem
			if rem == 0:
				GameState.stress[k] = 20
				GameState.breakdown[k] = false
				GameState.heal_squad(12)
				ego_points = mini(MAX_EP, ego_points + 2)
				ego_discount[k] = 2
				_battle_sound("ego_ult")
				_pulse_hero_emotion(k, "recovery_t", 1.8)
				_trigger_hero_recovery_motion(k)
				_trigger_anime_cutin(k, "RECONSTRUÇÃO MENTAL!", "+12 PV   •   +2 EP   •   Próxima Suprema custa 2 EP a menos", "happy")
				_purge_clear_echoes()
			return


func _apply_stress_to_char(cid: String, delta: int) -> void:
	# Carta de heroi fora do trio (Sussurro da Mare sem Sera) nao pode perder o
	# custo: aplica no primeiro membro valido, em vez de sumir no add_stress.
	var target := cid
	if not GameState.stress.has(target) and not GameState.selected_squad.is_empty():
		target = String(GameState.selected_squad[0])
	var before := int(GameState.stress.get(target, 0))
	var triggered_bd := GameState.add_stress(target, delta)
	var applied := int(GameState.stress.get(target, 0)) - before
	var txt := "%+d Estresse" % applied
	if applied == 0 and delta > 0:
		txt = "Estresse no limite"
	var col := UITokens.STATUS_CORROSION if delta > 0 else UITokens.HP_ALLY
	if target == "sera" and (_contact.get("sera_cast", false) or _contact.get("cue",{}).get("action","")=="cast"):
		# Não cobrir o gesto da mão com a etiqueta de estresse.
		_at_contact(_spawn_floater.bind(_hero_anchor(target) + Vector2(0, 85), txt, Color("efb2ff") if delta > 0 else col))
	else:
		_spawn_floater(_hero_anchor(target) + Vector2(0, 72), txt, col.lightened(0.45))
	if applied > 0:
		_trigger_hero_stress_reaction(target)
	if triggered_bd:
		breakdown_echoes_needed[target] = GameState.breakdown_echoes_remaining(target)
		AudioManager.play("breakdown")
		_shake_screen(10.0)
		_trigger_anime_cutin(target, "COLAPSO MENTAL!", "Jogue 2 Ecos do Pesadelo para recuperar o controle.")
		# Repoe somente o que falta, contando as pilhas: nada de quarto Eco.
		_ensure_breakdown_echoes()


# 5.10 sincronizacao: o heroi comeca a sequencia quando o showcase da carta
# termina; o voo dura ate o tempo de contato da sequencia (Sequence59).
func _defer_hero_call(call: Callable) -> void:
	if not _contact.is_empty() and String(_contact.get("phase", "")) == "prep":
		_contact["hero_call"] = call
	else:
		call.call()


func _at_contact(effect: Callable) -> void:
	if _contact.is_empty():
		effect.call()
	else:
		_contact["effects"].append(effect)


# Cada corte intermediário recebe só os números e efeitos da própria batida.
# Se for letal, a entrega final fica com o encerramento normal da carta.
func _queue_dagger_cut(ei: int, number: int, count: int) -> void:
	if not _contact.has("strikes"):
		_contact["strikes"] = []
	var beat := 0.26 if number==1 else 0.41
	if count==2:
		beat = 0.33
	_contact.strikes.append({"ratio":beat/0.66,"target":ei,
		"after":enemies[ei].duplicate(true),"effects":_contact.effects})
	_contact.effects = []


func _advance_strikes(flight: Dictionary) -> void:
	while not flight.strikes.is_empty() and float(flight.cue.elapsed)+0.00001>=float(flight.strikes[0].ratio)*float(flight.cue.duration):
		var cut: Dictionary = flight.strikes.pop_front()
		flight.before[cut.target] = cut.after
		for effect: Callable in cut.effects:
			effect.call()
		_refresh_enemy_hud()


func _present_contact(flight: Dictionary) -> void:
	if flight.has("cue") and is_instance_valid(_campaign_stage):
		_campaign_stage.call("card_contact",flight.cue)
	var dirty: bool = not flight.get("before", {}).is_empty()
	flight.erase("before")
	if flight.erase("shield_pending"):
		hud_dirty.emit()
	for effect: Callable in flight.get("effects", []):
		effect.call()
	flight.erase("effects")
	if dirty:
		_refresh_enemy_hud()


func _visible_enemy(index: int) -> Dictionary:
	for flight in card_fly:
		if flight.has("before") and flight["before"].has(index):
			return flight["before"][index]
	if not _suprema_contact.is_empty() and _suprema_contact.before.has(index):
		return _suprema_contact.before[index]
	return enemies[index]


func _trigger_hitstop(dur_sec: float) -> void:
	if GameState.reduced_motion:
		_hitstop_t = 0.0
		return
	_hitstop_t = maxf(_hitstop_t, clampf(dur_sec, 0.0, 0.08))


func _present_break(ei: int, owner: String) -> void:
	if companions != null and not _speech_covered() and not _is_suprema_blocking_input():
		companions.react(owner,2)
	_battle_sound("weak_break")
	_trigger_hitstop(0.055)
	_shake_screen(7.0)
	_queue_or_trigger_stage_enemy_hit(ei, BREAK_DAMAGE, true, true, false, owner)
	_spawn_card_vfx("break_seal", _enemy_anchor(ei) + Vector2(0, -10), 218.0 if owner in ["kaelen","vex"] else 360.0)
	_caption("break"+str(ei),_enemy_anchor(ei)+Vector2(0,-71),"QUEBRA  ·  +2",Color("ffda76"),18)


func _present_shield(owner: String, sh: int, cue: Dictionary = {}) -> void:
	_battle_sound("shield")
	# Nessas três jogadas o palco já desenha a defesa na arma articulada.
	if not cue.has("rinne_card") or not is_instance_valid(_campaign_stage):
		VFX523.spawn_shield(vfx523_fx, owner, _hero_anchor(owner), _vfx523_q())
		_spawn_orbital_rings(_hero_anchor(owner))
	_caption("guard"+owner,_hero_anchor(owner)+Vector2(0,72),"+%d Escudo" % sh,Color("a8eeff"),19)


func _present_strike(ei: int, key: String, cost: int, cue: Dictionary = {}) -> void:
	# Em fila, só conhecemos a autoria do efeito após iniciar a carta.
	if cue.get("vex_impact",false) and is_instance_valid(_campaign_stage):
		return
	var anchor := _enemy_anchor(ei)
	var has_c54 := not GameState.reduced_motion and not _vfx_frames("card54_contact").is_empty()
	if has_c54:
		_spawn_card_vfx("card54_contact", anchor + Vector2(0, -10), 192.0)
	elif not GameState.reduced_motion:
		card_flash_fx.append({"pos": anchor, "life": 1.0})
	_spawn_card_vfx(key, anchor + Vector2(0, -10), 200.0 + 46.0 * float(clampi(cost, 0, 3)), true, 0.03 if has_c54 else 0.0)


func _deal_enemy_damage(ei: int, amount: int, is_weak: bool = false, fx_col: Color = UITokens.with_alpha(UITokens.PLANE_VOID, 0)) -> void:
	var e: Dictionary = enemies[ei]
	var abs_sh := mini(int(e["shield"]), amount)
	e["shield"] -= abs_sh
	var hp_dmg := amount - abs_sh
	e["hp"] = maxi(0, int(e["hp"]) - hp_dmg)
	if e["hp"] == 0:
		GameState.run_kills += 1
		ego_points = mini(MAX_EP, ego_points + 2)
		_at_contact(_spawn_enemy_death_fx.bind(ei,_contact.get("caster",last_card_owner)))

	# Manter a autoria do impacto mesmo se outra carta for jogada em seguida.
	var spell: bool = bool(_contact.get("sera_cast",false)) or _contact.get("cue",{}).get("action","")=="cast"
	# A fila completa a mesma referência quando a animação começa.
	var visual_owner := String(_contact.get("caster",last_card_owner))
	_at_contact(_present_damage.bind(ei,amount,is_weak,fx_col,visual_owner,spell,int(e.hp)<=0,_contact.get("cue",{})))


func _present_damage(ei: int, amount: int, is_weak: bool, fx_col: Color,
		source_owner: String = "", spell: bool = false, d_lethal: bool = false, cue: Dictionary = {}) -> void:
	if source_owner.is_empty():
		source_owner = last_card_owner
	combo_dmg_total += amount
	combo_dmg_timer = 2.6
	combo_dmg_pop = 1.0

	_battle_sound("slash")
	_animate_enemy_hit(ei)
	_queue_or_trigger_stage_enemy_hit(ei, amount, is_weak or amount >= 18, false, d_lethal, source_owner)
	if not (source_owner == "vex" and cue.get("vex_impact",false) and is_instance_valid(_campaign_stage)):
		VFX523.spawn_impact(vfx523_fx, source_owner, _enemy_anchor(ei), clampf(float(amount) / 22.0, 0.55, 1.8), is_weak, _vfx523_q())
	var pos := _enemy_anchor(ei)
	var tone := Color("ffdf8b") if is_weak else (Color("ffddff") if spell else Color("ffe6d2"))
	_caption("damage"+str(ei),pos+Vector2(0,-9),"EXPOSTO  " if is_weak else "",tone,23 if is_weak else 26,amount)

	# Cadencia visual: golpes multiplos no mesmo frame entram em sequencia.
	hit_fx_window = 0.25
	var staggered := minf(0.18, float(hit_fx_idx) * 0.035)
	hit_fx_idx += 1
	var big := clampf(float(amount) / 26.0, 0.55, 1.8)
	var hit_col := fx_col if fx_col.a > 0.01 else (UITokens.ACCENT if is_weak else UITokens.HP_ENEMY)
	if _vfx_frames("card54_contact").is_empty() or GameState.reduced_motion:
		impact_fx.append({
			"pos": pos,
			"life": 1.0,
			"delay": staggered,
			"col": hit_col,
			"size": big
		})

	# Feixes de corte com angulo variado para nao repetir o mesmo X.
	var ang := _portrait_rng.randf_range(-0.55, 0.55) + (0.785 if hit_fx_idx % 2 == 0 else -0.785)
	var dir := Vector2(cos(ang), sin(ang)) * 62.0
	if not spell and (source_owner not in ["kaelen","vex"] or not is_instance_valid(_campaign_stage)):
		slash_fx.append({"from": pos - dir, "to": pos + dir, "life": 1.0, "col": hit_col})
		var dir2 := Vector2(cos(ang + 1.35), sin(ang + 1.35)) * 56.0
		slash_fx.append({"from": pos - dir2, "to": pos + dir2, "life": 1.0, "col": UITokens.TEXT})

	if amount >= 22 or is_weak:
		_trigger_hitstop(0.055)
	elif amount >= 12:
		_trigger_hitstop(0.038)
	else:
		_trigger_hitstop(0.024)
	if amount >= 15 and hit_shake_cd <= 0.0:
		hit_shake_cd = 0.14
		_shake_screen(minf(6.0, 2.0 + float(amount) * 0.09))


func end_turn() -> void:
	if _ui_locked():
		return

	# Copia da mao: o Colapso no fim do turno cria Ecos; eles nao podem ser
	# processados na mesma iteracao que causou o colapso.
	_launch_end_turn_discard()
	var hand_snapshot: Array = hand.duplicate()
	for c in hand_snapshot:
		if bool(c.get("trauma", false)):
			GameState.damage_squad(4)
			for cid in GameState.selected_squad:
				_apply_stress_to_char(String(cid), 8)
		c["epiphany"] = false
		discard_pile.append(c)
	hand.clear()
	# 5.93: a penalidade do Eco pode disparar Colapso e criar Ecos na mao
	# durante o descarte; o hand.clear() acima os apagava. Repoe os devidos.
	_ensure_breakdown_echoes()
	hovered_card_idx = -1
	_hover_from_mouse = false

	# Regra registrada no guia: o dano letal do Eco vence a cura e o premio.
	# Sem esta checagem, um inimigo morto por Corrosao concedia vitoria com o
	# esquadrao em 0 PV (e a cura pos-combate revive-lo).
	if GameState.squad_hp <= 0:
		_show_banner("Esquadrão derrotado...", 2.0)
		_on_defeat()
		return

	for ei in range(enemies.size()):
		var e: Dictionary = enemies[ei]
		if int(e["hp"]) <= 0:
			continue
		e["shield"] = 0
		if int(e["corrosion"]) > 0:
			var cdmg: int = int(e["corrosion"])
			e["hp"] = maxi(0, int(e["hp"]) - cdmg)
			e["corrosion"] = maxi(0, cdmg - 1)
			_spawn_floater(_enemy_anchor(ei) + Vector2(0, -16), "%d" % cdmg, UITokens.STATUS_CORROSION, false, "corrosion")
			if int(e["hp"]) <= 0:
				GameState.run_kills += 1
				_spawn_enemy_death_fx(ei)
				continue
			elif _campaign_stage != null and _campaign_stage.has_method("trigger_enemy_hit"):
				_campaign_stage.call("trigger_enemy_hit", ei, cdmg, false, false, false, "")

		_execute_single_enemy_action(ei)
		e["action_cd"] = int(e["max_action_cd"])
		if bool(e.get("broken", false)):
			e["broken"] = false
			e["tenacity"] = int(e["max_tenacity"])

	hud_dirty.emit()

	# Derrota antes da vitoria: PV zero nunca abre painel de premio/cura.
	if GameState.squad_hp <= 0:
		_show_banner("Esquadrão derrotado...", 2.0)
		_on_defeat()
		return

	if _all_enemies_dead():
		_on_victory()
		return

	turn += 1
	squad_shield = GameState.turn_start_shield()
	energy = max_energy
	combo = 0
	actions_used = 0
	turn_atk_bonus = 0
	turn_strike_used = false
	last_card_owner = ""
	_draw_cards(BASE_DRAW + GameState.turn_bonus_draw())
	_roll_turn_epiphany()
	if selected_target < 0 or selected_target >= enemies.size() or int(enemies[selected_target]["hp"]) <= 0:
		selected_target = _first_alive_enemy()
	_refresh_ui()


func _execute_single_enemy_action(ei: int) -> void:
	var e: Dictionary = enemies[ei]
	if int(e["hp"]) <= 0:
		return
	var intent: Dictionary = e["intent"]
	var kind := String(intent.get("kind", "attack"))
	var action_target := ""
	_in_enemy_action = true
	_enemy_hits = []
	match kind:
		"attack", "multi":
			var hits := int(intent.get("hits", 1))
			var dmg := int(intent.get("dmg", 8))
			for _h in range(hits):
				_damage_squad_with_shield(dmg)
		"eclipse":
			action_target = String(intent["target"])
			_damage_squad_with_shield(int(intent["dmg"]))
			if not bool(e["broken"]):
				_apply_stress_to_char(action_target, int(intent["stress"]))
			else:
				_show_banner("Marca rompida • Estresse evitado", 1.6)
		"stress":
			_damage_squad_with_shield(int(intent.get("dmg", 5)))
			var st_amt := int(intent.get("stress", 14))
			var victim: String = String(GameState.selected_squad[randi() % GameState.selected_squad.size()])
			action_target = victim
			_apply_stress_to_char(victim, st_amt)
		"defend":
			e["shield"] += int(intent.get("shield", 8))
		"defend_buff":
			e["shield"] += int(intent.get("shield", 12))
			_damage_squad_with_shield(int(intent.get("dmg", 10)))
	_in_enemy_action = false
	if _campaign_stage != null and _campaign_stage.has_method("trigger_enemy_action"):
		var gate := _latest_cue()
		if GameState.reduced_motion:
			var any_block := false
			var any_loss := false
			for h in _enemy_hits:
				any_block = any_block or h.absorbed>0
				any_loss = any_loss or h.loss>0
				_present_received(h,action_target,false)
			_campaign_stage.call("trigger_enemy_action",ei,kind,action_target,any_block,any_loss)
		else:
			_campaign_stage.call("queue_reply",ei,kind,action_target,_enemy_hits,_present_received,gate)
	_enemy_hits = []

	e["vulnerable"] = maxi(0, int(e["vulnerable"]) - 1)
	_roll_intent(e, int(e["turn_idx"]))


func _damage_squad_with_shield(dmg: int) -> void:
	var absorbed := mini(squad_shield, dmg)
	squad_shield -= absorbed
	var taken := dmg - absorbed
	var before := int(GameState.squad_hp)
	if taken>0:
		GameState.damage_squad(taken)
	var hit := {"absorbed":absorbed,"loss":taken,"hp_delta":before-int(GameState.squad_hp),
		"shield_before":squad_shield+absorbed}
	if _in_enemy_action and is_instance_valid(_campaign_stage):
		_enemy_hits.append(hit)
		if not GameState.reduced_motion:
			_unshown_hits.append(hit)
		return
	_present_received(hit,"",false)
	if not _in_enemy_action and is_instance_valid(_campaign_stage):
		_campaign_stage.call("trigger_enemy_action",maxi(0,_first_alive_enemy()),"attack","",absorbed>0,taken>0)


func visible_hp() -> int:
	var hp := int(GameState.squad_hp)
	for hit in _unshown_hits:
		hp += int(hit.hp_delta)
	return mini(hp,GameState.squad_max_hp)


func visible_shield() -> int:
	var amount := int(_unshown_hits[0].shield_before) if not _unshown_hits.is_empty() else squad_shield
	for fl in card_fly:
		amount -= int(fl.get("shield_pending",0))
	return maxi(0,amount)


func _present_received(hit: Dictionary, target: String, skipped: bool) -> void:
	for i in range(_unshown_hits.size()):
		if is_same(_unshown_hits[i],hit):
			_unshown_hits.remove_at(i)
			break
	hud_dirty.emit()
	if skipped or battle_over:
		return
	var cid := target if not target.is_empty() else String(GameState.selected_squad[1])
	var impact := _hero_anchor(cid)+Vector2(0,-68)
	var taken := int(hit.loss)
	var absorbed := int(hit.absorbed)
	if companions != null and (taken > 0 or absorbed > 0) and not _speech_covered() and not _is_suprema_blocking_input():
		companions.react(cid,1 if taken > 0 else 0)
	if absorbed>0 or taken==0:
		_trigger_squad_block_reaction()
		VFX523.spawn_shield_hit(vfx523_fx,impact+Vector2(26,64),_vfx523_q())
		var label := "BLOQUEIO" if taken==0 else "Escudo −%d" % absorbed
		_caption("guard"+cid,_hero_anchor(cid)+Vector2(0,72),label,Color("a8eeff"),18)
	if taken>0:
		_trigger_squad_hp_hit()
		_battle_sound("stress")
		if taken >= 9:
			_shake_screen(6.0)
		_caption("loss"+cid,_hero_anchor(cid)+Vector2(42,25),"",Color("ff998a"),25,-taken)


func _first_alive_enemy() -> int:
	for i in range(enemies.size()):
		if int(enemies[i]["hp"]) > 0:
			return i
	return -1


func _all_enemies_dead() -> bool:
	return _first_alive_enemy() < 0


func _on_victory() -> void:
	if battle_over:
		return
	# Premio e cura nunca acontecem com o trio em 0 PV.
	if GameState.squad_hp <= 0:
		_on_defeat()
		return
	battle_over = true
	_unshown_hits.clear()
	_clear_transient_card_fx(false)
	# A carta fatal também completa o gesto antes da comemoração.
	if not _suprema_contact.is_empty():
		_suprema_contact.effects.append(_show_victory)
	elif not card_fly.is_empty() and card_fly.back().has("effects"):
		card_fly.back()["effects"].append(_show_victory)
	else:
		_show_victory()
	GameState.reduce_all_stress(15, false)
	_purge_clear_echoes()
	var heal_amt := GameState.post_battle_heal()
	if heal_amt > 0:
		GameState.heal_squad(heal_amt)

	var is_boss := room_type == "boss"
	if is_boss:
		GameState.shards += 100
		GameState.award_ash(75 if GameState.current_act >= 2 else 45)
		GameState.grant_random_gift()
	hud_dirty.emit()
	# Respiro antes do painel: deixa o VFX de morte terminar de tocar.
	victory_is_boss = is_boss
	victory_delay = maxf(victory_delay,1.05)


func _hold_bell_release() -> void:
	if room_type=="boss" and GameState.current_act==1 and not GameState.reduced_motion:
		victory_delay = maxf(victory_delay,1.67)


func _show_victory() -> void:
	if lantern != null:
		lantern.complete()
	_victory_mood_active = true
	_battle_sound("victory")
	if _campaign_stage != null and _campaign_stage.has_method("play_victory"):
		if _is_suprema_blocking_input():
			_pending_stage_victory = true
		else:
			_campaign_stage.call("play_victory")
			_hold_bell_release()
	for hb in hero_boxes:
		var vcid := String(hb["cid"])
		_set_hero_act(hb, "action", "victory", Sequence59.duration(vcid, "victory"))
		_spawn_card59_particles(_hero_anchor(vcid), vcid, 8, 0.9)
	# Raios dourados no centro da tela enquanto o painel espera.
	var ray_px := maxf(520.0, minf(size.x, size.y * 1.45) * 0.62)
	_spawn_card_vfx("victory_rays", Vector2(size.x * 0.5, size.y * 0.42), ray_px)


# Inimigo: figura no palco, sem moldura de carta. Quem marca o alvo sao os
# cantos de acento e o anel no piso; o hover so acende um fio neutro.
func _style_enemy_btn(btn: Button, is_target: bool, _broken: bool) -> void:
	if btn == null:
		return
	var none := StyleBoxEmpty.new()
	var hover := ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_CARD, 0.0),
		UITokens.with_alpha(UITokens.TEXT_3, 0.30))
	var pressed := ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_CARD, 0.0),
		UITokens.with_alpha(UITokens.ACCENT_LIGHT, 0.45))
	btn.add_theme_stylebox_override("normal", none)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("focus", ThemeUI.focus_ring()) # 5.82 Tab alterna alvo: foco visivel
	btn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	btn.add_theme_stylebox_override("disabled", none)
	var marks: Control = btn.get_meta("marks", null) if btn.has_meta("marks") else null
	if marks != null and is_instance_valid(marks):
		marks.visible = is_target


# Posicionamento dos rótulos do medalhão e da mão.
func _place_hud_label(parent: Control, label: Label, zone: Rect2, font: Font, pixels: int) -> void:
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size",pixels)
	label.add_theme_color_override("font_color", Gothic.CREAM)
	label.add_theme_constant_override("outline_size",3)
	parent.add_child(label)
	label.position = zone.position
	label.size = zone.size
func _style_hud_btn(btn: Button, _gold: bool = false) -> void:
	ThemeUI.role_button(btn, false)


# Modal das pilhas: grade de mini-cartas com custo, dono e tipo.
func _build_pile_modal() -> void:
	pile_overlay = Control.new()
	pile_overlay.visible = false
	pile_overlay.z_index = 52
	pile_overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	pile_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pile_overlay)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	shade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.66)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	shade.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_close_pile_modal()
	)
	pile_overlay.add_child(shade)

	pile_panel = PanelContainer.new()
	pile_panel.set_anchors_preset(PRESET_CENTER)
	pile_panel.offset_left=-408
	pile_panel.offset_right=408
	pile_panel.offset_top=-272
	pile_panel.offset_bottom=272
	pile_overlay.add_child(pile_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	pile_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	pile_title_lbl = Label.new()
	pile_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pile_title_lbl.add_theme_font_size_override("font_size", UITokens.FONT_UNIT)
	hdr.add_child(pile_title_lbl)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(36, 32)
	close_btn.text = "✕"
	_style_hud_btn(close_btn)
	close_btn.pressed.connect(_close_pile_modal)
	hdr.add_child(close_btn)

	pile_hint_lbl = Label.new()
	pile_hint_lbl.add_theme_font_size_override("font_size", UITokens.FONT_META)
	pile_hint_lbl.add_theme_color_override("font_color", UITokens.TEXT_2)
	vb.add_child(pile_hint_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Trilho do tema padrao era um risco branco no meio do vidro.
	var vbar := scroll.get_v_scroll_bar()
	if vbar != null:
		var track := StyleBoxFlat.new()
		track.bg_color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.45)
		track.set_corner_radius_all(UITokens.RADIUS)
		var grab := StyleBoxFlat.new()
		grab.bg_color = UITokens.with_alpha(UITokens.TEXT_3, 0.45)
		grab.set_corner_radius_all(UITokens.RADIUS)
		vbar.add_theme_stylebox_override("scroll", track)
		vbar.add_theme_stylebox_override("grabber", grab)
		vbar.add_theme_stylebox_override("grabber_highlight", grab)
		vbar.add_theme_stylebox_override("grabber_pressed", grab)
	vb.add_child(scroll)

	pile_grid = GridContainer.new()
	pile_grid.columns = 3
	pile_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pile_grid.add_theme_constant_override("h_separation", 8)
	pile_grid.add_theme_constant_override("v_separation", 8)
	scroll.add_child(pile_grid)

	pile_empty_lbl = Label.new()
	pile_empty_lbl.visible = false
	pile_empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pile_empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	pile_empty_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pile_empty_lbl.add_theme_font_size_override("font_size", UITokens.FONT_BODY)
	pile_empty_lbl.add_theme_color_override("font_color", UITokens.TEXT_2)
	vb.add_child(pile_empty_lbl)

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_END
	vb.add_child(footer)

	var foot_btn := Button.new()
	foot_btn.text = "FECHAR"
	foot_btn.custom_minimum_size = Vector2(112, 34)
	_style_hud_btn(foot_btn)
	foot_btn.pressed.connect(_close_pile_modal)
	footer.add_child(foot_btn)


func _open_pile_modal(is_draw: bool) -> void:
	pile_is_draw = is_draw
	_refresh_pile_modal()
	pile_overlay.visible = true
	pile_overlay.move_to_front()


# Um veu para os tres modais: qualquer um visivel acende; todos fechados apaga.
func _sync_modal_shade() -> void:
	if modal_shade == null:
		return
	modal_shade.visible = (
		(reward_modal != null and reward_modal.visible)
		or (epiphany_modal != null and epiphany_modal.visible)
		or (help_modal != null and help_modal.visible))


func _set_help_visible(on: bool) -> void:
	if help_modal == null:
		return
	help_modal.visible = on
	_sync_modal_shade()
	if on:
		help_modal.move_to_front()


func _close_pile_modal() -> void:
	if pile_overlay != null:
		pile_overlay.visible = false


func _refresh_pile_modal() -> void:
	if pile_overlay == null or pile_panel == null:
		return
	var accent := UITokens.ARCANE if pile_is_draw else UITokens.ACCENT
	var pile: Array = draw_pile if pile_is_draw else discard_pile
	# Altura acompanha as linhas: 1 carta nao abre um painel de meia tela.
	var rows := maxi(1, int(ceil(float(pile.size()) / 3.0)))
	var modal_h := clampf(200.0 + float(rows) * 104.0, 300.0, 540.0)
	pile_panel.offset_top = -modal_h * 0.5
	pile_panel.offset_bottom = modal_h * 0.5
	# Fio neutro: o acento do dono ja aparece nas bordas das mini-cartas.
	var st := ThemeUI.make_panel_style(UITokens.with_alpha(UITokens.PLANE_VOID, 0.985),
		UITokens.with_alpha(UITokens.TEXT_3, 0.30))
	st.shadow_color = UITokens.SHADOW_COLOR
	st.shadow_size = UITokens.SHADOW_SIZE
	pile_panel.add_theme_stylebox_override("panel", st)
	pile_title_lbl.text = "%s · %d %s" % [("COMPRA" if pile_is_draw else "DESCARTE"), pile.size(), ("CARTA" if pile.size() == 1 else "CARTAS")]
	pile_title_lbl.add_theme_color_override("font_color", UITokens.TEXT)
	pile_hint_lbl.text = "Ordem embaralhada — listadas por nome." if pile_is_draw else "Ordem em que foram descartadas."

	for ch in pile_grid.get_children():
		pile_grid.remove_child(ch)
		ch.queue_free()
	pile_empty_lbl.visible = pile.is_empty()
	pile_empty_lbl.text = "A pilha de compra está vazia." if pile_is_draw else "Nada foi descartado ainda."
	if pile.is_empty():
		return
	var ordered: Array = pile.duplicate()
	if pile_is_draw:
		ordered.sort_custom(func(a, b): return String(a.get("name", "")) < String(b.get("name", "")))
	for c in ordered:
		pile_grid.add_child(_make_pile_tile(c, accent))


func _make_pile_tile(c: Dictionary, fallback: Color) -> Control:
	var own_id := String(c.get("owner", "neutral"))
	var info := TownDB.get_character(own_id)
	var accent: Color = info.get("accent", fallback)
	var is_epi := bool(c.get("epiphany", false))
	var tile := Button.new()
	tile.custom_minimum_size = Vector2(230, 96)
	tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tile.tooltip_text = String(c.get("desc", ""))
	var normal := ThemeUI.make_panel_style(UITokens.with_alpha(UITokens.PLANE_VOID, 0.97), UITokens.with_alpha(accent, 0.55))
	var hover := ThemeUI.make_panel_style(UITokens.with_alpha(UITokens.PLANE_VOID, 1.0), UITokens.with_alpha(accent, 1.0))
	tile.add_theme_stylebox_override("normal", normal)
	tile.add_theme_stylebox_override("hover", hover)
	tile.add_theme_stylebox_override("pressed", hover)
	tile.add_theme_stylebox_override("focus", ThemeUI.focus_ring()) # 5.78 foco distinto do hover
	tile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	var art_path := "res://assets/cards/%s.webp" % String(c.get("id", ""))
	if ResourceLoader.exists(art_path):
		var art := TextureRect.new()
		art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art.texture = ThemeUI.load_tex_safe(art_path)
		art.modulate = UITokens.with_alpha(UITokens.TEXT, 0.55) # 5.49 pilha legivel
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(art)
		var veil := ColorRect.new()
		veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		veil.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.45) # 5.49 pilha legivel
		veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(veil)

	var row := HBoxContainer.new()
	row.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	row.offset_left=8
	row.offset_right=-8
	row.offset_top=8
	row.offset_bottom=-8
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tile.add_child(row)

	var seal := PanelContainer.new()
	seal.custom_minimum_size = Vector2(30, 30)
	seal.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sst := StyleBoxFlat.new()
	sst.bg_color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.98)
	sst.border_color = accent
	sst.set_border_width_all(1)
	sst.set_corner_radius_all(UITokens.RADIUS)
	seal.add_theme_stylebox_override("panel", sst)
	row.add_child(seal)

	var cl := Label.new()
	cl.text = "✦" if is_epi else str(int(c.get("cost", 0)))
	cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cl.add_theme_font_size_override("font_size", UITokens.FONT_BODY)
	cl.add_theme_color_override("font_color", accent)
	cl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.add_child(cl)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 4)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(vb)

	var name_lbl := Label.new()
	name_lbl.text = String(c.get("name", "?"))
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.max_lines_visible = 2
	name_lbl.add_theme_font_size_override("font_size", 15) # 5.49 nome da carta legivel na pilha
	name_lbl.add_theme_color_override("font_color", Color.WHITE)
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(name_lbl)

	var ctype := String(c.get("type", "skill"))
	var ticon := "⚔" if ctype == "attack" else ("☠" if ctype == "curse" else "🛡")
	var sub := Label.new()
	sub.text = ("%s · %s %s" % [String(info.get("short", "Neutro")), ticon, _type_pt(ctype)]).to_upper() # 5.79 tipo em portugues no tile da pilha
	sub.add_theme_font_size_override("font_size", UITokens.FONT_META)
	sub.add_theme_color_override("font_color", ThemeUI.heraldic(accent).lightened(0.20))
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(sub)

	return tile


func _refresh_ui() -> void:
	hud_dirty.emit()
	top_hp_bar.max_value = GameState.squad_max_hp
	_tween_bar530(top_hp_bar, float(visible_hp()))
	top_hp_lbl.text = "%d / %d" % [visible_hp(), GameState.squad_max_hp]
	shield_lbl.text = str(visible_shield())

	var avg_stress := 0
	for cid in GameState.selected_squad:
		avg_stress += int(GameState.stress.get(String(cid), 0))
	top_stress_bar.value = float(avg_stress) / float(maxi(1, GameState.selected_squad.size()))

	if turn_lbl != null:
		turn_lbl.text = "TURNO %d" % turn
	for pi in range(chain_pips.size()):
		var pip_lbl: Label = chain_pips[pi]
		if is_instance_valid(pip_lbl):
			pip_lbl.add_theme_color_override("font_color",
				UITokens.TEXT if pi < combo else UITokens.TEXT_3)
	var syn_tags: Array = []
	if bool(syn_info.get("harmony", false)):
		syn_tags.append("Harmonia")
	if bool(syn_info.get("tension", false)):
		syn_tags.append("Tensão (+2⚔)")
	if String(syn_info.get("date_char", "")) != "":
		syn_tags.append("♥ Encontro")
	var syn_txt := "  •  ".join(syn_tags) if not syn_tags.is_empty() else "SINERGIA NEUTRA"
	# Primeiro combate: o cabecalho troca as etiquetas curtas pelos valores que
	# vieram da Cidade-Farol, sem cobrir retratos nem inimigos.
	var trio_txt := _trio_effect_text(true) if GameState.run_kills == 0 else ""
	if trio_txt != "":
		syn_txt = trio_txt
	syn_lbl.text = syn_txt
	# Sem sinergia ativa a linha virava ruido no cabecalho do turno.
	syn_lbl.visible = not syn_tags.is_empty() or trio_txt != ""

	# Atualizar EP e Ego Skills na margem esquerda
	ep_val_lbl.text = "%d EP" % ego_points
	var seg_children := ep_pips_box.get_children()
	for si in range(seg_children.size()):
		var cr: ColorRect = seg_children[si]
		# Preenchimento da esquerda para a direita: o pips leem como barra.
		cr.color = Gothic.GLOW if si < ego_points else Color("#655674")

	for ch in ego_btns_box.get_children():
		ch.queue_free()
	for slot_i in range(GameState.selected_squad.size()):
		var k := String(GameState.selected_squad[slot_i])
		var hotkey_str: String = String(EGO_HOTKEYS[slot_i]) if slot_i < EGO_HOTKEYS.size() else ""
		var ch_info := TownDB.get_character(k)
		var ego: Dictionary = ch_info.get("ego_skill", {})
		var hero_accent: Color = ch_info.get("accent", UITokens.ARCANE)
		var e_cost := _effective_ego_cost(k)
		var in_bd := GameState.is_in_breakdown(k)
		var ready_ego := (not battle_over) and (not in_bd) and (ego_points >= e_cost)

		# Um botão de Suprema por personagem, sob os pés do respectivo ator.
		var ebtn := Button.new()
		ebtn.custom_minimum_size = Vector2(150,51)
		Gothic.clear_button(ebtn)
		ebtn.disabled = not ready_ego
		ebtn.focus_mode = Control.FOCUS_ALL
		ebtn.accessibility_name = "%s · %s" % [ch_info["short"],ego["name"]]
		ebtn.tooltip_text = "[%s] %s  ·  %d EP\n%s\nEstresse %d/100  ·  Postura %d/4" % [
			hotkey_str,ego["name"],e_cost,ego["desc"],int(GameState.stress.get(k,0)),int(stance_pips.get(k,0))]
		ebtn.draw.connect(Gothic.hero.bind(ebtn,hotkey_str,hero_accent,e_cost,
			int(stance_pips.get(k,0)),int(GameState.stress.get(k,0)),int(breakdown_echoes_needed.get(k,2)) if in_bd else -1))
		ebtn.pressed.connect(func():
			if _consume_drag_click() or _is_suprema_blocking_input():
				return
			use_ego_skill(k)
		)
		ego_btns_box.add_child(ebtn)
		# Mantém a âncora de leitura no nome visível, inclusive durante o foco.
		if _campaign_stage != null:
			var tag: Label = hero_boxes[slot_i]["name_lbl"]
			tag.reparent(ebtn, false)
			tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
			tag.label_settings = null
			tag.clip_text = true
			tag.set_anchors_and_offsets_preset(PRESET_TOP_LEFT)
			tag.position = Vector2(40, 3)
			tag.size = Vector2(70, 26)
			tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			tag.add_theme_font_override("font", Gothic.TITLE)
			tag.add_theme_font_size_override("font_size", 14)
			tag.add_theme_constant_override("outline_size", 2)

	ap_center_lbl.text = str(energy)
	hand_count_lbl.text = "MÃO %d / %d" % [hand.size(), MAX_HAND_LIMIT]
	var deck_total := float(maxi(1, draw_pile.size() + hand.size() + discard_pile.size()))
	if draw_gauge != null:
		draw_gauge.set_data(draw_pile.size(), float(draw_pile.size()) / deck_total)
	if discard_gauge != null:
		discard_gauge.set_data(discard_pile.size(), float(discard_pile.size()) / deck_total)
	if pile_overlay != null and pile_overlay.visible:
		_refresh_pile_modal()

	# Atualizar os 3 herois e seus Pips de Postura
	for hb in hero_boxes:
		var cid: String = hb["cid"]
		var ch_info := TownDB.get_character(cid)
		var st := int(GameState.stress.get(cid, 0))
		var bd := GameState.is_in_breakdown(cid)
		var pips := int(stance_pips.get(cid, 0))
		var icon := String(ch_info.get("stance_icon", "◆"))
		var pip_str := ""
		for pi in range(4):
			pip_str += (icon + " ") if pi < pips else "◇ "
		(hb["name_lbl"] as Label).text = ch_info["short"]
		(hb["name_lbl"] as Label).add_theme_color_override(
			"font_color", UITokens.HP_ENEMY if bd else UITokens.TEXT)
		(hb["pips_lbl"] as Label).text = pip_str.strip_edges()
		_tween_bar530(hb["bar"] as ProgressBar, float(st))
		if bd:
			var rem_e := int(breakdown_echoes_needed.get(cid, 2))
			(hb["lbl"] as Label).text = "COLAPSO (%d Ecos)" % rem_e
			(hb["lbl"] as Label).add_theme_color_override("font_color", UITokens.HP_ENEMY)
		else:
			(hb["lbl"] as Label).text = "Estresse %d/100" % st
			(hb["lbl"] as Label).add_theme_color_override("font_color", UITokens.TEXT_2)
		if bd or st >= 80:
			(hb["lbl"] as Label).add_theme_color_override("font_color", UITokens.HP_ENEMY.lightened(0.52))

	_refresh_enemy_hud()
	_rebuild_fanned_hand_nodes()
	_sync_campaign_stage_combat_state()


func _refresh_eclipse_marks() -> void:
	var marked_state: Dictionary = {}
	for i in range(enemies.size()):
		var e: Dictionary = _visible_enemy(i)
		if int(e.get("hp", 0)) <= 0:
			continue
		var idata: Dictionary = e.get("intent", {})
		if String(idata.get("kind", "")) != "eclipse":
			continue
		var victim := String(idata.get("target", ""))
		if victim == "":
			continue
		var broken_e := bool(e.get("broken", false))
		if not marked_state.has(victim) or not broken_e:
			marked_state[victim] = broken_e
	for hb in hero_boxes:
		var cid := String(hb["cid"])
		var bd := GameState.is_in_breakdown(cid)
		var badge: PanelContainer = hb.get("mark_badge", null)
		var mlbl: Label = hb.get("mark_lbl", null)
		var mst: StyleBoxFlat = hb.get("mark_style", null)
		var ist: StyleBoxFlat = hb.get("info_style", null)
		var nlbl: Label = hb.get("name_lbl", null)
		if marked_state.has(cid):
			var mark_broken := bool(marked_state[cid])
			if badge != null:
				badge.visible = true
			if mlbl != null:
				mlbl.text = "☽ MARCA ROMPIDA" if mark_broken else "☽ MARCADO"
				mlbl.add_theme_color_override("font_color", Color("a8e6f5") if mark_broken else Color("ffd88a"))
			if mst != null:
				mst.bg_color = Color(0.05, 0.12, 0.18, 0.92) if mark_broken else Color(0.26, 0.035, 0.085, 0.94)
				mst.border_color = Color(0.55, 0.88, 0.98, 0.85) if mark_broken else Color(0.95, 0.72, 0.34, 0.96)
			if ist != null:
				ist.border_color = Color(0.55, 0.88, 0.98, 0.72) if mark_broken else Color(0.95, 0.42, 0.28, 0.95)
			if nlbl != null and not bd and not mark_broken:
				nlbl.add_theme_color_override("font_color", Color("ffd49a"))
		else:
			if badge != null:
				badge.visible = false
			if ist != null:
				ist.border_color = Color(0.88, 0.26, 0.32, 0.78) if bd else Color(0.74, 0.58, 0.36, 0.42)
			if nlbl != null:
				nlbl.add_theme_color_override("font_color", UITokens.HP_ENEMY if bd else UITokens.TEXT)


func _refresh_enemy_hud() -> void:
	for i in range(mini(enemies.size(), enemy_boxes.size())):
		var e := _visible_enemy(i)
		var eb: Dictionary = enemy_boxes[i]
		var alive := int(e["hp"]) > 0
		var btn: Button = eb["btn"]
		btn.disabled = int(enemies[i]["hp"]) <= 0
		btn.modulate = UITokens.with_alpha(UITokens.TEXT, 1) if alive else UITokens.with_alpha(UITokens.TEXT_3, 0.38)
		var is_tgt := alive and i == selected_target
		var broken := bool(e.get("broken", false))
		_style_enemy_btn(btn, is_tgt, broken)
		var plate_st: StyleBoxFlat = eb.get("plate_style", null)
		if plate_st != null:
			if not alive:
				plate_st.border_color = Color(0.35, 0.32, 0.36, 0.30)
			elif is_tgt:
				plate_st.border_color = Color(0.94, 0.76, 0.44, 0.90)
			elif broken:
				plate_st.border_color = Color(0.55, 0.88, 0.98, 0.75)
			else:
				plate_st.border_color = Color(0.68, 0.52, 0.34, 0.44)
		var countdown := eb["cd_lbl"] as Label
		countdown.text = "❖%d" % int(e["action_cd"])
		countdown.add_theme_color_override("font_color", UITokens.ACCENT_LIGHT if int(e["action_cd"]) == 1 else UITokens.HP_ENEMY.lightened(0.25))
		_tween_bar530(eb["hp_bar"] as ProgressBar, float(int(e["hp"])))
		_tween_bar530(eb["ten_bar"] as ProgressBar, float(int(e["tenacity"])))
		(eb["hp_num"] as Label).text = "0" if not alive else "%d" % int(e["hp"])
		var stat_lbl := eb["hp_stat"] as Label
		stat_lbl.visible = not alive
		stat_lbl.text = "DERROTADO"
		var srow: HBoxContainer = eb["status_row"]
		for sc in srow.get_children():
			sc.queue_free()
		var has_status := false
		if alive:
			if broken:
				_add_status_chip(srow, "vulnerable", "EXPOSTO", UITokens.ACCENT_LIGHT)
				has_status = true
			if int(e["shield"]) > 0:
				_add_status_chip(srow, "shield", str(int(e["shield"])), UITokens.TEXT)
				has_status = true
			if int(e["corrosion"]) > 0:
				_add_status_chip(srow, "corrosion", str(int(e["corrosion"])), UITokens.HP_ENEMY)
				has_status = true
			if int(e["vulnerable"]) > 0:
				_add_status_chip(srow, "vulnerable", str(int(e["vulnerable"])), UITokens.ACCENT_LIGHT)
				has_status = true
		srow.visible = has_status
		var idata: Dictionary = e["intent"]
		var iicon: TextureRect = eb["intent_icon"]
		var iart := String(idata.get("art", "attack"))
		var ipath := "res://assets/status/%s.webp" % iart
		if alive and ResourceLoader.exists(ipath):
			iicon.texture = ThemeUI.load_tex_safe(ipath)
			iicon.visible = true
		else:
			iicon.visible = false
		var intent_text := String(idata.get("label", ""))
		var is_eclipse := alive and String(idata.get("kind", "")) == "eclipse"
		var intent_st: StyleBoxFlat = eb.get("intent_style", null)
		if intent_st != null:
			if is_eclipse and not broken:
				intent_st.bg_color = Color(0.22, 0.032, 0.080, 0.94)
				intent_st.border_color = Color(0.96, 0.52, 0.34, 0.94)
			else:
				intent_st.bg_color = Color(0.042, 0.028, 0.068, 0.90)
				intent_st.border_color = Color(0.78, 0.62, 0.38, 0.56)
		if idata.get("kind") == "eclipse":
			var victim := String(idata["target"])
			intent_text = "8 • Marca rompida" if broken else "8 • %s +%d Estresse\nQuebra evita o Estresse" % [
				TownDB.get_character(victim)["short"], GameState.preview_stress_delta(victim, int(idata["stress"]))]
		(eb["intent"] as Label).add_theme_font_size_override("font_size", UITokens.FONT_BODY)
		(eb["intent"] as Label).text = intent_text if alive else ""
		var details := PackedStringArray()
		if broken: details.append("Exposto")
		if int(e.shield)>0: details.append("Escudo %d" % int(e.shield))
		if int(e.corrosion)>0: details.append("Corrosão %d" % int(e.corrosion))
		if int(e.vulnerable)>0: details.append("Vulnerável %d" % int(e.vulnerable))
		btn.set_meta("d6_enemy",{"name":e.name,"hp":e.hp,"focus":is_tgt,"multiple":enemies.size()>1,
			"ten":e.tenacity,"cap":e.max_tenacity,"ratio":float(e.hp)/maxf(1,float(e.max_hp)),
			"status":"  ·  ".join(details)})
		btn.accessibility_name = "%s, %d PV, Tenacidade %d/%d" % [e.name,e.hp,e.tenacity,e.max_tenacity]
		btn.queue_redraw()
	_refresh_eclipse_marks()
	_sync_campaign_stage_combat_state()


# Chip de status: icone do Muse + valor, usado nos cartoes de inimigo.
func _add_status_chip(parent: Control, icon_id: String, text: String, col: Color = UITokens.TEXT) -> void:
	var chip := HBoxContainer.new()
	chip.add_theme_constant_override("separation", 4)
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var p := "res://assets/status/%s.webp" % icon_id
	if ResourceLoader.exists(p):
		var ic := TextureRect.new()
		ic.custom_minimum_size = Vector2(14, 14)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		ic.texture = ThemeUI.load_tex_safe(p)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.add_child(ic)
	var l := Label.new()
	l.text = text
	ThemeUI.apply_label(l, "meta", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(l)
	parent.add_child(chip)


# Resumo em duas linhas. O foco mantém a descrição integral e a previsão.
func _card_summary(c: Dictionary) -> String:
	if c.get("trauma", false):
		return "Eco\n−4 PV se ficar"
	var plan := _plan_card(c, selected_target)
	var parts: Array[String] = []
	if not plan["targets"].is_empty():
		var target: Dictionary = plan["targets"][0]
		var amount := BREAK_DAMAGE if target["breaks"] else 0
		for hit in target["hits"]:
			amount += int(hit)
		parts.append("%d dano" % amount if not plan["aoe"] else "Ataque geral")
	if plan["shield"] > 0:
		parts.append("%d escudo" % plan["shield"])
	if c.get("energy", 0) > 0:
		parts.append("+%d PA" % c["energy"])
	if c.get("draw", 0) > 0:
		parts.append("Compra %d" % c["draw"])
	if c.get("stress", 0) > 0:
		var source := String(plan["owner"])
		if not GameState.stress.has(source):
			source = String(GameState.selected_squad[0])
		parts.append("+%d estr." % GameState.preview_stress_delta(source, int(c["stress"])))
	if c.get("stress_all", 0) < 0:
		parts.append("Acalma")
	if c.get("corrosion", 0) > 0:
		parts.append("Corrosão")
	if c.get("vulnerable", 0) > 0:
		parts.append("Vulnerável")
	if c.get("next_atk_bonus", 0) > 0:
		parts.append("+%d ataque" % c["next_atk_bonus"])
	return "\n".join(parts.slice(0, 2))


# --- Fase 5.9: molduras, overlays e particulas das cartas ---
func _card59_tex(path: String) -> Texture2D:
	if _card59_tex_cache.has(path):
		return _card59_tex_cache[path] as Texture2D
	var tex := ThemeUI.load_tex_safe(path)
	_card59_tex_cache[path] = tex
	return tex


func _card59_frame_tex(owner: String, is_epi: bool) -> Texture2D:
	var key := "ultimate" if is_epi else (owner if owner in ["rinne", "kaelen", "sera", "vex"] else "neutral")
	return _card59_tex("res://assets/ui/cards59/frame_%s.webp" % key)


func _card59_foil_tex(owner: String) -> Texture2D:
	var key := "foil_gold"
	match owner:
		"rinne": key = "foil_crimson"
		"kaelen": key = "foil_spectral"
		"sera": key = "foil_violet"
		"vex": key = "foil_shadow"
	return _card59_tex("res://assets/ui/cards59/overlay_%s.webp" % key)


func _card59_particle_tex(key: String) -> Texture2D:
	var name := key
	match key:
		"rinne": name = "crimson_ember"
		"kaelen": name = "spectral_shard"
		"sera": name = "violet_mote"
		"vex": name = "shadow_fragment"
		"neutral": name = "magic_dust"
	return _card59_tex("res://assets/fx/cards59/particles/%s.webp" % name)


# Particulas texturizadas reutilizaveis (pool simples com teto; sem emissao em repouso).
func _spawn_card59_particles(pos: Vector2, key: String, count: int, power: float = 1.0) -> void:
	if GameState.reduced_motion:
		return
	var tex := _card59_particle_tex(key)
	if tex == null:
		return
	while dust_particles.size() > 240:
		dust_particles.pop_front()
	for _k in range(count):
		var ang := _portrait_rng.randf() * TAU
		var rad := _portrait_rng.randf_range(6.0, 54.0 * power)
		dust_particles.append({
			"x": pos.x + cos(ang) * rad,
			"y": pos.y + sin(ang) * rad * 0.62,
			"vx": cos(ang) * _portrait_rng.randf_range(14.0, 58.0) * power,
			"vy": _portrait_rng.randf_range(-72.0, -18.0) * power,
			"sz": _portrait_rng.randf_range(2.2, 4.6),
			"life": _portrait_rng.randf_range(0.85, 1.35),
			"cyan": true,
			"col": Color.WHITE,
			"tex": tex,
			"tsz": _portrait_rng.randf_range(13.0, 26.0) * power,
		})


func _card_grade_profile(card_id: String) -> Dictionary:
	if DARK_CARD_IDS.has(card_id):
		return {"exposure": 1.44, "gamma": 0.76, "midtone": 0.17, "shadow": 0.045, "sat": 1.18, "contrast": 1.07}
	if BRIGHT_CARD_IDS.has(card_id):
		return {"exposure": 1.12, "gamma": 0.92, "midtone": 0.06, "shadow": 0.015, "sat": 1.06, "contrast": 1.03}
	return {"exposure": 1.28, "gamma": 0.82, "midtone": 0.13, "shadow": 0.032, "sat": 1.14, "contrast": 1.06}


func _make_card_grade_material(card_id: String, can_play: bool, accent: Color, owner: String = "neutral", card_type: String = "") -> ShaderMaterial:
	var sh := ThemeUI.load_shader_safe("res://assets/fx/card_living_art.gdshader")
	if sh == null:
		sh = ThemeUI.load_shader_safe("res://assets/fx/card_art_grade.gdshader")
	if sh == null:
		return null
	var p := _card_grade_profile(card_id)
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("exposure", float(p["exposure"]))
	m.set_shader_parameter("gamma", float(p["gamma"]))
	m.set_shader_parameter("midtone_lift", float(p["midtone"]))
	m.set_shader_parameter("shadow_lift", float(p["shadow"]))
	m.set_shader_parameter("contrast", float(p["contrast"]))
	m.set_shader_parameter("saturation", float(p["sat"]))
	m.set_shader_parameter("highlight_rolloff", 0.96)
	m.set_shader_parameter("desat", 0.0 if can_play else 0.45)
	m.set_shader_parameter("sheen_pos", -1.5)
	m.set_shader_parameter("sheen_col", Color(accent.r, accent.g, accent.b, 0.30).lerp(Color(1.0, 0.95, 0.84, 0.30), 0.55))
	m.set_shader_parameter("card_tint", Color.WHITE if can_play else Color(0.92, 0.92, 0.95, 0.86))
	# 5.11: perfil vivo da carta (modo/foco/protecao/fluxo por identidade).
	var prof := CardMotionProfiles.profile_for(card_id, owner, card_type)
	m.set_shader_parameter("mode", int(prof["mode"]))
	m.set_shader_parameter("energy_col", prof["energy"])
	m.set_shader_parameter("focus", prof["focus"])
	var pr: Rect2 = prof["protect"]
	m.set_shader_parameter("protect_rect", Vector4(pr.position.x, pr.position.y, pr.size.x, pr.size.y))
	m.set_shader_parameter("flow", prof["flow"])
	m.set_shader_parameter("seed", float(abs(hash(card_id)) % 97) / 97.0)
	m.set_shader_parameter("tilt", Vector2.ZERO)
	m.set_shader_parameter("hover_amt", 0.0)
	m.set_shader_parameter("living_amt", 0.22)
	m.set_shader_parameter("dissolve_amt", 0.0)
	return m


func _make_frame_foil_material(owner: String, card_id: String) -> ShaderMaterial:
	var sh := ThemeUI.load_shader_safe("res://assets/fx/card_foil.gdshader")
	if sh == null:
		return null
	var prof := CardMotionProfiles.profile_for(card_id, owner)
	var m := ShaderMaterial.new()
	m.shader = sh
	m.set_shader_parameter("energy_col", prof["energy"])
	m.set_shader_parameter("seed", float(abs(hash(card_id)) % 97) / 97.0)
	m.set_shader_parameter("tilt", Vector2.ZERO)
	m.set_shader_parameter("hover_amt", 0.0)
	m.set_shader_parameter("energy_amt", 0.25)
	m.set_shader_parameter("dissolve_amt", 0.0)
	return m


func _sync_hand_card_visuals(cbtn: Button, c: Dictionary, i: int) -> void:
	cbtn.set_meta("layout_key", -1)
	var cost := _effective_card_cost(c)
	var is_epi := bool(c.get("epiphany", false))
	var owner := String(c.get("owner", "neutral"))
	var ch_info := TownDB.get_character(owner)
	var accent: Color = ch_info.get("accent", UITokens.STATUS_CORROSION)
	var can_play := (not battle_over) and (energy >= cost)
	cbtn.set_meta("hand_idx", i)
	cbtn.set_meta("can_play", can_play)
	cbtn.set_meta("accent", accent)
	cbtn.set_meta("is_epi", is_epi)
	cbtn.set_meta("card_id", String(c.get("id", "")))
	cbtn.set_meta("owner_id", owner)
	cbtn.set_meta("profile", CardMotionProfiles.profile_for(String(c.get("id", "")), owner, String(c.get("type", ""))))
	var art_bg: TextureRect = cbtn.get_meta("art_bg", null)
	if art_bg != null:
		art_bg.modulate = Color.WHITE if can_play else Color(1, 1, 1, 0.97)
		var gmat: ShaderMaterial = cbtn.get_meta("grade_mat", null)
		if gmat != null:
			gmat.set_shader_parameter("desat", 0.0 if can_play else 0.40)
			gmat.set_shader_parameter("card_tint", Color.WHITE if can_play else Color(0.94, 0.94, 0.98, 0.94))
	var face = cbtn.get_meta("front_box")
	face.sync(c, _plan_card(c, selected_target), BREAK_DAMAGE, String(ch_info.get("short", "Eco")))


func _create_hand_card_node(c: Dictionary, i: int) -> Button:
	var cost := _effective_card_cost(c)
	var is_epi := bool(c.get("epiphany", false))
	var owner := String(c.get("owner", "neutral"))
	var ch_info := TownDB.get_character(owner)
	var accent: Color = ch_info.get("accent", UITokens.STATUS_CORROSION)
	var can_play := (not battle_over) and (energy >= cost)

	var cbtn := Button.new()
	var csize := Vector2(150, 201)
	cbtn.custom_minimum_size = Vector2(76, csize.y)
	cbtn.size = csize
	cbtn.clip_contents = true
	cbtn.pivot_offset = csize * 0.5
	cbtn.set_meta("hand_idx", i)
	cbtn.set_meta("uid", _ensure_card_uid(c))
	cbtn.set_meta("card_id", String(c.get("id", "")))
	cbtn.set_meta("can_play", can_play)
	cbtn.set_meta("accent", accent)
	cbtn.set_meta("is_epi", is_epi)
	cbtn.set_meta("needs_snap", true)
	cbtn.set_meta("deny_t", 0.0)
	cbtn.set_meta("draw_active", false)
	cbtn.set_meta("draw_delay", 0.0)
	cbtn.set_meta("draw_t", 1.0)
	cbtn.set_meta("draw_fade_t", 1.0)
	cbtn.set_meta("settle_t", 0.0)
	cbtn.set_meta("sheen_t", 0.0)
	cbtn.set_meta("owner_id", owner)
	cbtn.set_meta("profile", CardMotionProfiles.profile_for(String(c.get("id", "")), owner, String(c.get("type", ""))))
	cbtn.set_meta("tilt", Vector2.ZERO)
	cbtn.set_meta("hover_amt", 0.0)
	cbtn.set_meta("living_amt", 0.38 if bool(c.get("synergy", false)) else 0.22)
	cbtn.set_meta("particle_t", 0.0)

	var base_style := StyleBoxFlat.new()
	base_style.bg_color = Color("130f17")
	base_style.set_corner_radius_all(6)
	for state in ["normal", "pressed", "hover", "disabled", "hover_pressed", "focus"]:
		cbtn.add_theme_stylebox_override(state, base_style)

	cbtn.mouse_entered.connect(func():
		if not is_instance_valid(cbtn):
			return
		var idx := int(cbtn.get_meta("hand_idx", -1))
		if idx >= 0 and idx < hand.size():
			hovered_card_idx = idx
			_hover_from_mouse = true
			_card_ctrl.hover(idx)
	)
	cbtn.mouse_exited.connect(func():
		if not is_instance_valid(cbtn):
			return
		var idx := int(cbtn.get_meta("hand_idx", -1))
		if hovered_card_idx == idx and _hover_from_mouse:
			if hand_area != null and idx >= 0 and idx < _rest_slot_rects.size():
				var mp := _hand_pointer()
				if (_rest_slot_rects[idx] as Rect2).has_point(mp) or Rect2(Vector2.ZERO, cbtn.size).has_point(cbtn.get_transform().affine_inverse() * mp):
					return
			hovered_card_idx = -1
			_hover_from_mouse = false
	)
	# Sem hover no celular: o toque longo segura a carta e acende o dono;
	# soltar depois disso nao joga a carta.
	cbtn.button_down.connect(func():
		if not is_instance_valid(cbtn) or _inspection_open() or _is_suprema_blocking_input():
			return
		var idx := int(cbtn.get_meta("hand_idx", -1))
		_press_card_idx = idx
		_press_time = 0.0
		_press_previewed = false
		_drag_consumed_click = false
		_card_ctrl.press(idx)
		if idx >= 0 and not _ui_locked():
			_drag_idx = idx
			_drag_active = false
			_drag_start = get_global_mouse_position()
			_drag_pos = _drag_start
			_drag_vel = Vector2.ZERO
			_drag_target_enemy = -1
	)
	cbtn.button_up.connect(func():
		if not is_instance_valid(cbtn):
			return
		var idx := int(cbtn.get_meta("hand_idx", -1))
		if _press_card_idx == idx:
			_press_card_idx = -1
		if _press_previewed and hovered_card_idx == idx:
			hovered_card_idx = -1
			_hover_from_mouse = false
	)
	cbtn.pressed.connect(func():
		if not is_instance_valid(cbtn):
			return
		if _inspection_open() or _is_suprema_blocking_input():
			_press_previewed = false
			return
		var idx := int(cbtn.get_meta("hand_idx", -1))
		if _drag_consumed_click:
			# Liberacao do arraste chegou ao botao e encerrou o gesto;
			# apenas o clique fantasma e suprimido (sem estado residual).
			_drag_consumed_click = false
			return
		_card_ctrl.finish_click()
		if _press_previewed:
			_press_previewed = false
			if hovered_card_idx == idx:
				hovered_card_idx = -1
				_hover_from_mouse = false
			return
		selected_card_idx = idx
		play_card(idx)
	)
	hand_area.add_child(cbtn)

	# Arte da carta com iluminacao calibrada (Etapa 5.7): ilustracao dominante e reconhecivel em repouso.
	var art_bg: TextureRect = null
	var cid_art := String(c.get("id", ""))
	# 5.10: arte 336x504 extraida das folhas-mestre (nitidez no foco);
	# fallback para a arte 168x252 original se a hi-res nao existir.
	var art_path := "res://assets/cards_hi/%s.webp" % cid_art
	if not ResourceLoader.exists(art_path):
		art_path = "res://assets/cards/%s.webp" % cid_art
	if ResourceLoader.exists(art_path):
		art_bg = TextureRect.new()
		art_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		art_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art_bg.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		art_bg.texture = ThemeUI.load_tex_safe(art_path)
		art_bg.modulate = Color.WHITE if can_play else Color(1.0, 1.0, 1.0, 0.86)
		art_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cbtn.add_child(art_bg)
		cbtn.set_meta("art_bg", art_bg)
		var gmat := _make_card_grade_material(cid_art, can_play, accent, owner, String(c.get("type", "")))
		if gmat != null:
			art_bg.material = gmat
			cbtn.set_meta("grade_mat", gmat)

	# 5.10 legibilidade: gradiente localizado atras do titulo com forca
	# adaptativa a luminancia medida da arte (Guarda do Farol = faixa forte).
	var top_shade := TextureRect.new()
	top_shade.set_anchors_and_offsets_preset(PRESET_TOP_WIDE)
	top_shade.offset_bottom = 62
	top_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	top_shade.stretch_mode = TextureRect.STRETCH_SCALE
	var shade_a := CardMotionProfiles.title_shade_alpha(cid_art)
	top_shade.texture = ThemeUI.vertical_fade(UITokens.with_alpha(UITokens.PLANE_VOID, shade_a), UITokens.with_alpha(UITokens.PLANE_VOID, 0.0))
	cbtn.set_meta("top_shade", top_shade)
	top_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cbtn.add_child(top_shade)

	var bottom_shade := TextureRect.new()
	bottom_shade.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)
	bottom_shade.offset_top = -42
	bottom_shade.offset_bottom = 0
	bottom_shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bottom_shade.stretch_mode = TextureRect.STRETCH_SCALE
	bottom_shade.texture = ThemeUI.vertical_fade(
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.0),
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.28))
	bottom_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cbtn.add_child(bottom_shade)

	# Moldura ornamentada 5.9 por protagonista (interior transparente; texto acima).
	var frame59 := TextureRect.new()
	frame59.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	frame59.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame59.stretch_mode = TextureRect.STRETCH_SCALE
	frame59.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	frame59.texture = _card59_frame_tex(owner, is_epi)
	var frame_alpha := 0.86 if owner in ["kaelen", "vex"] else 0.95
	frame59.modulate = Color(1, 1, 1, frame_alpha if can_play else frame_alpha * 0.58)
	frame59.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var frame_mat := _make_frame_foil_material(owner, cid_art)
	if frame_mat != null:
		frame59.material = frame_mat
		cbtn.set_meta("frame_mat", frame_mat)
	cbtn.add_child(frame59)
	cbtn.set_meta("frame59", frame59)
	# Overlays aditivos 5.9: foil do dono, brilho de borda, selecao e reflexo.
	for ov_name in ["foil59", "edge59", "sel59", "refl59"]:
		var ov := TextureRect.new()
		ov.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		ov.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ov.stretch_mode = TextureRect.STRETCH_SCALE
		ov.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		var omat := CanvasItemMaterial.new()
		omat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		ov.material = omat
		ov.modulate = Color(1, 1, 1, 0.0)
		ov.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ov.visible = false
		cbtn.add_child(ov)
		cbtn.set_meta(ov_name, ov)
	(cbtn.get_meta("foil59") as TextureRect).texture = _card59_foil_tex(owner)
	(cbtn.get_meta("edge59") as TextureRect).texture = _card59_tex("res://assets/ui/cards59/overlay_edge_glow.webp")
	(cbtn.get_meta("sel59") as TextureRect).texture = _card59_tex("res://assets/ui/cards59/overlay_selection_glow.webp")
	(cbtn.get_meta("refl59") as TextureRect).texture = _card59_tex("res://assets/ui/cards59/overlay_magic_reflection.webp")

	var cvb := preload("res://scripts/d1/CampaignCardFace.gd").new()
	cvb.mount(cbtn, cid_art, deny_cost_tex, GameState.reduced_motion)
	_sync_hand_card_visuals(cbtn, c, i)

	# Filigranas 5.4: borda gótica NinePatch escalada 0.22x atras do texto (cvb) para nao cobrir custo/titulo.
	if focus_border_tex != null:
		var focus_frame := NinePatchRect.new()
		focus_frame.position = Vector2.ZERO
		focus_frame.scale = Vector2(0.22, 0.22)
		focus_frame.size = csize / 0.22
		focus_frame.texture = focus_border_tex
		focus_frame.patch_margin_left = 150
		focus_frame.patch_margin_right = 150
		focus_frame.patch_margin_top = 185
		focus_frame.patch_margin_bottom = 185
		focus_frame.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_STRETCH
		focus_frame.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_STRETCH
		focus_frame.modulate = UITokens.with_alpha(UITokens.ACCENT_LIGHT if is_epi else accent.lightened(0.28), 0.92)
		focus_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_frame.visible = false
		cbtn.add_child(focus_frame)
		cbtn.move_child(focus_frame, cvb.get_index())
		cbtn.set_meta("focus_frame", focus_frame)

	if foil_mask_tex != null:
		var foil_shine := TextureRect.new()
		foil_shine.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		foil_shine.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		foil_shine.stretch_mode = TextureRect.STRETCH_SCALE
		foil_shine.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		foil_shine.texture = foil_mask_tex
		var fmat := CanvasItemMaterial.new()
		fmat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		foil_shine.material = fmat
		foil_shine.modulate = Color(1.0, 0.90, 0.65, 0.0)
		foil_shine.mouse_filter = Control.MOUSE_FILTER_IGNORE
		foil_shine.visible = false
		cbtn.add_child(foil_shine)
		cbtn.move_child(foil_shine, cvb.get_index())
		cbtn.set_meta("foil_shine", foil_shine)

	# Verso oficial da carta usado durante a primeira metade do giro de compra.
	var back_face := TextureRect.new()
	back_face.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	back_face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back_face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	back_face.texture = card_back_tex
	back_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back_face.visible = false
	cbtn.add_child(back_face)
	cbtn.set_meta("back_face", back_face)

	return cbtn


# 5.10 materialidade: sombra projetada + espessura fisica atras de cada carta,
# reagindo a elevacao/inclinacao. Nos reutilizados por UID, sem SubViewport.
func _ensure_card_shadow(uid: int) -> Dictionary:
	if _card_shadow_by_uid.has(uid) and is_instance_valid(_card_shadow_by_uid[uid].get("shadow")):
		return _card_shadow_by_uid[uid]
	var shadow := Panel.new()
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.z_index = -3
	var sst := StyleBoxFlat.new()
	sst.bg_color = Color(0.02, 0.01, 0.04, 0.52)
	sst.set_corner_radius_all(10)
	sst.shadow_size = 16
	sst.shadow_color = Color(0, 0, 0, 0.55)
	sst.shadow_offset = Vector2(0, 7)
	shadow.add_theme_stylebox_override("panel", sst)
	hand_area.add_child(shadow)
	var edge := Panel.new()
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	edge.z_index = -2
	var est := StyleBoxFlat.new()
	est.bg_color = Color(0.10, 0.07, 0.13, 0.95)
	est.set_corner_radius_all(9)
	est.border_color = Color(0.45, 0.36, 0.22, 0.55)
	est.set_border_width_all(1)
	edge.add_theme_stylebox_override("panel", est)
	hand_area.add_child(edge)
	var entry := {"shadow": shadow, "edge": edge, "shadow_style": sst}
	_card_shadow_by_uid[uid] = entry
	return entry


func _rebuild_fanned_hand_nodes() -> void:
	if _sera_stage != null and not GameState.reduced_motion:
		_sera_stage.prioritize(hand)
	# Reutiliza nos por UID unico: cartas remanescentes deslizam sem piscar,
	# e apenas cartas recem-compradas recebem animacao de compra.
	_press_card_idx = -1
	_press_previewed = false

	var active_uids: Dictionary = {}
	for i in range(hand.size()):
		active_uids[_ensure_card_uid(hand[i])] = true

	var stale_uids: Array = []
	for uid in _card_node_by_uid.keys():
		if not active_uids.has(uid):
			stale_uids.append(uid)
	for uid in stale_uids:
		var old_node = _card_node_by_uid[uid]
		if is_instance_valid(old_node):
			old_node.queue_free()
		_card_node_by_uid.erase(uid)
	for uid in _card_shadow_by_uid.keys():
		if not active_uids.has(uid):
			var sh_entry: Dictionary = _card_shadow_by_uid[uid]
			for k in ["shadow", "edge"]:
				if is_instance_valid(sh_entry.get(k)):
					(sh_entry[k] as Node).queue_free()
			_card_shadow_by_uid.erase(uid)

	card_nodes.clear()
	var draw_origin := _pile_center_in_hand_area(draw_gauge)
	for i in range(hand.size()):
		var c: Dictionary = hand[i]
		var uid := _ensure_card_uid(c)
		var cbtn: Button = null
		if _card_node_by_uid.has(uid) and is_instance_valid(_card_node_by_uid[uid]):
			cbtn = _card_node_by_uid[uid] as Button
			_sync_hand_card_visuals(cbtn, c, i)
		else:
			cbtn = _create_hand_card_node(c, i)
			_card_node_by_uid[uid] = cbtn
			if _newly_drawn_uids.has(uid):
				var delay := float(_newly_drawn_uids[uid])
				_newly_drawn_uids.erase(uid)
				cbtn.set_meta("needs_snap", false)
				if GameState.reduced_motion:
					cbtn.set_meta("draw_active", false)
					cbtn.set_meta("draw_fade_t", 0.0)
					cbtn.set_meta("needs_snap", true)
					cbtn.modulate.a = 0.0
				else:
					cbtn.set_meta("draw_active", true)
					cbtn.set_meta("draw_delay", delay)
					cbtn.set_meta("draw_t", 0.0)
					cbtn.set_meta("draw_from", draw_origin)
					cbtn.position = draw_origin - cbtn.size * 0.5
					cbtn.scale = Vector2(0.45, 0.45)
					cbtn.rotation_degrees = -14.0
					cbtn.modulate.a = 0.0 if delay > 0.0 else 1.0
					var bf: TextureRect = cbtn.get_meta("back_face", null)
					if bf != null and card_back_tex != null:
						bf.visible = true
		_ensure_card_shadow(uid)
		card_nodes.append(cbtn)

	if hovered_card_idx >= card_nodes.size():
		hovered_card_idx = -1
		_hover_from_mouse = false

	# Atualiza retangulos de repouso e posiciona cartas sem animacao de entrada.
	_update_fanned_cards(0.001)
	if reward_modal != null and reward_modal.visible:
		reward_modal.move_to_front()


# Filhos de um Control com material proprio precisam herdar o material do pai,
# senao o shader de dessaturacao so atinge a moldura e a arte escapa.
func _share_material(node: Node) -> void:
	for child in node.get_children():
		if child is CanvasItem:
			(child as CanvasItem).use_parent_material = true
		_share_material(child)


func _hand_pointer() -> Vector2:
	return _qa510_cursor if _qa510_cursor.x > -9000.0 else hand_area.get_local_mouse_position()


func _update_fanned_cards(dt: float) -> void:
	if hand_area == null or card_nodes.is_empty():
		_rest_slot_rects.clear()
		return
	var area_w := maxf(420.0, hand_area.size.x)
	var area_h := maxf(185.0, hand_area.size.y)
	var n := card_nodes.size()
	var red_motion := GameState.reduced_motion
	var snap := dt >= 0.99
	var card_w := 150.0
	var card_h := 201.0
	var rail := 8.0
	var usable_w := maxf(280.0, area_w - rail * 2.0)
	# Largura em foco responsiva: mantem descricao+previa legiveis e arte dominante.
	var focus_w := 150.0
	# 5.10: escala de hover por perfil do dono (1,30-1,36x), contida na tela.
	var focus_scale := 1.08 if red_motion else 1.23
	if hovered_card_idx >= 0 and hovered_card_idx < card_nodes.size() and is_instance_valid(card_nodes[hovered_card_idx]):
		var hov_prof: Dictionary = (card_nodes[hovered_card_idx] as Button).get_meta("profile", {})
		if not hov_prof.is_empty() and not red_motion:
			focus_scale = minf(1.22, CardMotionProfiles.hover_scale(float(hov_prof.get("hover_scale", 1.30)), area_h + 16.0, card_h))
	card_w = minf(card_w, floorf((usable_w + 5.0) / n) - 5.0)
	var step_x := minf(170.0, (usable_w - card_w) / float(maxi(1, n - 1))) if n > 1 else 0.0
	var total_w := card_w + step_x * float(n - 1)
	var start_x := rail + (usable_w - total_w) * 0.5
	var mid := float(n - 1) * 0.5
	var tuck_y := 0.0 if red_motion else ui_tuck_amount * 34.0
	# Em telas 20:9 a area da mao e mais baixa que a carta; encolhe em torno do centro.
	var fit := clampf((area_h - 20.0) / card_h, 0.62, 1.0)
	var visual_pad := card_h * (0.5 + 0.5 * fit)
	var allow_tilt := false

	# Calcula posicao exata da carta em foco para repartir o espaco livre das vizinhas
	# sem cobrir o chip de custo da carta adjacente.
	var has_hov := hovered_card_idx >= 0 and hovered_card_idx < n
	var hov_target_x := 0.0
	# Distribuição simétrica. Reserva a largura inteira da prévia antes de dividir
	# o restante entre vizinhas, inclusive com o foco nas extremidades.
	var neighbor_w := card_w
	var packed_left := rail
	if has_hov:
		var focus_px := focus_w * focus_scale * fit
		neighbor_w = minf(card_w, floorf((usable_w - focus_px - 6.0 * n) / maxi(1, n - 1) / fit))
		var packed_width := focus_px + (neighbor_w * fit + 6.0) * (n - 1)
		packed_left = (area_w - packed_width) * 0.5
		hov_target_x = packed_left + hovered_card_idx * (neighbor_w * fit + 6.0) + (focus_px - focus_w) * 0.5

	_rest_slot_rects.resize(n)
	var k_hover := 1.0 if snap else (1.0 - exp(-dt / maxf(0.025, CARD_HOVER_DUR * 0.34)))
	var k_reflow := 1.0 if snap else (1.0 - exp(-dt / maxf(0.025, CARD_REFLOW_DUR * 0.38)))

	for i in range(n):
		var raw_btn = card_nodes[i]
		if not is_instance_valid(raw_btn):
			continue
		var btn: Button = raw_btn
		var norm := (float(i) - mid) / maxf(1.0, mid) if n > 1 else 0.0
		var is_hov := (i == hovered_card_idx)
		var focus_extra := (focus_w - card_w) if is_hov else 0.0
		var rest_x := start_x + float(i) * step_x + card_w * (1.0 - fit) * 0.5
		var arc_y := 0.0
		var rest_y := (area_h - card_h) * 0.5 - 4.0 + arc_y + tuck_y
		rest_y = clampf(rest_y, 4.0 - card_h * (1.0 - fit) * 0.5, area_h - 10.0 - visual_pad)
		_rest_slot_rects[i] = Rect2(Vector2(rest_x, rest_y - 12.0), Vector2(card_w, card_h + 16.0))

		var target_x := rest_x
		if is_hov:
			target_x = hov_target_x
		elif has_hov:
			target_x = packed_left + i * (neighbor_w * fit + 6.0) - neighbor_w * (1.0 - fit) * 0.5
			if i > hovered_card_idx:
				target_x += (focus_w * focus_scale - neighbor_w) * fit

		# Recusa por PA insuficiente: tremor curto sem disparar ataque.
		var deny_t := maxf(0.0, float(btn.get_meta("deny_t", 0.0)) - dt)
		btn.set_meta("deny_t", deny_t)
		var deny_off_x := 0.0
		if deny_t > 0.0 and not red_motion:
			deny_off_x = sin(deny_t * 52.0) * 6.5 * (deny_t / CARD_DENY_DUR)
		var cost_style: StyleBoxFlat = btn.get_meta("cost_style", null)
		if cost_style != null and (deny_t > 0.0 or bool(btn.get_meta("cost_deny_on", false))):
			btn.set_meta("cost_deny_on", deny_t > 0.0)
			if deny_t > 0.0:
				var p := deny_t / CARD_DENY_DUR
				cost_style.border_color = UITokens.HP_ENEMY.lerp(UITokens.TEXT, 0.25 * p)
				cost_style.bg_color = UITokens.HP_ENEMY.darkened(0.55)
			else:
				cost_style.border_color = UITokens.with_alpha(UITokens.TEXT_3, 0.55)
				cost_style.bg_color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.72)
		var deny_ring: TextureRect = (btn.get_meta("deny_ring") as TextureRect) if btn.has_meta("deny_ring") else null
		if deny_ring != null:
			deny_ring.visible = deny_t > 0.0
			if deny_ring.visible:
				deny_ring.modulate.a = clampf((deny_t / CARD_DENY_DUR) * 1.35, 0.25, 1.0)

		var compact := neighbor_w < 123.0 and not is_hov
		(btn.get_meta("title") as Label).visible = not compact
		(btn.get_meta("compact_title") as Label).visible = compact
		var is_pressed := (_press_card_idx == i) and not red_motion
		var settle_t := maxf(0.0, float(btn.get_meta("settle_t", 0.0)) - dt)
		btn.set_meta("settle_t", settle_t)
		var settle_y := 0.0 if (red_motion or settle_t <= 0.0) else sin((settle_t / 0.14) * PI) * 5.5 * (settle_t / 0.14)
		var prof_i: Dictionary = btn.get_meta("profile", {})
		var lift_y := ((12.0 if red_motion else float(prof_i.get("lift", 42.0))) if is_hov else 0.0)
		var press_y := 3.5 if is_pressed else 0.0
		# Mantém os três atalhos de Suprema legíveis ao levantar uma carta.
		var target_y := rest_y - minf(lift_y, 15.0) + press_y + settle_y
		if is_hov:
			# Base da carta ampliada sempre dentro da tela (sobe acima da bandeja).
			target_y = minf(target_y, area_h - 6.0 - card_h * (1.0 + focus_scale * fit) * 0.5)
		else:
			target_y = maxf(target_y, 4.0 - card_h * (1.0 - fit) * 0.5)
		var target_rot := 0.0 if (has_hov or not allow_tilt) else CardMotionProfiles.fan_rotation_deg(norm, n)
		var press_mul := 0.96 if is_pressed else 1.0
		var target_sc := (Vector2(focus_scale, focus_scale) if is_hov else Vector2.ONE) * (fit * press_mul)
		var target_sz := Vector2(card_w + focus_extra if is_hov else neighbor_w, card_h)
		var target_pos := Vector2(target_x + deny_off_x, target_y)
		if _drag_active and i == _drag_idx:
			# 5.12: cursor logico livre; centro visual limitado a area segura.
			var drag_scale := Vector2(fit, fit) * 1.22
			var vp_sz := get_viewport_rect().size
			var clamped_center := CardInteractionController.clamp_drag_center(
				_drag_pos, target_sz, drag_scale,
				clampf(_drag_vel.x * 0.012, -11.0, 11.0), vp_sz, 8.0)
			var drag_local := hand_area.get_global_transform().affine_inverse() * clamped_center
			target_pos = drag_local - target_sz * 0.5
			target_rot = CardMotionProfiles.drag_rotation_deg(_drag_vel.x)
			target_sc = Vector2.ONE * fit * 1.22

		var back_face: TextureRect = btn.get_meta("back_face", null)
		var front_box: Control = btn.get_meta("front_box", null)
		var art_bg: TextureRect = btn.get_meta("art_bg", null)
		var draw_active := bool(btn.get_meta("draw_active", false))

		if draw_active and not snap:
			var d_delay := float(btn.get_meta("draw_delay", 0.0))
			var draw_from: Vector2 = btn.get_meta("draw_from", _pile_center_in_hand_area(draw_gauge))
			if d_delay > 0.0:
				d_delay = maxf(0.0, d_delay - dt)
				btn.set_meta("draw_delay", d_delay)
				btn.position = draw_from - target_sz * 0.5
				btn.size = target_sz
				btn.pivot_offset = btn.size * 0.5
				btn.scale = Vector2(0.45, 0.45) * fit
				btn.modulate.a = 0.0
				btn.z_index = 18 + i
			else:
				var draw_dur_i := float(prof_i.get("draw_dur", CARD_DRAW_DUR))
				var d_t := minf(1.0, float(btn.get_meta("draw_t", 0.0)) + dt / draw_dur_i)
				btn.set_meta("draw_t", d_t)
				# Overshoot controlado: passa um pouco do encaixe e assenta.
				var u := CardMotionProfiles.ease_out_back(d_t, 0.85)
				var to_c := target_pos + target_sz * 0.5
				var ctrl := (draw_from + to_c) * 0.5 + Vector2(0.0, -74.0 * fit)
				var cpos := _curve(draw_from, ctrl, to_c, u)
				btn.size = target_sz
				btn.pivot_offset = btn.size * 0.5
				btn.position = cpos - btn.size * 0.5
				var flip_x := maxf(0.08, absf(cos(d_t * PI)))
				var sc_x := lerpf(0.50 * fit, target_sc.x, u) * flip_x
				var sc_y := lerpf(0.50 * fit, target_sc.y, u)
				btn.scale = Vector2(sc_x, sc_y)
				btn.rotation_degrees = lerpf(-18.0, target_rot, clampf(u, 0.0, 1.0)) + sin(d_t * PI) * 4.0
				btn.modulate.a = clampf(d_t * 6.0, 0.0, 1.0)
				btn.z_index = 22 + i
				var show_back := d_t < 0.48 and card_back_tex != null
				if back_face != null:
					back_face.visible = show_back
				if front_box != null:
					front_box.visible = not show_back
				if art_bg != null:
					art_bg.visible = not show_back
				if d_t >= 1.0:
					btn.set_meta("draw_active", false)
					btn.set_meta("foil_t", 0.85)
					btn.set_meta("sheen_t", 1.0)
					btn.set_meta("settle_t", 0.14)
					btn.scale = target_sc
					btn.rotation_degrees = target_rot
					btn.modulate.a = 1.0
					if back_face != null:
						back_face.visible = false
					if front_box != null:
						front_box.visible = true
					if art_bg != null:
						art_bg.visible = true
		else:
			if draw_active:
				btn.set_meta("draw_active", false)
				btn.set_meta("draw_t", 1.0)
				btn.set_meta("draw_delay", 0.0)
			if back_face != null:
				back_face.visible = false
			if front_box != null:
				front_box.visible = true
			if art_bg != null:
				art_bg.visible = true

			var fade_t := float(btn.get_meta("draw_fade_t", 1.0))
			if fade_t < 1.0:
				fade_t = 1.0 if snap else minf(1.0, fade_t + dt / 0.11)
				btn.set_meta("draw_fade_t", fade_t)
				btn.modulate.a = fade_t
			else:
				btn.modulate.a = 1.0

			var needs_snap := snap or dt > 0.25 or bool(btn.get_meta("needs_snap", false))
			if needs_snap:
				btn.set_meta("needs_snap", false)
				btn.position = target_pos
				btn.size = target_sz
				btn.pivot_offset = btn.size * 0.5
				btn.rotation_degrees = target_rot
				btn.scale = target_sc
				btn.set_meta("phys_vel", Vector2.ZERO)
				btn.set_meta("phys_rvel", 0.0)
			else:
				# 5.12: mola amortecida (peso/inercia/acomodacao), independente
				# de FPS; reduzido usa resposta mais contida.
				var ctx := "drag" if (_drag_active and i == _drag_idx) else ("hover" if has_hov else "return")
				var sp := CardPhysics.params_for(ctx)
				if GameState.reduced_motion:
					sp = {"stiffness": 260.0, "damping": 1.0}
				var vel: Vector2 = btn.get_meta("phys_vel", Vector2.ZERO)
				var stepped := CardPhysics.spring_step(btn.position, vel, target_pos, dt,
					float(sp["stiffness"]), float(sp["damping"]))
				btn.position = stepped["pos"]
				btn.set_meta("phys_vel", stepped["vel"])
				var rate := k_hover if has_hov else k_reflow
				if btn.size != target_sz:
					btn.size = target_sz if btn.size.distance_squared_to(target_sz) < 0.04 else btn.size.lerp(target_sz, rate)
					btn.pivot_offset = btn.size * 0.5
				var rvel := float(btn.get_meta("phys_rvel", 0.0))
				var rstep := CardPhysics.spring_step_f(btn.rotation_degrees, rvel, target_rot, dt,
					float(sp["stiffness"]) * 0.8, float(sp["damping"]))
				btn.rotation_degrees = rstep["value"]
				btn.set_meta("phys_rvel", rstep["vel"])
				btn.scale = btn.scale.lerp(target_sc, rate)
			btn.z_index = 25 if is_hov else i

		# === 5.10/5.11: inclinacao 3D, materialidade e ilustracao viva ===
		var is_drag := _drag_active and i == _drag_idx
		var tilt_now: Vector2 = btn.get_meta("tilt", Vector2.ZERO)
		var tilt_target := Vector2(norm * 0.22, 0.10) if not red_motion else Vector2.ZERO
		if is_drag:
			tilt_target = Vector2(clampf(_drag_vel.x / 900.0, -1.0, 1.0), clampf(_drag_vel.y / 900.0, -0.7, 0.7))
		elif is_hov and not red_motion:
			var mp2 := _hand_pointer()
			var center2 := btn.position + btn.size * 0.5
			var rel := Vector2((mp2.x - center2.x) / maxf(1.0, btn.size.x * 0.5),
				(mp2.y - center2.y) / maxf(1.0, btn.size.y * 0.5))
			var max_deg: Vector2 = prof_i.get("tilt_deg", Vector2(8, 6))
			var deg := CardMotionProfiles.tilt_degrees(rel, max_deg)
			tilt_target = Vector2(deg.x / 10.0, deg.y / 8.0)
		elif draw_active and not red_motion:
			tilt_target = Vector2(0.55, -0.30)
		var tilt_rate := 1.0 if snap else (1.0 - exp(-dt / 0.055)) if (is_hov or is_drag) else (1.0 - exp(-dt / 0.11))
		tilt_now = tilt_now.lerp(tilt_target, clampf(tilt_rate, 0.0, 1.0))
		if red_motion:
			tilt_now = Vector2.ZERO
		btn.set_meta("tilt", tilt_now)
		var hov_amt := lerpf(float(btn.get_meta("hover_amt", 0.0)), 1.0 if (is_hov or is_drag) else 0.0,
			1.0 if snap else clampf(dt * (11.0 if is_hov else 7.0), 0.0, 1.0))
		btn.set_meta("hover_amt", hov_amt)
		var living_target := 0.0 if red_motion else (float(prof_i.get("living", 0.9)) if (is_hov or is_drag) else (0.85 if draw_active else 0.22))
		var living_now := lerpf(float(btn.get_meta("living_amt", 0.22)), living_target,
			1.0 if snap else clampf(dt * 6.0, 0.0, 1.0))
		btn.set_meta("living_amt", living_now)
		var layered514: CardLayeredArt = btn.get_meta("layered_art", null) if btn.has_meta("layered_art") else null
		if layered514 != null and is_instance_valid(layered514):
			# 5.18 niveis: arraste/ativacao 5, hover/selecao 3, mao 2,
			# repouso economico 1 com inspecao aberta ou batalha encerrada.
			var q514 := 5 if is_drag else (3 if (is_hov or i == selected_card_idx) else (1 if (_inspection_open() or battle_over) else 2))
			layered514.set_state(q514, btn.get_meta("tilt", Vector2.ZERO), 0.6 if is_drag else 0.0)
		var gmat_t: ShaderMaterial = btn.get_meta("grade_mat", null)
		if gmat_t != null and (is_hov or is_drag or draw_active or hov_amt > 0.01 or tilt_now.length() > 0.01):
			gmat_t.set_shader_parameter("tilt", tilt_now)
			gmat_t.set_shader_parameter("hover_amt", hov_amt)
			gmat_t.set_shader_parameter("living_amt", living_now)
			gmat_t.set_shader_parameter("quality", 0.0 if red_motion else (2.0 if is_drag else (1.0 if is_hov else 0.0)))
			gmat_t.set_shader_parameter("activation_amt", 0.55 if is_drag else 0.0)
			gmat_t.set_shader_parameter("inspect_amt", 0.0)
		var fmat_t: ShaderMaterial = btn.get_meta("frame_mat", null) if btn.has_meta("frame_mat") else null
		if fmat_t != null and (is_hov or is_drag or draw_active or hov_amt > 0.01):
			fmat_t.set_shader_parameter("tilt", tilt_now)
			fmat_t.set_shader_parameter("hover_amt", hov_amt)
			fmat_t.set_shader_parameter("energy_amt", 0.25 + hov_amt * 1.05)
		# Sombra/espessura acompanham posicao, rotacao, escala e elevacao.
		var sh_entry: Dictionary = _card_shadow_by_uid.get(int(btn.get_meta("uid", -1)), {})
		if not sh_entry.is_empty() and is_instance_valid(sh_entry.get("shadow")):
			var shadow_p: Panel = sh_entry["shadow"]
			var edge_p: Panel = sh_entry["edge"]
			var lift_amt := hov_amt
			var sh_off := Vector2(tilt_now.x * -7.0, 7.0 + lift_amt * 15.0)
			shadow_p.size = btn.size
			shadow_p.pivot_offset = btn.size * 0.5
			shadow_p.position = btn.position + sh_off
			shadow_p.rotation = btn.rotation
			shadow_p.scale = btn.scale * (1.0 + lift_amt * 0.045)
			shadow_p.modulate.a = btn.modulate.a * (0.88 - lift_amt * 0.30)
			shadow_p.visible = btn.visible
			edge_p.size = btn.size
			edge_p.pivot_offset = btn.size * 0.5
			edge_p.position = btn.position + Vector2(tilt_now.x * -2.6, 2.6 + hov_amt * 1.6)
			edge_p.rotation = btn.rotation
			edge_p.scale = btn.scale
			edge_p.modulate.a = btn.modulate.a
			edge_p.visible = btn.visible
			var sst2: StyleBoxFlat = sh_entry.get("shadow_style")
			if sst2 != null:
				sst2.shadow_size = int(13.0 + lift_amt * 15.0)
				sst2.shadow_offset = Vector2(tilt_now.x * -6.0, 6.0 + lift_amt * 9.0)
		# Particulas internas da ilustracao no hover/arrastar (pool existente).
		if (is_hov or is_drag) and not red_motion and not snap:
			var pt := float(btn.get_meta("particle_t", 0.0)) - dt
			if pt <= 0.0:
				btn.set_meta("particle_t", 0.10)
				var focus_uv: Vector2 = prof_i.get("focus", Vector2(0.5, 0.45))
				var fx_pos := _to_fx(btn) + btn.size * btn.scale * 0.5 + Vector2((focus_uv.x - 0.5) * btn.size.x * btn.scale.x,
					(focus_uv.y - 0.5) * btn.size.y * btn.scale.y)
				_spawn_card59_particles(fx_pos, String(prof_i.get("particle", "neutral")), 1, 0.55)
			else:
				btn.set_meta("particle_t", pt)

		# Reflexo foil + reflexo diagonal no shader ao entrar em foco ou concluir compra.
		var foil_t := maxf(0.0, float(btn.get_meta("foil_t", 0.0)) - dt * 2.2)
		var sheen_t := maxf(0.0, float(btn.get_meta("sheen_t", 0.0)) - dt * 2.4)
		if is_hov and not bool(btn.get_meta("was_hov", false)) and not red_motion:
			foil_t = 0.85
			sheen_t = 1.0
		btn.set_meta("was_hov", is_hov)
		btn.set_meta("foil_t", foil_t)
		btn.set_meta("sheen_t", sheen_t)
		var gmat_u: ShaderMaterial = btn.get_meta("grade_mat", null)
		if gmat_u != null:
			var prof_u := _card_grade_profile(String(btn.get_meta("card_id", "")))
			gmat_u.set_shader_parameter("exposure", float(prof_u["exposure"]) * (1.07 if is_hov else 1.0))
			gmat_u.set_shader_parameter("sheen_pos", -1.5 if (red_motion or sheen_t <= 0.0) else lerpf(-0.15, 1.45, 1.0 - sheen_t))
		var foil_shine: TextureRect = (btn.get_meta("foil_shine") as TextureRect) if btn.has_meta("foil_shine") else null
		if foil_shine != null:
			var f_alpha := 0.0 if red_motion else (0.28 * sin(foil_t * PI) if foil_t > 0.0 else (0.10 if is_hov else 0.0))
			foil_shine.visible = f_alpha > 0.01
			if foil_shine.visible:
				foil_shine.modulate.a = f_alpha
		# Overlays 5.9: foil acompanha o brilho, borda no hover, selecao pulsa
		# na carta escolhida/epifania e reflexo segue o sheen. Sem cobrir texto.
		var foil59_u: TextureRect = (btn.get_meta("foil59") as TextureRect) if btn.has_meta("foil59") else null
		if foil59_u != null:
			var fa59 := 0.0 if red_motion else (0.34 * sin(foil_t * PI) if foil_t > 0.0 else (0.13 if is_hov else 0.0))
			foil59_u.visible = fa59 > 0.01
			if foil59_u.visible:
				foil59_u.modulate.a = fa59
		var edge59_u: TextureRect = (btn.get_meta("edge59") as TextureRect) if btn.has_meta("edge59") else null
		if edge59_u != null:
			var ea59 := 0.0 if red_motion else (0.55 if is_hov else 0.0)
			edge59_u.visible = ea59 > 0.01
			if edge59_u.visible:
				edge59_u.modulate.a = ea59
		var sel59_u: TextureRect = (btn.get_meta("sel59") as TextureRect) if btn.has_meta("sel59") else null
		if sel59_u != null:
			var is_sel59 := i == selected_card_idx or bool(btn.get_meta("is_epi", false))
			var sa59 := (0.30 + 0.14 * sin(anim_time * 4.2)) if (is_sel59 and not red_motion) else (0.30 if is_sel59 else 0.0)
			sel59_u.visible = sa59 > 0.01
			if sel59_u.visible:
				sel59_u.modulate.a = sa59
		var refl59_u: TextureRect = (btn.get_meta("refl59") as TextureRect) if btn.has_meta("refl59") else null
		if refl59_u != null:
			var ra59 := 0.0 if red_motion else (0.30 * sin(sheen_t * PI) if sheen_t > 0.0 else 0.0)
			refl59_u.visible = ra59 > 0.01
			if refl59_u.visible:
				refl59_u.modulate.a = ra59
		var focus_frame: NinePatchRect = (btn.get_meta("focus_frame") as NinePatchRect) if btn.has_meta("focus_frame") else null
		if focus_frame != null:
			var show_focus := is_hov or bool(btn.get_meta("is_epi", false))
			focus_frame.visible = show_focus
			if show_focus:
				focus_frame.size = btn.size / 0.22
				# A coroa animada das cartas do duelo já fornece a luz principal.
				var opacity := 0.24 if btn.has_meta("d6_duel") else 0.92
				focus_frame.modulate.a = opacity if is_hov else 0.42

		# Evita reconstruir textos e recalcular o plano para cada quadro parado.
		var layout_key := int(is_hov) + 2 * int(compact)
		if btn.get_meta("layout_key", -1) == layout_key:
			continue
		btn.set_meta("layout_key", layout_key)

# Plano numerico de uma carta. Unica fonte da previa e da execucao: nao
# sorteia nem altera estado (inimigo, relicario, PA, mao ou flags de bonus).
func _plan_card(c: Dictionary, target_idx: int) -> Dictionary:
	var owner := String(c.get("owner", "neutral"))
	var pot_lvl := GameState.get_potential_level(owner) if owner != "neutral" else 0
	var in_bd := owner != "neutral" and GameState.is_in_breakdown(owner)
	var date_char := String(syn_info.get("date_char", ""))
	var date_val := GameState.date_bonus() if (owner != "neutral" and owner == date_char) else 0
	var base := int(c.get("damage", 0))
	if bool(c.get("shield_to_dmg", false)):
		base += squad_shield
	var plan := {
		"cost": _effective_card_cost(c),
		"owner": owner,
		"base": base,
		"bonus": 0,
		"aoe": bool(c.get("aoe", false)),
		"targets": [],
		"reaction_now": false,
		"reaction_in": -1,
		"shield": 0,
		"stress": int(c.get("stress", 0)),
		"stress_all": int(c.get("stress_all", 0))
	}
	if base > 0:
		var bonus := turn_atk_bonus + date_val + _potential_damage_bonus(owner, pot_lvl)
		bonus += GameState.card_cost_bonus(int(c.get("cost", 0)))
		bonus += GameState.stress_damage_bonus()
		if not first_strike_used:
			bonus += GameState.first_strike_bonus()
		if not turn_strike_used:
			bonus += GameState.turn_strike_bonus()
		if bool(syn_info.get("tension", false)):
			bonus += 2
		if GameState.relics.has("obsidian_fang"):
			bonus += 2
		if in_bd:
			bonus += 4 + int(c.get("breakdown_bonus", 0))
		if owner == "kaelen" and posture_strike_bonus > 0:
			bonus += posture_strike_bonus
		plan["bonus"] = bonus
		var idxs: Array = []
		if bool(plan["aoe"]):
			for ei in range(enemies.size()):
				if int(enemies[ei]["hp"]) > 0:
					idxs.append(ei)
		else:
			var ti := target_idx
			if ti < 0 or ti >= enemies.size() or int(enemies[ti]["hp"]) <= 0:
				ti = _first_alive_enemy()
			if ti >= 0:
				idxs.append(ti)
		var ten_dmg := 2 if int(c.get("cost", 1)) >= 2 else 1
		for ei2 in idxs:
			plan["targets"].append(_plan_card_target(c, ei2, base, bonus, ten_dmg, owner))

	# Reacao depois desta carta: o contador cai 1 por carta jogada; quebrar
	# Tenacidade soma +2 antes dessa queda. Inimigo que caiu nao reage.
	var alive := 0
	var min_cd := 999
	var fires := false
	for ei3 in range(enemies.size()):
		var hp_after := int(enemies[ei3]["hp"])
		var broke := false
		for tp in plan["targets"]:
			if int(tp["index"]) == ei3:
				hp_after = int(tp["hp_after"])
				broke = bool(tp["breaks"])
				break
		if hp_after <= 0:
			continue
		alive += 1
		var cd := int(enemies[ei3]["action_cd"]) + (2 if broke else 0) - 1
		if cd <= 0:
			fires = true
		min_cd = mini(min_cd, cd)
	if alive > 0:
		plan["reaction_now"] = fires
		plan["reaction_in"] = 0 if fires else maxi(1, min_cd)

	var shield_req := int(c.get("shield", 0))
	if shield_req > 0:
		var sh := shield_req + date_val
		if pot_lvl >= 1 and (owner == "rinne" or owner == "sera"):
			sh += (3 if owner == "rinne" else 2)
		if in_bd:
			sh = maxi(1, int(floor(float(sh) * 0.65)))
		plan["shield"] = sh
	return plan


# Simula um alvo na ordem real: Quebra (10 fixos + 2 no contador) antes dos
# golpes, WEAK depois da quebra e execucao lendo o PV ja alterado.
func _plan_card_target(c: Dictionary, ei: int, base: int, bonus: int, ten_dmg: int, owner: String) -> Dictionary:
	var e: Dictionary = enemies[ei]
	var hp := int(e["hp"])
	var sh := int(e.get("shield", 0))
	var ten := int(e.get("tenacity", 0))
	var broken := bool(e.get("broken", false))
	var vulnerable := int(e.get("vulnerable", 0))
	var ten_applied := 0
	var breaks := false
	if not broken and hp > 0:
		ten_applied = mini(ten_dmg, ten)
		ten -= ten_applied
		if ten <= 0:
			breaks = true
			broken = true
			var abs_break := mini(sh, BREAK_DAMAGE)
			sh -= abs_break
			hp = maxi(0, hp - (BREAK_DAMAGE - abs_break))
	var hits: Array = []
	var weak := false
	var exec_b := int(c.get("exec_bonus", 0))
	for _h in range(int(c.get("hits", 1))):
		if hp <= 0:
			break
		var total := base + bonus
		if exec_b > 0:
			var low_hp := hp * 2 <= int(e["max_hp"])
			var high_str := owner != "neutral" and int(GameState.stress.get(owner, 0)) >= 50
			if low_hp or high_str:
				total += exec_b
		weak = vulnerable > 0 or broken
		if weak:
			total = int(floor(float(total) * 1.5))
		var abs_hit := mini(sh, total)
		sh -= abs_hit
		hp = maxi(0, hp - (total - abs_hit))
		hits.append(total)
	var per_hit := -1
	if not hits.is_empty():
		per_hit = int(hits[0])
		for h in hits:
			if int(h) != per_hit:
				per_hit = -1
				break
	return {
		"index": ei,
		"name": String(e["name"]),
		"tenacity": ten_applied,
		"breaks": breaks,
		"hits": hits,
		"per_hit": per_hit,
		"weak": weak,
		"hp_after": hp
	}


# Previa sem RNG: usa o plano acima, o mesmo que o clique aplica. Duas linhas:
# numeros e reacao em cima, alvo embaixo, para o card de 190 px nao virar um
# paragrafo ilegivel.
func _inspect_card_text(c: Dictionary) -> String:
	var plan := _plan_card(c, selected_target)
	var owner := String(plan["owner"])
	var core: Array = ["%d PA" % int(plan["cost"])]
	if owner != "neutral":
		core.append(String(TownDB.get_character(owner).get("short", owner)).to_upper())
	var tail: Array = []
	var targets: Array = plan["targets"]

	if not targets.is_empty():
		var first: Dictionary = targets[0]
		var hits: Array = first["hits"]
		if not hits.is_empty():
			var per_hit := int(first["per_hit"])
			if per_hit >= 0:
				core.append(("%d×%d DANO" % [per_hit, hits.size()]) if hits.size() > 1 else ("%d DANO" % per_hit))
			else:
				var total := 0
				for h in hits:
					total += int(h)
				core.append("%d DANO TOTAL" % total)
		var break_count := 0
		for tp in targets:
			if bool(tp["breaks"]):
				break_count += 1
		if break_count > 0:
			core.append("QUEBRA +%d (+2⏳)" % BREAK_DAMAGE if break_count == 1
				else "QUEBRA +%d ×%d (+2⏳)" % [BREAK_DAMAGE, break_count])
		if bool(plan["aoe"]):
			tail.append("TODOS")
		else:
			tail.append("→ %s" % String(first["name"]))

	if int(plan["shield"]) > 0:
		core.append("+%d ESCUDO" % int(plan["shield"]))

	var stress_owner := owner
	if not GameState.stress.has(stress_owner) and not GameState.selected_squad.is_empty():
		stress_owner = String(GameState.selected_squad[0])
	if int(plan["stress"]) != 0:
		var st_val := GameState.preview_stress_delta(stress_owner, int(plan["stress"]))
		if st_val != 0:
			core.append("%+d ESTRESSE" % st_val)
	if int(plan["stress_all"]) != 0:
		# 5.93.1: delta real por membro (clamp difere entre eles).
		var lo := 999
		var hi := -999
		for cid in GameState.selected_squad:
			var dv := GameState.preview_stress_delta(String(cid), int(plan["stress_all"]))
			lo = mini(lo, dv)
			hi = maxi(hi, dv)
		if lo != 0 or hi != 0:
			core.append(("%+d ESTRESSE (TODOS)" % hi) if lo == hi else ("%+d a %+d ESTRESSE (TODOS)" % [lo, hi]))
	if int(c.get("draw", 0)) > 0:
		core.append("COMPRA %d" % int(c["draw"]))
	if int(c.get("energy", 0)) > 0:
		core.append("+%d PA" % int(c["energy"]))
	if int(c.get("corrosion", 0)) > 0:
		# 5.93.1: previa inclui o +1 do potencial 1 da Vex, como a execucao.
		var corr_val := int(c["corrosion"])
		if owner == "vex" and GameState.get_potential_level("vex") >= 1:
			corr_val += 1
		core.append("+%d CORROSÃO" % corr_val)
	if int(c.get("vulnerable", 0)) > 0:
		core.append("+%d VULNERÁVEL" % int(c["vulnerable"]))
	if int(c.get("next_atk_bonus", 0)) > 0:
		core.append("+%d DANO/TURNO" % int(c["next_atk_bonus"]))

	if bool(plan["reaction_now"]):
		core.append("REAÇÃO AGORA")
	elif int(plan["reaction_in"]) > 0:
		core.append("REAÇÃO %d" % int(plan["reaction_in"]))

	var out := " · ".join(core)
	if not tail.is_empty():
		out += "\n" + " · ".join(tail)
	return out


func _speech_covered() -> bool:
	return GameState.ui_lock or cutin_life > 0.0 or banner_life > 0.0 or _drag_active or _inspection_open() \
			or skill_cast_life > 0.0 or combo_dmg_timer > 0.0 \
			or (modal_shade != null and modal_shade.visible) or (pile_overlay != null and pile_overlay.visible)


func _inspection_open() -> bool:
	return _inspect_view != null and _inspect_view.visible


func _ui_locked() -> bool:
	# 5.14: inspecao tem prioridade modal — bloqueia jogar, encerrar turno,
	# Ego e selecao de alvo enquanto aberta (bug hold.gd da auditoria 5.12).
	if _inspection_open():
		return true
	if battle_over or defeat_pending or GameState.ui_lock:
		return true
	if victory_delay > 0.0 or _epiphany_delay > 0.0 or not _epiphany_pending.is_empty():
		return true
	if reward_modal != null and reward_modal.visible:
		return true
	if epiphany_modal != null and epiphany_modal.visible:
		return true
	if help_modal != null and help_modal.visible:
		return true
	if pile_overlay != null and pile_overlay.visible:
		return true
	return false


# Esc fecha a camada superior quando ela e dispensavel. Recompensa, Epifania
# e resumo sao obrigatorios e ficam.
func _close_top_layer() -> bool:
	if _inspection_open():
		_inspect_view.close_view()
		return true
	if pile_overlay != null and pile_overlay.visible:
		_close_pile_modal()
		return true
	if help_modal != null and help_modal.visible:
		_set_help_visible(false)
		return true
	return false


func _cycle_inspect(step: int) -> void:
	if hand.is_empty():
		return
	if hovered_card_idx < 0:
		hovered_card_idx = 0 if step > 0 else hand.size() - 1
	else:
		hovered_card_idx = (hovered_card_idx + step + hand.size()) % hand.size()


# 5.12: clique fantasma da liberacao do arraste nunca dispara outros botoes.
func _consume_drag_click() -> bool:
	if _drag_consumed_click:
		_drag_consumed_click = false
		return true
	return false


func _enemy_rects512() -> Array:
	var out: Array = []
	for ei in range(enemy_boxes.size()):
		if ei < enemies.size() and int(enemies[ei].get("hp", 0)) > 0:
			var b: Control = enemy_boxes[ei].get("btn", null)
			if b != null and is_instance_valid(b):
				out.append(b.get_global_rect())
	return out


func _hero_rects512() -> Array:
	var out: Array = []
	for hb in hero_boxes:
		var b: Control = hb.get("panel", null) if hb is Dictionary else null
		if b != null and is_instance_valid(b):
			out.append(b.get_global_rect())
	return out


# Zona explicita de soltura (5.12): direcionada=inimigo, area=zona de area,
# defensiva/suporte=esquadrao; HUD/vazio/bordas cancelam.
func _drag_drop_zone(idx: int, global_pos: Vector2) -> int:
	if idx < 0 or idx >= hand.size():
		return CardInteractionController.ZONE_CANCEL
	var er := _enemy_rects512()
	var hr := _hero_rects512()
	var area_zone := CardInteractionController.zone_of(er, 26.0)
	var squad_zone := CardInteractionController.zone_of(hr, 22.0)
	return int(CardInteractionController.classify_drop(hand[idx], global_pos, er, hr, area_zone, squad_zone)["zone"])


func _cancel_card_gesture() -> void:
	# Interrompe a prévia ou o arraste que abriu uma inspeção ou uma Suprema.
	_drag_idx = -1
	_drag_active = false
	_drag_target_enemy = -1
	_drag_zone = CardInteractionController.ZONE_CANCEL
	_press_card_idx = -1
	_press_time = 0.0
	_card_ctrl.reset()
	# A liberacao deste gesto nao pode virar clique; a flag e limpa no fim
	# do frame para nao comer o primeiro clique apos fechar.
	_drag_consumed_click = true
	call_deferred("_clear_drag_consumed_click")


func _clear_drag_consumed_click() -> void:
	_drag_consumed_click = false


func _type_pt(t: String) -> String:
	match t.to_upper():
		"ATTACK": return "ATAQUE"
		"SKILL": return "HABILIDADE"
		"POWER": return "PODER"
		"STATUS": return "ESTADO"
		"CURSE": return "MALDIÇÃO"
	return t.to_upper()


func _open_inspection(idx: int) -> void:
	if _inspect_view == null or idx < 0 or idx >= hand.size() or battle_over or _inspection_open():
		return
	_cancel_card_gesture()
	var c: Dictionary = hand[idx]
	var cid := String(c.get("id", ""))
	var prof := CardMotionProfiles.profile_for(cid, String(c.get("owner", "neutral")), String(c.get("type", "")))
	var node: Control = null
	if idx < card_nodes.size() and is_instance_valid(card_nodes[idx]):
		node = card_nodes[idx]
	var art_tex: Texture2D = null
	var frame_tex: Texture2D = null
	var art_mat: ShaderMaterial = null
	var frame_mat: ShaderMaterial = null
	if node != null:
		var art: TextureRect = node.get_meta("art_bg", null)
		if art != null:
			art_tex = art.texture
		var gm: ShaderMaterial = node.get_meta("grade_mat", null)
		if gm != null:
			art_mat = gm.duplicate()
		var orn: TextureRect = node.get_meta("frame59", null)
		if orn != null:
			frame_tex = orn.texture
		var fm: ShaderMaterial = node.get_meta("frame_mat", null)
		if fm != null:
			frame_mat = fm.duplicate()
	if art_tex == null:
		art_tex = _card_art_tex(cid)
	var owner := String(c.get("owner", "neutral"))
	var owner_name := owner.capitalize() if owner != "neutral" else "Covenant"
	_inspect_idx = idx
	_inspect_view.open_card({
		"card": c, "art_tex": art_tex, "frame_tex": frame_tex,
		"art_mat": art_mat, "frame_mat": frame_mat,
		"accent": prof.get("color", UITokens.ACCENT_LIGHT),
		"cost_text": str(int(c.get("cost", 0))),
		"owner_line": owner_name + "  -  " + _type_pt(String(c.get("type", ""))),
		"full_desc": String(c.get("desc", "")),
		"preview_text": _inspect_card_text(c),
		"summary": _card_summary(c),
		"reduced": GameState.reduced_motion, "card_id": cid,
	})
	_battle_sound("ui_click")


func _drag_enemy_at(global_pos: Vector2) -> int:
	for ei in range(enemy_boxes.size()):
		if ei < enemies.size() and int(enemies[ei].get("hp", 0)) > 0:
			var b: Control = enemy_boxes[ei].get("btn", null)
			if b != null and is_instance_valid(b) and b.get_global_rect().grow(14.0).has_point(global_pos):
				return ei
	return -1


func _finish_drag(global_pos: Vector2) -> void:
	var idx := _drag_idx
	_drag_active = false
	_drag_idx = -1
	_drag_consumed_click = true
	_press_card_idx = -1
	_drag_target_enemy = -1
	if idx < 0 or idx >= hand.size() or _ui_locked() or _is_suprema_blocking_input():
		_card_ctrl.finish_drag(false)
		_drag_zone = CardInteractionController.ZONE_CANCEL
		return
	# 5.12: so confirma dentro de zona valida explicita; qualquer outro
	# ponto (HUD, vazio, bordas) cancela sem consumir recursos.
	var zone := _drag_drop_zone(idx, global_pos)
	_drag_zone = zone
	if zone != CardInteractionController.ZONE_CANCEL:
		var enemy_at := _drag_enemy_at(global_pos)
		if enemy_at >= 0:
			selected_target = enemy_at
		selected_card_idx = idx
		_card_ctrl.finish_drag(true)
		_battle_sound("ui_click")
		play_card(idx)
	else:
		_card_ctrl.finish_drag(false)
		_battle_sound("ui_click")
		hovered_card_idx = idx
	_drag_zone = CardInteractionController.ZONE_CANCEL


func _input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _drag_idx >= 0 and not _ui_locked() and not _is_suprema_blocking_input():
		var mm := event as InputEventMouseMotion
		_drag_vel = _drag_vel.lerp(mm.velocity, 0.45)
		_drag_pos = mm.global_position
		if not _drag_active and _drag_pos.distance_to(_drag_start) >= CARD_DRAG_THRESHOLD:
			_drag_active = true
			_press_previewed = false
			hovered_card_idx = _drag_idx
			_card_ctrl.begin_drag()
			AudioManager.play("relic_tap")
		if _drag_active:
			_drag_target_enemy = _drag_enemy_at(_drag_pos)
			_drag_zone = _drag_drop_zone(_drag_idx, _drag_pos)
			get_viewport().set_input_as_handled()
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if _suprema_cancelled_press and mb.button_index == MOUSE_BUTTON_LEFT:
			# Mesmo que a animação já tenha terminado, o botão ainda pode receber
			# o clique de soltura. Um novo toque começa limpo após perda de foco.
			_suprema_cancelled_press = false
			if not mb.pressed:
				_cancel_card_gesture()
				return
		if _inspection_open() and mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			# Liberacao do gesto que abriu a inspecao: neutralizada, nunca joga.
			_drag_idx = -1
			_drag_active = false
			_press_card_idx = -1
			_drag_consumed_click = true
			call_deferred("_clear_drag_consumed_click")
			return
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and _drag_active:
			# 5.12: NAO consumir a liberacao. Ela precisa chegar ao Button
			# (button_up/pressed suprimido por _drag_consumed_click) para o
			# gesto encerrar sem estado pressionado residual.
			_finish_drag(mb.global_position)
			return
		if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed and not _inspection_open() and not _ui_locked() and not _is_suprema_blocking_input():
			if hovered_card_idx >= 0 and hovered_card_idx < hand.size():
				_open_inspection(hovered_card_idx)
				get_viewport().set_input_as_handled()
				return
		if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed:
			_drag_idx = -1
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if event.keycode == KEY_ESCAPE and _close_top_layer():
		get_viewport().set_input_as_handled()
		return
	if _inspection_open():
		return
	if _ui_locked() or _is_suprema_blocking_input():
		return
	var handled := true
	match event.keycode:
		KEY_1: play_card(0)
		KEY_2: play_card(1)
		KEY_3: play_card(2)
		KEY_4: play_card(3)
		KEY_5: play_card(4)
		KEY_6: play_card(5)
		KEY_7: play_card(6)
		KEY_8: play_card(7)
		KEY_Q:
			if GameState.selected_squad.size() > 0:
				use_ego_skill(String(GameState.selected_squad[0]))
		KEY_W:
			if GameState.selected_squad.size() > 1:
				use_ego_skill(String(GameState.selected_squad[1]))
		KEY_E:
			if GameState.selected_squad.size() > 2:
				use_ego_skill(String(GameState.selected_squad[2]))
		KEY_TAB:
			for off in range(1, enemies.size() + 1):
				var cand := (selected_target + off) % enemies.size()
				if int(enemies[cand]["hp"]) > 0:
					selected_target = cand
					_show_banner("Alvo: %s" % enemies[cand]["name"], 1.0)
					_refresh_ui()
					break
		KEY_I:
			if hovered_card_idx >= 0 and hovered_card_idx < hand.size():
				_open_inspection(hovered_card_idx)
		KEY_LEFT:
			_cycle_inspect(-1)
		KEY_RIGHT:
			_cycle_inspect(1)
		KEY_SPACE, KEY_ENTER:
			end_turn()
		KEY_ESCAPE:
			_set_help_visible(true)
		_:
			handled = false
	if handled:
		get_viewport().set_input_as_handled()


func _show_banner(txt: String, secs: float) -> void:
	if banner_lbl == null:
		return
	banner_lbl.text = txt
	banner_lbl.visible = true
	banner_life = secs


# O que o trio trouxe da Cidade-Farol. Aparece no cabecalho do primeiro combate
# da run; o resto das lutas segue com as etiquetas curtas.
func _trio_effect_text(compact: bool = false) -> String:
	var parts: Array = []
	if bool(syn_info.get("harmony", false)):
		parts.append("Harmonia +8 Escudo" if compact else "Harmonia: +8 Escudo no Turno 1")
	var sc_id := String(syn_info.get("synergy_card", ""))
	if sc_id != "":
		parts.append("Sinergia: %s" % String(CardDB.card_def(sc_id).get("name", sc_id)))
	var dchar := String(syn_info.get("date_char", ""))
	if dchar != "":
		var dshort := String(TownDB.get_character(dchar).get("short", dchar))
		parts.append(("Bênção %s +%d" % [dshort, GameState.date_bonus()]) if compact
			else ("Bênção de %s: +%d Dano/Escudo" % [dshort, GameState.date_bonus()]))
	if bool(syn_info.get("tension", false)):
		parts.append("Tensão +2 Dano" if compact else "Tensão: +2 Dano, risco de Estresse")
	if not compact and not (syn_info.get("dark_pact_chars", []) as Array).is_empty():
		parts.append("Pacto Sombrio: cartas sombrias dos rivais custam 0")
	return " · ".join(parts)


func _trigger_skill_banner(cid: String, skill_name: String) -> void:
	var ch := TownDB.get_character(cid)
	skill_cast_owner = cid
	skill_cast_banner = "[%s]  %s" % [String(ch.get("short", "")), skill_name]
	skill_cast_color = ThemeUI.heraldic(ch.get("accent", UITokens.ACCENT))
	skill_cast_life = 1.25


func _pulse_hero_emotion(cid: String, field: String, duration: float) -> void:
	for hb in hero_boxes:
		if cid == "neutral" or String(hb["cid"]) == cid:
			hb[field] = maxf(float(hb.get(field, 0.0)), duration)


func _rinne_mood(pain: float, ready_to_act: bool) -> String:
	return CharacterExpressions.resolve_combat_mood("rinne", pain, ready_to_act)


func _trigger_anime_cutin(cid: String, title_txt: String, sub_txt: String, mood := "determined", dur := 0.72, partner_id := "") -> void:
	_suppress_legacy_cutin = false
	cutin_max_life = dur
	var ch := TownDB.get_character(cid)
	cutin_tex = ThemeUI.portrait_for(ch, "collapse" if GameState.is_in_breakdown(cid) else mood)
	cutin_title = title_txt
	cutin_sub = sub_txt
	cutin_owner_short = String(ch.get("short", "")).to_upper()
	cutin_owner_id = cid
	cutin_accent = ch.get("accent", UITokens.HP_ENEMY)
	cutin_tex2 = null
	cutin_owner_short2 = ""
	if partner_id != "" and partner_id != cid:
		var ch2 := TownDB.get_character(partner_id)
		cutin_tex2 = ThemeUI.portrait_for(ch2, "collapse" if GameState.is_in_breakdown(partner_id) else mood)
		cutin_accent2 = ch2.get("accent", UITokens.HP_ENEMY)
		cutin_owner_short2 = String(ch2.get("short", "")).to_upper()
	cutin_life = cutin_max_life
	_battle_sound("cutin", 0.02)
	if OS.get_cmdline_args().has("--debug-cutin"):
		var st := ThemeUI.load_tex_safe("res://assets/ui/ego_seal.webp")
		print("SEAL exists=", ResourceLoader.exists("res://assets/ui/ego_seal.webp"),
			" tex=", st, " size=", (st.get_size() if st != null else Vector2.ZERO))


# fx_canvas desenha em coordenadas locais do BattleView. global_position inclui o
# deslocamento do RunScene (barra do topo), entao convertemos na origem.
func _to_fx(ctrl: Control) -> Vector2:
	return ctrl.global_position - get_global_rect().position


func _hero_anchor(cid: String) -> Vector2:
	if _campaign_stage != null and _campaign_stage_anchors_ready and _campaign_stage.has_method("get_hero_view_anchor"):
		var sa: Variant = _campaign_stage.call("get_hero_view_anchor", cid)
		if sa is Vector2 and (sa as Vector2).length_squared() > 16.0:
			return sa as Vector2
	for hb in hero_boxes:
		if String(hb["cid"]) == cid:
			var port: Control = hb["port"]
			# 5.47: antes do layout o retrato esta no canto; ancora de campo
			# evita burst de epifania sobre o HUD no turno 1.
			if port.size.x < 8.0 or port.global_position.length() < 8.0:
				return Vector2(340, 300)
			return port.get_global_transform() * (port.size * Vector2(0.5, 0.58)) - global_position
	return Vector2(340, 260)


func _enemy_anchor(ei: int) -> Vector2:
	if _campaign_stage != null and _campaign_stage_anchors_ready and _campaign_stage.has_method("get_enemy_view_anchor"):
		var ea: Variant = _campaign_stage.call("get_enemy_view_anchor", ei)
		if ea is Vector2 and (ea as Vector2).length_squared() > 16.0:
			return ea as Vector2
	if ei >= 0 and ei < enemy_boxes.size():
		var b: Control = enemy_boxes[ei]["btn"]
		return _to_fx(b) + b.size * 0.46
	return Vector2(920, 270)


# 5.30: barras deslizam ate o valor real (dano/cura legiveis sem salto);
# movimento reduzido ou diferenca minima aplica direto.
func _tween_bar530(bar: ProgressBar, target: float) -> void:
	if bar == null:
		return
	if GameState.reduced_motion or absf(bar.value - target) < 0.6:
		bar.value = target
		return
	if bar.has_meta("tw530"):
		var old: Tween = bar.get_meta("tw530")
		if old != null and old.is_valid():
			old.kill()
	var tw := create_tween()
	tw.tween_property(bar, "value", target, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	bar.set_meta("tw530", tw)


# Uma linha por tipo e alvo. Cortes sucessivos somam no mesmo número.
func _caption(key: String, anchor: Vector2, label: String, tint: Color, px: int, amount: int = 0) -> void:
	if is_instance_valid(_caption_canvas):
		_caption_canvas.queue_redraw()
	var value := amount
	for i in range(floaters.size()-1,-1,-1):
		var old: Dictionary = floaters[i]
		if old.get("caption","")==key:
			if amount!=0 and float(old.life)>0.68:
				value += int(old.value)
			floaters.remove_at(i)
			break
	if is_instance_valid(_caption_canvas) and _caption_canvas.z_index==SUPREMA_VALUE_LAYER \
			and (key.begins_with("damage") or key.begins_with("break")):
		# O salto da Vex pode colocar os dois textos no limite superior. Reservar
		# as duas linhas em conjunto e manter o centro do corte livre.
		var upper := key.begins_with("break")
		var center := anchor.y + (71.0 if upper else 9.0)
		var baseline := clampf(center-24.0,183.0,size.y*0.52)
		anchor = Vector2(anchor.x-148.0,baseline-(58.0 if upper else 0.0))
	floaters.append({"caption":key,"value":value,"x":clampf(anchor.x,85.0,size.x-85.0),
		"y":clampf(anchor.y,117.0,size.y*0.52),"vx":0.0,"vy":-42.0 if not GameState.reduced_motion else 0.0,
		"text":label+str(value) if amount!=0 else label,"color":tint,"px":px,
		"life":0.92,"pop":0.0 if GameState.reduced_motion else 1.0})


func _spawn_floater(pos: Vector2, txt: String, col: Color, big_pop: bool = false, art: String = "") -> void:
	# 5.18: faixas anti-sobreposicao — numeros simultaneos no mesmo alvo
	# sobem em colunas deslocadas em vez de empilhar ilegivel.
	var lane := 0
	for f0 in floaters:
		if absf(float(f0["x"]) - pos.x) < 90.0 and absf(float(f0["y"]) - pos.y) < 70.0:
			lane += 1
	var lane_off := Vector2(float(lane % 3 - 1) * 34.0, -float(lane / 3) * 26.0)
	floaters.append({
		"x": pos.x + lane_off.x,
		"y": pos.y + lane_off.y,
		"vx": _portrait_rng.randf_range(-24.0, 24.0),
		"vy": -82.0 if big_pop else -56.0,
		"text": txt,
		"color": col,
		"life": 1.15 if big_pop else 0.95,
		"pop": 1.0 if big_pop else 0.45,
		"big": big_pop,
		"art": art
	})


func _spawn_orbital_rings(center_pos: Vector2) -> void:
	var cols := [UITokens.ACCENT, UITokens.ACCENT, UITokens.HP_ENEMY]
	for i in range(cols.size()):
		ring_fx.append({"pos": center_pos, "r": 24.0 + float(i) * 18.0, "life": 1.0, "col": cols[i]})


# Camada aditiva das folhas de VFX: cada efeito carrega seus proprios quadros.
func _draw_sheet_fx() -> void:
	if OS.get_cmdline_args().has("--debug-vfx") and not sheet_fx.is_empty() and not vfx_dbg_done:
		vfx_dbg_done = true
		var d0: Dictionary = sheet_fx[0]
		print("VFX draw n=", sheet_fx.size(), " canvas=", sheet_canvas.size,
			" frame=", (d0["frames"] as Array).size(), " pos=", d0["pos"], " life=", d0["life"])
	# Rastro aditivo de lancamento (card54_dispatch): usa o proprio relogio do voo, sem criar instancias por quadro.
	if not GameState.reduced_motion and not card_fly.is_empty():
		var disp_frames := _vfx_frames("card54_dispatch")
		if not disp_frames.is_empty():
			for f in card_fly:
				if float(f.get("delay", 0.0)) > 0.0 or String(f.get("phase", "")) != "flight":
					continue
				var ft := clampf(float(f.get("t", 0.0)), 0.0, 1.0)
				if ft <= 0.02 or ft >= 0.99:
					continue
				var u := smoothstep(0.0, 1.0, ft)
				var p_from: Vector2 = f["from"]
				var p_ctrl: Vector2 = f["control"]
				var p_to: Vector2 = f["to"]
				var pos := _curve(p_from, p_ctrl, p_to, u)
				var p_prev := _curve(p_from, p_ctrl, p_to, maxf(0.0, u - 0.035))
				var p_next := _curve(p_from, p_ctrl, p_to, minf(1.0, u + 0.035))
				var tang := p_next - p_prev
				var ang := tang.angle() if tang.length_squared() > 0.01 else 0.0
				var dfidx := clampi(int(ft * float(disp_frames.size())), 0, disp_frames.size() - 1)
				var dalpha := smoothstep(0.04, 0.22, ft) * (1.0 - smoothstep(0.76, 1.0, ft))
				var dsz := 148.0 * lerpf(0.95, 0.72, u)
				var dcol: Color = Color(f.get("col", UITokens.ACCENT)).lerp(Color.WHITE, 0.55)
				sheet_canvas.draw_set_transform(pos, ang, Vector2.ONE)
				sheet_canvas.draw_texture_rect(disp_frames[dfidx], Rect2(-Vector2(dsz, dsz) * 0.5, Vector2(dsz, dsz)),
					false, UITokens.effect_tint(dcol, dalpha * 0.92))
			sheet_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	for s in sheet_fx:
		if float(s.get("delay", 0.0)) > 0.0:
			continue
		var frames: Array = s.get("frames", [])
		if frames.is_empty():
			continue
		var skey := String(s.get("key", ""))
		if _campaign_stage != null and _suppress_legacy_cutin and (skey.begins_with("ego_") or skey == "aegis"):
			continue
		var sa := clampf(float(s["life"]), 0.0, 1.0)
		var fidx := clampi(int((1.0 - sa) * float(frames.size())), 0, frames.size() - 1)
		var stex: Texture2D = frames[fidx]
		var ssz := float(s.get("size", 250.0)) * (0.88 + (1.0 - sa) * 0.30)
		var scol: Color = s["col"]
		var spos: Vector2 = s["pos"]
		var draw_alpha := sa
		if skey == "ego_rinne":
			# Suaviza a saida da cupula no 6o quadro para nao cortar abruptamente.
			draw_alpha = smoothstep(0.0, 0.32, sa) * smoothstep(0.0, 0.08, 1.0 - sa)
		elif skey == "card54_draw" or skey == "card54_contact":
			draw_alpha = smoothstep(0.0, 0.26, sa)
		sheet_canvas.draw_texture_rect(stex, Rect2(spos - Vector2(ssz, ssz) * 0.5, Vector2(ssz, ssz)), false,
			UITokens.effect_tint(scol, draw_alpha))


# Folha horizontal do Muse recortada em quadros; fica em cache por familia.
func _vfx_frames(key: String) -> Array:
	if vfx_cache.has(key):
		return vfx_cache[key]
	var cfg: Dictionary = CARD_VFX.get(key, {})
	var frames: Array = []
	if not cfg.is_empty():
		var path := String(cfg["path"])
		if ResourceLoader.exists(path):
			frames = ThemeUI.sheet_frames(path, int(cfg.get("frames", 6)))
	vfx_cache[key] = frames
	return frames


func _card_vfx_key(c: Dictionary) -> String:
	var cid := String(c.get("id", ""))
	if CARD_FX.has(cid):
		return String(CARD_FX[cid])
	if int(c.get("damage", 0)) > 0:
		return "slash_ember"
	if int(c.get("heal", 0)) > 0 or int(c.get("shield", 0)) > 0:
		return "aegis"
	return "slash_ember"


func _ego_vfx_key(cid: String) -> String:
	return "ego_%s" % cid


# Fechamento do inimigo: a familia muda com o ato. Se a folha ainda nao existe,
# _spawn_card_vfx cai no corte de aco e a morte nao fica muda.
func _spawn_enemy_death_fx(ei: int, actor: String = "") -> void:
	_queue_or_trigger_stage_enemy_hit(ei, 0, true, false, true, last_card_owner if actor.is_empty() else actor)
	# Chefe nao cai como capanga: coluna de luz e anel de choque, mais lentos.
	if ei >= 0 and ei < enemies.size() and String(enemies[ei].get("tier", "")) == "boss":
		_spawn_card_vfx("boss_death", _enemy_anchor(ei) + Vector2(0, -70), 470.0)
		_shake_screen(14.0)
		return
	var key := "death_abyss" if GameState.current_act >= 2 else "death_crimson"
	_spawn_card_vfx(key, _enemy_anchor(ei) + Vector2(0, -6), 270.0)


# Executa a animacao da carta. Se a folha ainda nao existe, cai no corte de aco.
func _spawn_card_vfx(key: String, pos: Vector2, size_px: float = 0.0, play_sfx: bool = true, delay_sec: float = 0.0) -> void:
	var used_key := key
	var cfg: Dictionary = CARD_VFX.get(used_key, CARD_VFX["slash_ember"])
	var frames := _vfx_frames(used_key)
	if frames.is_empty() and used_key != "slash_ember":
		used_key = "slash_ember"
		cfg = CARD_VFX["slash_ember"]
		frames = _vfx_frames("slash_ember")
	if frames.is_empty():
		return
	if play_sfx:
		_play_vfx_sfx(used_key)
	if OS.get_cmdline_args().has("--debug-vfx"):
		print("VFX key=", used_key, " frames=", frames.size(), " path=", String(cfg.get("path", "?")))
	var ssz := size_px if size_px > 0.0 else float(cfg.get("size", 200.0))
	sheet_fx.append({
		"key": used_key,
		"frames": frames,
		"pos": pos,
		"life": 1.0,
		"dur": float(cfg.get("secs", 0.36)),
		"delay": maxf(0.0, delay_sec),
		"col": UITokens.TEXT,
		"size": ssz,
	})


# O palco da nave já tem sons no instante do contato. Os outros combates e
# palcos alternativos mantêm os eventos do gerenciador geral.
func _battle_sound(event: String, pitch_jitter: float = 0.06) -> void:
	if room_type=="boss" and GameState.current_act==1 and is_instance_valid(_campaign_stage) \
			and _campaign_stage.has_method("herald_sound") and _campaign_stage.call("herald_sound",event):
		return
	AudioManager.play(event,pitch_jitter)


# Som da familia, com trava curta: AOE chama a mesma folha varias vezes seguidas.
func _play_vfx_sfx(key: String) -> void:
	var sfx := String(VFX_SFX.get(key, ""))
	if sfx == "":
		return
	var now := Time.get_ticks_msec()
	if now - int(vfx_sfx_at.get(key, -9999)) < 120:
		return
	vfx_sfx_at[key] = now
	_battle_sound(sfx)


# Compatibilidade: o corte de aco agora e uma familia de VFX como as outras.
func _spawn_slash_sheet(pos: Vector2, col: Color, size_px: float = 250.0) -> void:
	_spawn_card_vfx("slash_ember", pos, size_px)


# A carta jogada captura a geometria exata exibida antes de sair da mao,
# executa antecipacao curta, trajeto por categoria e segue ao destino real
# (descarte ou exaustao em cinzas).
func _is_kaelen_cut(c: Dictionary, owner: String) -> bool:
	return _campaign_stage != null and owner == "kaelen" and not GameState.reduced_motion \
		and String(c.get("id","")) in ["kaelen_iron_slash","kaelen_execution","kaelen_final_verdict","syn_anchored_blade"] \
		and not OS.get_cmdline_user_args().has("--base-d9")


func _launch_card_flight(idx: int, c: Dictionary, owner: String, plan: Dictionary = {}) -> void:
	if idx < 0 or idx >= card_nodes.size():
		return
	var node: Control = card_nodes[idx]
	if not is_instance_valid(node):
		return
	var from := fly_canvas.get_global_transform().affine_inverse() * (node.get_global_transform() * (node.size * 0.5))
	var vis_size := node.size * node.scale
	var from_rot := node.rotation
	var col := UITokens.ACCENT
	if owner != "neutral":
		col = ThemeUI.heraldic(Color(TownDB.get_character(owner).get("accent", UITokens.STATUS_CORROSION)))

	var base_dmg := int(plan.get("base", int(c.get("damage", 0))))
	var is_aoe := bool(plan.get("aoe", bool(c.get("aoe", false))))
	var shield_val := int(plan.get("shield", int(c.get("shield", 0))))
	var has_debuff := int(c.get("corrosion", 0)) > 0 or int(c.get("vulnerable", 0)) > 0
	var category := "support"
	if is_aoe and (base_dmg > 0 or has_debuff):
		category = "aoe"
	elif base_dmg > 0 or has_debuff:
		category = "attack"
	elif shield_val > 0:
		category = "defense"

	var has_owner := owner != "neutral" and GameState.selected_squad.has(owner)
	var hero_pos := _hero_anchor(owner) if has_owner else Vector2(size.x * 0.34, size.y * 0.44)
	var to := hero_pos + Vector2(18.0, -24.0)
	var aoe_targets: Array = []
	if category == "aoe":
		var sum_p := Vector2.ZERO
		for ei in range(enemies.size()):
			if int(enemies[ei]["hp"]) > 0:
				var ep := _enemy_anchor(ei) + Vector2(0.0, -10.0)
				aoe_targets.append(ep)
				sum_p += ep
		if not aoe_targets.is_empty():
			to = (sum_p / float(aoe_targets.size())) + Vector2(-42.0, -26.0)
		else:
			to = _enemy_anchor(selected_target) + Vector2(-36.0, -18.0)
	elif category == "attack":
		# Pousa na lateral do alvo sem cobrir o rosto nem os numeros flutuantes.
		to = _enemy_anchor(selected_target) + Vector2(-42.0, -8.0)
	elif category == "defense":
		to = hero_pos + Vector2(28.0, 4.0)

	var dest := "exhaust" if bool(c.get("exhaust", false)) else "discard"
	if GameState.reduced_motion:
		# Movimento reduzido: sem trajeto longo; pulso curto de contorno e cor.
		card_fly.append({
			"kind": "reduced",
			"phase": "reduced",
			"category": category,
			"dest": dest,
			"from": from,
			"to": to,
			"t": 0.0,
			"dur": 0.15,
			"size": vis_size,
			"rot": 0.0,
			"col": col,
			"tex": _card_art_tex(String(c.get("id", ""))),
		})
		if dest == "discard":
			_discard_gauge_pulse = 0.22
		return

	_spawn_card_vfx("card59_activation", from, 190.0, false)
	_spawn_card59_particles(from, owner, 7, 0.9)
	# O próprio botão vira a arte de saída, sem copiar sinais ou reconstruir textos.
	_card_node_by_uid.erase(node.get_meta("uid"))
	var sh_f: Dictionary = _card_shadow_by_uid.get(int(node.get_meta("uid", -1)), {})
	for k in ["shadow", "edge"]:
		if is_instance_valid(sh_f.get(k)):
			(sh_f[k] as Node).queue_free()
	_card_shadow_by_uid.erase(int(node.get_meta("uid", -1)))
	node.set_meta("hand_idx", -1)
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.focus_mode = Control.FOCUS_NONE
	node.reparent(fly_canvas, false)
	node.position = from - node.size * 0.5
	node.z_index = 40
	var prof_f := CardMotionProfiles.profile_for(String(c.get("id", "")), owner, String(c.get("type", "")))
	# Showcase breve em destaque, sem esconder herois/inimigos: sobe da mao
	# em direcao ao centro, maior nas cartas especiais/epifania.
	var showcase_pos := Vector2(lerpf(from.x, size.x * 0.5, 0.30), from.y - 148.0)
	showcase_pos.x = clampf(showcase_pos.x, 150.0, maxf(150.0, size.x - 150.0))
	showcase_pos.y = clampf(showcase_pos.y, size.y * 0.30, size.y - 230.0)
	var sword_flight := _is_kaelen_cut(c,owner)
	if sword_flight:
		# Preservar a silhueta do espadachim durante a carga.
		showcase_pos.y = maxf(showcase_pos.y, size.y * 0.745)
	var prep_pos := showcase_pos
	var showcase_dur := float(prof_f.get("showcase", CARD_PLAY_PREP))
	if bool(c.get("epiphany", false)) or _effective_card_cost(c) >= 3:
		showcase_dur += 0.09
	var hero_kind := "attack" if category in ["attack", "aoe"] else ("defense" if category == "defense" else "cast")
	var contact_t := CharacterExpressions.sequence_contact_time(owner, hero_kind) if has_owner else 0.26
	var flight_dur := clampf(contact_t, 0.20, 0.36)
	var control := (prep_pos + to) * 0.5 + Vector2(0, -100)
	if has_owner and category in ["attack", "aoe"]:
		control = hero_pos.lerp((prep_pos + to) * 0.5, 0.42) + Vector2(0, -48)
	if sword_flight:
		control = Vector2(lerpf(prep_pos.x,to.x,0.42),prep_pos.y-22.0)
	card_fly.append({
		"control": control,
		"sword_flight": sword_flight,
		"kind": "play",
		"face_node": node,
		"initial_scale": node.scale,
		"phase": "prep",
		"category": category,
		"dest": dest,
		"from": from,
		"prep_pos": prep_pos,
		"hero_pos": hero_pos,
		"has_owner": has_owner,
		"to": to,
		"aoe_targets": aoe_targets,
		"t": 0.0,
		"dur": showcase_dur,
		"flight_dur": flight_dur,
		"card_id": String(c.get("id", "")),
		"profile": prof_f,
		"trail_t": 0.0,
		"tex": _card_art_tex(String(c.get("id", ""))),
		"col": col,
		"size": vis_size,
		"rot": from_rot,
		"enemy": selected_target if (category == "attack" or category == "aoe") else -1,
		"cost": _effective_card_cost(c),
		"owner59": owner,
		"epi59": bool(c.get("epiphany", false)),
		"synergy59": bool(c.get("synergy", false)),
		"heal_val": int(c.get("heal", 0)),
	})
	if OS.get_cmdline_args().has("--debug-fly"):
		print("FLY from=", from, " to=", to, " cat=", category, " dest=", dest, " size=", vis_size,
			" idx=", idx, " id=", String(c.get("id", "")))


func _ctrl_rect_in_fx(ctrl: Control) -> Rect2:
	if ctrl == null or not is_instance_valid(ctrl) or fly_canvas == null or not is_instance_valid(fly_canvas):
		return Rect2()
	var xf := fly_canvas.get_global_transform().affine_inverse() * ctrl.get_global_transform()
	var tl := xf * Vector2.ZERO
	var br := xf * ctrl.size
	return Rect2(Vector2(minf(tl.x, br.x), minf(tl.y, br.y)), (br - tl).abs())


func _protected_ui_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for ei in range(enemy_boxes.size()):
		if ei < enemies.size() and int(enemies[ei].get("hp", 0)) <= 0:
			continue
		var eb: Dictionary = enemy_boxes[ei]
		for k in ["hp_bar", "ten_bar", "hp_num", "intent", "cd_lbl", "name_lbl"]:
			var c: Control = eb.get(k, null)
			if c != null and is_instance_valid(c) and c.visible:
				rects.append(_ctrl_rect_in_fx(c).grow(6.0))
	for hb in hero_boxes:
		for k in ["lbl", "name_lbl"]:
			var c: Control = hb.get(k, null)
			if c != null and is_instance_valid(c) and c.visible:
				rects.append(_ctrl_rect_in_fx(c).grow(4.0))
	for cn in card_nodes:
		if is_instance_valid(cn) and (cn as Control).visible:
			rects.append(_ctrl_rect_in_fx(cn as Control).grow(2.0))
	if end_turn_btn != null and is_instance_valid(end_turn_btn):
		rects.append(_ctrl_rect_in_fx(end_turn_btn).grow(4.0))
	if ap_center_lbl != null and is_instance_valid(ap_center_lbl):
		rects.append(_ctrl_rect_in_fx(ap_center_lbl).grow(6.0))
	return rects


func _curve_hits_protected(p0: Vector2, ctrl: Vector2, p1: Vector2, mini_sz: Vector2, rects: Array[Rect2]) -> bool:
	var half := mini_sz * 0.5
	for s in range(1, 10):
		var t := float(s) / 10.0
		var pos := _curve(p0, ctrl, p1, t)
		var r := Rect2(pos - half, mini_sz)
		for pr in rects:
			if r.intersects(pr):
				return true
	return false


func _pick_clean_discard_control(from: Vector2, to: Vector2, mini_sz: Vector2) -> Vector2:
	var rects := _protected_ui_rects()
	var candidates: Array[Vector2] = [
		Vector2((from.x + to.x) * 0.5 + 80.0, lerpf(from.y, to.y, 0.55)),
		Vector2(maxf(from.x, to.x) + 40.0, from.y + 42.0),
		Vector2((from.x + to.x) * 0.5, to.y - 36.0),
	]
	for ctrl in candidates:
		if not _curve_hits_protected(from, ctrl, to, mini_sz, rects):
			return ctrl
	return Vector2(INF, INF)


func _spawn_discard_arrival_ping() -> void:
	if discard_gauge == null:
		return
	var ping_pos := _pile_center_in_fx(discard_gauge)
	_spawn_card_vfx("card59_disintegrate", ping_pos, 150.0, false)
	if not _vfx_frames("card54_discard").is_empty():
		_spawn_card_vfx("card54_discard", ping_pos, 140.0)
	else:
		ring_fx.append({"pos": ping_pos, "r": 16.0, "life": 0.42, "col": UITokens.TEXT_2.lightened(0.2)})


func _launch_end_turn_discard() -> void:
	if hand.is_empty() or card_nodes.is_empty():
		return
	var dest := _pile_center_in_fx(discard_gauge)
	if GameState.reduced_motion:
		_discard_gauge_pulse = 0.24
		return
	var tray_y := _ctrl_rect_in_fx(hand_area).position.y + 28.0 if hand_area != null else (size.y - 180.0)
	var count := mini(hand.size(), card_nodes.size())
	for i in range(count):
		var node: Control = card_nodes[i]
		if not is_instance_valid(node):
			continue
		var c: Dictionary = hand[i]
		var owner := String(c.get("owner", "neutral"))
		var col := UITokens.TEXT_2
		if owner != "neutral":
			col = ThemeUI.heraldic(Color(TownDB.get_character(owner).get("accent", UITokens.TEXT_2)))
		var p_from := fly_canvas.get_global_transform().affine_inverse() * (node.get_global_transform() * (node.size * 0.5))
		var safe_from := Vector2(p_from.x, maxf(p_from.y, tray_y))
		var init_sc := node.scale
		var init_rot := node.rotation
		_card_node_by_uid.erase(node.get_meta("uid"))
		var sh_e: Dictionary = _card_shadow_by_uid.get(int(node.get_meta("uid", -1)), {})
		for k in ["shadow", "edge"]:
			if is_instance_valid(sh_e.get(k)):
				(sh_e[k] as Node).queue_free()
		_card_shadow_by_uid.erase(int(node.get_meta("uid", -1)))
		node.set_meta("hand_idx", -1)
		node.mouse_filter = Control.MOUSE_FILTER_IGNORE
		node.focus_mode = Control.FOCUS_NONE
		node.reparent(fly_canvas, false)
		node.position = safe_from - node.size * 0.5
		node.z_index = 30 + i
		card_fly.append({
			"kind": "discard_sweep",
			"phase": "discard_sweep",
			"face_node": node,
			"initial_scale": init_sc,
			"profile": CardMotionProfiles.profile_for(String(c.get("id", "")), owner, String(c.get("type", ""))),
			"owner59": owner,
			"from": safe_from,
			"to": dest,
			"delay": float(i) * 0.055,
			"t": 0.0,
			"dur": CARD_DISCARD_DUR,
			"size": node.size * init_sc * 0.72,
			"rot": init_rot,
			"col": col,
			"tex": _card_art_tex(String(c.get("id", ""))),
		})


func _on_card_flight_impact(fl: Dictionary) -> void:
	var cat := String(fl.get("category", "attack"))
	var land: Vector2 = fl.get("contact_point",fl["to"])
	var lcol: Color = fl.get("col", UITokens.ACCENT)
	var sparks := 4 + clampi(int(fl.get("cost", 0)) * 2, 0, 8)
	if cat == "aoe":
		var targets: Array = fl.get("aoe_targets", [])
		for ep in targets:
			ring_fx.append({"pos": Vector2(ep), "r": 16.0, "life": 0.55, "col": lcol})
		return
	if cat == "defense":
		ring_fx.append({"pos": land, "r": 26.0, "life": 0.62, "col": UITokens.ARCANE})
		return
	if cat == "support":
		ring_fx.append({"pos": land, "r": 20.0, "life": 0.55, "col": lcol})
		return
	var ei := int(fl.get("enemy", -1))
	if ei >= 0 and ei < enemies.size() and int(enemies[ei]["hp"]) > 0:
		ring_fx.append({"pos": land + Vector2(28.0, 4.0), "r": 14.0 + float(sparks) * 1.1, "life": 0.58, "col": lcol})
		for _k in range(sparks):
			dust_particles.append({
				"x": land.x + 24.0 + _portrait_rng.randf_range(-12, 12),
				"y": land.y + _portrait_rng.randf_range(-8, 16),
				"vx": _portrait_rng.randf_range(-46, 46),
				"vy": _portrait_rng.randf_range(-62, -16),
				"sz": _portrait_rng.randf_range(2.2, 4.2),
				"life": _portrait_rng.randf_range(0.28, 0.52),
				"cyan": true,
				"col": lcol
			})


func _spawn_exhaust_embers(pos: Vector2, col: Color) -> void:
	var ember_col := col.lerp(UITokens.TEXT_3, 0.45)
	for _k in range(12):
		dust_particles.append({
			"x": pos.x + _portrait_rng.randf_range(-28, 28),
			"y": pos.y + _portrait_rng.randf_range(-34, 34),
			"vx": _portrait_rng.randf_range(-26, 26),
			"vy": _portrait_rng.randf_range(-78, -24),
			"sz": _portrait_rng.randf_range(2.4, 5.0),
			"life": _portrait_rng.randf_range(0.38, 0.72),
			"cyan": true,
			"col": ember_col
		})


func _card_art_tex(id: String) -> Texture2D:
	if card_art_cache.has(id):
		return card_art_cache[id]
	var hi_path := "res://assets/cards_hi/%s.webp" % id
	var tex := ThemeUI.load_tex_safe(hi_path if ResourceLoader.exists(hi_path) else "res://assets/cards/%s.webp" % id)
	card_art_cache[id] = tex
	return tex


func _curve(a: Vector2, b: Vector2, c: Vector2, t: float) -> Vector2:
	var it := 1.0 - t
	return a * (it * it) + b * (2.0 * it * t) + c * (t * t)


func _draw_mini_card(pos: Vector2, sz: Vector2, rot: float, sc: Vector2, alpha: float, col: Color, tex: Texture2D, use_back: bool = false, frame_tex: Texture2D = null) -> void:
	if alpha <= 0.01:
		return
	fly_canvas.draw_set_transform(pos, rot, sc)
	var face := Rect2(-sz * 0.5, sz)
	fly_canvas.draw_rect(face, UITokens.with_alpha(UITokens.PLANE_VOID, 0.88 * alpha), true)
	var draw_tex := card_back_tex if (use_back and card_back_tex != null) else tex
	if draw_tex != null:
		fly_canvas.draw_texture_rect(draw_tex, face.grow(-2.5), false, Color(1.0, 1.0, 1.0, alpha))
	var mini_frame := frame_tex if frame_tex != null else card_frame_tex
	if not use_back and mini_frame != null:
		fly_canvas.draw_texture_rect(mini_frame, face, false, Color(1.0, 1.0, 1.0, 0.88 * alpha))
	fly_canvas.draw_rect(face, UITokens.with_alpha(col, 0.92 * alpha), false, 2.2)
	fly_canvas.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _free_flight_face(fl: Dictionary) -> void:
	if fl.has("face_node"):
		var face := fl["face_node"] as Control
		if is_instance_valid(face):
			face.queue_free()
		fl.erase("face_node")


func _set_face_living(face: Control, tilt: Vector2, hover_amt: float, living: float, dissolve: float, activation: float = 0.0) -> void:
	var gmat: ShaderMaterial = face.get_meta("grade_mat", null)
	if gmat != null:
		gmat.set_shader_parameter("tilt", tilt)
		gmat.set_shader_parameter("hover_amt", hover_amt)
		gmat.set_shader_parameter("living_amt", living)
		gmat.set_shader_parameter("dissolve_amt", dissolve)
		gmat.set_shader_parameter("activation_amt", activation)
		gmat.set_shader_parameter("quality", 2.0)
		gmat.set_shader_parameter("inspect_amt", 0.0)
	var fmat: ShaderMaterial = face.get_meta("frame_mat", null) if face.has_meta("frame_mat") else null
	if fmat != null:
		fmat.set_shader_parameter("tilt", tilt)
		fmat.set_shader_parameter("hover_amt", hover_amt)
		fmat.set_shader_parameter("energy_amt", 0.25 + hover_amt * 1.2)
		fmat.set_shader_parameter("dissolve_amt", dissolve)


# 5.10: a carta REAL (arte viva, moldura, titulo, custo) executa todo o ciclo:
# showcase -> voo ao contato -> descarte curvo com flip / exaustao dissolvendo.
func _move_card_face(fl: Dictionary) -> void:
	if not fl.has("face_node"):
		return
	var face := fl["face_node"] as Control
	if not is_instance_valid(face):
		fl.erase("face_node")
		return
	var t := clampf(float(fl["t"]), 0.0, 1.0)
	var phase := String(fl.get("phase", "flight"))
	var init_sc: Vector2 = fl.get("initial_scale", Vector2.ONE)
	var prof: Dictionary = fl.get("profile", {})
	var living_p := float(prof.get("living", 0.9))
	if phase == "prep":
		# Showcase: antecipacao (mergulho curto), elevacao com overshoot,
		# inclinacao varrendo a luz e ilustracao viva em intensidade maxima.
		var u := CardMotionProfiles.ease_out_back(t, 1.1)
		var dip := sin(clampf(t / 0.22, 0.0, 1.0) * PI) * 7.0 * (1.0 - t)
		var pos: Vector2 = Vector2(fl["from"]).lerp(Vector2(fl["prep_pos"]), clampf(u, 0.0, 1.06)) + Vector2(0, dip)
		face.position = pos - face.size * 0.5
		face.pivot_offset = face.size * 0.5
		face.scale = init_sc * lerpf(1.0, 1.10, clampf(u, 0.0, 1.05))
		face.rotation = lerpf(float(fl.get("rot", 0.0)), sin(t * PI) * -0.045, clampf(u, 0.0, 1.0))
		face.modulate.a = 1.0
		_set_face_living(face, Vector2(sin(t * PI * 1.4) * 0.85, -0.35 + t * 0.5), 1.0, living_p * 1.35, 0.0, clampf(t * 1.6, 0.0, 1.0))
	elif phase == "flight":
		var u := pow(t, 1.25)
		var pos := _curve(Vector2(fl["from"]), Vector2(fl["control"]), Vector2(fl["to"]), u)
		var tan_v := CardMotionProfiles.bezier_tangent(Vector2(fl["from"]), Vector2(fl["control"]), Vector2(fl["to"]), u)
		face.position = pos - face.size * 0.5
		face.pivot_offset = face.size * 0.5
		face.scale = init_sc * lerpf(1.10, 0.55, sqrt(u))
		face.rotation = clampf(tan_v.x * 0.00045, -0.30, 0.30) * u
		var rune := smoothstep(0.15, 0.85, t) if fl.has("cue") or fl.get("sera_cast", false) else 0.0
		if fl.get("sword_flight",false):
			rune = smoothstep(0.01,0.54,t)
		face.modulate.a = (1.0 - smoothstep(0.82, 1.0, t) * 0.35) * (1.0 - 0.94 * rune)
		_set_face_living(face, Vector2(clampf(tan_v.x / 700.0, -1.0, 1.0), -0.2), 1.0, living_p * 1.2, rune, 1.0 - t)
		# Rastro de energia da carta ate o contato.
		fl["trail_t"] = float(fl.get("trail_t", 0.0)) - 0.016
		if float(fl["trail_t"]) <= 0.0:
			fl["trail_t"] = 0.028
			_spawn_card59_particles(pos, String(fl.get("owner59", "neutral")), 1, 0.7)
	elif phase == "discard":
		var u := CardMotionProfiles.ease_in_out(t)
		var ctrl: Vector2 = fl.get("discard_ctrl", (Vector2(fl["from"]) + Vector2(fl["to"])) * 0.5 + Vector2(60, 20))
		var pos := _curve(Vector2(fl["from"]), ctrl, Vector2(fl["to"]), u)
		face.position = pos - face.size * 0.5
		face.pivot_offset = face.size * 0.5
		var flip_x := maxf(0.08, absf(cos(u * PI)))
		var base_sc := init_sc * lerpf(0.62, 0.30, u)
		face.scale = Vector2(base_sc.x * flip_x, base_sc.y)
		face.rotation = lerpf(0.0, 0.34, u)
		face.modulate.a = 1.0 - smoothstep(0.78, 1.0, u)
		if fl.has("cue"):
			# A carta já virou energia. Reaparece de costas somente junto ao descarte.
			face.modulate.a *= 0.78*smoothstep(0.61,0.77,u)
		elif fl.get("sera_cast", false):
			face.modulate.a *= 0.72*smoothstep(0.18,0.5,u)
		var bf: TextureRect = face.get_meta("back_face", null)
		if bf != null:
			bf.visible = u >= 0.5
		_set_face_living(face, Vector2(0.4, 0.2), 0.4, living_p * 0.5, 0.0)
	elif phase == "exhaust":
		# Dissolucao shader na carta real: sobe, fragmenta e some sem residuo.
		var u := CardMotionProfiles.ease_in_out(t)
		var pos: Vector2 = Vector2(fl["from"]) + Vector2(sin(t * 9.0) * 4.0 * (1.0 - u), -46.0 * u)
		face.position = pos - face.size * 0.5
		face.pivot_offset = face.size * 0.5
		face.scale = init_sc * lerpf(0.62, 0.80, u)
		face.rotation = lerpf(0.0, -0.10, u)
		face.modulate.a = 0.0 if fl.has("cue") or fl.get("sera_cast", false) else 1.0
		_set_face_living(face, Vector2(sin(t * 6.0) * 0.5, -0.3), 1.0, living_p * 1.4,
			CardMotionProfiles.dissolve_threshold(t))
		fl["trail_t"] = float(fl.get("trail_t", 0.0)) - 0.016
		if float(fl["trail_t"]) <= 0.0:
			fl["trail_t"] = 0.045
			_spawn_card59_particles(pos + Vector2(randf_range(-30, 30), randf_range(-40, 40)),
				String(fl.get("owner59", "neutral")), 2, 0.8)
	elif phase == "discard_sweep":
		var u := CardMotionProfiles.ease_in_out(t)
		var ctrl2 := (Vector2(fl["from"]) + Vector2(fl["to"])) * 0.5 + Vector2(0, 14)
		var pos2 := _curve(Vector2(fl["from"]), ctrl2, Vector2(fl["to"]), u)
		face.position = pos2 - face.size * 0.5
		face.pivot_offset = face.size * 0.5
		var flip2 := maxf(0.08, absf(cos(u * PI)))
		var base2 := init_sc * lerpf(0.92, 0.30, u)
		face.scale = Vector2(base2.x * flip2, base2.y)
		face.rotation = lerpf(float(fl.get("rot", 0.0)), 0.26, u)
		face.modulate.a = 1.0 - smoothstep(0.80, 1.0, u)
		var bf2: TextureRect = face.get_meta("back_face", null)
		if bf2 != null:
			bf2.visible = u >= 0.5
		_set_face_living(face, Vector2(0.3, 0.15), 0.3, living_p * 0.45, 0.0)


func _draw_card_fly() -> void:
	if _sera_stage != null and not GameState.reduced_motion:
		for flight in card_fly:
			SeraStage.draw_seal(fly_canvas, flight)
	if _drag_active and _drag_idx >= 0 and _drag_idx < hand.size():
		var dc: Dictionary = hand[_drag_idx]
		var dcol := UITokens.ACCENT
		var downer := String(dc.get("owner", "neutral"))
		if downer != "neutral":
			dcol = ThemeUI.heraldic(Color(TownDB.get_character(downer).get("accent", UITokens.STATUS_CORROSION)))
		var from_d := fly_canvas.get_global_transform().affine_inverse() * _drag_pos
		var targets_d: Array = []
		if bool(dc.get("aoe", false)):
			for ei in range(enemies.size()):
				if int(enemies[ei].get("hp", 0)) > 0:
					targets_d.append(_enemy_anchor(ei))
		elif int(dc.get("damage", 0)) > 0 or int(dc.get("corrosion", 0)) > 0 or int(dc.get("vulnerable", 0)) > 0:
			var te := _drag_target_enemy if _drag_target_enemy >= 0 else selected_target
			if te >= 0 and te < enemies.size():
				targets_d.append(_enemy_anchor(te))
		elif downer != "neutral" and GameState.selected_squad.has(downer):
			targets_d.append(_hero_anchor(downer))
		# 5.12: zonas validas explicitas desenhadas; intensidade sobe quando
		# soltar aqui confirmaria, e a curva esmaece fora de zona valida.
		var zone_now := _drag_drop_zone(_drag_idx, _drag_pos)
		var confirm_now := zone_now != CardInteractionController.ZONE_CANCEL
		var inv := fly_canvas.get_global_transform().affine_inverse()
		var zone_rects: Array = []
		if bool(dc.get("aoe", false)):
			zone_rects = [CardInteractionController.zone_of(_enemy_rects512(), 26.0)]
		elif int(dc.get("damage", 0)) > 0 or int(dc.get("corrosion", 0)) > 0 or int(dc.get("vulnerable", 0)) > 0:
			zone_rects = _enemy_rects512()
		else:
			zone_rects = [CardInteractionController.zone_of(_hero_rects512(), 22.0)]
		for zr in zone_rects:
			var r: Rect2 = zr
			if r.size.x <= 0.0:
				continue
			var local_r := Rect2(inv * r.position, r.size)
			var za := 0.30 if confirm_now else 0.13
			fly_canvas.draw_rect(local_r, UITokens.with_alpha(dcol, za * 0.45), true)
			fly_canvas.draw_rect(local_r, UITokens.with_alpha(dcol, za + 0.25), false, 2.6 if confirm_now else 1.6, true)
		for tp in targets_d:
			var ctrl_d := (from_d + Vector2(tp)) * 0.5 + Vector2(0, -90)
			var prev := from_d
			for step in range(1, 25):
				var pp := _curve(from_d, ctrl_d, Vector2(tp), float(step) / 24.0)
				fly_canvas.draw_line(prev, pp, UITokens.with_alpha(dcol, 0.85 if confirm_now else 0.38), 3.0, true)
				prev = pp
			var pulse_r := 30.0 + sin(anim_time * 7.0) * 5.0
			fly_canvas.draw_arc(Vector2(tp), pulse_r, 0, TAU, 36, UITokens.with_alpha(dcol, 0.9), 3.2, true)
			fly_canvas.draw_arc(Vector2(tp), pulse_r * 0.62, 0, TAU, 28, UITokens.with_alpha(dcol, 0.55), 2.2, true)
	for f in card_fly:
		if float(f.get("delay", 0.0)) > 0.0:
			continue
		var phase := String(f.get("phase", "flight"))
		var t := clampf(float(f.get("t", 0.0)), 0.0, 1.0)
		var from: Vector2 = f["from"]
		var to: Vector2 = f["to"]
		var sz: Vector2 = f.get("size", Vector2(120, 164))
		var col: Color = f.get("col", UITokens.ACCENT)
		var tex: Texture2D = f.get("tex", null)

		if phase == "reduced":
			var a := 1.0 - t
			fly_canvas.draw_rect(Rect2(from - sz * 0.5, sz), UITokens.with_alpha(col, 0.22 * a), true)
			fly_canvas.draw_rect(Rect2(from - sz * 0.5, sz), UITokens.with_alpha(col, 0.90 * a), false, 2.5)
			fly_canvas.draw_arc(to, 18.0 + t * 14.0, 0.0, TAU, 24, UITokens.with_alpha(col, 0.72 * a), 2.2, true)
			continue

		if phase == "reshuffle":
			var u := 1.0 - pow(1.0 - t, 2.4)
			var ctrl := (from + to) * 0.5 + Vector2(0.0, -76.0 * clampf(size.y / 720.0, 0.75, 1.4))
			var pos := _curve(from, ctrl, to, u)
			var a := sin(t * PI)
			_draw_mini_card(pos, sz, lerpf(0.20, -0.22, u), Vector2.ONE * lerpf(0.72, 0.88, a), clampf(a * 1.4, 0.0, 0.95), col, null, true)
			continue

		if phase == "prep":
			var u := 1.0 - pow(1.0 - t, 2.0)
			var prep_pos: Vector2 = f.get("prep_pos", from + Vector2(0, -24))
			var pos := from.lerp(prep_pos, u)
			var glow := Rect2(pos - sz * 0.53, sz * 1.06)
			fly_canvas.draw_rect(glow, UITokens.with_alpha(col, 0.38 * u), false, 2.0)
			# 5.12: transferencia de energia carta -> personagem na preparacao.
			var hero_to: Vector2 = f.get("hero_pos", Vector2.ZERO)
			var on_steel := bool(f.get("sword_flight",false)) and is_instance_valid(_campaign_stage)
			if on_steel:
				hero_to = _campaign_stage.call("get_kaelen_edge_anchor")
			if hero_to != Vector2.ZERO and not GameState.reduced_motion:
				var hctrl := (pos + hero_to) * 0.5 + Vector2(0, -70)
				var prev2 := pos
				for step2 in range(1, 21):
					var uu := float(step2) / 20.0
					var pp2 := _curve(pos, hctrl, hero_to, uu)
					var seg_a := u * (0.25 + 0.75 * uu)
					fly_canvas.draw_line(prev2, pp2, UITokens.with_alpha(col, seg_a * 0.8), 2.6, true)
					prev2 = pp2
				var orb := _curve(pos, hctrl, hero_to, clampf(u * 1.15, 0.0, 1.0))
				fly_canvas.draw_circle(orb, 5.0 + 4.0 * u, UITokens.with_alpha(col, 0.85 * u))
				# 5.14: componentes de transferencia por heroi (origem localizada
				# na ilustracao via CardLayerProfile.energy_origin).
				var owner514 := String(f.get("owner59", "neutral"))
				if owner514 in ["rinne", "kaelen", "sera", "vex"]:
					var origin514 := pos + (CardLayerProfile.energy_origin(String(f.get("card_id", ""))) - Vector2(0.5, 0.5)) * sz
					var core514 := CardLayeredArt.tex(CardLayerProfile.TRANSITIONS + "/" + owner514 + "/energy_core.webp")
					var trail514 := CardLayeredArt.tex(CardLayerProfile.TRANSITIONS + "/" + owner514 + "/energy_trail.webp")
					var ring514 := CardLayeredArt.tex(CardLayerProfile.TRANSITIONS + "/" + owner514 + "/energy_ring.webp")
					if trail514 != null:
						var tsz := Vector2(150, 150) * (0.5 + u) * (0.52 if on_steel else 1.0)
						fly_canvas.draw_texture_rect(trail514, Rect2(orb - tsz * 0.5, tsz), false, Color(1, 1, 1, 0.75 * u))
					if core514 != null:
						var csz := Vector2(110, 110) * (0.45 + 0.75 * u)
						fly_canvas.draw_texture_rect(core514, Rect2(origin514.lerp(orb, 0.55) - csz * 0.5, csz), false, Color(1, 1, 1, 0.9 * u))
					if ring514 != null and u > 0.55:
						var rsz := Vector2(170, 170) * (u - 0.4) * (0.65 if on_steel else 1.0)
						fly_canvas.draw_texture_rect(ring514, Rect2(hero_to - rsz * 0.5, rsz), false, Color(1, 1, 1, 0.85 * (u - 0.55) * 2.2))
					# 5.15: coreografia completa com os 6 componentes. Escala por
					# categoria: ataque/aoe forte, defesa estruturada, cura suave,
					# epifania/sinergia amplificadas. Origem localizada na arte.
					var cat515 := String(f.get("category", "support"))
					var amp515 := 1.0
					if cat515 in ["attack", "aoe"]:
						amp515 = 1.15
					elif cat515 == "defense":
						amp515 = 0.95
					elif int(f.get("heal_val", 0)) > 0:
						amp515 = 0.8
					if bool(f.get("epi59", false)) or bool(f.get("synergy59", false)):
						amp515 *= 1.35
					if on_steel: amp515 *= 0.55
					var burst515 := CardLayeredArt.tex(CardLayerProfile.TRANSITIONS + "/" + owner514 + "/energy_burst.webp")
					var frag515 := CardLayeredArt.tex(CardLayerProfile.TRANSITIONS + "/" + owner514 + "/energy_fragment.webp")
					var diss515 := CardLayeredArt.tex(CardLayerProfile.TRANSITIONS + "/" + owner514 + "/energy_dissipation.webp")
					if burst515 != null and u < 0.55:
						var bsz := Vector2(150, 150) * amp515 * (0.35 + u * 1.5)
						fly_canvas.draw_texture_rect(burst515, Rect2(origin514 - bsz * 0.5, bsz), false,
							Color(1, 1, 1, 0.85 * sin(clampf(u / 0.55, 0.0, 1.0) * PI)))
					if frag515 != null:
						for k515 in range(5):
							var fu := clampf(u * 1.2 - float(k515) * 0.09, 0.0, 1.0)
							if fu <= 0.0 or fu >= 1.0:
								continue
							var fp := _curve(origin514, hctrl, hero_to, fu)
							fp += Vector2(sin(float(k515) * 2.4 + anim_time * 3.0) * 14.0,
								cos(float(k515) * 1.9 + anim_time * 2.4) * 10.0)
							var fsz := Vector2(52, 52) * amp515 * (0.6 + 0.4 * sin(fu * PI))
							fly_canvas.draw_texture_rect(frag515, Rect2(fp - fsz * 0.5, fsz), false,
								Color(1, 1, 1, 0.8 * sin(fu * PI)))
					# 5.16 sinergia: segunda origem de energia (outro heroi)
					# converge para o mesmo ponto de uniao antes da resolucao.
					if bool(f.get("synergy59", false)):
						var owners_syn: Array = CardLayerProfile.synergy_owners(String(f.get("card_id", "")))
						if owners_syn.size() == 2:
							var cfg_syn: Dictionary = CardLayerProfile.CLASS_B_CFG.get(String(f.get("card_id", "")), {})
							var origin2: Vector2 = pos + (Vector2(cfg_syn.get("origin2", Vector2(0.62, 0.42))) - Vector2(0.5, 0.5)) * sz
							var hero2 := _hero_anchor(String(owners_syn[1])) if GameState.selected_squad.has(String(owners_syn[1])) else hero_to
							var ctrl2 := (origin2 + hero2) * 0.5 + Vector2(0, -56)
							var core2 := CardLayeredArt.tex(CardLayerProfile.TRANSITIONS + "/" + String(owners_syn[1]) + "/energy_core.webp")
							if core2 != null:
								var orb2 := _curve(origin2, ctrl2, hero2, clampf(u * 1.1, 0.0, 1.0))
								var csz2 := Vector2(96, 96) * (0.4 + 0.7 * u)
								fly_canvas.draw_texture_rect(core2, Rect2(orb2 - csz2 * 0.5, csz2), false, Color(1, 1, 1, 0.85 * u))
								fly_canvas.draw_line(orb2, orb, UITokens.with_alpha(col, 0.5 * u), 2.2, true)
					if diss515 != null and u > 0.72:
						var du := clampf((u - 0.72) / 0.28, 0.0, 1.0)
						var dsz := Vector2(190, 190) * amp515 * (0.5 + du)
						fly_canvas.draw_texture_rect(diss515, Rect2(hero_to - dsz * 0.5, dsz), false,
							Color(1, 1, 1, 0.75 * sin(du * PI)))
			continue

		if phase == "flight":
			var cat := String(f.get("category", "attack"))
			var u := smoothstep(0.0, 1.0, t)
			var ctrl: Vector2 = f["control"]
			var pos := _curve(from, ctrl, to, u)
			var sc_f := lerpf(1.05, 0.24, sqrt(u))
			var alpha := smoothstep(0.16, 0.42, t) * (1.0 - 0.7 * smoothstep(0.68, 1.0, t))
			# Rastro curto atras da carta.
			for k in range(2):
				var gp := _curve(from, ctrl, to, clampf(u - 0.07 * float(k + 1), 0.0, 1.0))
				fly_canvas.draw_circle(gp, sz.x * (0.20 - 0.04 * float(k)) * sc_f, UITokens.with_alpha(col, 0.18 * alpha))
			if cat == "aoe" and t > 0.48:
				var ray_a := clampf((t - 0.48) / 0.52, 0.0, 1.0)
				for ep in (f.get("aoe_targets", []) as Array):
					var p_end := pos.lerp(Vector2(ep), ray_a)
					fly_canvas.draw_line(pos, p_end, UITokens.with_alpha(col, 0.72 * (1.0 - ray_a * 0.45)), 3.2, true)
			elif cat == "defense":
				var r_def := 26.0 + u * 44.0
				fly_canvas.draw_arc(to, r_def, PI * 0.75, PI * 2.25, 28, UITokens.with_alpha(UITokens.ARCANE, 0.42 * u), 3.0, true)
			# 5.15: fragmentos no rastro e burst+dissipacao no contato.
			var owner515f := String(f.get("owner59", "neutral"))
			if owner515f in ["rinne", "kaelen", "sera", "vex"] and not GameState.reduced_motion:
				var frag_f := CardLayeredArt.tex(CardLayerProfile.TRANSITIONS + "/" + owner515f + "/energy_fragment.webp")
				if frag_f != null and t > 0.15 and t < 0.92:
					for k515f in range(3):
						var gu := clampf(u - 0.10 * float(k515f + 1), 0.0, 1.0)
						var gp2 := _curve(from, ctrl, to, gu)
						gp2 += Vector2(sin(float(k515f) * 2.1 + anim_time * 4.0) * 10.0, cos(float(k515f) * 1.7) * 8.0)
						var gsz := Vector2(44, 44) * (1.0 - float(k515f) * 0.22)
						fly_canvas.draw_texture_rect(frag_f, Rect2(gp2 - gsz * 0.5, gsz), false,
							Color(1, 1, 1, 0.65 * alpha))
				if t > 0.82 and not f.has("cue"):
					var cu := clampf((t - 0.82) / 0.18, 0.0, 1.0)
					var burst_f := CardLayeredArt.tex(CardLayerProfile.TRANSITIONS + "/" + owner515f + "/energy_burst.webp")
					var diss_f := CardLayeredArt.tex(CardLayerProfile.TRANSITIONS + "/" + owner515f + "/energy_dissipation.webp")
					if burst_f != null:
						var bsz2 := Vector2(170, 170) * (0.4 + cu * 1.1)
						fly_canvas.draw_texture_rect(burst_f, Rect2(to - bsz2 * 0.5, bsz2), false,
							Color(1, 1, 1, 0.9 * sin(cu * PI)))
					if diss_f != null and cu > 0.35:
						var dsz2 := Vector2(200, 200) * (0.5 + cu)
						fly_canvas.draw_texture_rect(diss_f, Rect2(to - dsz2 * 0.5, dsz2), false,
							Color(1, 1, 1, 0.7 * sin(clampf((cu - 0.35) / 0.65, 0.0, 1.0) * PI)))
			if not f.has("face_node"):
				var rot_end := 0.16 if cat == "attack" else 0.0
				_draw_mini_card(pos, sz, rot_end * u, Vector2.ONE * sc_f, alpha, col, tex, false,
					_card59_frame_tex(String(f.get("owner59", "neutral")), bool(f.get("epi59", false))))
			continue

		if phase == "discard" and not f.has("face_node"):
			if bool(f.get("discard_dissolve", false)):
				# Espaco insuficiente sem cruzar PV/intencao/mao/botao:
				# dissolve no local de impacto em t=[0..0.52] e sinaliza chegada na pilha em t>=0.52.
				if t < 0.55:
					var u := smoothstep(0.0, 0.55, t)
					var d_to: Vector2 = f.get("dissolve_to", from + Vector2(32.0, 8.0))
					var pos := from.lerp(d_to, u)
					var sc_f := lerpf(0.24, 0.12, u)
					var alpha := 1.0 - u
					_draw_mini_card(pos, sz, lerpf(float(f.get("rot", 0.0)), 0.22, u), Vector2.ONE * sc_f, alpha, col, tex, true)
					fly_canvas.draw_arc(pos, 10.0 + 18.0 * u, 0.0, TAU, 18, UITokens.with_alpha(col, 0.42 * alpha), 1.6, true)
				elif not bool(f.get("discard_pinged", false)):
					f["discard_pinged"] = true
					_spawn_discard_arrival_ping()
					_discard_gauge_pulse = maxf(_discard_gauge_pulse, 0.24)
			else:
				var u := t * t * (3.0 - 2.0 * t)
				var ctrl: Vector2 = f.get("discard_ctrl", (from + to) * 0.5 + Vector2(60.0, 20.0))
				var pos := _curve(from, ctrl, to, u)
				var sc_f := lerpf(0.24, 0.20, u)
				var alpha := (1.0 - smoothstep(0.70, 1.0, u)) * smoothstep(0.0, 0.18, u)
				_draw_mini_card(pos, sz, lerpf(float(f.get("rot", 0.0)), 0.32, u), Vector2.ONE * sc_f, alpha, col, tex, true)
			continue

		if phase == "discard_sweep" and not f.has("face_node"):
			var u := t * t * (3.0 - 2.0 * t)
			# Mantem as cartas baixas dentro da bandeja sem invadir PV/Estresse ou botao Encerrar Turno.
			var ctrl := (from + to) * 0.5 + Vector2(0.0, 14.0)
			var pos := _curve(from, ctrl, to, u)
			var sc_f := lerpf(0.76, 0.24, u)
			var flip_x := maxf(0.10, absf(cos(u * PI)))
			var use_back := u >= 0.45
			var alpha := 1.0 - smoothstep(0.64, 0.96, u)
			_draw_mini_card(pos, sz, lerpf(float(f.get("rot", 0.0)), 0.24, u), Vector2(sc_f * flip_x, sc_f), alpha, col, tex, use_back)
			continue

		if phase == "exhaust" and not f.has("face_node"):
			var u := 1.0 - pow(1.0 - t, 2.2)
			var pos := from + Vector2(sin(t * 14.0) * 3.0 * (1.0 - u), -38.0 * u)
			var sc_x := lerpf(0.70, 0.14, u)
			var sc_y := lerpf(0.70, 0.46, u)
			var alpha := maxf(0.0, 1.0 - pow(u, 1.3))
			_draw_mini_card(pos, sz, lerpf(0.0, -0.22, u), Vector2(sc_x, sc_y), alpha * 0.85, UITokens.ACCENT.lerp(UITokens.HP_ENEMY, u), tex, false)
			fly_canvas.draw_arc(pos, 16.0 + 42.0 * u, 0.0, TAU, 24, UITokens.with_alpha(UITokens.ACCENT, 0.52 * alpha), 2.2, true)


# Explosao de conjuracao no personagem: aneis na cor dele + faiscas radiais.# O custo da carta define a forca, entao uma skill de 2-3 PA pesa mais na tela.
func _spawn_skill_burst(cid: String, cost: int) -> void:
	if GameState.reduced_motion:
		return
	var anchor := _hero_anchor(cid)
	var accent := UITokens.ARCANE
	for hb in hero_boxes:
		if String(hb["cid"]) == cid:
			accent = hb["accent"]
			break
	var power := clampi(cost, 0, 3)
	for k in range(2 + power):
		ring_fx.append({
			"pos": anchor + Vector2(0, 18),
			"r": 18.0 + 16.0 * float(k),
			"life": 0.85 + 0.08 * float(k),
			"col": accent
		})
	for _k in range(10 + power * 6):
		var ang := _portrait_rng.randf() * TAU
		var rad := _portrait_rng.randf_range(18.0, 88.0)
		dust_particles.append({
			"x": anchor.x + cos(ang) * rad,
			"y": anchor.y + 18.0 + sin(ang) * rad * 0.55,
			"vx": cos(ang) * _portrait_rng.randf_range(20.0, 70.0),
			"vy": sin(ang) * _portrait_rng.randf_range(10.0, 40.0) - _portrait_rng.randf_range(16.0, 48.0),
			"sz": _portrait_rng.randf_range(2.0, 5.6),
			"life": _portrait_rng.randf_range(0.40, 0.90),
			"cyan": true,
			"col": accent
		})


# Acende o personagem dono da carta em destaque: anel na cor do personagem e
# faiscas subindo do painel, enquanto o brilho continua em _process.
func _animate_hero_highlight(cid: String) -> void:
	var anchor := _hero_anchor(cid)
	var accent := UITokens.ARCANE
	for hb in hero_boxes:
		if String(hb["cid"]) == cid:
			accent = hb["accent"]
			hb["glow"] = maxf(float(hb.get("glow", 0.0)), 0.45)
			break
	ring_fx.append({"pos": anchor + Vector2(0, 18), "r": 26.0, "life": 0.85, "col": accent})
	if GameState.reduced_motion:
		return
	for _k in range(10):
		dust_particles.append({
			"x": anchor.x + _portrait_rng.randf_range(-36, 36),
			"y": anchor.y + _portrait_rng.randf_range(24, 74),
			"vx": _portrait_rng.randf_range(-14, 14),
			"vy": _portrait_rng.randf_range(-84, -38),
			"sz": _portrait_rng.randf_range(2.4, 5.2),
			"life": _portrait_rng.randf_range(0.45, 0.85),
			"cyan": true,
			"col": accent
		})


# Fase 5.9: aplica estado de atuacao respeitando prioridade (Suprema/vitoria/
# derrota nao sao interrompidas por reacao; ataque interrompe reacao).
func _set_hero_act(hb: Dictionary, state: String, kind: String, dur: float) -> bool:
	var new_pri := Sequence59.priority(kind)
	var cur_state := String(hb.get("act_state", "rest"))
	if cur_state != "rest" and cur_state != "focus":
		var cur_pri := int(hb.get("act_priority", 0))
		var cur_t := float(hb.get("act_t", 1.0))
		if cur_pri > new_pri and cur_t < 0.85:
			return false
	hb["act_state"] = state
	hb["act_kind"] = kind
	hb["act_t"] = 0.0
	hb["act_dur"] = maxf(0.05, dur)
	hb["act_priority"] = new_pri
	return true


func _trigger_hero_action(cid: String, kind: String, target_pos: Vector2) -> void:
	if cid == "" or cid == "neutral":
		return
	Sequence59.register_all()
	var dur := Sequence59.duration(cid, kind)
	if dur <= 0.0:
		dur = 0.44
		match cid:
			"rinne": dur = 0.46
			"sera": dur = 0.50
			"vex": dur = 0.48
			"kaelen": dur = 0.48
	for hb in hero_boxes:
		if String(hb["cid"]) == cid:
			if not _set_hero_act(hb, "action", kind, dur):
				break
			hb["glow"] = maxf(float(hb.get("glow", 0.0)), 0.92)
			hb["atk_hold"] = maxf(float(hb.get("atk_hold", 0.0)), dur + 0.12)
			var origin := _hero_anchor(cid)
			var accent: Color = hb.get("accent", UITokens.ACCENT)
			ring_fx.append({"pos": origin + Vector2(0, 14), "r": 20.0, "life": 0.65, "col": accent})
			if GameState.reduced_motion:
				break
			# Assinatura discreta por protagonista sem poluir a leitura.
			var p_count := 8 if cid == "vex" else 6
			for _k in range(p_count):
				var t := _portrait_rng.randf()
				var p := origin.lerp(target_pos, t * (0.45 if kind == "attack" else 0.15))
				var vy := _portrait_rng.randf_range(-54, -18) if cid == "sera" or cid == "rinne" else _portrait_rng.randf_range(-28, 10)
				dust_particles.append({
					"x": p.x + _portrait_rng.randf_range(-18, 18),
					"y": p.y + _portrait_rng.randf_range(-8, 36),
					"vx": _portrait_rng.randf_range(-34, 48) if cid == "vex" else _portrait_rng.randf_range(-22, 22),
					"vy": vy,
					"sz": _portrait_rng.randf_range(2.4, 5.4),
					"life": _portrait_rng.randf_range(0.38, 0.72),
					"cyan": true,
					"col": accent
				})
			break


func _trigger_squad_block_reaction() -> void:
	_battle_sound("shield")
	for hb in hero_boxes:
		hb["block_t"] = 0.34
		_set_hero_act(hb, "reaction", "block", Sequence59.duration(String(hb["cid"]), "defense"))
	if not GameState.selected_squad.is_empty():
		var center_cid := String(GameState.selected_squad[mini(1, GameState.selected_squad.size() - 1)])
		ring_fx.append({"pos": _hero_anchor(center_cid) + Vector2(18, 0), "r": 34.0, "life": 0.60, "col": UITokens.ARCANE})


func _trigger_squad_hp_hit() -> void:
	for hb in hero_boxes:
		_set_hero_act(hb, "reaction", "hp_loss", Sequence59.duration(String(hb["cid"]), "damage"))


func _trigger_hero_stress_reaction(cid: String) -> void:
	for hb in hero_boxes:
		if String(hb["cid"]) == cid:
			hb["stress_t"] = 0.36
			if String(hb.get("act_state", "rest")) != "action":
				_set_hero_act(hb, "reaction", "stress", Sequence59.duration(cid, "exhaustion"))
			break


func _trigger_hero_recovery_motion(cid: String) -> void:
	for hb in hero_boxes:
		if String(hb["cid"]) == cid:
			hb["act_state"] = "recovery"
			hb["act_kind"] = "recovery"
			hb["act_t"] = 0.0
			hb["act_dur"] = 0.48
			break


func _animate_hero_dash(cid: String, target_pos: Vector2) -> void:
	_trigger_hero_action(cid, "attack", target_pos)
	for hb in hero_boxes:
		if String(hb["cid"]) == cid:
			hb["dash_x"] = 0.0 if GameState.reduced_motion else 55.0
			break


func _animate_enemy_hit(ei: int) -> void:
	if ei < 0 or ei >= enemy_boxes.size():
		return
	var eb: Dictionary = enemy_boxes[ei]
	var tex: Control = eb.get("tex", null)
	if tex == null or not is_instance_valid(tex):
		return
	tex.pivot_offset = tex.size * 0.5
	if eb.has("hit_tween"):
		eb["hit_tween"].kill()
	if GameState.reduced_motion:
		var tw_r := create_tween()
		eb["hit_tween"] = tw_r
		tw_r.tween_property(tex, "modulate", UITokens.with_alpha(UITokens.HP_ENEMY, 1.0), 0.06)
		tw_r.tween_property(tex, "modulate", Color.WHITE, 0.14)
		return
	eb["knock_x"] = 18.0
	var tw := create_tween()
	eb["hit_tween"] = tw
	tw.tween_property(tex, "modulate", UITokens.with_alpha(UITokens.HP_ENEMY, 1.0), 0.05)
	tw.tween_property(tex, "modulate", Color.WHITE, 0.15)
	# Soco de escala apenas na arte do inimigo: intencoes, PV e Tenacidade seguem estaveis.
	if eb.has("hit_scale"):
		eb["hit_scale"].kill()
	var tw2 := create_tween()
	eb["hit_scale"] = tw2
	tw2.tween_property(tex, "scale", Vector2(1.08, 0.92), 0.05)
	tw2.tween_property(tex, "scale", Vector2.ONE, 0.14)


func _shake_screen(strength: float) -> void:
	if GameState.reduced_motion:
		return
	if _shake_tween != null and is_instance_valid(_shake_tween):
		_shake_tween.kill()
	position = Vector2.ZERO
	_shake_tween = create_tween()
	_shake_tween.tween_property(self, "position", Vector2(strength, -strength * 0.6), 0.038)
	_shake_tween.tween_property(self, "position", Vector2(-strength * 0.72, strength * 0.45), 0.038)
	_shake_tween.tween_property(self, "position", Vector2.ZERO, 0.055)


func _draw_fx() -> void:
	var font := ThemeDB.fallback_font
	VFX523.draw(fx_canvas, vfx523_fx) # 5.23: camada de identidade sob telegrafia/alvo
	var vp_w := size.x if size.x > 100 else 1280.0

	# Derrota: veu escuro fechando a tela por baixo das cinzas.
	if defeat_pending:
		var dv := 1.0 - clampf(defeat_delay / 1.15, 0.0, 1.0)
		fx_canvas.draw_rect(Rect2(Vector2.ZERO, size), UITokens.with_alpha(UITokens.PLANE_VOID, 0.82 * dv), true)

	# 0b. Telegrafia: faixa pulsando sob o card do inimigo que age na proxima
	# carta (contador de acao antecipada em 1). Antes o aviso era so o icone.
	for idx in range(enemy_boxes.size()):
		if idx >= enemies.size():
			continue
		var e_wind: Dictionary = enemies[idx]
		if int(e_wind["hp"]) <= 0 or bool(e_wind.get("broken", false)):
			continue
		if int(e_wind.get("action_cd", 99)) > 1:
			continue
		var wbtn: Button = enemy_boxes[idx]["btn"]
		if wbtn == null or not is_instance_valid(wbtn) or not wbtn.is_visible_in_tree():
			continue
		var wr := Rect2(_to_fx(wbtn), wbtn.size)
		var beat := 0.35 + 0.35 * sin(anim_time * 8.0)
		# Cor e espessura pelo tipo de acao: o jogador sabe se vem dano, estresse
		# ou escudo antes de o inimigo agir.
		var ikind := String(e_wind.get("intent", {}).get("kind", "attack"))
		var tcol := UITokens.with_alpha(UITokens.HP_ENEMY, beat)
		var tw := 3.0
		match ikind:
			"stress":
				tcol = UITokens.with_alpha(UITokens.STATUS_CORROSION, beat)
				tw = 3.0
			"multi":
				tcol = UITokens.with_alpha(UITokens.ACCENT, beat)
				tw = 4.0
			"defend", "defend_buff":
				tcol = UITokens.with_alpha(UITokens.ACCENT, beat)
				tw = 2.0
		var wy := wr.position.y + wr.size.y + 3.0
		fx_canvas.draw_line(Vector2(wr.position.x + 8.0, wy), Vector2(wr.position.x + wr.size.x - 8.0, wy), tcol, tw)
		if OS.get_cmdline_args().has("--debug-teleg") and _frame_cnt % 20 == 0:
			print("STRIP idx=", idx, " cd=", int(e_wind.get("action_cd", 99)), " kind=", ikind, " wr=", wr)

	# 0. Retangulo de alvo: quatro cantos dourados pulsando no inimigo selecionado.
	for idx in range(enemy_boxes.size()):
		if idx != selected_target or idx >= enemies.size() or enemies.size() == 1:
			continue
		if int(enemies[idx]["hp"]) <= 0:
			continue
		var ebtn: Button = enemy_boxes[idx]["btn"]
		if ebtn == null or not is_instance_valid(ebtn) or not ebtn.is_visible_in_tree():
			continue
		var r := Rect2(_to_fx(ebtn), ebtn.size)
		# Neutro: o fio dourado da carta ja marca o alvo, e o ouro tem orcamento.
		var gc := UITokens.TEXT_2
		var pulse := 0.34 + 0.16 * sin(anim_time * 4.0)
		var col := UITokens.with_alpha(gc, pulse)
		var off := -2.0
		var arm := 11.0
		var c1 := r.position - Vector2(off, off)
		var c2 := r.position + r.size + Vector2(off, off)
		fx_canvas.draw_line(c1, c1 + Vector2(arm, 0), col, 2.5)
		fx_canvas.draw_line(c1, c1 + Vector2(0, arm), col, 2.5)
		fx_canvas.draw_line(Vector2(c2.x, c1.y), Vector2(c2.x - arm, c1.y), col, 2.5)
		fx_canvas.draw_line(Vector2(c2.x, c1.y), Vector2(c2.x, c1.y + arm), col, 2.5)
		fx_canvas.draw_line(Vector2(c1.x, c2.y), Vector2(c1.x + arm, c2.y), col, 2.5)
		fx_canvas.draw_line(Vector2(c1.x, c2.y), Vector2(c1.x, c2.y - arm), col, 2.5)
		fx_canvas.draw_line(c2, c2 - Vector2(arm, 0), col, 2.5)
		fx_canvas.draw_line(c2, c2 - Vector2(0, arm), col, 2.5)
		# Diamante pulsante no topo fecha a leitura de "alvo atual".
		var mid_top := Vector2((c1.x + c2.x) * 0.5, c1.y - 2.0)
		var ds := 5.0 + 1.5 * sin(anim_time * 6.0)
		fx_canvas.draw_colored_polygon(PackedVector2Array([
			mid_top + Vector2(0, -ds), mid_top + Vector2(ds, 0),
			mid_top + Vector2(0, ds), mid_top + Vector2(-ds, 0)]),
			UITokens.with_alpha(gc, 0.9))


	# 2. Mira e beneficiarios da carta sob foco (ataque, AoE, defesa, suporte/neutra).
	if not battle_over and not _ui_locked() and hovered_card_idx >= 0 and hovered_card_idx < hand.size() and hovered_card_idx < card_nodes.size():
		var hc: Dictionary = hand[hovered_card_idx]
		var cnode: Control = card_nodes[hovered_card_idx]
		if is_instance_valid(cnode):
			var can_pay := energy >= _effective_card_cost(hc)
			var has_offense := int(hc.get("damage", 0)) > 0 or int(hc.get("corrosion", 0)) > 0 or int(hc.get("vulnerable", 0)) > 0
			var is_aoe := bool(hc.get("aoe", false))
			var has_shield := int(hc.get("shield", 0)) > 0
			var p0 := _to_fx(cnode) + Vector2(cnode.size.x * 0.5, 10.0)
			var line_col := UITokens.TEXT_2 if can_pay else UITokens.HP_ENEMY
			if _last_hover_owner != "" and can_pay:
				p0 = _hero_anchor(_last_hover_owner) + Vector2(30.0, 12.0)
				var origin_col: Color = TownDB.get_character(_last_hover_owner)["accent"]
				fx_canvas.draw_circle(p0, 6.0, UITokens.with_alpha(origin_col, 0.50))
				fx_canvas.draw_circle(p0, 2.4, UITokens.TEXT)
			if has_offense and is_aoe:
				for ei in range(enemies.size()):
					if int(enemies[ei]["hp"]) <= 0:
						continue
					var p2 := _enemy_anchor(ei)
					var ctrl := (p0 + p2) * 0.5 + Vector2(0.0, -90.0 - float(ei) * 18.0)
					var pts := PackedVector2Array()
					for s in range(17):
						var t := float(s) / 16.0
						pts.append(_curve(p0, ctrl, p2, t))
					fx_canvas.draw_polyline(pts, UITokens.with_alpha(line_col, 0.46), 2.0, true)
					var pr := 22.0 + (0.0 if GameState.reduced_motion else sin(anim_time * 7.0 + float(ei)) * 4.0)
					fx_canvas.draw_arc(p2, pr, 0.0, TAU, 28, UITokens.with_alpha(UITokens.TEXT, 0.52), 2.0, true)
			elif has_offense:
				if selected_target >= 0 and selected_target < enemies.size() and int(enemies[selected_target]["hp"]) > 0:
					var p2 := _enemy_anchor(selected_target)
					var ctrl := (p0 + p2) * 0.5 + Vector2(0.0, -135.0 if (_last_hover_owner == "" or not can_pay) else 65.0)
					var pts := PackedVector2Array()
					for s in range(21):
						var t := float(s) / 20.0
						pts.append(_curve(p0, ctrl, p2, t))
					fx_canvas.draw_polyline(pts, UITokens.with_alpha(line_col, 0.52), 2.0, true)
					var pulse_r := 26.0 + (0.0 if GameState.reduced_motion else sin(anim_time * 7.0) * 5.0)
					fx_canvas.draw_arc(p2, pulse_r, 0.0, TAU, 32, UITokens.with_alpha(UITokens.TEXT, 0.55), 2.0, true)
			elif has_shield:
				# Escudo beneficia o esquadrao: arco de barreira no dono ou no trio.
				var b_pos := _hero_anchor(_last_hover_owner) if _last_hover_owner != "" else (
					_hero_anchor(String(GameState.selected_squad[1])) if GameState.selected_squad.size() > 1 else Vector2(size.x * 0.30, size.y * 0.44))
				var br := 58.0 + (0.0 if GameState.reduced_motion else sin(anim_time * 5.0) * 3.5)
				fx_canvas.draw_arc(b_pos, br, PI * 0.72, PI * 2.28, 32, UITokens.with_alpha(UITokens.ARCANE, 0.52 if can_pay else 0.25), 2.6, true)
			else:
				# Suporte ou carta neutra: nunca inventa dono para carta neutra.
				var s_pos := _hero_anchor(_last_hover_owner) if _last_hover_owner != "" else (_to_fx(cnode) + Vector2(cnode.size.x * 0.5, -18.0))
				var s_col := UITokens.ACCENT if _last_hover_owner == "" else Color(TownDB.get_character(_last_hover_owner).get("accent", UITokens.ARCANE))
				var sr := 34.0 + (0.0 if GameState.reduced_motion else sin(anim_time * 5.5) * 3.0)
				fx_canvas.draw_arc(s_pos, sr, 0.0, TAU, 28, UITokens.with_alpha(s_col, 0.46 if can_pay else 0.22), 2.0, true)

	# 3. Aneis orbitais concentricos (Buff/Escudo)
	for r in ring_fx:
		var a := clampf(float(r["life"]), 0.0, 1.0)
		var rc: Color = r["col"]
		rc.a = a * 0.78
		var cpos: Vector2 = r["pos"]
		var rad := float(r["r"])
		fx_canvas.draw_arc(cpos, rad, 0.0, TAU, 40, rc, 3.5 * a, true)

	# 4. Projeteis arcanos
	for pr in proj_fx:
		var t := clampf(float(pr["t"]), 0.0, 1.0)
		var pos: Vector2 = (pr["from"] as Vector2).lerp(pr["to"] as Vector2, t) + Vector2(0, -sin(t * PI) * 45.0)
		var pc: Color = pr["col"]
		fx_canvas.draw_circle(pos, 13.0, UITokens.with_alpha(pc, 0.45))
		fx_canvas.draw_circle(pos, 7.0, UITokens.with_alpha(UITokens.ARCANE, 0.95))

	# 5. Bloom retangular branco-ciano de carta ativada (frame 7:41)
	for cf in card_flash_fx:
		var a := clampf(float(cf["life"]), 0.0, 1.0)
		var p: Vector2 = cf["pos"]
		# O centro fica livre para os números do golpe.
		var radius := 28.0 + (1.0 - a * a) * 46.0
		for k in range(4):
			var angle := k * PI * 0.5 + (1.0 - a) * 0.5
			fx_canvas.draw_arc(p, radius, angle, angle + a * 0.95, 10, UITokens.with_alpha(UITokens.ACCENT_LIGHT, a * 0.82), 1.8, true)

	# 6. Particulas de poeira e pixels quadrados ciano no dash (frame 8:58)
	for dp in dust_particles:
		var a := clampf(float(dp["life"]), 0.0, 1.0)
		var sz := float(dp["sz"])
		var dtex: Texture2D = dp.get("tex", null)
		if dtex != null:
			var tsz := float(dp.get("tsz", 18.0)) * (0.7 + 0.3 * a)
			fx_canvas.draw_texture_rect(dtex,
				Rect2(Vector2(float(dp["x"]), float(dp["y"])) - Vector2(tsz, tsz) * 0.5, Vector2(tsz, tsz)),
				false, Color(1, 1, 1, a * 0.85))
		elif bool(dp["cyan"]):
			var dcol: Color = dp.get("col", UITokens.ACCENT)
			fx_canvas.draw_rect(Rect2(float(dp["x"]), float(dp["y"]), sz, sz), UITokens.with_alpha(dcol, a * 0.9))
		else:
			fx_canvas.draw_circle(Vector2(float(dp["x"]), float(dp["y"])), sz * 1.3, UITokens.with_alpha(UITokens.ACCENT, a * 0.42))

	# 6b. (movido para _draw_sheet_fx, camada aditiva)

	# 7. Feixes de corte neon em X (frame 0:10)
	for s in slash_fx:
		var a: float = clampf(float(s["life"]), 0.0, 1.0)
		var sc: Color = s.get("col", UITokens.ACCENT)
		fx_canvas.draw_line(s["from"], s["to"], UITokens.with_alpha(sc, a * 0.85), 9.0 * a, true)
		fx_canvas.draw_line(s["from"], s["to"], UITokens.with_alpha(UITokens.TEXT, a), 3.2 * a, true)

	# 7b. Impacto radial no inimigo (anel + lascas) com atraso por golpe
	for imp in impact_fx:
		if float(imp.get("delay", 0.0)) > 0.0:
			continue
		var ia := clampf(float(imp["life"]), 0.0, 1.0)
		var ip: Vector2 = imp["pos"]
		var ic: Color = imp.get("col", UITokens.HP_ENEMY)
		var isz := float(imp.get("size", 1.0))
		var grow := 1.0 - ia
		fx_canvas.draw_circle(ip, 7.0 * ia * isz + 2.0, UITokens.with_alpha(UITokens.TEXT, ia * 0.9))
		fx_canvas.draw_arc(ip, 9.0 + grow * 42.0 * isz, 0.0, TAU, 28, UITokens.with_alpha(ic, ia * 0.85), 3.0 * ia + 0.6, true)
		for k in range(8):
			var ang := TAU * float(k) / 8.0 + grow * 0.7
			var r0 := 8.0 + grow * 16.0 * isz
			var r1 := r0 + 10.0 * ia * isz
			fx_canvas.draw_line(ip + Vector2(cos(ang), sin(ang)) * r0, ip + Vector2(cos(ang), sin(ang)) * r1,
				UITokens.with_alpha(ic, ia * 0.9), 2.4 * ia + 0.4, true)

	# A faixa de ação ocupa a folga abaixo dos PV. Mensagens de estado
	# têm prioridade. O dano fica junto da carta sem cobrir intenções.
	var casting := skill_cast_life > 0.0 and not banner_lbl.visible
	var damage := combo_dmg_total > 0 and combo_dmg_timer > 0.0
	var origin := _to_fx(_heroes_row) if _heroes_row != null else Vector2.ZERO
	var strip_x := origin.x + 16.0
	# Deixar a área da guarda livre enquanto o brasão e o placar estiverem visíveis.
	var strip_y := 5.0 if _vertical_cue else 61.0
	if casting:
		var sa := clampf(skill_cast_life * 2.0, 0.0, 1.0)
		var slide_x := strip_x - 14.0 * maxf(0.0, 1.0 - (1.25 - skill_cast_life) * 7.0)
		fx_canvas.draw_rect(Rect2(slide_x, strip_y, 300.0, 26.0), UITokens.with_alpha(UITokens.PLANE_VOID, 0.86 * sa))
		fx_canvas.draw_rect(Rect2(slide_x, strip_y, 3.0, 26.0), UITokens.with_alpha(skill_cast_color, sa))
		fx_canvas.draw_string(font, Vector2(slide_x + 12.0, strip_y + 18), skill_cast_banner, HORIZONTAL_ALIGNMENT_LEFT, 282, 14, UITokens.with_alpha(UITokens.TEXT, sa))
	if damage and not banner_lbl.visible:
		var da := clampf(combo_dmg_timer * 2.0, 0.0, 1.0)
		var badge_x := strip_x + 303.0
		fx_canvas.draw_rect(Rect2(badge_x, strip_y, 123.0, 26.0), UITokens.with_alpha(UITokens.PLANE_VOID, 0.86 * da))
		fx_canvas.draw_string(font, Vector2(badge_x, strip_y + 18), "%d DANO" % combo_dmg_total, HORIZONTAL_ALIGNMENT_CENTER, 123, 14 + int(combo_dmg_pop * 3.0), UITokens.with_alpha(UITokens.ACCENT_LIGHT, da))

	# Valores flutuantes ficam atrás da faixa para não cobrir as instruções.
	for f in floaters:
		var c: Color = f["color"]
		c.a = clampf(float(f["life"]), 0.0, 1.0)
		if f.has("caption"):
			continue
		var base_sz := 24 if bool(f.get("big", false)) else 18
		var sz := base_sz + int(float(f.get("pop", 0.0)) * 10.0)
		var pos := Vector2(float(f["x"]) - 70.0, float(f["y"]))
		var fart := String(f.get("art", ""))
		if fart != "":
			var ftex := ThemeUI.load_tex_safe("res://assets/status/%s.webp" % fart)
			if ftex != null:
				var isz := float(sz) + 6.0
				var ipos := Vector2(pos.x + 70.0 - isz * 0.5, pos.y - isz + 2.0)
				fx_canvas.draw_circle(ipos + Vector2(isz * 0.5, isz * 0.5), isz * 0.62, UITokens.with_alpha(UITokens.PLANE_VOID, c.a * 0.55))
				fx_canvas.draw_texture_rect(ftex, Rect2(ipos, Vector2(isz, isz)), false, c)
		for off518 in [Vector2(2, 0), Vector2(-2, 0), Vector2(0, 2), Vector2(0, -2)]:
			fx_canvas.draw_string(font, pos + off518, String(f["text"]), HORIZONTAL_ALIGNMENT_CENTER, 140, sz, UITokens.with_alpha(UITokens.PLANE_VOID, c.a * 0.9))
		fx_canvas.draw_string(font, pos, String(f["text"]), HORIZONTAL_ALIGNMENT_CENTER, 140, sz, c)


func _draw_captions() -> void:
	var font := ThemeDB.fallback_font
	for f in floaters:
		if not f.has("caption"):
			continue
		var tone: Color = f.color
		tone.a = smoothstep(0.0,0.32,float(f.life))
		var px := int(f.px)+roundi(3.0*float(f.pop))
		var at := Vector2(float(f.x)-95.0,float(f.y)).round()
		var caption := String(f.text)
		_caption_canvas.draw_string_outline(font,at,caption,HORIZONTAL_ALIGNMENT_CENTER,190,px,6,Color(0.04,0.015,0.055,tone.a))
		_caption_canvas.draw_string(font,at,caption,HORIZONTAL_ALIGNMENT_CENTER,190,px,tone)


# Camada dedicada ao Cut-In Cinematografico (acima de sheet_canvas e fly_canvas).
func _draw_cutin() -> void:
	if cutin_life <= 0.0 or cutin_canvas == null:
		return
	if _suppress_legacy_cutin and not cutin_hold:
		return
	var font := ThemeDB.fallback_font
	var vp_w := size.x if size.x > 100.0 else 1280.0
	var vp_h := size.y if size.y > 100.0 else 720.0
	var prog := clampf(1.0 - (cutin_life / maxf(0.05, cutin_max_life)), 0.0, 1.0)
	# Entrada rapida (0..0.16), permanencia nitida (0.16..0.74) e saida limpa (0.74..1.0).
	var ca := smoothstep(0.0, 0.16, prog) * (1.0 - smoothstep(0.74, 1.0, prog))
	var scale_h := clampf(vp_h / 720.0, 0.76, 1.18)
	var band_h := 156.0 * scale_h
	var band_y := clampf(vp_h * 0.16, 68.0, 140.0)
	if OS.get_cmdline_args().has("--debug-cutin") and int(prog * 100.0) % 10 == 0:
		print("CUTIN vp_w=", vp_w, " ca=", ca, " prog=", prog, " canvas=", cutin_canvas.size)
	# Escurecimento controlado do cenario atras da faixa para destacar a personagem e o titulo.
	cutin_canvas.draw_rect(Rect2(0.0, 0.0, vp_w, vp_h), UITokens.with_alpha(UITokens.PLANE_VOID, 0.34 * ca), true)
	cutin_canvas.draw_rect(Rect2(0.0, band_y, vp_w, band_h), UITokens.with_alpha(UITokens.PLANE_VOID, 0.94 * ca), true)
	# Linhas diagonais de velocidade dando movimento a faixa.
	for k in range(8):
		var lx := fmod((0.0 if GameState.reduced_motion else prog) * 640.0 + float(k) * 180.0, vp_w + 200.0) - 100.0
		cutin_canvas.draw_line(Vector2(lx, band_y + 2.0), Vector2(lx + 70.0, band_y + band_h - 2.0),
			UITokens.with_alpha(cutin_accent, 0.09 * ca), 2.0)
	# 5.18: motivo visual proprio de cada Suprema na faixa do cut-in.
	if not GameState.reduced_motion:
		match cutin_owner_id:
			"sera":  # linguas de chama violeta subindo
				for k in range(14):
					var fx518 := fmod(float(k) * 97.0 + prog * 260.0, vp_w)
					var fh := 26.0 + 30.0 * (0.5 + 0.5 * sin(prog * 18.0 + float(k) * 1.7))
					cutin_canvas.draw_line(Vector2(fx518, band_y + band_h), Vector2(fx518 + 8.0, band_y + band_h - fh), UITokens.with_alpha(cutin_accent, 0.35 * ca), 3.0)
			"rinne":  # runas/anéis de protecao concentricos
				for k in range(4):
					var rr := 34.0 + float(k) * 30.0 + prog * 46.0
					cutin_canvas.draw_arc(Vector2(vp_w * 0.72, band_y + band_h * 0.5), rr, prog * 2.2 + float(k), prog * 2.2 + float(k) + 4.2, 40, UITokens.with_alpha(cutin_accent, 0.30 * ca), 2.5)
			"kaelen":  # brasas ascendentes densas
				for k in range(26):
					var ex518 := fmod(float(k) * 61.0 + sin(float(k)) * 40.0, vp_w)
					var ey518 := band_y + band_h - fmod(prog * 300.0 + float(k) * 37.0, band_h)
					cutin_canvas.draw_circle(Vector2(ex518, ey518), 2.4, UITokens.with_alpha(cutin_accent, 0.55 * ca))
			"vex":  # cortes espectrais diagonais rapidos
				for k in range(7):
					var vx518 := fmod(float(k) * 173.0 + prog * 720.0, vp_w + 160.0) - 80.0
					cutin_canvas.draw_line(Vector2(vx518, band_y + band_h * 0.85), Vector2(vx518 + 90.0, band_y + band_h * 0.15), UITokens.with_alpha(cutin_accent, 0.40 * ca), 3.0)
	cutin_canvas.draw_line(Vector2(0.0, band_y), Vector2(vp_w, band_y), UITokens.with_alpha(cutin_accent, ca), 3.0)
	cutin_canvas.draw_line(Vector2(0.0, band_y + band_h), Vector2(vp_w, band_y + band_h), UITokens.with_alpha(UITokens.ACCENT_LIGHT, ca), 3.0)
	# Lua do eclipse brilhante ao fundo do cut-in.
	var p_w := 172.0 * scale_h
	var p_h := 212.0 * scale_h
	var slide := 44.0 * scale_h if GameState.reduced_motion else lerpf(-180.0, 44.0 * scale_h, smoothstep(0.0, 0.22, prog))
	cutin_canvas.draw_circle(Vector2(slide + p_w * 0.85, band_y + band_h * 0.5), 68.0 * scale_h, UITokens.with_alpha(cutin_accent, 0.30 * ca))
	cutin_canvas.draw_rect(Rect2(slide - 6.0, band_y - 26.0 * scale_h, p_w + 12.0, p_h + 8.0), UITokens.with_alpha(cutin_accent, 0.30 * ca), true)
	if cutin_tex != null:
		var crop := Rect2(Vector2.ZERO, cutin_tex.get_size())
		if cutin_tex is AtlasTexture:
			crop.size.x = crop.size.y * p_w / p_h
			crop.position.x = (cutin_tex.get_width() - crop.size.x) * 0.5
		cutin_canvas.draw_texture_rect_region(cutin_tex, Rect2(slide, band_y - 22.0 * scale_h, p_w, p_h), crop, UITokens.with_alpha(UITokens.TEXT, ca))
		cutin_canvas.draw_rect(Rect2(slide, band_y - 22.0 * scale_h, p_w, p_h), UITokens.with_alpha(UITokens.TEXT, 0.35 * ca), false, 2.0)
	if ego_seal_tex != null:
		var ssz := 50.0 * scale_h
		var seal_pos := Vector2(slide + p_w - ssz - 8.0, band_y + band_h - ssz - 6.0)
		cutin_canvas.draw_circle(seal_pos + Vector2(ssz * 0.5, ssz * 0.5), ssz * 0.56, UITokens.with_alpha(UITokens.PLANE_VOID, 0.94 * ca))
		cutin_canvas.draw_texture_rect(ego_seal_tex, Rect2(seal_pos, Vector2(ssz, ssz)), false, UITokens.with_alpha(UITokens.TEXT, ca))
	# 5.26: segundo protagonista entra pela direita; energia converge
	# entre os dois retratos (linhas das duas cores ate o centro da faixa).
	if cutin_tex2 != null:
		var slide2 := vp_w - p_w - 44.0 * scale_h if GameState.reduced_motion else lerpf(vp_w + 60.0, vp_w - p_w - 44.0 * scale_h, smoothstep(0.05, 0.27, prog))
		cutin_canvas.draw_circle(Vector2(slide2 + p_w * 0.15, band_y + band_h * 0.5), 68.0 * scale_h, UITokens.with_alpha(cutin_accent2, 0.30 * ca))
		cutin_canvas.draw_rect(Rect2(slide2 - 6.0, band_y - 26.0 * scale_h, p_w + 12.0, p_h + 8.0), UITokens.with_alpha(cutin_accent2, 0.30 * ca), true)
		var crop2 := Rect2(Vector2.ZERO, cutin_tex2.get_size())
		if cutin_tex2 is AtlasTexture:
			crop2.size.x = crop2.size.y * p_w / p_h
			crop2.position.x = (cutin_tex2.get_width() - crop2.size.x) * 0.5
		cutin_canvas.draw_texture_rect_region(cutin_tex2, Rect2(slide2, band_y - 22.0 * scale_h, p_w, p_h), crop2, UITokens.with_alpha(UITokens.TEXT, ca))
		cutin_canvas.draw_rect(Rect2(slide2, band_y - 22.0 * scale_h, p_w, p_h), UITokens.with_alpha(UITokens.TEXT, 0.35 * ca), false, 2.0)
		if not GameState.reduced_motion:
			var conv := Vector2(vp_w * 0.5, band_y + band_h * 0.5)
			for k in range(5):
				var off_y := (float(k) - 2.0) * 16.0 * scale_h
				var a1 := Vector2(slide + p_w, band_y + band_h * 0.5 + off_y)
				var a2 := Vector2(slide2, band_y + band_h * 0.5 + off_y)
				cutin_canvas.draw_line(a1, a1.lerp(conv, smoothstep(0.18, 0.5, prog)), UITokens.with_alpha(cutin_accent, 0.45 * ca), 2.5)
				cutin_canvas.draw_line(a2, a2.lerp(conv, smoothstep(0.18, 0.5, prog)), UITokens.with_alpha(cutin_accent2, 0.45 * ca), 2.5)
			cutin_canvas.draw_circle(conv, (6.0 + 10.0 * smoothstep(0.45, 0.65, prog)) * scale_h, UITokens.with_alpha(UITokens.ACCENT_LIGHT, 0.5 * ca * smoothstep(0.45, 0.65, prog)))
	var tx_end := slide + p_w + 26.0 * scale_h
	var tx := tx_end if GameState.reduced_motion else lerpf(tx_end + 96.0, tx_end, smoothstep(0.0, 0.24, prog))
	var f_owner := maxi(11, int(round(13.0 * scale_h)))
	var f_title := maxi(22, int(round(32.0 * scale_h)))
	var f_sub := maxi(13, int(round(16.0 * scale_h)))
	cutin_canvas.draw_string(font, Vector2(tx, band_y + 40.0 * scale_h), cutin_owner_short + ("  +  " + cutin_owner_short2 if cutin_owner_short2 != "" else ""), HORIZONTAL_ALIGNMENT_LEFT, vp_w - tx - 24.0, f_owner,
		UITokens.with_alpha(cutin_accent, ca))
	cutin_canvas.draw_string(font, Vector2(tx, band_y + 84.0 * scale_h), cutin_title, HORIZONTAL_ALIGNMENT_LEFT, vp_w - tx - 24.0, f_title, UITokens.with_alpha(UITokens.ACCENT, ca))
	cutin_canvas.draw_string(font, Vector2(tx + 2.0, band_y + 120.0 * scale_h), cutin_sub, HORIZONTAL_ALIGNMENT_LEFT, vp_w - tx - 24.0, f_sub, UITokens.with_alpha(UITokens.TEXT, 0.92 * ca))



# ==============================================================================
# MODAL DE EPIFANIA (ESCOLHA DE UPGRADE DINAMICO EM COMBATE)
# ==============================================================================
func _build_epiphany_modal() -> void:
	epiphany_modal = PanelContainer.new()
	epiphany_modal.visible = false
	epiphany_modal.z_index = 51
	epiphany_modal.set_anchors_and_offsets_preset(PRESET_CENTER)
	epiphany_modal.custom_minimum_size = Vector2(620, 300)
	epiphany_modal.offset_left=-312
	epiphany_modal.offset_right=312
	epiphany_modal.offset_top=-152
	epiphany_modal.offset_bottom=152
	epiphany_modal.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_VOID, 0.985)))
	add_child(epiphany_modal)


func _open_epiphany_choice(card_ref: Dictionary) -> void:
	if epiphany_modal.visible:
		return
	_epiphany_claimed = false
	_pulse_hero_emotion(String(card_ref.get("owner", "neutral")), "epiphany_t", 1.4)
	for c in epiphany_modal.get_children():
		c.queue_free()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	epiphany_modal.add_child(vb)

	var h := Label.new()
	h.text = "✦ EPIFANIA DESPERTA: %s ✦" % String(card_ref["name"])
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", UITokens.FONT_UNIT)
	h.add_theme_color_override("font_color", UITokens.ACCENT)
	vb.add_child(h)

	var sub := Label.new()
	sub.text = "Escolha uma mutação para esta carta durante o restante do combate:"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", UITokens.FONT_BODY)
	sub.add_theme_color_override("font_color", UITokens.TEXT_2)
	vb.add_child(sub)

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 12)
	vb.add_child(body)

	var art_path := "res://assets/cards/%s.webp" % String(card_ref.get("id", ""))
	if ResourceLoader.exists(art_path):
		var art_panel := PanelContainer.new()
		art_panel.custom_minimum_size = Vector2(110, 165)
		var ast := StyleBoxFlat.new()
		ast.bg_color = UITokens.with_alpha(UITokens.PLANE_VOID, 1.0)
		ast.border_color = Color(UITokens.TEXT_3.r, UITokens.TEXT_3.g, UITokens.TEXT_3.b, 0.35)
		ast.set_border_width_all(1)
		ast.set_corner_radius_all(UITokens.RADIUS)
		ast.set_content_margin_all(2.0)
		art_panel.add_theme_stylebox_override("panel", ast)
		var art := TextureRect.new()
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.texture = ThemeUI.load_tex_safe(art_path)
		art_panel.add_child(art)
		body.add_child(art_panel)

	var opt_vb := VBoxContainer.new()
	opt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_vb.add_theme_constant_override("separation", 8)
	body.add_child(opt_vb)

	var opts := [
		{"label": "⚔ Poder Desperto: +5 de Dano ou +5 de Escudo nesta carta", "kind": "power"},
		{"label": "🃏 Fluxo Rápido: Esta carta passa a comprar +1 carta ao ser jogada", "kind": "draw"},
		{"label": "🌙 Mente Lúcida: Jogar esta carta reduz 10 de Estresse do grupo", "kind": "calm"}
	]
	for o in opts:
		var b := Button.new()
		b.custom_minimum_size = Vector2(0, 42)
		b.text = String(o["label"])
		# Escolhas iguais: fio neutro (o ouro e do CTA e do titulo da epifania).
		ThemeUI.style_button(b, UITokens.PLANE_VOID)
		var k := String(o["kind"])
		b.disabled = true
		b.pressed.connect(func():
			if _epiphany_claimed or not epiphany_modal.visible:
				return
			_epiphany_claimed = true
			_battle_sound("chime")
			if k == "power":
				if int(card_ref.get("damage", 0)) > 0:
					card_ref["damage"] = int(card_ref["damage"]) + 5
				else:
					card_ref["shield"] = int(card_ref.get("shield", 0)) + 5
				card_ref["desc"] = String(card_ref["desc"]) + " [+5 Epifania]"
			elif k == "draw":
				card_ref["draw"] = int(card_ref.get("draw", 0)) + 1
				card_ref["desc"] = String(card_ref["desc"]) + " [+1 Compra]"
			else:
				card_ref["stress_all"] = int(card_ref.get("stress_all", 0)) - 10
				card_ref["desc"] = String(card_ref["desc"]) + " [-10 Estresse]"
			epiphany_modal.visible = false
			_sync_modal_shade()
			_refresh_ui()
		)
		opt_vb.add_child(b)

	epiphany_modal.visible = true
	_sync_modal_shade()
	# Mesma entrada do painel de recompensa: o modal nao aparece estalado.
	epiphany_modal.modulate = UITokens.with_alpha(UITokens.TEXT, 0.0)
	var ep_tw := epiphany_modal.create_tween()
	ep_tw.tween_property(epiphany_modal, "modulate:a", 1.0, 0.18)
	# 5.93.1 (D07): opcoes so clicaveis quando legiveis.
	ep_tw.tween_callback(func():
		for n in epiphany_modal.find_children("*", "Button", true, false):
			(n as Button).disabled = false
	)


# ==============================================================================
# MODAL DE RECOMPENSAS POS-BATALHA
# ==============================================================================
func _build_reward_modal() -> void:
	reward_modal = PanelContainer.new()
	reward_modal.visible = false
	reward_modal.z_index = 51
	reward_modal.set_anchors_and_offsets_preset(PRESET_CENTER)
	reward_modal.custom_minimum_size = Vector2(780, 500)
	reward_modal.offset_left=-392
	reward_modal.offset_right=392
	reward_modal.offset_top=-248
	reward_modal.offset_bottom=248
	# Vidro de void, fio neutro: o ouro fica so no titulo da vitoria.
	reward_modal.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_VOID, 0.985)))
	# Veu atras dos modais: o palco tem nome de heroi e barra de inimigo bem no
	# meio do painel. Sem ele o texto da recompensa competia com o que havia
	# atras. Mesmo veu do painel de pilhas, mas compartilhado pelos tres modais.
	modal_shade = ColorRect.new()
	modal_shade.visible = false
	modal_shade.z_index = 50
	modal_shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	modal_shade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.72)
	modal_shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(modal_shade)
	add_child(reward_modal)


func _emit_battle_finished_once(won: bool) -> void:
	if _battle_finish_sent:
		return
	_battle_finish_sent = true
	battle_finished.emit(won)


func _open_reward_modal() -> void:
	# 5.93.1 (D07): concessoes da recompensa acontecem uma unica vez.
	if _reward_granted:
		return
	_reward_granted = true
	_reward_claimed = false
	for c in reward_modal.get_children():
		c.queue_free()

	var shard_gain := 48 if room_type == "elite" else 28
	var ash_gain := 22 if room_type == "elite" else 10
	GameState.shards += shard_gain
	GameState.award_ash(ash_gain)
	var gift_txt := ""
	if room_type == "elite" or randf() < 0.70:
		var gid := GameState.grant_random_gift()
		gift_txt = "
Presente para a cidade: %s" % TownDB.get_gift(gid)["name"]
	var relic_txt := ""
	if room_type == "elite":
		var rpool: Array = []
		for rk in TownDB.RELICS.keys():
			if not GameState.relics.has(rk):
				rpool.append(rk)
		if not rpool.is_empty():
			var rid := String(rpool[randi() % rpool.size()])
			GameState.add_relic(rid)
			relic_txt = "\n◈ Relíquia obtida: %s — %s" % [TownDB.RELICS[rid]["name"], TownDB.RELICS[rid]["desc"]]

	hud_dirty.emit()

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER # 5.57: respiro dividido
	vb.add_theme_constant_override("separation", 8)
	reward_modal.add_child(vb)

	var h := Label.new()
	h.text = "COMBATE VENCIDO!"
	h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	h.add_theme_font_size_override("font_size", UITokens.FONT_TITLE)
	h.add_theme_color_override("font_color", UITokens.ACCENT)
	ThemeUI.header(h, UITokens.FONT_TITLE, UITokens.ACCENT)
	vb.add_child(h)

	var info := Label.new()
	info.text = "+%d Estilhaços   •   +%d ✦ Cinzas de Memória%s%s\n\nEscolha 1 carta para adicionar ao baralho (ou pule):" % [shard_gain, ash_gain, gift_txt, relic_txt]
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", UITokens.FONT_BODY)
	vb.add_child(info)

	var cards_hb := HBoxContainer.new()
	# Altura pelo conteudo: 258 fixo deixava 68 px de vazio sob o texto.
	cards_hb.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cards_hb.add_theme_constant_override("separation", 12)
	vb.add_child(cards_hb)

	var choices := CardDB.get_reward_choices(GameState.selected_squad, 3)
	for rc in choices:
		var ch_info := TownDB.get_character(String(rc["owner"]))
		var accent: Color = ch_info.get("accent", UITokens.ARCANE)
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		# O conteudo da carta usa ancoras (PRESET_FULL_RECT) e nao soma altura
		# minima; a altura do botao tem que ser explicita ou o texto transborda.
		btn.custom_minimum_size = Vector2(205, 240)
		ThemeUI.style_button(btn, UITokens.PLANE_VOID, ThemeUI.heraldic(accent))

		var rvb := VBoxContainer.new()
		rvb.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		rvb.offset_left=8
		rvb.offset_right=-8
		rvb.offset_top=8
		rvb.offset_bottom=-8
		rvb.add_theme_constant_override("separation", 4)
		rvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(rvb)

		var art_c := "res://assets/cards/%s.webp" % String(rc.get("id", ""))
		if ResourceLoader.exists(art_c):
			var cart := TextureRect.new()
			# A arte e o argumento da escolha: ocupa metade da carta. Em 64 px
			# sobrava um rodape vazio de 90 px embaixo do texto.
			cart.custom_minimum_size = Vector2(0, 128)
			cart.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			cart.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			cart.texture = ThemeUI.load_tex_safe(art_c)
			cart.mouse_filter = Control.MOUSE_FILTER_IGNORE
			rvb.add_child(cart)

		var rname := Label.new()
		rname.text = String(rc["name"])
		rname.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rname.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rname.add_theme_font_size_override("font_size", UITokens.FONT_BODY)
		rname.add_theme_color_override("font_color", Color.WHITE)
		rname.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rvb.add_child(rname)

		var rcost := Label.new()
		rcost.text = "%s • %d PA" % [ch_info.get("short", ""), int(rc["cost"])]
		rcost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rcost.add_theme_font_size_override("font_size", UITokens.FONT_META)
		rcost.add_theme_color_override("font_color", ThemeUI.heraldic(accent).lightened(0.18))
		rcost.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rvb.add_child(rcost)

		var rdesc := Label.new()
		rdesc.text = String(rc["desc"])
		rdesc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rdesc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		rdesc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		rdesc.add_theme_font_size_override("font_size", UITokens.FONT_BODY)
		rdesc.add_theme_color_override("font_color", UITokens.TEXT_2)
		rdesc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rvb.add_child(rdesc)

		var picked: Dictionary = rc
		btn.disabled = true
		btn.pressed.connect(func():
			if _reward_claimed or not reward_modal.visible:
				return
			_reward_claimed = true
			_battle_sound("card_play")
			GameState.run_deck.append(picked)
			reward_modal.visible = false
			_sync_modal_shade()
			if hand_area != null:
				hand_area.visible = true
			_emit_battle_finished_once(true)
		)
		cards_hb.add_child(btn)
		# Entrada escalonada: as cartas de recompensa surgem uma a uma em vez de
		# aparecerem todas prontas no instante em que o painel abre.
		var card_i := cards_hb.get_child_count() - 1
		btn.modulate = UITokens.with_alpha(UITokens.TEXT, 0.0)
		btn.scale = Vector2(0.90, 0.90)
		btn.pivot_offset = Vector2(102, 129)
		var card_tw := btn.create_tween()
		card_tw.tween_interval(0.07 * float(card_i))
		card_tw.set_parallel(true)
		card_tw.tween_property(btn, "modulate:a", 1.0, 0.20)
		card_tw.tween_property(btn, "scale", Vector2.ONE, 0.26).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		# 5.93.1 (D07): carta so clicavel quando legivel.
		card_tw.chain().tween_callback(btn.set_disabled.bind(false))

	var skip := Button.new()
	skip.custom_minimum_size = Vector2(200, 42)
	skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	skip.text = "Pular Recompensa de Carta"
	ThemeUI.style_button(skip, UITokens.PLANE_VOID)
	skip.pressed.connect(func():
		if _reward_claimed or not reward_modal.visible:
			return
		_reward_claimed = true
		reward_modal.visible = false
		_sync_modal_shade()
		if hand_area != null:
			hand_area.visible = true
		_emit_battle_finished_once(true)
	)
	vb.add_child(skip)

	reward_modal.visible = true
	_sync_modal_shade()
	reward_modal.modulate = UITokens.with_alpha(UITokens.TEXT, 0.0)
	var modal_tw := reward_modal.create_tween()
	modal_tw.tween_property(reward_modal, "modulate:a", 1.0, 0.18)
	# A mão fica por cima do painel (z-order do hand_area); esconde durante a escolha.
	if hand_area != null:
		hand_area.visible = false
	reward_modal.move_to_front()


func _build_help_modal() -> void:
	help_modal = PanelContainer.new()
	help_modal.visible = false
	help_modal.z_index = 51
	help_modal.set_anchors_and_offsets_preset(PRESET_CENTER)
	help_modal.custom_minimum_size = Vector2(640, 380)
	help_modal.offset_left=-320
	help_modal.offset_right=320
	help_modal.offset_top=-192
	help_modal.offset_bottom=192
	help_modal.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_VOID, 0.985)))
	add_child(help_modal)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	help_modal.add_child(vb)

	var t := Label.new()
	t.text = "GUIA TÁTICO" # 5.49 sem referencia a outro jogo na UI
	t.add_theme_font_size_override("font_size", UITokens.FONT_UNIT)
	t.add_theme_color_override("font_color", UITokens.TEXT)
	vb.add_child(t)

	var b := Label.new()
	b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b.text = "• Cartas (1–8 ou clique) consomem PA (Pontos de Ação). Cartas com ✦ EPIFANIA custam 0 PA e evoluem no ato!\n• Inspeção: passe o mouse, use ←/→ ou toque e segure — a carta em foco mostra custo, alvo, dano, escudo, Estresse real e a reação inimiga iminente. Soltar o toque não joga a carta.\n• Supremas (Q/W/E ou retratos à esquerda) consomem EP (Pontos de Ego, 0–7), carregado ao jogar cartas e abater inimigos.\n• Contador de Ação Inimigo (❖ vermelho): reduz em 1 a cada carta jogada — ao zerar, o inimigo reage imediatamente!\n• Tenacidade (barra ciano sob o PV inimigo): quebrá-la deixa o inimigo EXPOSTO (+50% de dano recebido e atrasa o inimigo em +2 ações).\n• Colapso e Reconstrução Mental: aos 100 de Estresse a Suprema trava; jogue 2 Ecos do Pesadelo para despertar Reconstrução Mental (+12 PV e -2 EP na Suprema). Os Ecos são repostos no início da próxima luta.\n• Esc fecha Guia, pilhas ou baralho quando a camada é dispensável; Espaço/Enter encerra o turno só quando nenhum modal está aberto."
	vb.add_child(b)

	var cl := Button.new()
	cl.custom_minimum_size = Vector2(140, 42)
	cl.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	cl.text = "Fechar"
	ThemeUI.style_button(cl, UITokens.PLANE_VOID)
	cl.pressed.connect(func(): _set_help_visible(false))
	vb.add_child(cl)
