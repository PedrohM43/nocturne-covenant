import io, os
root=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def patch(rel, pairs):
    fp=os.path.join(root,rel); s=io.open(fp,encoding='utf-8').read()
    for old,new in pairs:
        assert s.count(old)==1, (rel, old[:60], s.count(old))
        s=s.replace(old,new)
    io.open(fp,'w',encoding='utf-8',newline='').write(s); print('PATCHED',rel)
patch(r"scripts\ui\MainMenu.gd",[(
'\telif target.begins_with("summary:") or target.begins_with("summary-defeat:") or target.begins_with("summary-retreat:"):',
'\telif target.begins_with("summary:") or target.begins_with("summary-defeat:") or target.begins_with("summary-retreat:") or target.begins_with("deck:"):')])
patch(r"scripts\ui\RunScene.gd",[
('''	elif GameState.cli_screenshot_target.begins_with("summary:"):
		GameState.cli_screenshot_target = GameState.cli_screenshot_target.substr(8)
		_shot_summary = true''',
 '''	elif GameState.cli_screenshot_target.begins_with("summary:"):
		GameState.cli_screenshot_target = GameState.cli_screenshot_target.substr(8)
		_shot_summary = true
	elif GameState.cli_screenshot_target.begins_with("deck:"):
		# 5.62: modal do baralho capturavel (QA visual, sem efetivar nada).
		GameState.cli_screenshot_target = GameState.cli_screenshot_target.substr(5)
		_shot_summary = true
		_shot_summary_kind = "deck"'''),
('''	if _shot_summary and GameState.cli_screenshot_target != "":
		_show_run_summary(_shot_summary_kind == "victory", _shot_summary_kind == "retreat", false)''',
 '''	if _shot_summary and GameState.cli_screenshot_target != "":
		if _shot_summary_kind == "deck":
			_open_deck_modal()
		else:
			_show_run_summary(_shot_summary_kind == "victory", _shot_summary_kind == "retreat", false)'''),
])
print('HOOK562 OK')
