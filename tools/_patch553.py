# 5.53: chefes legiveis - poco mais escuro, backlight menor, corte luma gentil e lift quente no tier boss
import io
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\BattleView.gd"
s = io.open(p, encoding="utf-8").read()
subs = [
 ("0.52 if e[\"tier\"] == \"boss\" else (0.38", "0.34 if e[\"tier\"] == \"boss\" else (0.38"),
 ("0.46 if e[\"tier\"] == \"boss\" else 0.74", "0.68 if e[\"tier\"] == \"boss\" else 0.74"),
 ("Color(1.38, 1.30, 1.34, entry) if tier519 == \"boss\"", "Color(1.58, 1.42, 1.34, entry) if tier519 == \"boss\""),
 ("lmat.set_shader_parameter(\"key_low\", 0.008)", "lmat.set_shader_parameter(\"key_low\", 0.002 if e[\"tier\"] == \"boss\" else 0.008) # 5.53 chefe fumaca nao some no corte"),
 ("lmat.set_shader_parameter(\"key_high\", 0.055)", "lmat.set_shader_parameter(\"key_high\", 0.022 if e[\"tier\"] == \"boss\" else 0.055)"),
]
for a,b in subs:
    assert a in s, a
    s = s.replace(a,b,1)
io.open(p,"w",encoding="utf-8",newline="").write(s)
print("PATCH553 OK")
