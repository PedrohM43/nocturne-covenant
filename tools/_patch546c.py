import io, sys, re
f = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\BattleView.gd"
s = io.open(f, encoding="utf-8").read()
s2 = re.sub(r'gift_txt = "\\n.{0,3} Presente para a cidade', 'gift_txt = "\\nPresente para a cidade', s, count=1)
if s2 == s: print("MISS"); sys.exit(1)
io.open(f, "w", encoding="utf-8", newline="").write(s2)
print("OK")
