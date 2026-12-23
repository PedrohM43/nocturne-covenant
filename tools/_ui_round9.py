#!/usr/bin/env python3
# Rodada 9, tres correcoes de medicao/cor:
# 1. o contraste de texto media o decil de uma caixa que e 90% fundo e devolvia
#    a media diluida; passa a medir o miolo do glifo contra o fundo local;
# 2. apply_label recebia cor e a cor nunca aparecia: LabelSettings vence theme
#    override. Duplica as settings quando ha cor;
# 3. os cantos dourados do alvo duplicavam o acento do fio (e o icone de
#    reliquia ja conta como elemento dourado).
from pathlib import Path

# 1. auditor: nucleo do glifo
a = Path("tools/ui_audit.py")
s = a.read_text(encoding="utf-8")
old = """	amostras.sort(key=lambda t: t[0])
	idx = int(len(amostras) * 0.90)
	top = amostras[idx:]
	mid = amostras[len(amostras) // 2]
	fg = tuple(int(round(sum(c[i] for c in top) / len(top))) for i in (1, 2, 3))
	bg = (mid[1], mid[2], mid[3])
	return wcag(fg, bg), fg[0] * 65536 + fg[1] * 256 + fg[2], bg[0] * 65536 + bg[1] * 256 + bg[2]"""
new = """	amostras.sort(key=lambda t: t[0])
	mid = amostras[len(amostras) // 2]
	# Fundo = mediana. Texto = pixels acima da metade do caminho entre a mediana
	# e o pixel mais claro. O decil fixo diluia o glifo quando a caixa tinha
	# mais fundo do que letra e acusava falha de contraste que nao existia.
	hi = amostras[-1][0]
	thr = mid[0] + (hi - mid[0]) * 0.45
	top = [t for t in amostras if t[0] >= thr]
	if len(top) < 8:
		top = amostras[int(len(amostras) * 0.90):]
	fg = tuple(int(round(sum(c[i] for c in top) / len(top))) for i in (1, 2, 3))
	bg = (mid[1], mid[2], mid[3])
	return wcag(fg, bg), fg[0] * 65536 + fg[1] * 256 + fg[2], bg[0] * 65536 + bg[1] * 256 + bg[2]"""
if old in s:
	s = s.replace(old, new, 1)
	a.write_text(s, encoding="utf-8")
	print("auditor: nucleo do glifo")
else:
	print("FALTA bloco do auditor")

# 2. apply_label honra a cor
t = Path("scripts/ui/ThemeUI.gd")
tt = t.read_text(encoding="utf-8")
old_apply = """	lbl.label_settings = label_settings_for(role)
	if color.a > 0.0:
		lbl.add_theme_color_override("font_color", color)"""
new_apply = """	var settings := label_settings_for(role)
	if color.a > 0.0:
		# LabelSettings vence theme override: sem duplicar, a cor passada pelo
		# chamador nunca aparecia (custo de carta ilegal nao escurecia).
		settings = settings.duplicate()
		settings.font_color = color
	lbl.label_settings = settings"""
if old_apply in tt:
	tt = tt.replace(old_apply, new_apply, 1)
	t.write_text(tt, encoding="utf-8")
	print("apply_label honra cor")
else:
	print("FALTA apply_label")

# 3. cantos do alvo em neutro
b = Path("scripts/ui/BattleView.gd")
bb = b.read_text(encoding="utf-8")
old_gc = "\t\tvar gc := UITokens.ACCENT\n\t\tvar pulse := 0.48 + 0.28 * sin(anim_time * 4.0)"
new_gc = "\t\t# Neutro: o fio dourado da carta ja marca o alvo, e o ouro tem orcamento.\n\t\tvar gc := UITokens.TEXT_2\n\t\tvar pulse := 0.34 + 0.16 * sin(anim_time * 4.0)"
if old_gc in bb:
	bb = bb.replace(old_gc, new_gc, 1)
	b.write_text(bb, encoding="utf-8")
	print("cantos do alvo neutros")
else:
	print("FALTA gc")
