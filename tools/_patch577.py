import pathlib, sys
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
# TownDB: 4 descricoes de potencial
p = r/"scripts/core/TownDB.gd"; s = p.read_text(encoding="utf-8")
n = s.count("custo da Ego Skill")
assert n == 4, n
s = s.replace("custo da Ego Skill", "custo da Suprema")
p.write_text(s, encoding="utf-8", newline="")
# TownScene: cabecalho do cartao da Suprema
p = r/"scripts/ui/TownScene.gd"; s = p.read_text(encoding="utf-8")
a = "EGO SKILL (SUPREMA): %s"
assert s.count(a) == 1
s = s.replace(a, "SUPREMA: %s")
p.write_text(s, encoding="utf-8", newline="")
# MainMenu: ajuda
p = r/"scripts/ui/MainMenu.gd"; s = p.read_text(encoding="utf-8")
a = "usam Ego Skills,"
assert s.count(a) == 1
s = s.replace(a, "usam as Supremas,")
p.write_text(s, encoding="utf-8", newline="")
print("577 ok")
