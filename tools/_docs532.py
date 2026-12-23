import io
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def app(f, t):
    with io.open(p + "\\" + f, "a", encoding="utf-8") as fh: fh.write(t)
app("PROGRESSO_CONTINUO.md", """
## 5.32 otimizacao/estabilidade (2026-12-17 retomada)
- Benchmark alternado 2 rodadas 523 vs 522 (dados brutos em performance/bench532_*): cidade repouso 523 4,15/4,11 ms draws 194 vs 522 3,76/3,70 draws 130; combate 523 avg 5,82/4,39 p95 8,12/6,78 draws 428/364 vs 522 avg 4,85/3,93 p95 6,99/5,93 draws 356 (carga externa VALDORNE=6 processos no combate, 0 na cidade). Orfaos 0 em tudo, RAM ~55 MB, texturas cidade ~201 MB.
- Causa do custo da cidade: marcador 5.28 desenhava 5 primitivas por distrito. Correcao: glow+disco+aro assados em textura 76x76 por distrito no setup (CityHotspot._bake_marker), mesmo visual (folha _sheet_532_marcador inspecionada antes/depois).
- Pos-otimizacao (bench532b): repouso 2,93/3,19 ms (341/313 fps) draws 98 - abaixo dos 130 da 5.22; navegacao 3,17/3,16 draws 100; interior 2,21/1,77 draws 141; baixo 3,27/2,64; reduzido 0,90/0,91. P95 repouso 3,92/4,18 ms.
- Qualidades verificadas no codigo: particulas 1.0/0.55/0.25/0.12, populacao 26/16/8/6, nevoa 4/3/2/1 planos, chuva/reflexos so alto/medio, parallax fora no reduzido.
- Autoteste fonte pos-5.32: all_passed=True (126). Sem SCRIPT ERROR/ObjectDB nos logs novos.
- Proxima: 5.33 revisao artistica integral (todas as telas, 6 resolucoes), correcoes, marco export+QA.
""")
app("CHANGELOG_VISUAL.md", "- 5.32: marcador de distrito assado em textura (draws cidade 194->98, repouso ~341 fps); benchmark cidade/combate vs 5.22 com dados brutos; orfaos 0.\n")
status = """# STATUS ATUAL - Desenvolvimento Visual Continuo (5.23+)

- Fase atual: 5.32 otimizacao CONCLUIDA; proxima 5.33 revisao artistica integral
- Desenvolvimento: `01 Atual/p1_VISUAL_523`; base `p1_CITY_522` preservada; saves intactos, perfis isolados; disco ~84 GB
- Concluido: 5.23 VFX; 5.24 cartas; 5.25 personagens; 5.26 cut-in dual; 5.27 inimigos; 5.28 Vespara; 5.29 cenario/mapa; 5.30 menu/barras; 5.31 audiovisual; 5.32 otimizacao (marcador assado, draws 194->98)
- Benchmark 5.32: cidade repouso 2,93/3,19 ms P95 3,92/4,18 draws 98; combate avg 5,82/4,39 p95 8,12/6,78 (carga VALDORNE registrada); orfaos 0
- Testes: autoteste fonte 126/126 pos-5.32; marco anterior QA 25/25, 29/29, 12/12, EXE 126/126; cliques 17/18 ultrawide conhecido
- Proxima acao: 5.33 revisao integral (capturas/videos todas as telas, 6 resolucoes, autocritica, correcoes), marco export+QA 25/29/12+autoteste fonte/EXE, re-auditoria 5.34+
- Atualizado: 2026-12-17
"""
io.open(p + "\\STATUS_ATUAL.md", "w", encoding="utf-8", newline="\n").write(status)
io.open(p + "\\PROXIMOS_PASSOS.md", "w", encoding="utf-8", newline="\n").write("""# PROXIMOS PASSOS
1. 5.33 revisao artistica integral: capturas/videos de todas as telas nas 6 resolucoes, autocritica, correcoes e reteste.
2. Marco: export Windows/Android + QA cidade 25/navegacao 29/expedicao 12 + autoteste fonte/EXE.
3. Re-auditar e seguir 5.34+ enquanto houver melhoria relevante autorizada.
4. Pendencia conhecida: cliques ultrawide 13/16 (cover) - ver BUGS_CONHECIDOS.md.
""")
print("DOCS532_OK")
