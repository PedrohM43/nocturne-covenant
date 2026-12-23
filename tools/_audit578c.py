import pathlib, sys
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
for p in sorted((r/"scripts").rglob("*.gd")):
    if p.name=="ThemeUI.gd": continue
    for i,line in enumerate(p.read_text(encoding="utf-8",errors="replace").splitlines(),1):
        if 'add_theme_stylebox_override("normal"' in line or "add_theme_stylebox_override('normal'" in line:
            print(f"{p.name}:{i}: {line.strip()}")
