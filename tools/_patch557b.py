# 5.57b: conteudo da recompensa centrado na vertical (sem vazio so embaixo).
import io
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\BattleView.gd"
s = io.open(p, encoding="utf-8").read()
a = """	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	reward_modal.add_child(vb)"""
b = """	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER # 5.57: respiro dividido
	vb.add_theme_constant_override("separation", 8)
	reward_modal.add_child(vb)"""
assert a in s
s = s.replace(a, b, 1)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("PATCH557B OK")
