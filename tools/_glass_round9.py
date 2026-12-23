#!/usr/bin/env python3
# Fecha o diagnostico e calibra a chave do inimigo: a arte e fumaca (luma
# 0.007-0.03), entao o fundo sobrevive ao corte e forma um retangulo escuro.
# Corte um pouco acima do fundo + borda suave de 14% resolve sem apagar o corpo.
from pathlib import Path

p = Path("scripts/ui/BattleView.gd")
s = p.read_text(encoding="utf-8")

fixes = [
	("\t_enemies_row = enemies_row\n\tenemies_row.modulate.a = 0.0", "\t_enemies_row = enemies_row"),
]

for old, new in fixes:
	if old in s:
		s = s.replace(old, new, 1)
		print("restaurado enemies_row")
	else:
		print("FALTA enemies_row")

old_block = """			# So o inimigo recebe a borda suave: a arte dele e fumaca e enche o
			# quadro, entao o corte de luminancia sozinho deixava um retangulo.
			lmat.set_shader_parameter("frame_fade", 0.30)"""

new_block = """			# So o inimigo recebe o corte proprio: a arte dele e fumaca (luma
			# 0.007-0.03) e o fundo passa pelo corte padrao, virando um retangulo
			# escuro no palco. Corte acima do fundo + borda suave de 14%.
			lmat.set_shader_parameter("key_low", 0.012)
			lmat.set_shader_parameter("key_high", 0.070)
			lmat.set_shader_parameter("frame_fade", 0.14)"""

if old_block in s:
	s = s.replace(old_block, new_block, 1)
	print("chave do inimigo calibrada")
else:
	print("FALTA bloco frame_fade")

p.write_text(s, encoding="utf-8")
