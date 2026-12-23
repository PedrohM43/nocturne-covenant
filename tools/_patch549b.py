# -*- coding: utf-8 -*-
import io, sys
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\TownScene.gd"
s = io.open(p, encoding="utf-8").read()
pairs = [
 ("wm.modulate = Color(1, 1, 1, 0.10)", "wm.modulate = Color(1, 1, 1, 0.14)"),
 ("""\tprompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
\tprompt.add_theme_font_size_override("font_size", 14)""",
  """\tprompt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
\tprompt.custom_minimum_size = Vector2(0, 46) # 5.49 holder nao colapsa o prompt
\tprompt.add_theme_font_size_override("font_size", 14)"""),
]
for old, new in pairs:
    if old not in s:
        print("MISS", old[:50]); sys.exit(1)
    s = s.replace(old, new, 1)
io.open(p, "w", encoding="utf-8", newline="").write(s)
print("PATCH549B DONE")
