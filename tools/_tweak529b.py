import io
f = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\MapView.gd"
s = io.open(f, encoding="utf-8").read()
pairs = [
 ("UITokens.with_alpha(UITokens.PLANE_VOID, 0.62)", "UITokens.with_alpha(UITokens.PLANE_VOID, 0.50)"),
 ("UITokens.with_alpha(UITokens.PLANE_VOID, 0.86)", "UITokens.with_alpha(UITokens.PLANE_VOID, 0.76)"),
 ("Color(0.44, 0.36, 0.26, 0.55)", "Color(0.58, 0.49, 0.36, 0.72)"),
 ("ThemeUI.heraldic(rcol).darkened(0.62)", "ThemeUI.heraldic(rcol).darkened(0.42)"),
]
for a,b in pairs:
    assert a in s, a
    s = s.replace(a,b,1)
io.open(f,"w",encoding="utf-8",newline="\n").write(s)
print("map lightened")
