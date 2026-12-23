# 5.55: marca dagua do interior presente + descricao maior
import io
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\city\CityInteriorView.gd"
s = io.open(p, encoding="utf-8").read()
subs = [
 ("_watermark.custom_minimum_size = Vector2(0, 260)", "_watermark.custom_minimum_size = Vector2(0, 300)"),
 ("_watermark.modulate = Color(1, 1, 1, 0.30)", "_watermark.modulate = Color(1, 1, 1, 0.58) # 5.55 presenca do distrito"),
 ("_desc.add_theme_font_size_override(\"font_size\", 14)", "_desc.add_theme_font_size_override(\"font_size\", 15)"),
]
for a,b in subs:
    assert a in s, a
    s = s.replace(a,b,1)
io.open(p,"w",encoding="utf-8",newline="").write(s)
print("PATCH555 OK")
