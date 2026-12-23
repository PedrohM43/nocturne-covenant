import pathlib
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
p = r / "scripts/core/GameState.gd"; s = p.read_text(encoding="utf-8")
a = "var cli_menu_help: bool = false # 5.43 hook QA: modal de ajuda\n"
assert s.count(a) == 1, s.count(a)
s = s.replace(a, a + "var cli_focus_qa: bool = false # 5.73 hook QA: foco de teclado no menu\n")
a = '\t\telif a == "--menu-help":\n\t\t\tcli_menu_help = true\n'
assert s.count(a) == 1
s = s.replace(a, a + '\t\telif a == "--focus-qa":\n\t\t\tcli_focus_qa = true\n')
p.write_text(s, encoding="utf-8", newline="")
p = r / "scripts/ui/MainMenu.gd"; s = p.read_text(encoding="utf-8")
a = "\tbtn_quit.tooltip_text ="
assert s.count(a) == 1
s = s.replace(a, "\tif GameState.cli_focus_qa:\n\t\tbtn_new.grab_focus.call_deferred()\n" + a)
p.write_text(s, encoding="utf-8", newline="")
print("hook ok")
