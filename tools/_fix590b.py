import io,sys
p=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\SquadFormation.gd"
t=io.open(p,encoding="utf-8").read()
a="# 5.90 mesma pintura master do menu/abas)"
b="# 5.90 mesma pintura master do menu/abas"
assert t.count(a)==1
io.open(p,"w",encoding="utf-8",newline="").write(t.replace(a,b)); print("OK")
