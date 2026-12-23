import io, sys
base = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def patch(path, pairs):
    s = io.open(path, encoding="utf-8").read()
    for old, new in pairs:
        if old not in s:
            print("MISS", path, repr(old[:70])); sys.exit(1)
        s = s.replace(old, new, 1)
    io.open(path, "w", encoding="utf-8", newline="").write(s)
    print("OK", path)
patch(base + r"\scripts\core\GameState.gd", [
    ("var cli_menu_help: bool = false # 5.43 hook QA: modal de ajuda",
     "var cli_menu_help: bool = false # 5.43 hook QA: modal de ajuda\nvar cli_char_view: String = \"\" # 5.44 hook QA: dialogo/potencial/cartas"),
])
patch(base + r"\scripts\ui\MainMenu.gd", [
    ('\telif target.begins_with("interior:"):',
     '''\telif target.begins_with("charview:"):
\t\tvar rest2 := target.substr(9)
\t\tvar colon2 := rest2.find(":")
\t\tGameState.cli_char_view = rest2.substr(0, colon2)
\t\tGameState.cli_initial_tab = 0
\t\tGameState.cli_screenshot_target = rest2.substr(colon2 + 1)
\t\tget_tree().change_scene_to_file("res://scenes/TownScene.tscn")
\telif target.begins_with("interior:"):'''),
])
patch(base + r"\scripts\ui\TownScene.gd", [
    ("\t_init_embers()",
     """\t# 5.44 hook QA: abre subpainel de Personagens p/ captura.
\tmatch GameState.cli_char_view:
\t\t"dialogo":
\t\t\tactive_dialogue = TownDB.get_dialogue_for(selected_char, GameState.get_affection(selected_char), GameState.get_rivalry(selected_char), GameState.cycle)
\t\t"potencial":
\t\t\tshow_potential_preview = true
\t\t"cartas":
\t\t\tshow_deck_preview = true
\tGameState.cli_char_view = ""
\t_init_embers()"""),
])
