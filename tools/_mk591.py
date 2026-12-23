import io
p=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\tools\_marco587.ps1"
t=io.open(p,encoding="utf-8").read()
t=t.replace("587","591").replace("pos-5.86","pos-5.90")
o=p.replace("587","591")
io.open(o,"w",encoding="utf-8",newline="").write(t); print(o,len(t))
