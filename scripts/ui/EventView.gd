extends Control

signal room_finished
signal hud_dirty

const EVENTS := [
	{
		"title": "Santuário da Chama Apagada",
		"art": "res://assets/events/santuario_chama.webp",
		"text": "Nos escombros da Espiral, um braseiro negro ainda guarda fagulhas do antigo farol. Uma voz feminina ecoa dentro das mentes ancoradas, oferecendo força em troca de uma lembrança.",
		"choices": [
			{"label": "Aceitar o Sussurro Sombrio (+Carta 'Sussurro da Maré', +15 Estresse no esquadrão)", "kind": "dark_card"},
			{"label": "Reavivar a brasa com calma (-25 Estresse em todos, +15 PV)", "kind": "calm"},
			{"label": "Saquear os ofertórios (+45 Estilhaços e 1 Presente)", "kind": "loot"}
		]
	},
	{
		"title": "O Relicário Partido",
		"art": "res://assets/events/relicario_partido.webp",
		"text": "Um cavaleiro da antiga Vigília jaz petrificado contra um monolito. Em seus dedos fechados brilha uma relíquia intacta, mas uma névoa corrosiva protege o corpo.",
		"choices": [
			{"label": "Forçar a mão de pedra (-14 PV do esquadrão, ganha 1 Relíquia aleatória; se já tiver todas, +80 Estilhaços)", "kind": "relic_hp"},
			{"label": "Prestar respeito e recolher os pertences (+35 Estilhaços, +1 Presente)", "kind": "loot_small"},
			{"label": "Seguir adiante sem arriscar (Sem penalidade)", "kind": "leave"}
		]
	},
	{
		"title": "Espelho de Véspera",
		"art": "res://assets/events/espelho_kurogane.webp",
		"text": "Um espelho d'água reflete a Cidade-Farol não como ela é hoje, mas em ruínas — e seus companheiros encaram reflexos distorcidos de si mesmos.",
		"choices": [
			{"label": "Encarar o reflexo junto ao grupo (Aprimora a primeira carta elegível do baralho, +12 Estresse)", "kind": "upgrade_stress"},
			{"label": "Desviar o olhar e beber da borda (+24 PV do esquadrão)", "kind": "heal"},
			{"label": "Quebrar a superfície (+55 Estilhaços, +10 Estresse)", "kind": "shards_stress"}
		]
	},
	{
		"title": "Poço das Moedas Afogadas",
		"art": "res://assets/events/poco_moedas.webp",
		"text": "Um poço sela o tesouro de uma caravana afogada. As moedas brilham no fundo escuro, e mãos pálidas esperam para negociar.",
		"choices": [
			{"label": "Atirar 40 Estilhaços e esperar a oferenda (+1 Relíquia aleatória; se já tiver todas, +80 Estilhaços)", "kind": "pay_relic"},
			{"label": "Beber da água negra (+30 PV, -10 Estresse no esquadrão)", "kind": "heal_big"},
			{"label": "Deixar o poço em paz (Sem penalidade)", "kind": "leave"}
		]
	},
	{
		"title": "Cisterna dos Ecos",
		"story_id": "cistern",
		"art": "res://assets/events/cisterna_ecos.webp",
		"text": "Uma cisterna alagada repete as últimas memórias de quem caiu ali. Os ecos reconhecem você — e não querem ficar sozinhos.",
		"choices": [
			{"label": "Mergulhar nos ecos (+30 Cinzas de Memória, +12 Estresse)", "kind": "ash_stress"},
			{"label": "Respirar fundo e silenciar as vozes (-20 Estresse)", "kind": "calm_small"},
			{"label": "Recolher oferendas da água rasa (+35 Estilhaços, +1 Presente)", "kind": "loot_small"}
		]
	},
	{
		"title": "A Forja Quebrada",
		"art": "res://assets/events/forja_quebrada.webp",
		"text": "O ferreiro morto ainda martela brasas frias. Sem mestre, cada golpe parece oferecer o que falta — por um preço.",
		"choices": [
			{"label": "Reparar uma carta na bigorna (-10 PV do esquadrão, aprimora a primeira carta elegível)", "kind": "upgrade_hp"},
			{"label": "Aquecer as mãos na brasa (+20 PV do esquadrão)", "kind": "heal_mid"},
			{"label": "Pilhar as ferramentas (+35 Estilhaços, +1 Presente)", "kind": "loot_small"}
		]
	},
	{
		"title": "A Ponte de Ossos",
		"art": "res://assets/events/ponte_ossos.webp",
		"text": "Uma ponte de costelas cruza o vazio sob Véspera. Cada passo range como uma promessa antiga, e a lanterna apagada no meio balança sozinha.",
		"choices": [
			{"label": "Cruzar devagar, testando cada vértebra (+6 PV Máx. permanente nesta incursão)", "kind": "max_hp"},
			{"label": "Arrancar ossos para vender (+55 Estilhaços, +10 Estresse)", "kind": "shards_stress"},
			{"label": "Contornar pela borda do abismo (Sem penalidade)", "kind": "leave"}
		]
	},
	{
		"title": "O Coro Submerso",
		"art": "res://assets/events/coro_submerso.webp",
		"text": "Sob a capela alagada, afogados cantam em uníssono. A água conduz o lamento até seus ossos, e é difícil lembrar por que você entrou.",
		"choices": [
			{"label": "Silenciar o coro com uma prece (-20 Estresse)", "kind": "calm_small"},
			{"label": "Cantar junto até o fim (+30 Cinzas de Memória, +12 Estresse)", "kind": "ash_stress"},
			{"label": "Destilar uma memória na água (remove a carta não aprimorada mais barata; sem elegível, +15 PV)", "kind": "remove_card"}
		]
	},
	{
		"title": "O Trono Vazio",
		"art": "res://assets/events/trono_vazio.webp",
		"act": 2,
		"text": "Uma coroa de ferro flutua sobre o trono de coral e ossos. As estátuas ajoelhadas parecem esperar que alguém ocupe o lugar — e a coroa inclina-se na sua direção.",
		"choices": [
			{"label": "Sentar e aceitar o peso da coroa (+1 Relíquia — ou +80 Estilhaços se já tiver todas —, +15 Estresse)", "kind": "relic_stress"},
			{"label": "Arrancar coral e joias do trono (+55 Estilhaços, +10 Estresse)", "kind": "shards_stress"},
			{"label": "Recusar o trono e seguir (Sem penalidade)", "kind": "leave"}
		]
	},
	{
		"title": "A Maré que Pensa",
		"art": "res://assets/events/mare_pensa.webp",
		"act": 2,
		"text": "Uma parede de água suspensa observa você com olhos antigos. Cada pensamento seu ondula na superfície, e a maré parece responder.",
		"choices": [
			{"label": "Deixar a maré ler seus pensamentos (-20 Estresse, +15 PV)", "kind": "calm_heal"},
			{"label": "Mergulhar de cabeça na maré (+40 Cinzas de Memória, -8 PV)", "kind": "ash_hp"},
			{"label": "Recuar sem virar as costas (Sem penalidade)", "kind": "leave"}
		]
	},
	{
		"title": "A Procissão de Sal",
		"art": "res://assets/events/procissao_sal.webp",
		"act": 2,
		"text": "Uma fila de figuras de sal caminha em silêncio para o mar. As lanternas ciano balançam no ritmo do cortejo, e nenhuma delas tem olhos — só sal.",
		"choices": [
			{"label": "Marchar junto até a beira do mar (-20 Estresse, +15 PV)", "kind": "calm_heal"},
			{"label": "Roubar a oferenda da procissão (-14 PV, +1 Relíquia; se já tiver todas, +80 Estilhaços)", "kind": "relic_hp"},
			{"label": "Dispersar o sal com a lâmina (+55 Estilhaços, +10 Estresse)", "kind": "shards_stress"}
		]
	},
	{
		"title": "O Leiloeiro Cego",
		"art": "res://assets/events/leiloeiro_cego.webp",
		"text": "Um leiloeiro vendado ergue três artefatos sobre o balcão. Não há compradores vivos — só placas que se erguem sozinhas na penumbra.",
		"choices": [
			{"label": "Ofertar 40 Estilhaços pela relíquia (+1 Relíquia aleatória; se já tiver todas, +80 Estilhaços)", "kind": "pay_relic"},
			{"label": "Vender uma lembrança (+30 Cinzas de Memória, +12 Estresse)", "kind": "ash_stress"},
			{"label": "Sair antes do martelo (Sem penalidade)", "kind": "leave"}
		]
	},
	{
		"title": "O Farol Afogado",
		"art": "res://assets/events/farol_afogado.webp",
		"act": 2,
		"text": "No fundo da enseada, um farol arde debaixo d'água. A cada volta, o facho ilumina uma Véspera que ainda não afundou.",
		"choices": [
			{"label": "Alimentar o facho com uma lembrança (+30 Esperança para Véspera, +10 Estresse)", "kind": "hope_stress"},
			{"label": "Mergulhar na luz morna (-20 Estresse, +15 PV)", "kind": "calm_heal"},
			{"label": "Arrancar o cristal que sustenta a chama (+70 Estilhaços, -15 Esperança)", "kind": "hope_trade"}
		]
	}
]

var ev_data: Dictionary
var result_lbl: Label
var choices_vb: VBoxContainer
var done_btn: Button
var _frame_cnt: int = 0
var _screenshot_done: bool = false
var _resolved: bool = false # 5.93.1 (D07)
var _finished: bool = false


func _ready() -> void:
	if GameState.cli_event_index >= 0 and GameState.cli_event_index < EVENTS.size():
		ev_data = EVENTS[GameState.cli_event_index]
	else:
		var act_pool := _pool_for_act()
		var pool_ev: Array = []
		for idx in act_pool:
			if not GameState.run_event_seen.has(idx):
				pool_ev.append(idx)
		if pool_ev.is_empty():
			GameState.run_event_seen.clear()
			pool_ev = act_pool
		var pick := int(pool_ev[randi() % pool_ev.size()])
		GameState.run_event_seen.append(int(pick))
		ev_data = EVENTS[pick]
	ev_data = _story_context(ev_data)
	_build_ui()


func _story_context(event: Dictionary) -> Dictionary:
	# O sorteio, o identificador da sala e as opções continuam os do evento.
	# A galeria pode surgir antes da própria descoberta da rua subterrânea.
	if event.get("story_id", "") != "cistern" or GameState.current_act != 1 or GameState.lantern_stage.is_empty():
		return event
	var copy := event.duplicate()
	if GameState.lantern_stage == "lit":
		copy.title = "A galeria das vozes"
		copy.text = "A alça de cobre bate duas vezes. Na água rasa, os ecos repetem as batidas até o fundo da galeria. A grade está fechada."
	else:
		copy.title = "O canal da Cisterna"
		copy.text = "Do outro lado da grade, o sal desenha quatro vidros. As oferendas seguem pela água rasa, em direção à rua que você marcou no mapa."
		if GameState.cistern_stage == "done":
			copy.text = "A água já desceu um palmo. Uma xícara azul e branca passa entre as oferendas, de boca pra cima. Está vazia."
		elif GameState.council_stage == "done":
			var echo := "Uma cadeira raspa na pedra. A voz de Nina pede mais um lugar." if GameState.watch_plan == "escort" else "Uma luz acende debaixo da água. A janela em frente responde."
			copy.text = echo + " Do outro lado da grade, as oferendas seguem pela rua submersa."
	return copy


# Eventos marcados com "act" so aparecem naquele ato; os sem "act" valem nos dois.
func _pool_for_act() -> Array:
	var out: Array = []
	for idx in range(EVENTS.size()):
		var ev_act := int(EVENTS[idx].get("act", 0))
		if ev_act != 0 and ev_act != GameState.current_act:
			continue
		out.append(idx)
	return out


func _process(_delta: float) -> void:
	_frame_cnt += 1
	if GameState.cli_screenshot_target != "" and not _screenshot_done and _frame_cnt >= 20:
		_screenshot_done = true
		_capture_screenshot()


func _capture_screenshot() -> void:
	var out := GameState.cli_screenshot_target
	GameState.cli_screenshot_target = ""
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(out)
	get_tree().quit()


func _build_ui() -> void:
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	# O fundo segue o ato do evento: um evento do Ato 2 aberto por hook nao
	# deve aparecer sobre o cenario carmesim do Ato 1.
	bg.texture = ThemeUI.act_background(int(ev_data.get("act", GameState.current_act)))
	add_child(bg)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	# Veu de void: a arte do encontro atravessa em vez de sumir sob a chapa.
	shade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.62)
	add_child(shade)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(1000, 432) # 5.65: menos vazio sob as opcoes
	panel.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_VOID, 0.90)))
	center.add_child(panel)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	panel.add_child(hb)

	# Ilustracao do evento: ocupa a coluna esquerda e ajuda a vender o clima
	# antes do jogador ler as escolhas.
	var art_frame := PanelContainer.new()
	art_frame.custom_minimum_size = Vector2(330, 0)
	# Fio neutro de 1 px: a moldura nao e um segundo idioma, e a mesma do resto.
	art_frame.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_VOID, 0.55),
		UITokens.with_alpha(UITokens.TEXT_3, 0.35)))
	hb.add_child(art_frame)

	var art := TextureRect.new()
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.texture = ThemeUI.load_tex_safe(String(ev_data.get("art", "")))
	# 5.65: poco_moedas e ponte_ossos sao o mesmo arquivo (hash identico);
	# enquanto a arte propria do Poco nao existe (ASSETS_NECESSARIOS.md),
	# recorte inferior aproximado + veu esverdeado diferenciam a leitura.
	if String(ev_data.get("art", "")).ends_with("poco_moedas.webp") and art.texture != null:
		var atlas := AtlasTexture.new()
		atlas.atlas = art.texture
		var ts := art.texture.get_size()
		atlas.region = Rect2(ts.x * 0.18, ts.y * 0.42, ts.x * 0.64, ts.y * 0.58)
		art.texture = atlas
		art.modulate = Color(0.52, 0.76, 0.70)
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	art_frame.add_child(art)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.alignment = BoxContainer.ALIGNMENT_CENTER # 5.47: sem vazio sob opcoes
	vb.add_theme_constant_override("separation", 14)
	hb.add_child(vb)

	var tag := Label.new()
	tag.text = "EVENTO SOMBRIO DA ESPIRAL"
	tag.add_theme_font_size_override("font_size", 13)
	tag.add_theme_color_override("font_color", UITokens.TEXT_2)
	vb.add_child(tag)

	var title := Label.new()
	title.text = String(ev_data["title"])
	ThemeUI.header(title, 26, UITokens.TEXT)
	vb.add_child(title)

	var desc := Label.new()
	desc.text = String(ev_data["text"])
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.add_theme_font_size_override("font_size", 16)
	desc.add_theme_color_override("font_color", UITokens.TEXT_2)
	vb.add_child(desc)

	choices_vb = VBoxContainer.new()
	choices_vb.add_theme_constant_override("separation", 10)
	vb.add_child(choices_vb)

	for ch in ev_data["choices"]:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 48)
		btn.text = String(ch["label"])
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ThemeUI.style_button(btn)
		var kind := String(ch["kind"])
		if kind == "pay_relic" and GameState.shards < 40:
			btn.disabled = true
			btn.text = String(ch["label"]) + "  — faltam Estilhaços"
		if (kind == "upgrade_stress" or kind == "upgrade_hp") and _first_upgradeable() < 0:
			# 5.93.1 (D08): sem carta elegivel a escolha nao cobra custo.
			btn.disabled = true
			btn.text = String(ch["label"]) + "  — sem carta elegível"
		btn.pressed.connect(func(): _resolve(kind))
		choices_vb.add_child(btn)

	result_lbl = Label.new()
	result_lbl.visible = false
	result_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	result_lbl.add_theme_font_size_override("font_size", 16)
	result_lbl.add_theme_color_override("font_color", UITokens.TEXT)
	vb.add_child(result_lbl)

	done_btn = Button.new()
	done_btn.visible = false
	done_btn.custom_minimum_size = Vector2(220, 46)
	done_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	done_btn.text = "Voltar ao Mapa"
	# CTA unico do encontro.
	ThemeUI.role_button(done_btn, true)
	done_btn.pressed.connect(func():
		if _finished:
			return
		_finished = true
		done_btn.disabled = true
		room_finished.emit()
	)
	vb.add_child(done_btn)


func _first_upgradeable() -> int:
	for i in range(GameState.run_deck.size()):
		if not bool(GameState.run_deck[i].get("upgraded", false)) and not bool(GameState.run_deck[i].get("trauma", false)):
			return i
	return -1


func _char_short(cid: String) -> String:
	return String(TownDB.get_character(cid).get("short", cid))


# 5.93.1 (D08): anuncia o Estresse real (mitigado/clampado) e o Colapso.
func _stress_gain_text(amount: int) -> String:
	var deltas: Array = []
	var collapsed: Array = []
	for cid in GameState.selected_squad:
		var k := String(cid)
		deltas.append(GameState.preview_stress_delta(k, amount))
		if GameState.add_stress(k, amount):
			collapsed.append(_char_short(k))
	var lo := 999
	var hi := 0
	for d in deltas:
		lo = mini(lo, int(d))
		hi = maxi(hi, int(d))
	var txt := "+%d de Estresse" % hi if lo == hi else "+%d a +%d de Estresse" % [lo, hi]
	if not collapsed.is_empty():
		txt += " — %s entrou em Colapso!" % ", ".join(collapsed)
	return txt


func _stress_loss_text(amount: int) -> String:
	var before: Array = []
	var was_breakdown: Array = []
	for cid in GameState.selected_squad:
		before.append(int(GameState.stress.get(String(cid), 0)))
		was_breakdown.append(bool(GameState.breakdown.get(String(cid), false)))
	GameState.reduce_all_stress(amount, false)
	var lo := 999
	var hi := 0
	var cleared: Array = []
	for i in range(GameState.selected_squad.size()):
		var k := String(GameState.selected_squad[i])
		var d := int(before[i]) - int(GameState.stress.get(k, 0))
		lo = mini(lo, d)
		hi = maxi(hi, d)
		if bool(was_breakdown[i]) and not bool(GameState.breakdown.get(k, false)):
			cleared.append(_char_short(k))
	var txt := "-%d de Estresse" % hi if lo == hi else "-%d a -%d de Estresse" % [lo, hi]
	if not cleared.is_empty():
		txt += " — o Colapso de %s se desfez" % ", ".join(cleared)
	return txt


func _damage_text(amount: int) -> String:
	var before := GameState.squad_hp
	GameState.damage_squad(amount)
	return "%d PV" % (before - GameState.squad_hp)


func _resolve(kind: String) -> void:
	# 5.93.1 (D07): escolha de evento aplica exatamente uma vez.
	if _resolved:
		return
	_resolved = true
	for b in choices_vb.get_children():
		if b is Button:
			(b as Button).disabled = true
	choices_vb.visible = false
	var msg := ""
	match kind:
		"dark_card":
			GameState.run_deck.append(CardDB.make_card("dark_tide_whisper"))
			msg = "A carta 'Sussurro da Maré' ecoou para o seu baralho. Todo o esquadrão ganhou %s." % _stress_gain_text(15)
		"calm":
			var st := _stress_loss_text(25)
			var h := GameState.heal_squad(15)
			msg = "As mentes se estabilizaram (%s) e o esquadrão recuperou %d PV." % [st, h]
		"loot":
			GameState.shards += 45
			var gid := GameState.grant_random_gift()
			msg = "Você recolheu +45 Estilhaços e o presente '%s' para Véspera." % TownDB.get_gift(gid)["name"]
		"relic_hp":
			var dmg := _damage_text(14)
			var rname := _grant_random_relic()
			if rname == "":
				GameState.shards += 80
				msg = "Você perdeu %s, mas já possuía todas as relíquias — ganhou +80 Estilhaços." % dmg
			else:
				msg = "Você suportou a névoa (-%s) e obteve a relíquia '%s'!" % [dmg, rname]
		"loot_small":
			GameState.shards += 35
			var gid2 := GameState.grant_random_gift()
			msg = "Você coletou +35 Estilhaços e '%s'." % TownDB.get_gift(gid2)["name"]
		"upgrade_stress":
			var up_idx := _first_upgradeable()
			if up_idx < 0:
				msg = "Nenhuma carta podia ser aprimorada; nenhum custo foi cobrado."
			else:
				GameState.run_deck[up_idx] = CardDB.upgrade_card(GameState.run_deck[up_idx])
				msg = "O reflexo afiou sua memória: '%s' foi aprimorada (%s no esquadrão)." % [String(GameState.run_deck[up_idx]["name"]), _stress_gain_text(12)]
		"heal":
			var h2 := GameState.heal_squad(24)
			msg = "Água fria restaura suas forças: +%d PV." % h2
		"heal_big":
			var h3 := GameState.heal_squad(30)
			msg = "A água negra desce amarga: +%d PV e %s." % [h3, _stress_loss_text(10)]
		"heal_mid":
			var h4 := GameState.heal_squad(20)
			msg = "O calor da brasa alcança o esquadrão: +%d PV." % h4
		"pay_relic":
			if not GameState.spend_shards(40):
				msg = "Estilhaços insuficientes; nenhum custo foi cobrado."
			else:
				var rname2 := _grant_random_relic()
				if rname2 == "":
					GameState.shards += 80
					msg = "O poço devolve em dobro: pagou 40, recebeu 80 Estilhaços (você já tinha todas as relíquias)."
				else:
					msg = "As mãos pálidas entregam a relíquia '%s'." % rname2
		"ash_stress":
			GameState.award_ash(30)
			msg = "Você bebeu os ecos: +30 Cinzas de Memória e %s." % _stress_gain_text(12)
		"calm_small":
			msg = "As vozes silenciam: %s no esquadrão." % _stress_loss_text(20)
		"upgrade_hp":
			var up_idx2 := _first_upgradeable()
			if up_idx2 < 0:
				msg = "Nenhuma carta podia ser aprimorada; nenhum custo foi cobrado."
			else:
				var dmg2 := _damage_text(10)
				GameState.run_deck[up_idx2] = CardDB.upgrade_card(GameState.run_deck[up_idx2])
				msg = "O martelo do ferreiro morto refaz '%s' (-%s)." % [String(GameState.run_deck[up_idx2]["name"]), dmg2]
		"shards_stress":
			GameState.shards += 55
			msg = "Fragmentos cintilam sob os cacos (+55 Estilhaços, %s)." % _stress_gain_text(10)
		"max_hp":
			GameState.squad_max_hp += 6
			GameState.squad_hp = mini(GameState.squad_max_hp, GameState.squad_hp + 6)
			msg = "A travessia endurece o esquadrão: +6 PV Máx. permanente nesta incursão."
		"remove_card":
			var rm_idx := -1
			var rm_cost := 999
			for i3 in range(GameState.run_deck.size()):
				var c3: Dictionary = GameState.run_deck[i3]
				if bool(c3.get("upgraded", false)) or bool(c3.get("trauma", false)):
					continue
				var cost3 := int(c3.get("cost", 0))
				if cost3 < rm_cost:
					rm_cost = cost3
					rm_idx = i3
			if rm_idx >= 0:
				var rm_name := String(GameState.run_deck[rm_idx]["name"])
				GameState.run_deck.remove_at(rm_idx)
				msg = "A água leva '%s' embora: o baralho ficou mais leve." % rm_name
			else:
				var h5 := GameState.heal_squad(15)
				msg = "Não havia o que dissolver: a água devolveu +%d PV." % h5
		"relic_stress":
			var rname3 := _grant_random_relic()
			var st3 := _stress_gain_text(15)
			if rname3 == "":
				GameState.shards += 80
				msg = "A coroa já não tem nada a dar: +80 Estilhaços, %s." % st3
			else:
				msg = "A coroa pesa sobre você: relíquia '%s' e %s." % [rname3, st3]
		"calm_heal":
			var st6 := _stress_loss_text(20)
			var h6 := GameState.heal_squad(15)
			msg = "Os olhos antigos recuam: %s e +%d PV." % [st6, h6]
		"ash_hp":
			GameState.award_ash(40)
			msg = "A maré te engole por um instante: +40 Cinzas de Memória, -%s." % _damage_text(8)
		"hope_stress":
			var hope_before := GameState.beacon_hope
			GameState.beacon_hope = mini(100, GameState.beacon_hope + 30)
			msg = "A chama recebe sua lembrança: +%d de Esperança para Véspera, %s." % [GameState.beacon_hope - hope_before, _stress_gain_text(10)]
		"hope_trade":
			GameState.shards += 70
			var hope_before2 := GameState.beacon_hope
			GameState.beacon_hope = maxi(10, GameState.beacon_hope - 15)
			msg = "O cristal sai da torre: +70 Estilhaços, mas Véspera perde %d de Esperança." % (hope_before2 - GameState.beacon_hope)
		_:
			msg = "Você segue adiante pela neblina sem tocar no altar."

	result_lbl.text = msg
	result_lbl.visible = true
	done_btn.visible = true
	hud_dirty.emit()


# Sorteia e aplica uma reliquia ainda nao possuida; "" quando o pool acabou.
func _grant_random_relic() -> String:
	var pool: Array = []
	for rk in TownDB.RELICS.keys():
		if not GameState.relics.has(rk):
			pool.append(rk)
	if pool.is_empty():
		return ""
	var rid := String(pool[randi() % pool.size()])
	GameState.add_relic(rid)
	return String(TownDB.RELICS[rid]["name"])
