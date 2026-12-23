#!/usr/bin/env python3
# Borda suave do inimigo: a arte e fumaca e enche o quadro; sem o fade de 8% o
# corte de luminancia deixa uma aresta reta visivel sobre a neblina.
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")

old = """		var luma_shader := ThemeUI.load_shader_safe("res://assets/fx/luma_key.gdshader")
		if luma_shader != null:
			var lmat := ShaderMaterial.new()
			lmat.shader = luma_shader
			tex.material = lmat"""

new = """		var luma_shader := ThemeUI.load_shader_safe("res://assets/fx/luma_key.gdshader")
		if luma_shader != null:
			var lmat := ShaderMaterial.new()
			lmat.shader = luma_shader
			# So o inimigo recebe a borda suave: a arte dele e fumaca e enche o
			# quadro, entao o corte de luminancia sozinho deixava um retangulo.
			lmat.set_shader_parameter("frame_fade", 0.08)
			tex.material = lmat"""

if old in s:
	p.write_text(s.replace(old, new, 1), encoding="utf-8")
	print("borda suave no inimigo")
else:
	print("FALTA bloco luma do inimigo")
