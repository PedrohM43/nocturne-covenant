import pathlib, re, collections
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
scripts = list((r/"scripts").rglob("*.gd"))
# English-looking player strings: quoted, contains space, mostly ascii words, common english words
eng = {"the","of","and","your","you","turn","damage","enemy","enemies","card","cards","health","energy","attack","defense","victory","defeat","continue","back","close","options","settings","volume","quality","help","new","game","load","save","quit","exit","start","select","choose","reward","rewards","shop","rest","event","boss","elite","weak","strong","block","heal","draw","discard","exhaust","cost","level","floor","act","map","deck","hand","pile","relic","relics","gold","ash","ashes","stress","tenacity","broken","break","vulnerable","corrosion","curse","blessing","skill","skills","ultimate","manifestation","insufficient","available","unavailable","locked","unlock","confirm","cancel","yes","no","on","off","enabled","disabled","reduced","motion","speed","fast","slow","normal","high","medium","low","sound","music","mute","muted"}
for p in scripts:
    for i,line in enumerate(p.read_text(encoding="utf-8",errors="replace").splitlines(),1):
        for m in re.findall(r'"([^"\\]{3,80})"', line):
            words=[w.lower() for w in re.findall(r"[A-Za-z]+",m)]
            if words and any(w in eng for w in words) and not m.startswith(("res://","user://")):
                print(f"{p.name}:{i}: {m!r}")
