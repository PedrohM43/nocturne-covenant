import pathlib, sys
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
p = r/"scripts/ui/BattleView.gd"; s = p.read_text(encoding="utf-8")
a = 'sub.text = ("%s · %s %s" % [String(info.get("short", "Neutro")), ticon, ctype]).to_upper()'
assert s.count(a) == 1, s.count(a)
s = s.replace(a, 'sub.text = ("%s · %s %s" % [String(info.get("short", "Neutro")), ticon, _type_pt(ctype)]).to_upper() # 5.79 tipo em portugues no tile da pilha')
p.write_text(s, encoding="utf-8", newline="")
print("579 ok")
