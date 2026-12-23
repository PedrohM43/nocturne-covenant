extends Node
## Somente com --d1-check, --d1-film, --d1-requiem-check ou --d1-requiem-film.
## A demonstração usa os mesmos sinais da interface e o plano de combate, sem alterar o resultado.
var root
var target := ""
var film := false
var requiem_check := false
var requiem_film := false
var errors := 0
var checks := 0
var _frame := 0

func _ready() -> void:
	root = get_parent()
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--out="):
			target = arg.trim_prefix("--out=")
		film = film or arg == "--d1-film"
		requiem_check = requiem_check or arg == "--d1-requiem-check"
		requiem_film = requiem_film or arg == "--d1-requiem-film"
	if not target.is_empty():
		DirAccess.make_dir_recursive_absolute(target)
	call_deferred("_run")

func _process(_dt: float) -> void:
	_frame += 1
	if _frame > 3600:
		printerr("TIMEOUT")
		get_tree().quit(3)

func _check(ok: bool, what: String) -> void:
	checks += 1
	if not ok:
		errors += 1
	print("OK " if ok else "FAIL ", what," f=",_frame)

func _wait(n: int) -> void:
	for j in n:
		await get_tree().process_frame

func _wait_until(pred: Callable, max_frames: int = 360) -> bool:
	for _k in range(max_frames):
		if pred.call():
			return true
		await get_tree().process_frame
	return pred.call()

func _shot(tag: String) -> void:
	if target.is_empty() or film or requiem_film:
		return
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	print("CAPTURE ",tag," ", img.get_size())
	img.save_png(target.path_join(tag+".png"))

func _mouse(p: Vector2, click := false) -> void:
	var local: Vector2 = root.to_global(p)
	var ev := InputEventMouseMotion.new()
	ev.position = local
	ev.global_position = local
	get_viewport().push_input(ev,true)
	if click:
		for state in [true,false]:
			var b := InputEventMouseButton.new()
			b.button_index = MOUSE_BUTTON_LEFT
			b.pressed = state
			b.position = local
			b.global_position = local
			get_viewport().push_input(b,true)

func _press_key(keycode: Key) -> void:
	for state in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = keycode
		ev.physical_keycode = keycode
		ev.pressed = state
		ev.echo = false
		get_viewport().push_input(ev, true)

func _hover_point(pt: Vector2, n: int) -> void:
	for k in range(n):
		var t := float(k) / maxf(1.0, float(n))
		_mouse(pt + Vector2(18.0 * sin(t * TAU), 6.0 * cos(t * TAU)))
		await get_tree().process_frame

func _hover(i: int, n: int) -> void:
	var c = root.cards[i]
	for k in n:
		var t := float(k) / n
		_mouse(c.position + Vector2(108+58*sin(t*TAU),140-45*cos(t*TAU)))
		await get_tree().process_frame
	_check(root.focus == i, "foco " + str(i))

func _click(i: int) -> void:
	var pt: Vector2 = root.cards[i].position + Vector2(108,132)
	_mouse(pt,true)
	_mouse(Vector2(1070,197))
	await _wait(1)

func _run() -> void:
	if requiem_check:
		await _run_requiem_check()
		print("CHECKS ", checks, " FAILURES ", errors, " FRAMES ", _frame)
		get_tree().quit(1 if errors else 0)
		return
	if requiem_film:
		await _run_requiem_film()
		print("CHECKS ", checks, " FAILURES ", errors, " FRAMES ", _frame)
		get_tree().quit(1 if errors else 0)
		return
	await _run_legacy()
	print("CHECKS ",checks," FAILURES ",errors," FRAMES ",_frame)
	get_tree().quit(1 if errors else 0)

func _run_legacy() -> void:
	_mouse(Vector2(1000,220))
	await _wait(70)
	_check(root.cards.size()==5 and not root.busy,"mão inicial")
	await _shot("01_repouso")
	if not film:
		_mouse(Vector2(1746,35),true)
		await _wait(6)
		_check(is_instance_valid(root.modal),"abrir baralho")
		await _shot("02_baralho")
		root._close()
		await _wait(5)
	await _hover(0,26)
	await _hover(1,24)
	await _hover(2,76)
	await _shot("03_foco")
	await _click(2)
	_check(root.busy and root.battle.ap==2 and root.battle.enemy.hp==74,"pagamento antes do impacto")
	_check(not root.play(0) and root.battle.ap==2,"clique duplo bloqueado")
	await _wait(19)
	await _shot("04_preparo")
	await _wait(22)
	await _shot("05_voo")
	await _wait(15)
	await _shot("06_impacto")
	_check(root.battle.enemy.hp==63 and GameState.stress.sera==10,"Chama causa onze e dez de estresse")
	await _wait(52)
	await _hover(0,36)
	await _click(0)
	await _wait(31)
	await _shot("07_escudo")
	await _wait(43)
	_check(root.battle.rules.squad_shield==8 and root.battle.ap==1,"Guarda concede oito")
	if not film:
		await _click(2)
		_check(root.battle.ap==1 and root.battle.hand.size()==3,"execução recusada com um PA")
		await _wait(61)
	await _hover(0,31)
	await _click(0)
	await _wait(29)
	await _shot("08_corte")
	await _wait(54)
	_check(root.battle.enemy.hp==55 and root.battle.ap==0,"Golpe de Ferro causa oito")
	_mouse(Vector2(1730,920),true)
	await _wait(28)
	await _shot("09_inimigo")
	await _wait(112)
	_check(root.battle.turn==2 and GameState.squad_hp==112 and root.cards.size()==5,"turno 2 e bloqueio parcial")
	await _shot("10_segundo_turno")
	if film:
		# Segunda mão do baralho embaralhado. Usar as cartas que vierem.
		for id in ["rinne_calm_breath","kaelen_execution","sera_veil_flame","kaelen_iron_slash"]:
			var i: int = root.battle.hand.find_custom(func(c): return c.id==id)
			if i < 0 or int(root.battle.hand[i].cost) > root.battle.ap:
				continue
			await _hover(i,48)
			await _click(i)
			await _wait(112 if id=="sera_veil_flame" else 78)
			if root.battle.ap==0:
				break
		await _wait(28)
		_check(root.battle.enemy.hp == 39 and root.battle.ap == 0 and GameState.stress.sera == 0, "cinco cartas demonstradas")
		for turn in [3, 4]:
			_mouse(Vector2(1730,920), true)
			await _wait(136)
			_check(root.battle.turn == turn, "turno %d" % turn)
			var order := ["sera_veil_flame", "kaelen_execution"] if turn == 3 else ["kaelen_iron_slash"]
			for id in order:
				var i: int = root.battle.hand.find_custom(func(c): return c.id == id)
				if i < 0:
					_check(false, "carta esperada %s" % id)
					break
				await _hover(i, 44 if id=="sera_veil_flame" else 31)
				await _click(i)
				await _wait(105 if id=="sera_veil_flame" else 77)
		await _wait(136)
		_check(root.battle.enemy.hp==0 and is_instance_valid(root.modal), "fim da gravação")
	else:
		root._retry()
		await _wait(48)
		await _click(2)
		await _wait(120)
		await _click(2)
		await _wait(65)
		_check(root.battle.rules.squad_shield==5 and GameState.stress.sera==0,"Respiração limpa estresse e dá cinco de escudo")
		root._retry()
		await _wait(48)
		await _click(4)
		await _wait(70)
		_check(root.battle.enemy.hp==58 and root.battle.ap==1,"Execução custa dois e causa dezesseis")
		await _shot("11_execucao")
		_check(root.battle.deck.size()+root.battle.hand.size()+root.battle.discard.size()==20,"conservação das pilhas")
		root._retry()
		await _wait(48)
		root.battle.enemy.hp = 21
		_check(root.battle.plan(4).targets[0].hits[0]==24,"Execução com bônus")
		await _click(4)
		await _wait(109)
		_check(root.battle.over() and is_instance_valid(root.modal),"vitória")
		await _shot("12_vitoria")
		root._retry()
		await _wait(48)
		root.battle.rules.squad_shield = 13
		root.end_turn()
		await _wait(122)
		_check(GameState.squad_hp==116 and root.battle.rules.squad_shield==0,"bloqueio integral")
		GameState.squad_hp = 1
		root.end_turn()
		await _wait(117)
		_check(GameState.squad_hp==0 and is_instance_valid(root.modal),"derrota")
		root._retry()
		await _wait(55)
		_check(root.battle.enemy.hp==74 and root.battle.turn==1 and GameState.squad_hp==116,"reinício")


func _wait_requiem_elapsed(target_s: float, max_frames: int = 360) -> Dictionary:
	await _wait_until(func() -> bool:
		var dbg: Dictionary = root.requiem.get_debug_state()
		return (not bool(dbg.get("playing", false))) or float(dbg.get("elapsed", 0.0)) >= target_s
	, max_frames)
	return root.requiem.get_debug_state()


func _run_requiem_check() -> void:
	var reduced := bool(GameState.reduced_motion)
	_mouse(Vector2(1000, 220))
	await _wait(70)
	_check(root.cards.size() == 5 and not root.busy, "requiem: mão inicial pronta")
	_check(
		root.battle.ep == 2
		and root.battle.sera_stance == 0
		and int(root.battle.enemy.tenacity) == 4
		and int(root.battle.enemy.vulnerable) == 0
		and not bool(root.battle.enemy.broken),
		"requiem: estado inicial Turno 1 (EP=2, Postura=0, Tenacidade=4, Vulnerável=0)"
	)

	# 1. Recusa limpa com 2 EP (via clique real no botão HUD e via cast_requiem())
	var req_rect: Rect2 = root.hud.get_requiem_button_rect()
	var req_center := req_rect.get_center()
	_mouse(req_center, true)
	_mouse(Vector2(1000, 220))
	await _wait(4)
	_check(
		root.battle.ep == 2 and not root.busy and not root.requiem.is_playing(),
		"requiem: clique na HUD recusado com 2 EP"
	)
	_check(not root.cast_requiem() and root.battle.ep == 2, "requiem: cast_requiem() recusado com 2 EP")

	# 2. Turno 1: jogar 3 cartas (Chama do Véu -> Guarda -> Golpe de Ferro) carregando 5 EP + 1 Postura
	await _hover(2, 20)
	await _click(2)
	await _wait_until(func() -> bool: return not root.busy, 220)
	await _wait(8)
	_check(
		int(root.battle.enemy.hp) == 63
		and root.battle.ep == 3
		and root.battle.sera_stance == 1
		and int(root.battle.enemy.tenacity) == 3,
		"requiem: Chama do Véu -> HP 63, EP 3, Postura 1, Tenacidade 3"
	)

	await _hover(0, 16)
	await _click(0)
	await _wait_until(func() -> bool: return not root.busy, 180)
	await _wait(6)
	_check(
		root.battle.rules.squad_shield == 8
		and root.battle.ep == 4
		and root.battle.sera_stance == 1,
		"requiem: Guarda do Farol -> Escudo 8, EP 4"
	)

	await _hover(0, 16)
	await _click(0)
	await _wait_until(func() -> bool: return not root.busy, 180)
	await _wait(12)
	_check(
		int(root.battle.enemy.hp) == 55
		and root.battle.ap == 0
		and root.battle.ep == 5
		and root.battle.sera_stance == 1
		and int(root.battle.enemy.tenacity) == 2
		and root.battle.can_requiem(),
		"requiem: Golpe de Ferro -> HP 55, EP 5/7, Postura 1, Tenacidade 2, Suprema pronta"
	)
	await _shot("01_requiem_ready_hud")

	# 3. Encerrar Turno 1 -> Turno 2 (5 EP, Postura 1, Tenacidade 2, HP 55)
	_mouse(Vector2(1730, 920), true)
	_mouse(Vector2(1000, 220))
	await _wait_until(func() -> bool: return root.battle.turn == 2 and not root.busy, 260)
	await _wait(10)
	_check(
		root.battle.turn == 2
		and root.battle.ep == 5
		and root.battle.sera_stance == 1
		and int(root.battle.enemy.tenacity) == 2
		and int(root.battle.enemy.hp) == 55
		and root.cards.size() == 5,
		"requiem: Turno 2 pronto (5 EP, Postura 1, Tenacidade 2, HP 55)"
	)

	# 4. Disparar "Réquiem do Véu Abissal" clicando no botão real REQUIEM_BOX da HUD
	await _hover_point(req_center, 12)
	_mouse(req_center, true)
	_mouse(Vector2(1070, 197))
	await _wait(1)
	_check(
		root.busy
		and root.requiem.is_playing()
		and root.battle.ep == 0
		and root.battle.sera_stance == 0,
		"requiem: disparo pelo botão HUD consome 5 EP e 1 Postura"
	)

	# 5. Capturar todas as 5 batidas cinematográficas nos timestamps exatos
	var t_b1 := 0.14 if reduced else 0.30
	var t_b2 := 0.44 if reduced else 0.85
	var t_b3 := 0.90 if reduced else 1.95
	var t_b4 := 1.30 if reduced else 2.85
	var t_b5 := 1.56 if reduced else 3.22

	var d1 := await _wait_requiem_elapsed(t_b1)
	_check(
		String(d1.get("phase", "")) == "darken"
		and bool(root.camera.get_debug_state().get("bounds_ok", false))
		and String(root.sera.get_debug_state().get("requiem_phase", "")) == "darken",
		"requiem: Beat 1 (darken + zoom + Sera stance + bounds_ok)"
	)
	await _shot("02_beat1_darken_zoom")

	var d2 := await _wait_requiem_elapsed(t_b2)
	_check(
		String(d2.get("phase", "")) == "eyes_banner" and bool(d2.get("banner_visible", false)),
		"requiem: Beat 2 (faixa diagonal com olhos vermelhos)"
	)
	await _shot("03_beat2_eyes_banner")

	var d3 := await _wait_requiem_elapsed(t_b3)
	_check(
		String(d3.get("phase", "")) == "channel" and bool(d3.get("channel_visible", false)),
		"requiem: Beat 3 (canalização + pétalas + vórtice)"
	)
	await _shot("04_beat3_channel_petals")

	var d4 := await _wait_requiem_elapsed(t_b4)
	_check(
		String(d4.get("phase", "")) == "release"
		and bool(d4.get("beam_visible", false))
		and String(root.sera.get_debug_state().get("requiem_phase", "")) == "release",
		"requiem: Beat 4 (liberação do feixe abissal + pose Sera)"
	)
	await _shot("05_beat4_abyssal_release")

	var d5 := await _wait_requiem_elapsed(t_b5)
	_check(
		String(d5.get("phase", "")) == "explosion"
		and bool(d5.get("impact_emitted", false))
		and bool(root.camera.get_debug_state().get("bounds_ok", false)),
		"requiem: Beat 5 (explosão + impacto emitido + bounds_ok)"
	)
	await _shot("06_beat5_explosion_impact")

	# 6. Aguardar retorno completo ao combate (t ~ 4.15s)
	await _wait_until(func() -> bool: return not root.requiem.is_playing() and not root.busy, 220)
	await _wait(12)
	await _shot("07_return_to_combat")

	# 7. Conferência matemática completa das regras de campanha após o impacto
	_check(root.battle.ep == 0 and root.battle.sera_stance == 0, "requiem: EP=0 e Postura=0 após consumo")
	_check(
		int(root.battle.enemy.vulnerable) == 3,
		"requiem: +3 Vulnerável aplicado ao Predador"
	)
	_check(
		int(root.battle.enemy.tenacity) == 0 and bool(root.battle.enemy.broken),
		"requiem: Tenacidade 2->0 e Quebra ativada"
	)
	_check(
		int(root.battle.enemy.hp) == 18,
		"requiem: dano exato 27 (25+2*1) + 10 Quebra = 37 (HP 55->18)"
	)
	_check(
		root.battle.hand.size() == 7 and root.cards.size() == 7,
		"requiem: 2 cartas extras compradas (mão 5->7)"
	)
	_check(
		root.battle.deck.size() + root.battle.hand.size() + root.battle.discard.size() == 20,
		"requiem: conservação exata das 20 cartas"
	)
	var c0: Control = root.cards[0]
	var c_last: Control = root.cards[root.cards.size() - 1]
	var first_x: float = c0.position.x + 108.0 - 108.0 * c0.scale.x
	var last_right: float = c_last.position.x + 108.0 + 108.0 * c_last.scale.x
	_check(
		first_x >= 360.0 and last_right <= 1560.0,
		"requiem: leque de 7 cartas dentro dos limites da bandeja (%.1f..%.1f)" % [first_x, last_right]
	)
	_check(
		bool(root.camera.get_debug_state().get("bounds_ok", false))
		and is_equal_approx(Engine.time_scale, 1.0)
		and not root.busy
		and not root.requiem.is_playing()
		and String(root.sera.get_debug_state().get("requiem_phase", "")) == "",
		"requiem: retorno limpo ao combate (bounds_ok, time_scale=1.0, Sera idle)"
	)

	# 8. Seguimento com carta normal provando bônus EXPOSTO 1.5x (Vulnerável/Quebrado)
	var follow_i := -1
	for wanted in ["kaelen_iron_slash", "sera_veil_flame", "kaelen_execution"]:
		follow_i = root.battle.hand.find_custom(func(c): return String(c.id) == wanted and int(c.cost) <= root.battle.ap)
		if follow_i >= 0:
			break
	_check(follow_i >= 0, "requiem: carta de ataque disponível na mão de 7 cartas")
	if follow_i >= 0:
		var follow_plan: Dictionary = root.battle.plan(follow_i)
		var follow_hit: Dictionary = follow_plan.targets[0]
		var expected_hp := int(follow_hit.hp_after)
		var follow_id := String(root.battle.hand[follow_i].id)
		_check(
			bool(follow_hit.get("weak", false)) and expected_hp < 18,
			"requiem: plano pós-Suprema aplica EXPOSTO 1.5x (%s -> HP %d)" % [follow_id, expected_hp]
		)
		await _hover(follow_i, 12)
		await _click(follow_i)
		await _wait_until(func() -> bool: return (not root.busy) or is_instance_valid(root.modal), 220)
		await _wait(6)
		_check(
			int(root.battle.enemy.hp) == expected_hp and root.battle.ep == 1,
			"requiem: ataque de seguimento aplica dano EXPOSTO 1.5x (HP=%d, EP=1)" % int(root.battle.enemy.hp)
		)

	# 9. Teste de _retry() no meio da cinemática + atalho de teclado KEY_Q
	root._retry()
	await _wait_until(func() -> bool: return not root.busy and root.cards.size() == 5, 160)
	await _wait(6)
	root.battle.ep = 5
	root._refresh()
	await _wait(2)
	_press_key(KEY_Q)
	await _wait(28)
	_check(root.requiem.is_playing() and root.busy, "requiem: atalho KEY_Q dispara Suprema")
	root._retry()
	await _wait_until(func() -> bool: return not root.busy and root.cards.size() == 5, 160)
	await _wait(8)
	_check(
		not root.requiem.is_playing()
		and root.battle.ep == 2
		and root.battle.sera_stance == 0
		and int(root.battle.enemy.tenacity) == 4
		and int(root.battle.enemy.vulnerable) == 0
		and not bool(root.battle.enemy.broken)
		and int(root.battle.enemy.hp) == 74
		and root.battle.turn == 1
		and float(root.hud.get_debug_state().get("cinematic_tuck", 1.0)) <= 0.01
		and String(root.sera.get_debug_state().get("requiem_phase", "")) == ""
		and bool(root.camera.get_debug_state().get("bounds_ok", false)),
		"requiem: _retry() no meio da cinemática reseta 100% do estado sem vazamentos"
	)


func _run_requiem_film() -> void:
	# Filme contínuo 1080p60 (~29-32s): Turno 1 natural (carregando 5 EP + Postura) ->
	# Turno 2 abre -> hover & clique em RÉQUIEM -> 4.0s de cinemática completa ->
	# Quebra + Vulnerável x3 + compra de 2 cartas (leque de 7) -> finalização EXPOSTO em Vitória!
	_mouse(Vector2(1000, 220))
	await _wait(70)
	_check(root.cards.size() == 5 and not root.busy, "requiem-film: mão inicial")

	# Turno 1 (mesmo ritmo dramático do 5.94D.2 para comparação lado a lado)
	await _hover(0, 26)
	await _hover(1, 24)
	await _hover(2, 72)
	await _click(2)
	await _wait_until(func() -> bool: return not root.busy, 220)
	await _wait(16)
	_check(int(root.battle.enemy.hp) == 63 and root.battle.ep == 3 and root.battle.sera_stance == 1, "requiem-film: Chama do Véu")

	await _hover(0, 34)
	await _click(0)
	await _wait_until(func() -> bool: return not root.busy, 180)
	await _wait(14)
	_check(root.battle.rules.squad_shield == 8 and root.battle.ep == 4, "requiem-film: Guarda do Farol")

	await _hover(0, 30)
	await _click(0)
	await _wait_until(func() -> bool: return not root.busy, 180)
	await _wait(68)
	_check(
		int(root.battle.enemy.hp) == 55 and root.battle.ep == 5 and root.battle.can_requiem(),
		"requiem-film: 5 EP carregados e Suprema iluminada"
	)

	# Encerrar Turno 1 -> contra-ataque do Predador -> Turno 2
	_mouse(Vector2(1730, 920), true)
	_mouse(Vector2(1000, 220))
	await _wait_until(func() -> bool: return root.battle.turn == 2 and not root.busy, 260)
	await _wait(66)
	_check(root.battle.turn == 2 and root.battle.ep == 5 and root.cards.size() == 5, "requiem-film: Turno 2")

	# Hover dramático e disparo da Suprema "Réquiem do Véu Abissal"
	var req_center: Vector2 = root.hud.get_requiem_button_rect().get_center()
	await _hover_point(req_center, 58)
	_mouse(req_center, true)
	_mouse(Vector2(1070, 197))
	await _wait(2)
	_check(root.requiem.is_playing(), "requiem-film: cinemática Réquiem iniciada")

	# Deixar toda a sequência cinematográfica de 4.00 s rodar integralmente
	await _wait_until(func() -> bool: return not root.requiem.is_playing() and not root.busy, 360)
	await _wait(108)
	_check(
		int(root.battle.enemy.hp) == 18
		and bool(root.battle.enemy.broken)
		and int(root.battle.enemy.vulnerable) == 3
		and root.cards.size() == 7,
		"requiem-film: pós-Réquiem (HP 18, Quebrado, Vulnerável x3, 7 cartas)"
	)

	# Destacar o leque de 7 cartas antes da finalização EXPOSTO
	await _hover(0, 28)
	await _hover(3, 28)
	await _hover(6, 28)

	# Finalização EXPOSTO 1.5x no Turno 2 (3 PA disponíveis)
	var played_calm := false
	var calm_i: int = root.battle.hand.find_custom(func(c): return String(c.id) == "rinne_calm_breath")
	var exec_i: int = root.battle.hand.find_custom(func(c): return String(c.id) == "kaelen_execution")
	var slash_i: int = root.battle.hand.find_custom(func(c): return String(c.id) == "kaelen_iron_slash")

	if slash_i >= 0 and exec_i >= 0:
		# Golpe de Ferro EXPOSTO (12 dano: 18->6) + Execução EXPOSTO letal (36 dano: 6->0)!
		await _hover(slash_i, 46)
		await _click(slash_i)
		await _wait_until(func() -> bool: return not root.busy, 180)
		await _wait(48)
		_check(int(root.battle.enemy.hp) == 6, "requiem-film: Golpe de Ferro EXPOSTO (18->6)")
		var exec_now: int = root.battle.hand.find_custom(func(c): return String(c.id) == "kaelen_execution")
		if exec_now >= 0:
			await _hover(exec_now, 62)
			await _click(exec_now)
			await _wait_until(func() -> bool: return is_instance_valid(root.modal), 240)
	elif calm_i >= 0 and exec_i >= 0:
		await _hover(calm_i, 44)
		await _click(calm_i)
		await _wait_until(func() -> bool: return not root.busy, 180)
		await _wait(38)
		played_calm = true
		var exec_now: int = root.battle.hand.find_custom(func(c): return String(c.id) == "kaelen_execution")
		if exec_now >= 0:
			await _hover(exec_now, 60)
			await _click(exec_now)
			await _wait_until(func() -> bool: return is_instance_valid(root.modal), 240)
	else:
		# Fallback dinâmico: jogar ataques disponíveis até derrotar o Predador
		for _step in range(8):
			if root.battle.over():
				break
			var pick := -1
			for wanted in ["kaelen_execution", "sera_veil_flame", "kaelen_iron_slash", "rinne_calm_breath"]:
				pick = root.battle.hand.find_custom(func(c): return String(c.id) == wanted and int(c.cost) <= root.battle.ap)
				if pick >= 0:
					break
			if pick >= 0:
				await _hover(pick, 34)
				await _click(pick)
				await _wait_until(func() -> bool: return (not root.busy) or is_instance_valid(root.modal), 220)
				await _wait(18)
			else:
				_mouse(Vector2(1730, 920), true)
				_mouse(Vector2(1000, 220))
				var prev_t: int = root.battle.turn
				await _wait_until(func() -> bool: return root.battle.turn > prev_t and not root.busy, 260)
				await _wait(20)
		if not is_instance_valid(root.modal):
			await _wait_until(func() -> bool: return is_instance_valid(root.modal), 200)

	if played_calm:
		_check(int(GameState.stress.sera) == 0, "requiem-film: estresse de Sera purificado")

	# Pausa final elegante sobre a Vitória
	await _wait(210)
	_check(int(root.battle.enemy.hp) == 0 and is_instance_valid(root.modal), "requiem-film: vitória concluída")
