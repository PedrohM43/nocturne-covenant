# -*- coding: utf-8 -*-
import io, sys
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def patch(path, pairs):
    s = io.open(path, encoding="utf-8").read()
    for old, new in pairs:
        if old not in s:
            print("MISS", path, old[:60]); sys.exit(1)
        s = s.replace(old, new, 1)
    io.open(path, "w", encoding="utf-8", newline="").write(s)
    print("OK", path)

patch(p + r"\scripts\ui\MainMenu.gd", [
    ('htitle.add_theme_color_override("font_color", ThemeUI.COL_CYAN)',
     'htitle.add_theme_color_override("font_color", ThemeUI.COL_GOLD) # 5.49 titulo dourado, sem azul generico'),
    ("1. Cidade-Farol (Date Sim & Vínculos):", "1. Cidade-Farol e Vínculos:"),
    ("2. Espiral do Pesadelo (Slay the Spire + CZN):", "2. Espiral do Pesadelo:"),
])
patch(p + r"\scripts\ui\BattleView.gd", [
    ('t.text = "GUIA TÁTICO (ESTILO CHAOS ZERO NIGHTMARE)"',
     't.text = "GUIA TÁTICO" # 5.49 sem referencia a outro jogo na UI'),
    ("art.modulate = UITokens.with_alpha(UITokens.TEXT, 0.68)",
     "art.modulate = UITokens.with_alpha(UITokens.TEXT, 0.55) # 5.49 pilha legivel"),
    ("veil.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.38)",
     "veil.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.45) # 5.49 pilha legivel"),
    ('name_lbl.add_theme_font_size_override("font_size", UITokens.FONT_META)',
     'name_lbl.add_theme_font_size_override("font_size", 15) # 5.49 nome da carta legivel na pilha'),
])
old = """\tvar dvb := VBoxContainer.new()
\tdvb.add_theme_constant_override("separation", 10)
\tdpanel.add_child(dvb)
"""
new = """\t# 5.49: marca dagua discreta do retrato preenche o vazio sob as escolhas.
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
\twm.modulate = Color(1, 1, 1, 0.10)
\twm.mouse_filter = Control.MOUSE_FILTER_IGNORE
\tholder.add_child(wm)
\tvar dvb := VBoxContainer.new()
\tdvb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
\tdvb.add_theme_constant_override("separation", 10)
\tholder.add_child(dvb)
"""
patch(p + r"\scripts\ui\TownScene.gd", [(old, new)])
print("PATCH549 DONE")
