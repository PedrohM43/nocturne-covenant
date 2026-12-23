import io
f = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\MainMenu.gd"
s = io.open(f, encoding="utf-8").read()
pairs = [
 ("var status_lbl: Label\n",
  "var status_lbl: Label\nvar _card530: PanelContainer\nvar _vb530: VBoxContainer\n"),
 ("func _ready() -> void:\n\t_build_ui()\n",
  "func _ready() -> void:\n\t_build_ui()\n\t_animate_entrance530()\n"),
 ("Color(0.070, 0.054, 0.042, 0.92)", "Color(0.070, 0.054, 0.042, 0.82)"),
 ("\tcenter.add_child(card)\n", "\tcenter.add_child(card)\n\t_card530 = card\n"),
 ("\tcard.add_child(vb)\n", "\tcard.add_child(vb)\n\t_vb530 = vb\n"),
]
for a,b in pairs:
    assert a in s, a
    s = s.replace(a,b,1)
s += '''

# 5.30: entrada do menu - painel surge da nevoa e itens em cascata;
# hover dos botoes com brilho dourado suave. Movimento reduzido: instantaneo.
func _animate_entrance530() -> void:
	if _card530 == null or _vb530 == null:
		return
	for ch in _vb530.get_children():
		if ch is Button:
			var b := ch as Button
			b.mouse_entered.connect(func() -> void:
				if GameState.reduced_motion or b.disabled:
					return
				var tw := create_tween()
				tw.tween_property(b, "modulate", Color(1.14, 1.08, 0.96), 0.14))
			b.mouse_exited.connect(func() -> void:
				var tw := create_tween()
				tw.tween_property(b, "modulate", Color.WHITE, 0.18))
	if GameState.reduced_motion:
		return
	_card530.modulate = Color(1, 1, 1, 0)
	var tw := create_tween()
	tw.tween_property(_card530, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	var delay := 0.12
	for ch in _vb530.get_children():
		var c := ch as Control
		if c == null:
			continue
		c.modulate = Color(1, 1, 1, 0)
		var t2 := create_tween()
		t2.tween_interval(delay)
		t2.tween_property(c, "modulate:a", 1.0, 0.38).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		delay += 0.07
'''
io.open(f,"w",encoding="utf-8",newline="\n").write(s)
print("menu530 ok")
