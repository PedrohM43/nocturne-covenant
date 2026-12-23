import io
f = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\vfx\ScenarioAmbience529.gd"
s = io.open(f, encoding="utf-8").read()
s = s.replace("var fog_alpha := 0.05 if reduced else 0.085", "var fog_alpha := 0.06 if reduced else 0.115")
s = s.replace("var ember_alpha := 0.20 if reduced else 0.42", "var ember_alpha := 0.22 if reduced else 0.52")
io.open(f, "w", encoding="utf-8", newline="\n").write(s)
print("tweaked")
