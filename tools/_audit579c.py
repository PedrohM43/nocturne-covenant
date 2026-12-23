import pathlib, sys
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
for name in ["scripts/ui/RunScene.gd","scripts/ui/ShopView.gd","scripts/ui/TownScene.gd"]:
    s=(r/name).read_text(encoding="utf-8").splitlines()
    for i,line in enumerate(s,1):
        if "ctype" in line or ('"type"' in line and "text" in line):
            print(name,i,line.strip())
