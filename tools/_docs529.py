import io
P = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def app(name, text):
    with io.open(P+"\\"+name, "a", encoding="utf-8", newline="\n") as f: f.write(text)
def write(name, text):
    io.open(P+"\\"+name, "w", encoding="utf-8", newline="\n").write(text)

app("PROGRESSO_CONTINUO.md", """
## 5.29 cenarios/mapa CONCLUIDA (2026-12-17 retomada)
- ScenarioAmbience529: nevoa baixa em bandas + brasas/poeira ascendentes por ato (ato1 frio, ato2 violeta/brasa), qualidade e movimento reduzido respeitados; folha depois_529_cenario inspecionada, alpha reforcado apos primeira leitura.
- Mapa vivo: nos disponiveis pulsam, fluxo luminoso nas arestas ativas, trilha percorrida mais clara, marcador dourado da posicao atual; painel/veu clareados apos inspecao (legibilidade). Frame mapa529_depois inspecionado.
- QA expedicao 12/12 (x3, inclui gravacao), autoteste fonte 126/126 all_passed, sem SCRIPT ERROR. Parse error trail_edge corrigido no caminho.
- Proxima: 5.30 UI/menus/UX.
""")
app("CHANGELOG_VISUAL.md", "- 5.29: atmosfera de cenario por ato (nevoa/brasas) + mapa vivo (pulso/fluxo/trilha/marcador) e legibilidade do mapa; QA expedicao 12/12, autoteste 126/126.\n")
write("STATUS_ATUAL.md", """# STATUS ATUAL - Desenvolvimento Visual Continuo (5.23+)

- Fase atual: 5.29 cenarios/mapa CONCLUIDA; proxima 5.30 UI/menus/UX
- Desenvolvimento: `01 Atual/p1_VISUAL_523`; base `p1_CITY_522` preservada; saves intactos, perfis isolados
- Concluido: 5.23 VFX identidade + charge/projectile; 5.24 cartas auditadas + sinergias premium; 5.25 personagens vivos; 5.26 cut-in dual; marco export+QA 25/29/12 autoteste 126/126 fonte/EXE; 5.27 inimigos/chefes; 5.28 Vespara; 5.29 cenario/mapa
- P0 escala 1080p reclassificado: artefato do override.cfg de gravacao (ver BUGS_CONHECIDOS.md)
- Ultimos testes: QA expedicao 12/12, autoteste fonte 126/126 (2026-12-17)
- Proxima acao: 5.30 microinteracoes/menu principal/transicoes; depois 5.31 audiovisual, 5.32 otimizacao, 5.33 revisao integral; export+QA 25/29/12+autoteste EXE no proximo marco
- Atualizado: 2026-12-17
""")
write("PROXIMOS_PASSOS.md", """# PROXIMOS PASSOS
1. 5.30 UI/menus/UX: menu principal primeira impressao, microinteracoes (botoes/barras/numeros), transicoes sem corte seco.
2. 5.31 integracao audiovisual; 5.32 otimizacao/estabilidade; 5.33 revisao artistica integral e re-auditoria 5.34+.
3. Proximo marco: export Windows/Android + QA cidade 25/25, navegacao 29/29, expedicao 12/12, autoteste fonte/EXE.
""")
print("docs ok")
