import io, sys
P = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def patch(rel, old, new):
    path = P + "\\" + rel
    t = io.open(path, encoding="utf-8").read()
    assert old in t, rel + " anchor missing: " + old[:60]
    assert t.count(old) == 1, rel + " anchor not unique"
    io.open(path, "w", encoding="utf-8", newline="").write(t.replace(old, new))
    print("OK", rel)

# 1. BattleView: HUD abaixo da barra do run (56px) - rotulo cortado na re-auditoria 5.47
patch(r"scripts\ui\BattleView.gd",
    "\troot_vb.offset_top=8",
    "\troot_vb.offset_top=64 # 5.47: abaixo da barra do run (56), rotulo nao corta")

# 2. EventView: conteudo centrado na vertical, sem vazio morto sob as opcoes
patch(r"scripts\ui\EventView.gd",
    "\tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL",
    "\tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL\n\tvb.alignment = BoxContainer.ALIGNMENT_CENTER # 5.47: sem vazio sob opcoes")

# 3. Interiores funcionais: marca d'agua do icone tambem neles, mais discreta
patch(r"scripts\ui\city\CityInteriorView.gd",
    '\t_watermark.visible = int(d["tab"]) < 0 and _icon.texture != null',
    '\t_watermark.visible = _icon.texture != null # 5.47: funcional tambem, discreto\n\t_watermark.modulate = Color(1, 1, 1, 0.30 if int(d["tab"]) < 0 else 0.15)')
print("PATCH547 DONE")
