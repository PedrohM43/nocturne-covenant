import pathlib, sys
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
p = r/"scripts/ui/ThemeUI.gd"; s = p.read_text(encoding="utf-8")
a = '\tbtn.add_theme_color_override("font_disabled_color", Color(UITokens.TEXT_2.r, UITokens.TEXT_2.g, UITokens.TEXT_2.b, 0.45))\n'
assert s.count(a) == 1
s = s.replace(a, a + '\t# 5.78: cursor de maozinha em todo botao do tema (antes seta comum;\n\t# so hotspot/pilha/esquadrao sinalizavam clique).\n\tbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND\n')
p.write_text(s, encoding="utf-8", newline="")
p = r/"scripts/ui/RunScene.gd"; s = p.read_text(encoding="utf-8")
a = '\tbtn.add_theme_color_override("font_focus_color", UITokens.ACCENT_LIGHT)\n'
assert s.count(a) == 1
s = s.replace(a, a + '\tbtn.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND # 5.78\n')
p.write_text(s, encoding="utf-8", newline="")
p = r/"scripts/ui/BattleView.gd"; s = p.read_text(encoding="utf-8")
a = '\ttile.add_theme_stylebox_override("focus", hover)\n'
assert s.count(a) == 1
s = s.replace(a, '\ttile.add_theme_stylebox_override("focus", ThemeUI.focus_ring()) # 5.78 foco distinto do hover\n\ttile.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND\n')
p.write_text(s, encoding="utf-8", newline="")
print("578 ok")
