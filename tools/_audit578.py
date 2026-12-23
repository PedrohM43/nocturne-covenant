import pathlib, re, sys
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
for pat in ["mouse_default_cursor_shape","CURSOR_POINTING_HAND","tooltip_text","focus_mode","FOCUS_NONE","mouse_filter"]:
    hits=[]
    for p in sorted((r/"scripts").rglob("*.gd")):
        for i,line in enumerate(p.read_text(encoding="utf-8",errors="replace").splitlines(),1):
            if pat in line: hits.append(f"{p.name}:{i}")
    print(pat, len(hits), hits[:20])
