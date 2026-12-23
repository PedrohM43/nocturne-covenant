#!/usr/bin/env python3
# Orcamento de acento no topo do run: o ouro sai do chrome (barra, botoes,
# recursos, titulo) e fica so no CTA e no alvo selecionado da batalha.
from pathlib import Path

p = Path("scripts/ui/RunScene.gd")
s = p.read_text(encoding="utf-8")

pairs = [
	# fio inferior da barra: chrome neutro
	("bar_st.border_color = UITokens.with_alpha(UITokens.ACCENT, 0.40)",
	 "bar_st.border_color = UITokens.with_alpha(UITokens.TEXT_3, 0.30)"),
	# titulo do ato: dado, nao acento
	("ThemeUI.header(title_lbl, UITokens.FONT_BODY, UITokens.ACCENT)",
	 "ThemeUI.header(title_lbl, UITokens.FONT_BODY, UITokens.TEXT)"),
	# separadores
	("sep_a.color = UITokens.with_alpha(UITokens.ACCENT, 0.30)",
	 "sep_a.color = UITokens.with_alpha(UITokens.TEXT_3, 0.25)"),
	("sep_b.color = UITokens.with_alpha(UITokens.ACCENT, 0.30)",
	 "sep_b.color = UITokens.with_alpha(UITokens.TEXT_3, 0.25)"),
	# recursos: numero legivel, sem ouro
	('shards_lbl.add_theme_color_override("font_color", UITokens.ACCENT)',
	 'shards_lbl.add_theme_color_override("font_color", UITokens.TEXT_2)'),
	('ash_lbl.add_theme_color_override("font_color", UITokens.ACCENT)',
	 'ash_lbl.add_theme_color_override("font_color", UITokens.TEXT_2)'),
	# botoes do topo: fio neutro
	("_style_top_btn(deck_btn, UITokens.with_alpha(UITokens.PLANE_VOID, 0.96), UITokens.with_alpha(UITokens.ACCENT, 0.65))",
	 "_style_top_btn(deck_btn, UITokens.with_alpha(UITokens.PLANE_VOID, 0.96), UITokens.with_alpha(UITokens.TEXT_3, 0.40))"),
	("_style_top_btn(mute_btn, UITokens.with_alpha(UITokens.PLANE_VOID, 0.96), UITokens.with_alpha(UITokens.ACCENT, 0.45))",
	 "_style_top_btn(mute_btn, UITokens.with_alpha(UITokens.PLANE_VOID, 0.96), UITokens.with_alpha(UITokens.TEXT_3, 0.40))"),
	# recuar: acao secundaria, nao bloco vermelho no chrome
	("_style_top_btn(retreat_btn, UITokens.with_alpha(UITokens.HP_ENEMY, 0.96), UITokens.with_alpha(UITokens.HP_ENEMY, 0.75))",
	 "_style_top_btn(retreat_btn, UITokens.with_alpha(UITokens.PLANE_VOID, 0.96), UITokens.with_alpha(UITokens.TEXT_3, 0.40))"),
]

for old, new in pairs:
	if old not in s:
		print("FALTA:", old[:64])
		continue
	s = s.replace(old, new, 1)
	print("ok", old[:52])

# O texto do botao tambem entra em TEXT_2 (sem vermelho no chrome).
old_ret = "\tretreat_btn.text = \"Recuar p/ Town\"\n"
new_ret = ("\tretreat_btn.text = \"Recuar p/ Town\"\n"
		   "\tretreat_btn.add_theme_color_override(\"font_color\", UITokens.TEXT_2)\n"
		   "\tretreat_btn.add_theme_color_override(\"font_hover_color\", UITokens.TEXT)\n")
if old_ret in s:
	s = s.replace(old_ret, new_ret, 1)
	print("ok retirada de cor do texto")
else:
	print("FALTA texto recuar")

p.write_text(s, encoding="utf-8")
print("RunScene.gd atualizado")
