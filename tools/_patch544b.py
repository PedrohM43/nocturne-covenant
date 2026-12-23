import io, sys
base = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
path = base + r"\scripts\ui\TownScene.gd"
s = io.open(path, encoding="utf-8").read()
old = """func _build_char_deck_preview(parent_vb: VBoxContainer, cid: String) -> void:
\tvar scroll := ScrollContainer.new()
\tscroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
\tparent_vb.add_child(scroll)

\tvar vb := VBoxContainer.new()
\tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
\tvb.add_theme_constant_override("separation", 8)
\tscroll.add_child(vb)"""
new = """func _build_char_deck_preview(parent_vb: VBoxContainer, cid: String) -> void:
\t# 5.44: ScrollContainer colapsava a largura do filho (painel vazio na
\t# captura); baralho inicial cabe sem rolagem, VBox direto.
\tvar vb := VBoxContainer.new()
\tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
\tvb.size_flags_vertical = Control.SIZE_EXPAND_FILL
\tvb.add_theme_constant_override("separation", 8)
\tparent_vb.add_child(vb)"""
if old not in s:
    print("MISS"); sys.exit(1)
io.open(path, "w", encoding="utf-8", newline="").write(s.replace(old, new, 1))
print("OK")
