import pathlib
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
p = r / "scripts/ui/ThemeUI.gd"; s = p.read_text(encoding="utf-8")
# extract focus ring helper
a = """\t# 5.73: foco de teclado distinto do hover (anel dourado vazado por fora);
\t# antes focus=hover e quem navega por Tab nao sabia onde estava.
\tvar focus := StyleBoxFlat.new()
\tfocus.draw_center = false
\tfocus.border_color = UITokens.ACCENT
\tfocus.set_border_width_all(UITokens.BORDER_SELECTED)
\tfocus.set_corner_radius_all(UITokens.RADIUS + 2)
\tfocus.set_expand_margin_all(3.0)
\tbtn.add_theme_stylebox_override("focus", focus)
"""
assert s.count(a) == 1
s = s.replace(a, "\tbtn.add_theme_stylebox_override(\"focus\", focus_ring())\n")
anchor = "# Slider: trilha de carvao"
assert s.count(anchor) == 1
helper = '''# 5.73: anel de foco de teclado distinto do hover (dourado vazado por fora);
# antes focus=hover e quem navega por Tab nao sabia onde estava.
static func focus_ring() -> StyleBoxFlat:
\tvar focus := StyleBoxFlat.new()
\tfocus.draw_center = false
\tfocus.border_color = UITokens.ACCENT
\tfocus.set_border_width_all(UITokens.BORDER_SELECTED)
\tfocus.set_corner_radius_all(UITokens.RADIUS + 2)
\tfocus.set_expand_margin_all(3.0)
\treturn focus


'''
s = s.replace(anchor, helper + anchor)
# global scrollbar + tooltip theme
a = '\troot.theme = th\n'
assert s.count(a) == 1
b = '''\t# 5.76: barra de rolagem e tooltip no tema do jogo (antes cinza padrao
\t# do Godot vazando em baralho/pilhas/loja e nos tooltips de relquia).
\tvar scroll_bg := make_panel_style(UITokens.PLANE_VOID, Color(UITokens.TEXT_3.r, UITokens.TEXT_3.g, UITokens.TEXT_3.b, 0.25), UITokens.RADIUS, UITokens.BORDER)
\tscroll_bg.content_margin_left = 2
\tscroll_bg.content_margin_right = 2
\tscroll_bg.content_margin_top = 2
\tscroll_bg.content_margin_bottom = 2
\tvar grab := make_panel_style(Color(UITokens.ACCENT.r, UITokens.ACCENT.g, UITokens.ACCENT.b, 0.55), Color(UITokens.ACCENT.r, UITokens.ACCENT.g, UITokens.ACCENT.b, 0.55), UITokens.RADIUS, UITokens.BORDER)
\tgrab.content_margin_left = 2
\tgrab.content_margin_right = 2
\tgrab.content_margin_top = 2
\tgrab.content_margin_bottom = 2
\tvar grab_hi := make_panel_style(UITokens.ACCENT, UITokens.ACCENT, UITokens.RADIUS, UITokens.BORDER)
\tgrab_hi.content_margin_left = 2
\tgrab_hi.content_margin_right = 2
\tgrab_hi.content_margin_top = 2
\tgrab_hi.content_margin_bottom = 2
\tfor bar_type in ["VScrollBar", "HScrollBar"]:
\t\tth.set_stylebox("scroll", bar_type, scroll_bg)
\t\tth.set_stylebox("scroll_focus", bar_type, focus_ring())
\t\tth.set_stylebox("grabber", bar_type, grab)
\t\tth.set_stylebox("grabber_highlight", bar_type, grab_hi)
\t\tth.set_stylebox("grabber_pressed", bar_type, grab_hi)
\tvar tip := make_panel_style(Color(UITokens.PLANE_CHROME.r, UITokens.PLANE_CHROME.g, UITokens.PLANE_CHROME.b, 0.96), Color(UITokens.ACCENT.r, UITokens.ACCENT.g, UITokens.ACCENT.b, 0.65), UITokens.RADIUS, UITokens.BORDER)
\ttip.content_margin_left = 10
\ttip.content_margin_right = 10
\ttip.content_margin_top = 7
\ttip.content_margin_bottom = 7
\tth.set_stylebox("panel", "TooltipPanel", tip)
\tth.set_color("font_color", "TooltipLabel", UITokens.TEXT)
\tth.set_font_size("font_size", "TooltipLabel", UITokens.FONT_META)
\troot.theme = th
'''
s = s.replace(a, b)
p.write_text(s, encoding="utf-8", newline="")

p = r / "scripts/ui/RunScene.gd"; s = p.read_text(encoding="utf-8")
a = '\tbtn.add_theme_stylebox_override("focus", hover)\n'
assert s.count(a) == 1
s = s.replace(a, '\tbtn.add_theme_stylebox_override("focus", ThemeUI.focus_ring())\n\tbtn.add_theme_color_override("font_focus_color", UITokens.ACCENT_LIGHT)\n')
a = 'floor_lbl.text = "Andar %d/%d"'
assert s.count(a) == 1
s = s.replace(a, 'floor_lbl.text = "Andar  %d/%d"')
a = 'title_lbl.text = "ATO %d: %s"'
assert s.count(a) == 1
s = s.replace(a, 'title_lbl.text = "ATO %d :  %s"')
p.write_text(s, encoding="utf-8", newline="")
print("576 ok")
