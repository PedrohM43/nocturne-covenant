import io, sys
f = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\BattleView.gd"
s = io.open(f, encoding="utf-8").read()
if "shot_frame = 64" not in s: print("MISS"); sys.exit(1)
io.open(f, "w", encoding="utf-8", newline="").write(s.replace("shot_frame = 64", "shot_frame = 110 # 5.46: painel apos clarao em battle_speed 1.0", 1))
print("OK")
