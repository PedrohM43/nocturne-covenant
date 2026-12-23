import io, os
root=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def patch(rel, pairs):
    fp=os.path.join(root,rel); s=io.open(fp,encoding='utf-8').read()
    for old,new in pairs:
        assert s.count(old)==1, (rel, old[:60], s.count(old))
        s=s.replace(old,new)
    io.open(fp,'w',encoding='utf-8',newline='').write(s)
    print('PATCHED',rel)

# MainMenu: rotas summary-defeat:/summary-retreat: (prefixo mantido p/ RunScene)
patch(r"scripts\ui\MainMenu.gd",[(
'\telif target.begins_with("summary:"):',
'\telif target.begins_with("summary:") or target.begins_with("summary-defeat:") or target.begins_with("summary-retreat:"):')])

# RunScene: prefixos de derrota/retirada + selo heraldico instanciado
patch(r"scripts\ui\RunScene.gd",[
("var _shot_summary: bool = false",
 "var _shot_summary: bool = false\nvar _shot_summary_kind: String = \"victory\""),
('''	if GameState.cli_screenshot_target.begins_with("summary:"):
		GameState.cli_screenshot_target = GameState.cli_screenshot_target.substr(8)
		_shot_summary = true''',
 '''	# 5.61: resumo capturavel nos tres desfechos (derrota era pendencia de evidencia).
	if GameState.cli_screenshot_target.begins_with("summary-defeat:"):
		GameState.cli_screenshot_target = GameState.cli_screenshot_target.substr(15)
		_shot_summary = true
		_shot_summary_kind = "defeat"
	elif GameState.cli_screenshot_target.begins_with("summary-retreat:"):
		GameState.cli_screenshot_target = GameState.cli_screenshot_target.substr(16)
		_shot_summary = true
		_shot_summary_kind = "retreat"
	elif GameState.cli_screenshot_target.begins_with("summary:"):
		GameState.cli_screenshot_target = GameState.cli_screenshot_target.substr(8)
		_shot_summary = true'''),
('''	if _shot_summary and GameState.cli_screenshot_target != "":
		_show_run_summary(true, false, false)''',
 '''	if _shot_summary and GameState.cli_screenshot_target != "":
		_show_run_summary(_shot_summary_kind == "victory", _shot_summary_kind == "retreat", false)'''),
('''	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	summary_modal.add_child(vb)

	var h := Label.new()''',
 '''	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	summary_modal.add_child(vb)

	# 5.61: o selo heraldico existia (preload + SEAL_SIZE) mas nunca era
	# instanciado; coroa/escudo rachado/lamina partida por desfecho.
	var seal: Control = SummarySealScript.new()
	seal.custom_minimum_size = Vector2(SEAL_SIZE, SEAL_SIZE)
	seal.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	seal.mouse_filter = Control.MOUSE_FILTER_IGNORE
	seal.set_kind("victory" if won else ("retreat" if retreated else "defeat"))
	vb.add_child(seal)

	var h := Label.new()'''),
])
print('PATCH561 OK')
