import io, re, sys
base = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def load(p): return io.open(p, encoding="utf-8").read()
def save(p, t): io.open(p, "w", encoding="utf-8", newline="").write(t)

p = base + r"\scripts\ui\TownScene.gd"; t = load(p)
pairs = [
 ('panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL, ThemeUI.COL_GOLD))',
  'panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color(ThemeUI.COL_PANEL, 0.92), ThemeUI.COL_GOLD)) # 5.36'),
 ('bcard.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL_DARK, border_c, 8, 2))',
  'bcard.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(Color(ThemeUI.COL_PANEL_DARK, 0.88), border_c, 8, 2)) # 5.36'),
 ('nlbl.text = "%s  %s" % [b["icon"], b["name"]]',
  'nlbl.text = String(b["name"]) # 5.36 icone desenhado no lugar do emoji'),
]
for old, new in pairs:
    assert old in t, old[:60]; t = t.replace(old, new, 1)
# icone do distrito antes do nome
old = "\t\tvar nlbl := Label.new()"
new = ('\t\tvar bicon536 := TextureRect.new()\n'
       '\t\tbicon536.custom_minimum_size = Vector2(44, 44)\n'
       '\t\tbicon536.expand_mode = TextureRect.EXPAND_IGNORE_SIZE\n'
       '\t\tbicon536.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED\n'
       '\t\tbicon536.texture = ThemeUI.load_tex_safe("res://assets/city/09_ui/icon_%s.png" % b_id)\n'
       '\t\tbicon536.mouse_filter = Control.MOUSE_FILTER_IGNORE\n'
       '\t\tthb.add_child(bicon536)\n\n' + old)
assert old in t; t = t.replace(old, new, 1)
# pips de nivel
old = '\t\tllbl.text = "N'
i = t.index(old); j = t.index("\n", i)
t = t[:i] + '\t\tllbl.text = "\\u25cf".repeat(lvl) + "\\u25cb".repeat(max_lvl - lvl) + "  " + ' + t[i+len('\t\tllbl.text = '):]
save(p, t); print("OK TownScene")

p = base + r"\scripts\ui\CampfireView.gd"; t = load(p)
t2 = re.sub(r'hdr\.text = "[^"]*FOGUEIRA', 'hdr.text = "FOGUEIRA', t, count=1)
assert t2 != t; save(p, t2); print("OK Campfire")

# RunScene pode estar em scripts/ ou scripts/ui/
import glob
cands = glob.glob(base + r"\scripts\**\RunScene.gd", recursive=True)
assert cands, "RunScene"
p = cands[0]; t = load(p)
assert "Kurogane avan" in t
t = t.replace("Kurogane avan", "V\\u00e9spera avan", 1)
t2 = re.sub(r'\\n[^"\\]*Presentes trazidos', r'\\nPresentes trazidos', t, count=1)
assert t2 != t; save(p, t2); print("OK RunScene", p)
print("PATCH536 OK")
