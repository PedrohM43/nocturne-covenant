#!/usr/bin/env python3
# Restaura os diagnosticos e testa a borda suave do inimigo em 0.30.
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")

fixes = [
	(
		"pool.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.PLANE_VOID, 0.0))",
		"pool.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.PLANE_VOID, 0.74))",
	),
	(
		"backlight.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.TEXT, 0.0))",
		"backlight.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.TEXT, 0.30))",
	),
	(
		"halo.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.HP_ENEMY, 0.0))",
		"halo.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.HP_ENEMY, 0.22))",
	),
]

for old, new in fixes:
	if old in s:
		s = s.replace(old, new, 1)
		print("restaurado", old.split(".")[0])
	else:
		print("FALTA", old.split(".")[0])

old_fade = 'lmat.set_shader_parameter("frame_fade", 0.08)'
new_fade = 'lmat.set_shader_parameter("frame_fade", 0.30)'
if old_fade in s:
	s = s.replace(old_fade, new_fade, 1)
	print("frame_fade 0.30")
else:
	print("FALTA frame_fade")

p.write_text(s, encoding="utf-8")
