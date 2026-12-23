import io
f = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\BattleView.gd"
s = io.open(f, encoding="utf-8").read()
pairs = [
 ('(hb["bar"] as ProgressBar).value = st', '_tween_bar530(hb["bar"] as ProgressBar, float(st))'),
 ('(eb["hp_bar"] as ProgressBar).value = int(e["hp"])', '_tween_bar530(eb["hp_bar"] as ProgressBar, float(int(e["hp"])))'),
 ('(eb["ten_bar"] as ProgressBar).value = int(e["tenacity"])', '_tween_bar530(eb["ten_bar"] as ProgressBar, float(int(e["tenacity"])))'),
 ('top_hp_bar.value = GameState.squad_hp', '_tween_bar530(top_hp_bar, float(GameState.squad_hp))'),
]
for a,b in pairs:
    assert a in s, a
    s = s.replace(a,b,1)
anchor = "func _spawn_floater("
helper = '''# 5.30: barras deslizam ate o valor real (dano/cura legiveis sem salto);
# movimento reduzido ou diferenca minima aplica direto.
func _tween_bar530(bar: ProgressBar, target: float) -> void:
	if bar == null:
		return
	if GameState.reduced_motion or absf(bar.value - target) < 0.6:
		bar.value = target
		return
	if bar.has_meta("tw530"):
		var old: Tween = bar.get_meta("tw530")
		if old != null and old.is_valid():
			old.kill()
	var tw := create_tween()
	tw.tween_property(bar, "value", target, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	bar.set_meta("tw530", tw)


'''
assert anchor in s
s = s.replace(anchor, helper + anchor, 1)
io.open(f,"w",encoding="utf-8",newline="\n").write(s)
print("bars530 ok")
