import pathlib
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
p = r / "scripts/ui/ThemeUI.gd"; s = p.read_text(encoding="utf-8")
a = '\tbtn.add_theme_stylebox_override("focus", hover)\n'
assert s.count(a) == 1
b = """\t# 5.73: foco de teclado distinto do hover (anel dourado vazado por fora);
\t# antes focus=hover e quem navega por Tab nao sabia onde estava.
\tvar focus := StyleBoxFlat.new()
\tfocus.draw_center = false
\tfocus.border_color = UITokens.ACCENT
\tfocus.set_border_width_all(UITokens.BORDER_SELECTED)
\tfocus.set_corner_radius_all(UITokens.RADIUS + 2)
\tfocus.set_expand_margin_all(3.0)
\tbtn.add_theme_stylebox_override("focus", focus)
\tbtn.add_theme_color_override("font_focus_color", UITokens.ACCENT_LIGHT)
"""
s = s.replace(a, b)
p.write_text(s, encoding="utf-8", newline="")
print("focus ok")
