import io, os
root=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
fp=os.path.join(root,r"scripts\ui\RunScene.gd"); s=io.open(fp,encoding='utf-8').read()
pairs=[
('deck_modal.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(UITokens.PLANE_CHROME, UITokens.ARCANE))',
 'deck_modal.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(UITokens.PLANE_CHROME, UITokens.ACCENT)) # 5.62: fio dourado, nao azul generico'),
('''	lbl.text = "BARALHO UNIFICADO DO ESQUADRAO (%d CARTAS)" % GameState.run_deck.size()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", UITokens.FONT_UNIT)
	lbl.add_theme_color_override("font_color", UITokens.ARCANE)''',
 '''	lbl.text = "BARALHO UNIFICADO DO ESQUADRAO (%d CARTAS)" % GameState.run_deck.size()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", UITokens.FONT_UNIT)
	lbl.add_theme_color_override("font_color", UITokens.ACCENT) # 5.62: titulo dourado'''),
('relics_lbl.add_theme_color_override("font_color", UITokens.ARCANE)',
 'relics_lbl.add_theme_color_override("font_color", UITokens.ACCENT) # 5.62: rotulo da barra dourado'),
]
for old,new in pairs:
    assert s.count(old)==1,(old[:50],s.count(old)); s=s.replace(old,new)
io.open(fp,'w',encoding='utf-8',newline='').write(s); print('PATCH562 OK')
