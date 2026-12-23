import io,sys
p=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\SquadFormation.gd"
t=io.open(p,encoding="utf-8").read()
a='ThemeUI.load_tex_safe("res://assets/city/02_city_master/city_vespera_clean.webp") # 5.90 mesma pintura master do menu/abas'
b='ThemeUI.load_tex_safe("res://assets/city/02_city_master/city_vespera_clean.webp")) # 5.90 mesma pintura master do menu/abas'
if t.count(a)!=1: print("FAIL",t.count(a)); sys.exit(1)
io.open(p,"w",encoding="utf-8",newline="").write(t.replace(a,b)); print("FIXED")
