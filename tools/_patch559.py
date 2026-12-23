import io
p=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\BattleView.gd"
s=io.open(p,encoding='utf-8').read()
old="\tvar shot_frame := 30\n"
new="\tvar shot_frame := 90 # 5.59: combate comum assentado apos a compra, nao no meio dela\n"
assert s.count(old)==1, s.count(old)
io.open(p,'w',encoding='utf-8',newline='').write(s.replace(old,new))
print('PATCH559 OK')
