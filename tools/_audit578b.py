import pathlib, sys, collections
sys.stdout.reconfigure(encoding="utf-8", errors="replace")
r = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
btn=collections.Counter(); styled=collections.Counter()
for p in sorted((r/"scripts").rglob("*.gd")):
    s=p.read_text(encoding="utf-8",errors="replace")
    btn[p.name]+=s.count("Button.new()")
    styled[p.name]+=s.count("style_button(")
for k in sorted(set(btn)|set(styled)):
    if btn[k] or styled[k]: print(k, "Button.new",btn[k],"style_button",styled[k])
print("total buttons",sum(btn.values()),"styled calls",sum(styled.values()))
# ThemeUI style_button body
s=(r/"scripts/ui/ThemeUI.gd").read_text(encoding="utf-8")
i=s.find("static func style_button")
print(s[i:i+1800])
