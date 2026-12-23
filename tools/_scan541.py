import pathlib, re
root = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui")
pat = re.compile(r"[\U0001F000-\U0001FAFF\u2600-\u27BF\u2B00-\u2BFF]")
for f in sorted(root.rglob("*.gd")):
    for i, line in enumerate(f.read_text(encoding="utf-8", errors="ignore").splitlines(), 1):
        if pat.search(line) and "text" in line:
            print(f"{f.name}:{i} {line.strip()[:140]}")
