import io, sys
base = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def patch(path, pairs):
    s = io.open(path, encoding="utf-8").read()
    for old, new in pairs:
        if old not in s:
            print("MISS", path, old[:60]); sys.exit(1)
        s = s.replace(old, new, 1)
    io.open(path, "w", encoding="utf-8", newline="").write(s)
    print("OK", path)
patch(base + r"\scripts\core\GameState.gd", [
    ("var cli_menu_confirm: bool = false",
     "var cli_menu_confirm: bool = false\nvar cli_menu_help: bool = false # 5.43 hook QA: modal de ajuda"),
    ('elif a == "--menu-confirm":\n\t\t\tcli_menu_confirm = true',
     'elif a == "--menu-confirm":\n\t\t\tcli_menu_confirm = true\n\t\telif a == "--menu-help":\n\t\t\tcli_menu_help = true'),
])
patch(base + r"\scripts\ui\MainMenu.gd", [
    ("\telif GameState.cli_menu_confirm:",
     "\telif GameState.cli_menu_help:\n\t\tmenu_shade.visible = true\n\t\thelp_panel.visible = true\n\telif GameState.cli_menu_confirm:"),
])
