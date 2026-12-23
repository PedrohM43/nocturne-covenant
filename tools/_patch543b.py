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

# 1) Opcoes: titulo dourado + qualidade da cidade (config existente) preenchendo o vazio
patch(base + r"\scripts\ui\MainMenu.gd", [
    ('title.add_theme_color_override("font_color", ThemeUI.COL_CYAN)\n\tvb.add_child(title)\n\n\tvar vol_lbl',
     'title.add_theme_color_override("font_color", ThemeUI.COL_GOLD)\n\tvb.add_child(title)\n\n\tvar vol_lbl'),
    ('\tvar guide_btn := Button.new()',
     '''\t# 5.43: qualidade da cidade nas opcoes (antes so no rodape da cidade).
\tvar quality_btn := Button.new()
\tquality_btn.custom_minimum_size = Vector2(0, 44)
\tquality_btn.text = "Qualidade de Véspera: %s" % CityQualityManager.LABELS.get(GameState.city_quality, "Alto")
\tThemeUI.style_button(quality_btn, Color(0.090, 0.074, 0.058))
\tquality_btn.pressed.connect(func():
\t\tAudioManager.play("ui_click")
\t\tvar levels: Array = CityQualityManager.LEVELS
\t\tvar idx := levels.find(GameState.city_quality)
\t\tGameState.city_quality = String(levels[(idx + 1) % levels.size()])
\t\tquality_btn.text = "Qualidade de Véspera: %s" % CityQualityManager.LABELS.get(GameState.city_quality, "Alto")
\t)
\tvb.add_child(quality_btn)

\tvar guide_btn := Button.new()'''),
])

# 2) Acoes do ressonador: uma linha, sem quebra cortada no card
patch(base + r"\scripts\ui\TownScene.gd", [
    ('fl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART',
     'fl.autowrap_mode = TextServer.AUTOWRAP_OFF # 5.43: quebra cortava "Presente" no card\n\t\t\tfl.clip_text = true'),
])

# 3) Interior ambiental: marca d'agua do icone do distrito no vazio do painel
patch(base + r"\scripts\ui\city\CityInteriorView.gd", [
    ("var _ambient: Control",
     "var _ambient: Control\nvar _watermark: TextureRect # 5.43: icone fantasma no painel ambiental"),
    ("\tbody.add_child(_portraits)",
     """\tbody.add_child(_portraits)
\t# 5.43: locais ambientais tinham meio painel vazio; o icone do
\t# distrito em marca d'agua ocupa o espaco com identidade do local.
\t_watermark = TextureRect.new()
\t_watermark.custom_minimum_size = Vector2(0, 190)
\t_watermark.size_flags_vertical = Control.SIZE_EXPAND_FILL
\t_watermark.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
\t_watermark.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
\t_watermark.modulate = Color(1, 1, 1, 0.15)
\t_watermark.mouse_filter = Control.MOUSE_FILTER_IGNORE
\tbody.add_child(_watermark)"""),
    ('\t_icon.visible = _icon.texture != null',
     '\t_icon.visible = _icon.texture != null\n\t_watermark.texture = _icon.texture\n\t_watermark.visible = int(d["tab"]) < 0 and _icon.texture != null'),
])
