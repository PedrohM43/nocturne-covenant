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
patch(base + r"\scripts\ui\TownScene.gd", [
    ('t.add_theme_color_override("font_color", ThemeUI.COL_CYAN)\n\tcol.add_child(t)',
     't.add_theme_color_override("font_color", ThemeUI.COL_GOLD) # 5.45: ciano destoava\n\tcol.add_child(t)'),
    ('b.add_theme_font_size_override("font_size", 12)\n\tb.add_theme_color_override("font_color", ThemeUI.COL_TEXT)',
     'b.add_theme_font_size_override("font_size", 13) # 5.45: rodape legivel\n\tb.add_theme_color_override("font_color", ThemeUI.COL_TEXT)'),
])
patch(base + r"\scripts\ui\SquadFormation.gd", [
    ('mat.set_shader_parameter("dim", 0.78 + f * 0.22)',
     'mat.set_shader_parameter("dim", 0.86 + f * 0.14) # 5.45: nao-selecionado menos escuro'),
    ('pres.sync_stage_state("focus" if is_sel else "rest", "", 0.0, 0.52, 0.78 + f * 0.22, 0.0, f, enter)',
     'pres.sync_stage_state("focus" if is_sel else "rest", "", 0.0, 0.52, 0.86 + f * 0.14, 0.0, f, enter)'),
])
