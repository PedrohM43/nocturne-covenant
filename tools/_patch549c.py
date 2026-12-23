# -*- coding: utf-8 -*-
import io, sys
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\TownScene.gd"
s = io.open(p, encoding="utf-8").read()
old = """\t# 5.49: marca dagua discreta do retrato preenche o vazio sob as escolhas.
\tvar holder := Control.new()
\tholder.size_flags_vertical = Control.SIZE_EXPAND_FILL
\tholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
\tdpanel.add_child(holder)
\tvar wm := TextureRect.new()
\twm.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
\twm.offset_left = -272
\twm.offset_top = -352
\twm.offset_right = -8
\twm.offset_bottom = -8
\twm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
\twm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
\twm.texture = ThemeUI.portrait_for(TownDB.get_character(selected_char), _character_mood())
\twm.modulate = Color(1, 1, 1, 0.14)
\twm.mouse_filter = Control.MOUSE_FILTER_IGNORE
\tholder.add_child(wm)
\tvar dvb := VBoxContainer.new()
\tdvb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
\tdvb.add_theme_constant_override("separation", 10)
\tholder.add_child(dvb)
"""
new = """\t# 5.49: marca dagua discreta do retrato preenche o vazio sob as escolhas.
\t# PanelContainer ajusta todos os filhos ao retangulo: wm atras, dvb na frente.
\tvar wm := TextureRect.new()
\twm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
\twm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
\twm.texture = ThemeUI.portrait_for(TownDB.get_character(selected_char), _character_mood())
\twm.modulate = Color(1, 1, 1, 0.08)
\twm.mouse_filter = Control.MOUSE_FILTER_IGNORE
\tdpanel.add_child(wm)
\tvar dvb := VBoxContainer.new()
\tdvb.add_theme_constant_override("separation", 10)
\tdpanel.add_child(dvb)
"""
if old not in s:
    print("MISS holder"); sys.exit(1)
s = s.replace(old, new, 1)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("PATCH549C DONE")
