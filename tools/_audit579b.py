import pathlib, sys, re
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
for p in sorted((r/"scripts").rglob("*.gd")):
    for i,line in enumerate(p.read_text(encoding="utf-8",errors="replace").splitlines(),1):
        if re.search(r'get\("type"',line) and ("text" in line or "to_upper" in line or "%" in line):
            print(f"{p.name}:{i}: {line.strip()}")
        if "_type_pt" in line: print(f"  _type_pt {p.name}:{i}: {line.strip()}")
