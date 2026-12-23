# -*- coding: utf-8 -*-
import io, sys
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\TownScene.gd"
s = io.open(p, encoding="utf-8").read()
for var in ("phdr", "mhdr", "ash_lbl", "done_lbl"):
    old = '%s.add_theme_color_override("font_color", ThemeUI.COL_CYAN)' % var
    if old not in s:
        print("MISS", var); sys.exit(1)
    s = s.replace(old, '%s.add_theme_color_override("font_color", ThemeUI.COL_GOLD) # 5.52 cabecalho dourado' % var, 1)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("PATCH552 DONE")
