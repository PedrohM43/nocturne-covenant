import pathlib, re, sys
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
eng = {"the","your","you","turn","damage","enemy","enemies","health","defense","victory","defeat","continue","back","close","options","settings","quality","help","game","load","quit","exit","start","select","choose","reward","rewards","shop","rest","boss","weak","strong","block","heal","draw","discard","exhaust","level","floor","deck","hand","pile","relic","relics","gold","stress","tenacity","broken","break","vulnerable","corrosion","curse","blessing","skill","skills","ultimate","manifestation","insufficient","available","unavailable","locked","unlock","confirm","cancel","enabled","disabled","reduced","motion","speed","fast","slow","normal","high","medium","low","sound","music","mute","muted","ego","attack","card","cards","energy","cost","act","map","event","elite","save","new","volume"}
for p in sorted((r/"scripts").rglob("*.gd")):
    if p.name in ("QaHarness.gd","SelfTestRunner.gd","CardDB.gd"): continue
    for i,line in enumerate(p.read_text(encoding="utf-8",errors="replace").splitlines(),1):
        for m in re.findall(r'"([^"\\]{3,90})"', line):
            if " " not in m or "_" in m or m.startswith(("res://","user://","--")): continue
            words=[w.lower() for w in re.findall(r"[A-Za-z]+",m)]
            hits=[w for w in words if w in eng]
            if hits: print(f"{p.name}:{i}: {m!r} hits={hits}")
