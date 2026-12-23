# -*- coding: utf-8 -*-
import io, sys, json
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
path = p + r"\scripts\ui\TownScene.gd"
s = io.open(path, encoding="utf-8").read()
# remove watermark do dialogo (5.49), vira unico no painel direito
old_wm = """\t# 5.49: marca dagua discreta do retrato preenche o vazio sob as escolhas.
\t# PanelContainer ajusta todos os filhos ao retangulo: wm atras, dvb na frente.
\tvar wm := TextureRect.new()
\twm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
\twm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
\twm.texture = ThemeUI.portrait_for(TownDB.get_character(selected_char), _character_mood())
\twm.modulate = Color(1, 1, 1, 0.08)
\twm.mouse_filter = Control.MOUSE_FILTER_IGNORE
\tdpanel.add_child(wm)
"""
if old_wm not in s:
    print("MISS wm dialogo"); sys.exit(1)
s = s.replace(old_wm, "", 1)
old_rp = """\tright_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL, ThemeUI.COL_BORDER))
\thb.add_child(right_panel)
"""
new_rp = """\tright_panel.add_theme_stylebox_override("panel", ThemeUI.make_panel_style(ThemeUI.COL_PANEL, ThemeUI.COL_BORDER))
\thb.add_child(right_panel)
\t# 5.50: marca dagua discreta do retrato atras de todo o painel direito
\t# (dialogo/potencial/cartas sem vazio morto). PanelContainer ajusta os
\t# dois filhos ao retangulo: wm atras, scroll na frente.
\tvar rwm := TextureRect.new()
\trwm.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
\trwm.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
\trwm.texture = ThemeUI.portrait_for(ch, _character_mood())
\trwm.modulate = Color(1, 1, 1, 0.07)
\trwm.mouse_filter = Control.MOUSE_FILTER_IGNORE
\tright_panel.add_child(rwm)
"""
if old_rp not in s:
    print("MISS right_panel"); sys.exit(1)
s = s.replace(old_rp, new_rp, 1)
io.open(path, "w", encoding="utf-8", newline="").write(s)
# normaliza settings do perfil isolado de QA (save contaminado medio/reduzido)
d = p + r"\build\VisualContinuous\testes\profile523\Godot\app_userdata\Nocturne Covenant"
for f in ("save.json", "save_qa.json"):
    fp = d + "\\" + f
    j = json.load(io.open(fp, encoding="utf-8"))
    j["city_quality"] = "alto"; j["reduced_motion"] = False
    io.open(fp, "w", encoding="utf-8", newline="").write(json.dumps(j, indent=2, ensure_ascii=False))
    print("PROFILE", f, "alto/false")
print("PATCH550 DONE")
