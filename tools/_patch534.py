import io
p=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\BattleView.gd"
s=io.open(p,encoding="utf-8").read()
subs=[
('backlight.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.TEXT, 0.30))',
 'backlight.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.TEXT, 0.52 if e["tier"] == "boss" else (0.38 if e["tier"] == "elite" else 0.30))) # 5.34 presenca'),
('pool.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.PLANE_VOID, 0.74))',
 'pool.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.PLANE_VOID, 0.46 if e["tier"] == "boss" else 0.74)) # 5.34: poco nao apaga o chefe'),
('halo.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.HP_ENEMY, 0.22))',
 'halo.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.HP_ENEMY, 0.34 if e["tier"] == "boss" else 0.22)) # 5.34'),
]
for a,b in subs:
    assert a in s, a
    s=s.replace(a,b)
io.open(p,"w",encoding="utf-8",newline="\n").write(s)
print("PATCH534_OK")
