# 5.53b: contraste final do chefe (poco/lift/halo)
import io
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\BattleView.gd"
s = io.open(p, encoding="utf-8").read()
subs = [
 ("0.68 if e[\"tier\"] == \"boss\" else 0.74", "0.86 if e[\"tier\"] == \"boss\" else 0.74"),
 ("Color(1.58, 1.42, 1.34, entry) if tier519 == \"boss\"", "Color(1.95, 1.70, 1.55, entry) if tier519 == \"boss\""),
 ("0.34 if e[\"tier\"] == \"boss\" else 0.22", "0.50 if e[\"tier\"] == \"boss\" else 0.22"),
]
for a,b in subs:
    assert a in s, a
    s = s.replace(a,b,1)
io.open(p,"w",encoding="utf-8",newline="").write(s)
print("PATCH553B OK")
