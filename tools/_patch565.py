import io
p = r'C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523'
def patch(path, pairs):
    s = io.open(path, encoding='utf-8').read()
    for old, new in pairs:
        assert s.count(old) == 1, (path, old, s.count(old))
        s = s.replace(old, new)
    io.open(path, 'w', encoding='utf-8', newline='').write(s)
    print('patched', path)
patch(p + r'\scripts\ui\BattleView.gd', [
    ('_trigger_anime_cutin(cid, String(ego.get("name", "EGO SKILL")), "EGO MANIFESTATION',
     '_trigger_anime_cutin(cid, String(ego.get("name", "SUPREMA")), "MANIFESTA\u00c7\u00c3O DO EGO'),
    ('_trigger_anime_cutin("kaelen", "EGO MANIFESTATION", "KAELEN',
     '_trigger_anime_cutin("kaelen", "MANIFESTA\u00c7\u00c3O DO EGO", "CARDEAL DO A\u00c7O") # QA 5.65: titulo em portugues, sem nome duplicado\n\t\t\tif false: _trigger_anime_cutin("kaelen", "x", "KAELEN'),
])
patch(p + r'\scripts\ui\EventView.gd', [
    ('panel.custom_minimum_size = Vector2(1000, 470)',
     'panel.custom_minimum_size = Vector2(1000, 432) # 5.65: menos vazio sob as opcoes'),
    ('art.texture = ThemeUI.load_tex_safe(String(ev_data.get("art", "")))',
     '''art.texture = ThemeUI.load_tex_safe(String(ev_data.get("art", "")))
\t# 5.65: poco_moedas e ponte_ossos sao o mesmo arquivo (hash identico);
\t# enquanto a arte propria do Poco nao existe (ASSETS_NECESSARIOS.md),
\t# recorte inferior aproximado + veu esverdeado diferenciam a leitura.
\tif String(ev_data.get("art", "")).ends_with("poco_moedas.webp") and art.texture != null:
\t\tvar atlas := AtlasTexture.new()
\t\tatlas.atlas = art.texture
\t\tvar ts := art.texture.get_size()
\t\tatlas.region = Rect2(ts.x * 0.18, ts.y * 0.42, ts.x * 0.64, ts.y * 0.58)
\t\tart.texture = atlas
\t\tart.modulate = Color(0.82, 1.02, 0.94)'''),
])
