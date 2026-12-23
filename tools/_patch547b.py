import io
P = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
path = P + r"\scripts\ui\BattleView.gd"
t = io.open(path, encoding="utf-8").read()
old = '\thp_cluster.custom_minimum_size = Vector2(540, 56)'
assert t.count(old) == 1
t = t.replace(old, '\thp_cluster.custom_minimum_size = Vector2(540, 46) # 5.47: devolve respiro ao palco')
io.open(path, "w", encoding="utf-8", newline="").write(t)
print("OK 547b")
