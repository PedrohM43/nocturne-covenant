import io
f = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\MapView.gd"
s = io.open(f, encoding="utf-8").read()
assert "var trail_edge :=" in s
s = s.replace("var trail_edge :=", "var trail_edge: bool =")
io.open(f, "w", encoding="utf-8", newline="\n").write(s)
print("fixed")
