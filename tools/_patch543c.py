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
patch(base + r"\scripts\ui\TownScene.gd", [
    ('fl.text = "Ações: " + flags_txt', 'fl.text = flags_txt # 5.43: sem prefixo p/ caber no card'),
    ('fl.add_theme_font_size_override("font_size", 11)', 'fl.add_theme_font_size_override("font_size", 10)'),
])
patch(base + r"\scripts\ui\city\CityInteriorView.gd", [
    ("_watermark.custom_minimum_size = Vector2(0, 190)", "_watermark.custom_minimum_size = Vector2(0, 260)"),
    ("_watermark.modulate = Color(1, 1, 1, 0.15)", "_watermark.modulate = Color(1, 1, 1, 0.30)"),
])
