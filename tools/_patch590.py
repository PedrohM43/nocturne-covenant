import io,sys
base=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
p=base+r"\scripts\core\TownDB.gd"; t=io.open(p,encoding="utf-8").read()
n=t.count("Reduz em -1 EP")
if n!=4: print("FAIL potencial",n); sys.exit(1)
t=t.replace("Reduz em -1 EP","Reduz em 1 EP")
io.open(p,"w",encoding="utf-8",newline="").write(t); print("OK TownDB",n)
p=base+r"\scripts\ui\SquadFormation.gd"; t=io.open(p,encoding="utf-8").read()
a='ThemeUI.load_tex_safe("res://assets/backgrounds/town_kurogane.webp")'
b='ThemeUI.load_tex_safe("res://assets/city/02_city_master/city_vespera_clean.webp") # 5.90 mesma pintura master do menu/abas'
if t.count(a)!=1: print("FAIL formacao",t.count(a)); sys.exit(1)
io.open(p,"w",encoding="utf-8",newline="").write(t.replace(a,b)); print("OK SquadFormation")
