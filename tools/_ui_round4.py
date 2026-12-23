#!/usr/bin/env python3
# Rodada 4: palco em faixa uniforme (o radial deixava o canto escuro e o card
# nao ganhava anel), retratos um tom abaixo, inimigo com arte emoldurada e
# cartas sem qualquer halo. Tudo medido: anel de 8 px vs silhueta.
from pathlib import Path

# 1. Faixa de palco: 3 paradas verticais, constante na horizontal.
t = Path("scripts/ui/ThemeUI.gd")
tt = t.read_text(encoding="utf-8")
anchor = "# Halo radial: cor no centro, zero na borda. Usado atras do inimigo, nunca do aliado."
if "func stage_band" not in tt:
	band = '''# Faixa de palco: luz uniforme na horizontal e queda so nas bordas de cima e
# de baixo. O radial deixava as cartas das pontas sem anel claro em volta.
static func stage_band(color: Color) -> GradientTexture2D:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.22, 0.78, 1.0])
	grad.colors = PackedColorArray([
		Color(color.r, color.g, color.b, 0.0),
		color,
		color,
		Color(color.r, color.g, color.b, 0.0)
	])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill_from = Vector2(0.0, 0.0)
	tex.fill_to = Vector2(0.0, 1.0)
	tex.width = 8
	tex.height = 256
	return tex


'''
	tt = tt.replace(anchor, band + anchor, 1)
	t.write_text(tt, encoding="utf-8")
	print("stage_band criado")
else:
	print("stage_band ja existe")

# 2. BattleView: usa a faixa, escurece o card, emoldura a arte do inimigo e
#    poe um veu leve no retrato do heroi.
b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")
pairs = [
	("stage_glow.texture = ThemeUI.radial_glow(UITokens.with_alpha(UITokens.PLANE_STAGE, 0.95))",
	 "stage_glow.texture = ThemeUI.stage_band(UITokens.with_alpha(UITokens.PLANE_STAGE, 1.0))"),
	# retrato: veu curto para a arte nao competir com o palco
	("		port_wrap.add_child(port)\n",
	 "		port_wrap.add_child(port)\n"
	 "		# Veu de 14%: a arte fica um degrau abaixo do palco, e o card (nao o\n"
	 "		# brilho do traje) e o que separa a unidade do fundo.\n"
	 "		var port_veil := ColorRect.new()\n"
	 "		port_veil.set_anchors_and_offsets_preset(PRESET_FULL_RECT)\n"
	 "		port_veil.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.14)\n"
	 "		port_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE\n"
	 "		port_wrap.add_child(port_veil)\n"),
	# arte do inimigo emoldurada: o card escuro domina a area
	("		tex.offset_left=-8\n		tex.offset_right=8\n		tex.offset_top=0\n		tex.offset_bottom=-8",
	 "		tex.offset_left=10\n		tex.offset_right=-10\n		tex.offset_top=26\n		tex.offset_bottom=-72"),
]
for old, new in pairs:
	if old not in s:
		print("FALTA:", old.splitlines()[0][:60])
		continue
	s = s.replace(old, new, 1)
	print("ok", old.splitlines()[0][:50])
b.write_text(s, encoding="utf-8")

# 3. Tokens: card mais escuro, faixa mais clara.
u = Path("scripts/ui/UITokens.gd")
uu = u.read_text(encoding="utf-8")
uu = uu.replace('static var PLANE_CARD := Color("#1B1820")', 'static var PLANE_CARD := Color("#15131C")')
uu = uu.replace('static var PLANE_STAGE := Color("#544E5C")', 'static var PLANE_STAGE := Color("#625C6E")')
u.write_text(uu, encoding="utf-8")
print("PLANE_CARD #15131C / PLANE_STAGE #625C6E")
