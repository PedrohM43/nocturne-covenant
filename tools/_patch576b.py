import pathlib, re
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
p = r / "scripts/ui/ThemeUI.gd"; s = p.read_text(encoding="utf-8")
for var in ["scroll_bg", "grab", "grab_hi"]:
    s = s.replace(f"{var}.content_margin_left = 2", f"{var}.content_margin_left = 5")
    s = s.replace(f"{var}.content_margin_right = 2", f"{var}.content_margin_right = 5")
p.write_text(s, encoding="utf-8", newline="")
print("576b ok")
