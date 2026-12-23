import io
P = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def app(n,t):
    with io.open(P+"\\"+n,"a",encoding="utf-8",newline="\n") as f: f.write(t)
def write(n,t): io.open(P+"\\"+n,"w",encoding="utf-8",newline="\n").write(t)
app("PROGRESSO_CONTINUO.md", """
## 5.30 UI/menus + marco (2026-12-17)
- Menu: painel translucido (0.82), entrada em cascata (painel surge + itens), hover dourado nos botoes; folha _sheet_menu530 + menu530_antes/depois inspecionados.
- Barras HP/tenacidade/estresse/esquadrao com tween suave (_tween_bar530); floaters ja tinham pop/faixas. Video depois_530_barras sem SCRIPT ERROR.
- Autoteste fonte 126/126 all_passed.
- MARCO: EXE 876271848 B sha256 0167A0B6...800; APK 794320503 B sha256 83EE501B...916; disco 82,82 GB.
- QA marco: cidade 25/25, navegacao 29/29, expedicao 12/12, autoteste EXE 126/126 (log). Cliques reais 17/18: falha deterministica ultrawide 2340x1080 13/16 (cathedral/watcher_room fechado, lower_docks sem ponto) = recorte cover documentado desde 5.22, nao regressao 5.29/5.30; registrado em BUGS_CONHECIDOS.md sem enfraquecer o teste.
- Proxima: 5.31 integracao audiovisual, 5.32 otimizacao, 5.33 revisao integral.
""")
app("CHANGELOG_VISUAL.md", "- 5.30: menu translucido com entrada em cascata e hover dourado; barras com tween suave; marco export+QA 25/29/12 autoteste fonte/EXE 126/126 (cliques 17/18 ultrawide conhecido).\n")
app("BUGS_CONHECIDOS.md", "- QA cliques reais 17/18: em 2340x1080, cathedral/watcher_room nao abrem por clique direto e lower_docks sem ponto (13/16) - recorte cover ultrawide documentado desde 5.22 (distritos alcancaveis por arraste/foco/lista). Deterministico em 2 execucoes 2026-12-17; nao e regressao 5.29/5.30. Correcao futura: clique com foco previo no teste ou extensao ultrawide da pintura (asset faltante).\n")
write("STATUS_ATUAL.md", """# STATUS ATUAL - Desenvolvimento Visual Continuo (5.23+)

- Fase atual: 5.30 UI/menus CONCLUIDA + marco exportado; proxima 5.31 integracao audiovisual
- Desenvolvimento: `01 Atual/p1_VISUAL_523`; base `p1_CITY_522` preservada; saves intactos, perfis isolados; disco 82,82 GB
- Concluido: 5.23 VFX identidade/charge/projectile; 5.24 cartas; 5.25 personagens; 5.26 cut-in dual; 5.27 inimigos; 5.28 Vespara; 5.29 cenario/mapa; 5.30 menu/barras
- Marco 2026-12-17: EXE 876271848 B sha256 0167A0B6...800, APK 794320503 B sha256 83EE501B...916 em build/VisualContinuous
- Testes marco: cidade 25/25, navegacao 29/29, expedicao 12/12, autoteste 126/126 fonte e EXE; cliques 17/18 (ultrawide cover, conhecido em BUGS_CONHECIDOS.md)
- P0 escala 1080p reclassificado: artefato do override.cfg de gravacao
- Proxima acao: 5.31 audiovisual (sincronia golpes/cartas/UI sem sobreposicao), 5.32 otimizacao/estabilidade, 5.33 revisao integral, re-auditoria 5.34+
- Atualizado: 2026-12-17
""")
write("PROXIMOS_PASSOS.md", """# PROXIMOS PASSOS
1. 5.31 integracao audiovisual: auditar AudioManager (dedupe/limites), sincronia contato/som, UI/ambientes/transicoes/recompensas.
2. 5.32 otimizacao/estabilidade/compatibilidade: qualidades, particulas, draw calls, vazamentos, benchmark vs 5.22.
3. 5.33 revisao artistica integral; re-auditar e seguir 5.34+ enquanto houver melhoria relevante.
4. Pendencia conhecida: cliques ultrawide 13/16 (cover) - ver BUGS_CONHECIDOS.md.
""")
print("docs530 ok")
