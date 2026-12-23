import io, sys
base = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def patch(path, pairs):
    t = io.open(path, encoding="utf-8").read()
    for old, new in pairs:
        if old not in t:
            print("MISS", path.split("\\")[-1], old[:70]); sys.exit(1)
        t = t.replace(old, new, 1)
    io.open(path, "w", encoding="utf-8", newline="").write(t)
    print("OK", path.split("\\")[-1])

# Loja: nome visivel da cidade + raridade na linha + estado vazio + captura apos reveal
patch(base + r"\scripts\ui\ShopView.gd", [
    ('_make_col("PRESENTES PARA KUROGANE")', '_make_col("PRESENTES PARA V\\u00c9SPERA")'),
    ('btn.text = (" [COMPRADO]" if sold else "[%d' ,
     'btn.text = (" [COMPRADO]" if sold else "[%d'),
    ('% [price, g["name"], g["desc"]])',
     '% [price, g["name"], String(g.get("rarity", "")), g["desc"]])'),
    ('_frame_cnt >= 15', '_frame_cnt >= 75'),
])
# raridade no formato: troca o trecho do formato do presente
p = base + r"\scripts\ui\ShopView.gd"
t = io.open(p, encoding="utf-8").read()
import re
t2 = re.sub(r'(\[COMPRADO\]" if sold else "\[)%d ([^"]*?)%s\\n%s"',
            r'\1%d \2%s \\u00b7 %s\\n%s"', t, count=1)
assert t2 != t, "formato presente"
# estado vazio honesto
old = "\t\tcol_gifts.add_child(btn)\n\t\t_reveal_row(btn, shop_cards.size() + shop_relics.size() + 1 + i, animate)"
new = old + '\n\tif shop_gifts.is_empty():\n\t\tvar empty535 := Label.new()\n\t\tempty535.text = "O mercador n\\u00e3o trouxe presentes nesta visita."\n\t\tempty535.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART\n\t\tThemeUI.apply_label(empty535, "meta", UITokens.TEXT_2)\n\t\tcol_gifts.add_child(empty535)'
assert old in t2
t2 = t2.replace(old, new, 1)
io.open(p, "w", encoding="utf-8", newline="").write(t2)
print("OK ShopView raridade/vazio")

# Praca: retratos maiores com nome, paineis translucidos, fontes/botoes maiores
patch(base + r"\scripts\ui\TownScene.gd", [
    ('scene_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL, ThemeUI.COL_ACCENT))',
     'scene_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color(ThemeUI.COL_PANEL, 0.90), ThemeUI.COL_ACCENT)) # 5.35 pintura respira'),
    ('pcard.custom_minimum_size = Vector2(148, 178)',
     'pcard.custom_minimum_size = Vector2(196, 236) # 5.35 presenca na praca'),
    ('square_presentations.append(sp)',
     'square_presentations.append(sp)\n\t\tvar pname535 := Label.new()\n\t\tpname535.text = String(c_info.get("short", p_cid)).to_upper()\n\t\tpname535.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER\n\t\tpname535.add_theme_font_size_override("font_size", 15)\n\t\tpname535.add_theme_color_override("font_color", ThemeUI.COL_GOLD)\n\t\tpname535.set_anchors_and_offsets_preset(PRESET_BOTTOM_WIDE)\n\t\tpname535.offset_top = -30\n\t\tpname535.mouse_filter = Control.MOUSE_FILTER_IGNORE\n\t\tpcard.add_child(pname535)'),
    ('scene_desc.add_theme_font_size_override("font_size", 14)',
     'scene_desc.add_theme_font_size_override("font_size", 15)'),
    ('lines_lbl.add_theme_font_size_override("font_size", 14)',
     'lines_lbl.add_theme_font_size_override("font_size", 15)'),
    ('btn.custom_minimum_size = Vector2(0, 46)',
     'btn.custom_minimum_size = Vector2(0, 56) # 5.35 escolhas legiveis'),
    ('matrix_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL, ThemeUI.COL_BORDER))',
     'matrix_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color(ThemeUI.COL_PANEL, 0.90), ThemeUI.COL_BORDER)) # 5.35'),
])
print("PATCH535 OK")
