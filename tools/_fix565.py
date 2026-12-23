import io, re
p = r'C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523\scripts\ui\BattleView.gd'
s = io.open(p, encoding='utf-8').read()
pat = re.compile(r'_trigger_anime_cutin\("kaelen", "MANIFESTA.*?if false: _trigger_anime_cutin\("kaelen", "x", "KAELEN[^\n]*\n', re.S)
assert len(pat.findall(s)) == 1, pat.findall(s)
s = pat.sub('_trigger_anime_cutin("kaelen", "MANIFESTA\u00c7\u00c3O DO EGO", "CARDEAL DO A\u00c7O") # QA 5.65: portugues, sem nome duplicado\n', s)
io.open(p, 'w', encoding='utf-8', newline='').write(s)
print('cleaned')
