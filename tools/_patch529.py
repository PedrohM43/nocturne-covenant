# -*- coding: utf-8 -*-
import io, sys
P = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"

def patch(path, pairs):
    s = io.open(path, encoding="utf-8").read()
    for old, new in pairs:
        if new in s:
            print("JA", path); continue
        assert old in s, "ANCORA NAO ACHADA em %s: %r" % (path, old[:70])
        s = s.replace(old, new, 1)
    io.open(path, "w", encoding="utf-8", newline="\n").write(s)
    print("OK", path)

# --- BattleView: camada de ambiente 5.29 apos o veu do fundo ---
patch(P + r"\scripts\ui\BattleView.gd", [
    ('const VFX523 := preload("res://scripts/ui/vfx/CombatVFX523.gd")',
     'const VFX523 := preload("res://scripts/ui/vfx/CombatVFX523.gd")\nconst AMBIENCE529 := preload("res://scripts/ui/vfx/ScenarioAmbience529.gd") # 5.29: atmosfera do cenario'),
    ("\tshade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.06)\n\tadd_child(shade)\n",
     "\tshade.color = UITokens.with_alpha(UITokens.PLANE_VOID, 0.06)\n\tadd_child(shade)\n\n"
     "\t# 5.29: nevoa baixa + brasas do cenario, entre o fundo e o palco.\n"
     "\tvar ambience529 = AMBIENCE529.new()\n"
     "\tambience529.act = GameState.current_act\n"
     "\tadd_child(ambience529)\n"),
])

# --- MapView: mapa vivo 5.29 ---
patch(P + r"\scripts\ui\MapView.gd", [
    ("var _frame_cnt: int = 0\n",
     "var _frame_cnt: int = 0\nvar _t529: float = 0.0\nvar _avail_buttons529: Array = []\n"),
    ("func _process(_delta: float) -> void:\n\t_frame_cnt += 1\n",
     "func _process(delta: float) -> void:\n\t_frame_cnt += 1\n"
     "\t# 5.29: pulso dos caminhos abertos + fluxo nas arestas ativas.\n"
     "\tif not GameState.reduced_motion:\n"
     "\t\t_t529 += delta\n"
     "\t\tvar pulse := 0.86 + 0.14 * sin(_t529 * 2.6)\n"
     "\t\tfor b in _avail_buttons529:\n"
     "\t\t\tif is_instance_valid(b):\n"
     "\t\t\t\tb.modulate = Color(pulse + 0.14, pulse + 0.12, pulse + 0.08)\n"
     "\t\tif map_canvas != null and _frame_cnt % 2 == 0:\n"
     "\t\t\tmap_canvas.queue_redraw()\n"),
    ("\tfor ch in map_canvas.get_children():\n\t\tch.queue_free()\n\tnode_positions.clear()\n",
     "\tfor ch in map_canvas.get_children():\n\t\tch.queue_free()\n\tnode_positions.clear()\n\t_avail_buttons529.clear()\n"),
    ("\t\t\tvar target_id := nid\n",
     "\t\t\tif avail:\n\t\t\t\t_avail_buttons529.append(b)\n\t\t\tvar target_id := nid\n"),
    ("""\t\t\t\tvar active_edge := bool(n.get("cleared", false)) and GameState.available_node_ids.has(String(nxt_id))
\t\t\t\tvar col := UITokens.with_alpha(UITokens.ACCENT, 0.85) if active_edge else Color(0.44, 0.36, 0.26, 0.55)
\t\t\t\tvar w := 3.5 if active_edge else 2.0
\t\t\t\tmap_canvas.draw_line(p1, p2, col, w, true)""",
     """\t\t\t\tvar active_edge := bool(n.get("cleared", false)) and GameState.available_node_ids.has(String(nxt_id))
\t\t\t\tvar trail_edge := bool(n.get("cleared", false)) and GameState.get_node_by_id(String(nxt_id)).get("cleared", false)
\t\t\t\tvar col := UITokens.with_alpha(UITokens.ACCENT, 0.85) if active_edge else (Color(0.62, 0.55, 0.38, 0.80) if trail_edge else Color(0.44, 0.36, 0.26, 0.55))
\t\t\t\tvar w := 3.5 if active_edge else (2.6 if trail_edge else 2.0)
\t\t\t\tmap_canvas.draw_line(p1, p2, col, w, true)
\t\t\t\t# 5.29: fluxo luminoso subindo pelo caminho aberto.
\t\t\t\tif active_edge and not GameState.reduced_motion:
\t\t\t\t\tvar seg := p2 - p1
\t\t\t\t\tvar total := seg.length()
\t\t\t\t\tif total > 1.0:
\t\t\t\t\t\tvar dirv := seg / total
\t\t\t\t\t\tvar off := fposmod(_t529 * 46.0, 26.0)
\t\t\t\t\t\tvar d := off
\t\t\t\t\t\twhile d < total:
\t\t\t\t\t\t\tvar a := p1 + dirv * d
\t\t\t\t\t\t\tvar b2 := p1 + dirv * minf(d + 9.0, total)
\t\t\t\t\t\t\tmap_canvas.draw_line(a, b2, Color(1.0, 0.92, 0.72, 0.75), 2.0, true)
\t\t\t\t\t\t\td += 26.0"""),
    ("""\t\t\t\t\tmap_canvas.draw_line(a, b2, Color(1.0, 0.92, 0.72, 0.75), 2.0, true)
\t\t\t\t\t\t\td += 26.0""",
     """\t\t\t\t\tmap_canvas.draw_line(a, b2, Color(1.0, 0.92, 0.72, 0.75), 2.0, true)
\t\t\t\t\t\t\td += 26.0
\t# 5.29: marcador da posicao atual do esquadrao na Espiral.
\tif GameState.current_node_id != "" and node_positions.has(GameState.current_node_id):
\t\tvar cp: Vector2 = node_positions[GameState.current_node_id]
\t\tvar rr := 34.0 + (0.0 if GameState.reduced_motion else 2.5 * sin(_t529 * 2.6))
\t\tmap_canvas.draw_arc(cp, rr, 0.0, TAU, 40, Color(0.98, 0.85, 0.55, 0.90), 2.5, true)
\t\tmap_canvas.draw_circle(cp + Vector2(0, -rr - 7.0), 3.5, Color(0.98, 0.85, 0.55, 0.95))"""),
])
print("PATCH529_DONE")
