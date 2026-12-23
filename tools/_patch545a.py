import io, sys
base = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
path = base + r"\scripts\ui\TownScene.gd"
s = io.open(path, encoding="utf-8").read()
old = '\t\t"dialogo":\n\t\t\tactive_dialogue = TownDB.get_dialogue_for(selected_char, GameState.get_affection(selected_char), GameState.get_rivalry(selected_char), GameState.cycle)'
new = old + '\n\t\t"encontro":\n\t\t\tactive_is_date = true\n\t\t\tactive_dialogue = TownDB.get_date_scene_for(selected_char, GameState.get_affection(selected_char), GameState.get_rivalry(selected_char))'
if old not in s: print("MISS"); sys.exit(1)
io.open(path, "w", encoding="utf-8", newline="").write(s.replace(old, new, 1))
print("OK")
