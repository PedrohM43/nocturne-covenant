import io
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\city\CityHotspot.gd"
s = io.open(p, encoding="utf-8").read()

s = s.replace(
"""var _icon: Texture2D
var _ring: Texture2D""",
"""var _icon: Texture2D
var _ring: Texture2D
var _marker_tex: Texture2D ## 5.32: glow+disco+aro assados (1 draw)
var _marker_tex_hover: Texture2D""")

s = s.replace(
"""\t_icon = icon
\t_ring = ring""",
"""\t_icon = icon
\t_ring = ring
\t_marker_tex = _bake_marker(false)
\t_marker_tex_hover = _bake_marker(true)""")

old_draw = """\t# 5.23: marcador mais legivel sobre a pintura (disco escuro de contraste,
\t# brilho mais presente e aro dourado) sem virar placa sobre a arquitetura.
\tvar glow_a := 0.40 if hovered or selected else 0.32
\tif not functional:
\t\tglow_a *= 0.65
\tfor i in range(3, 0, -1):
\t\tdraw_circle(c, (34.0 if functional else 25.0) * float(i) / 3.0,
\t\t\tColor(accent.r, accent.g, accent.b, glow_a / float(i)))
\tdraw_circle(c, 21.0 if functional else 15.5, Color(0.03, 0.04, 0.09, 0.72))
\tdraw_arc(c, 21.0 if functional else 15.5, 0, TAU, 40,
\t\tColor(accent.r, accent.g, accent.b, 0.92 if functional else 0.65), 2.2, true)"""
new_draw = """\t# 5.23: marcador legivel (disco de contraste, brilho, aro dourado).
\t# 5.32: os tres circulos+disco+aro viraram textura assada por distrito
\t# (mesmo visual, 1 draw call em vez de 5; -64 draws na vista geral).
\tvar mt := _marker_tex_hover if (hovered or selected) else _marker_tex
\tif mt != null:
\t\tdraw_texture_rect(mt, Rect2(c - Vector2(38, 38), Vector2(76, 76)), false)"""
assert old_draw in s
s = s.replace(old_draw, new_draw)

bake = '''

## 5.32: assa glow radial + disco escuro + aro na cor do distrito numa
## textura 76x76 (escala 1:1 com o mundo), gerada uma vez no setup.
func _bake_marker(hover_state: bool) -> Texture2D:
\tvar size_px := 76
\tvar img := Image.create(size_px, size_px, false, Image.FORMAT_RGBA8)
\tvar glow_r := 34.0 if functional else 25.0
\tvar disc_r := 21.0 if functional else 15.5
\tvar glow_a := 0.40 if hover_state else 0.32
\tif not functional:
\t\tglow_a *= 0.65
\tvar arc_a := 0.92 if functional else 0.65
\tvar center := Vector2(size_px, size_px) * 0.5
\tfor y in range(size_px):
\t\tfor x in range(size_px):
\t\t\tvar d := Vector2(x + 0.5, y + 0.5).distance_to(center)
\t\t\tvar col := Color(0, 0, 0, 0)
\t\t\t# Glow em 3 degraus suaves, como os circulos originais somados.
\t\t\tvar ga := 0.0
\t\t\tfor i in range(3, 0, -1):
\t\t\t\tvar rr := glow_r * float(i) / 3.0
\t\t\t\tif d < rr:
\t\t\t\t\tga += (glow_a / float(i)) * clampf((rr - d) / 3.0, 0.0, 1.0)
\t\t\tif ga > 0.0:
\t\t\t\tcol = Color(accent.r, accent.g, accent.b, minf(ga, 0.85))
\t\t\t# Disco escuro de contraste com borda suave.
\t\t\tvar disc_t := clampf((disc_r - d) / 1.5 + 0.5, 0.0, 1.0)
\t\t\tif disc_t > 0.0:
\t\t\t\tvar disc := Color(0.03, 0.04, 0.09, 0.72 * disc_t)
\t\t\t\tcol = disc.blend(col) if col.a > 0.0 else disc
\t\t\t\tif col.a < disc.a:
\t\t\t\t\tcol = Color(disc.r, disc.g, disc.b, disc.a)
\t\t\t# Aro dourado (linha de 2.2px centrada em disc_r).
\t\t\tvar arc_t := clampf(1.0 - absf(d - disc_r) / 1.6, 0.0, 1.0)
\t\t\tif arc_t > 0.0:
\t\t\t\tvar arc := Color(accent.r, accent.g, accent.b, arc_a * arc_t)
\t\t\t\tcol = arc.blend(col)
\t\t\timg.set_pixel(x, y, col)
\treturn ImageTexture.create_from_image(img)
'''
s = s.rstrip("\n") + "\n" + bake
io.open(p, "w", encoding="utf-8", newline="\n").write(s)
print("PATCH532_OK")
