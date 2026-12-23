#!/usr/bin/env python3
# Segunda fase do vidro: os paineis que ainda liam como capa preta sao a barra do
# topo (RunScene), o bloco de VIDA DA COMITIVA, o de TURNO e as cartas de heroi.
# A carta de heroi vira vidro fumê, mas ganha uma cama solida no rodape para nome,
# barra e estresse continuarem legiveis.
from pathlib import Path

r = Path("scripts/ui/RunScene.gd")
rs = r.read_text(encoding="utf-8")


def rswap(old: str, new: str, tag: str) -> None:
	global rs
	if old not in rs:
		print(f"FALTA {tag}")
		return
	rs = rs.replace(old, new, 1)
	print(f"ok {tag}")


rswap(
	"""	bar_st.bg_color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.97)""",
	"""	# Barra do topo em vidro: o cenario aparece atras e a faixa preta de 56 px
	# deixa de cortar a cena. Os rotulos tem outline proprio para segurar a leitura.
	bar_st.bg_color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.58)""",
	"barra do topo em vidro",
)

count = rs.count("UITokens.with_alpha(UITokens.PLANE_VOID, 0.96)")
rs = rs.replace(
	"UITokens.with_alpha(UITokens.PLANE_VOID, 0.96)",
	"UITokens.with_alpha(UITokens.PLANE_VOID, 0.62)",
)
print(f"ok botoes do topo em vidro ({count})")
r.write_text(rs, encoding="utf-8")

b = Path("scripts/ui/BattleView.gd")
s = b.read_text(encoding="utf-8")


def swap(old: str, new: str, tag: str) -> None:
	global s
	if old not in s:
		print(f"FALTA {tag}")
		return
	s = s.replace(old, new, 1)
	print(f"ok {tag}")


swap(
	"""	hp_cluster.add_theme_stylebox_override("panel", ThemeUI.role_panel())""",
	"""	hp_cluster.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_CHROME, 0.62)))""",
	"VIDA DA COMITIVA em vidro",
)

swap(
	"""	syn_panel.add_theme_stylebox_override("panel", ThemeUI.role_panel())""",
	"""	syn_panel.add_theme_stylebox_override("panel",
		ThemeUI.role_panel(UITokens.with_alpha(UITokens.PLANE_CHROME, 0.62)))""",
	"TURNO em vidro",
)

swap(
	"""	panel.add_theme_stylebox_override("panel", ThemeUI.role_card(false, broken, false))""",
	"""	# Vidro fumê: o cenario atravessa a carta. O busto e a cama do rodape (nome,
	# barra, estresse) seguram a leitura; antes a carta era um retangulo de carvao.
	var edge := UITokens.HP_ENEMY if broken else UITokens.with_alpha(UITokens.TEXT_3, 0.35)
	panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(
		UITokens.with_alpha(UITokens.PLANE_CARD, 0.55),
		edge, UITokens.RADIUS, UITokens.BORDER))""",
	"carta de heroi em vidro",
)

swap(
	"""		var hvb := VBoxContainer.new()
		hvb.add_theme_constant_override("separation", 4)
		hcard.add_child(hvb)""",
	"""		# Cama do rodape: a carta e vidro, mas nome, barra e estresse precisam de
		# base solida. Gradiente linear do meio para baixo, sem aresta visivel.
		var bed := TextureRect.new()
		bed.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
		bed.offset_top = 120
		bed.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		bed.stretch_mode = TextureRect.STRETCH_SCALE
		bed.texture = ThemeUI.vertical_fade(
			UITokens.with_alpha(UITokens.PLANE_CARD, 0.35), UITokens.PLANE_CARD)
		bed.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hcard.add_child(bed)

		var hvb := VBoxContainer.new()
		hvb.add_theme_constant_override("separation", 4)
		hcard.add_child(hvb)""",
	"cama do rodape da carta",
)

b.write_text(s, encoding="utf-8")
