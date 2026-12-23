import pathlib
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
p = r / "scripts/ui/ThemeUI.gd"; s = p.read_text(encoding="utf-8")
anchor = "# Botao primario: o unico lugar onde o ouro vira area de clique.\n"
assert s.count(anchor) == 1
func = '''# Slider: trilha de carvao, preenchimento dourado e puxador em losango.
# Era o unico controle com o tema padrao cinza/branco do Godot (5.74).
static var _grabber_tex: Texture2D
static var _grabber_hi_tex: Texture2D


static func _diamond_tex(fill: Color) -> Texture2D:
\tvar n := 24
\tvar img := Image.create(n, n, false, Image.FORMAT_RGBA8)
\tfor y in range(n):
\t\tfor x in range(n):
\t\t\tvar d := absf(float(x) - 11.5) + absf(float(y) - 11.5)
\t\t\tif d <= 8.0:
\t\t\t\timg.set_pixel(x, y, fill)
\t\t\telif d <= 10.5:
\t\t\t\timg.set_pixel(x, y, UITokens.PLANE_VOID)
\treturn ImageTexture.create_from_image(img)


static func style_slider(slider: HSlider) -> void:
\tif slider == null:
\t\treturn
\tvar track := make_panel_style(UITokens.PLANE_VOID, Color(UITokens.TEXT_3.r, UITokens.TEXT_3.g, UITokens.TEXT_3.b, 0.45), UITokens.RADIUS, UITokens.BORDER)
\ttrack.content_margin_top = 3
\ttrack.content_margin_bottom = 3
\tvar fill := make_panel_style(UITokens.ACCENT, UITokens.ACCENT, UITokens.RADIUS, UITokens.BORDER)
\tfill.content_margin_top = 3
\tfill.content_margin_bottom = 3
\tvar fill_hi := make_panel_style(UITokens.ACCENT_LIGHT, UITokens.ACCENT_LIGHT, UITokens.RADIUS, UITokens.BORDER)
\tfill_hi.content_margin_top = 3
\tfill_hi.content_margin_bottom = 3
\tif _grabber_tex == null:
\t\t_grabber_tex = _diamond_tex(UITokens.ACCENT)
\t\t_grabber_hi_tex = _diamond_tex(UITokens.ACCENT_LIGHT)
\tslider.add_theme_stylebox_override("slider", track)
\tslider.add_theme_stylebox_override("grabber_area", fill)
\tslider.add_theme_stylebox_override("grabber_area_highlight", fill_hi)
\tslider.add_theme_icon_override("grabber", _grabber_tex)
\tslider.add_theme_icon_override("grabber_highlight", _grabber_hi_tex)
\tslider.add_theme_icon_override("grabber_disabled", _grabber_tex)


'''
s = s.replace(anchor, func + anchor)
p.write_text(s, encoding="utf-8", newline="")
p = r / "scripts/ui/MainMenu.gd"; s = p.read_text(encoding="utf-8")
a = "\tslider.custom_minimum_size = Vector2(0, 30)\n"
assert s.count(a) == 1
s = s.replace(a, a + "\tThemeUI.style_slider(slider)\n")
p.write_text(s, encoding="utf-8", newline="")
print("slider ok")
