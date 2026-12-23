import io
P = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
path = P + r"\scripts\ui\BattleView.gd"
t = io.open(path, encoding="utf-8").read()
old = """func _hero_anchor(cid: String) -> Vector2:
\tfor hb in hero_boxes:
\t\tif String(hb["cid"]) == cid:
\t\t\tvar port: Control = hb["port"]
\t\t\treturn port.get_global_transform() * (port.size * Vector2(0.5, 0.58)) - global_position
\treturn Vector2(340, 260)"""
new = """func _hero_anchor(cid: String) -> Vector2:
\tfor hb in hero_boxes:
\t\tif String(hb["cid"]) == cid:
\t\t\tvar port: Control = hb["port"]
\t\t\t# 5.47: antes do layout o retrato esta no canto; ancora de campo
\t\t\t# evita burst de epifania sobre o HUD no turno 1.
\t\t\tif port.size.x < 8.0 or port.global_position.length() < 8.0:
\t\t\t\treturn Vector2(340, 300)
\t\t\treturn port.get_global_transform() * (port.size * Vector2(0.5, 0.58)) - global_position
\treturn Vector2(340, 260)"""
assert t.count(old) == 1
io.open(path, "w", encoding="utf-8", newline="").write(t.replace(old, new))
print("OK 547c")
