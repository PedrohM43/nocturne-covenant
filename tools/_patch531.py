import io
P = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
f = P + r"\scripts\ui\MainMenu.gd"
s = io.open(f, encoding="utf-8").read()
old = """			b.mouse_entered.connect(func() -> void:
				if GameState.reduced_motion or b.disabled:
					return"""
new = """			b.mouse_entered.connect(func() -> void:
				if not b.disabled:
					AudioManager.play("hover", 0.03)
				if GameState.reduced_motion or b.disabled:
					return"""
assert old in s; s = s.replace(old, new, 1)
io.open(f,"w",encoding="utf-8",newline="\n").write(s)

f = P + r"\scripts\ui\MapView.gd"
s = io.open(f, encoding="utf-8").read()
old = """			var target_id := nid
			b.pressed.connect(func(): node_selected.emit(target_id))"""
new = """			var target_id := nid
			if avail:
				b.mouse_entered.connect(func() -> void: AudioManager.play("hover", 0.03))
			b.pressed.connect(func() -> void:
				AudioManager.play("ui_click")
				node_selected.emit(target_id))"""
assert old in s; s = s.replace(old, new, 1)
io.open(f,"w",encoding="utf-8",newline="\n").write(s)
print("audio531 ok")
