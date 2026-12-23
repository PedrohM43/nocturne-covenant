import io
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def app(f,t):
    with io.open(p+"\\"+f,"a",encoding="utf-8") as fh: fh.write(t)
app("PROGRESSO_CONTINUO.md","""
## 5.33 revisao artistica integral (2026-12-17 retomada)
- Capturas rev533_* de 14 telas em 1280x720 (menu/cidade/abas 2-4/mapa/combate/chefe/elite/fogueira/loja/evento/resumo/recompensa) + menu/combate/mapa em 960x540 e 2340x1080; folha _sheet_533_telas inspecionada + combate/aba3/fogueira em tamanho real.
- Autocritica: cidade/combate/mapa/esquadrao/fogueira/resumo coesos e legiveis; defeito real unico: botoes Construir/Aprimorar em azul claro generico destoando da identidade gotica. Correcao: role_button primario dourado (unico style_button azul do jogo), recaptura rev533_aba3_depois inspecionada, autoteste fonte 126/126.
- Observacoes sem correcao (registradas p/ 5.34): aba Praca densa/escura, loja escura, presenca do chefe discreta, captura do menu no frame inicial da cascata.
## Marco pos-5.33 (2026-12-17)
- EXE 876276280 B sha256 9CDDA0E8...EFA; APK 794320503 B sha256 EA74D5FE...433; disco 83,43 GB.
- QA cidade 25/25, navegacao 29/29, expedicao 12/12, orfaos 0; autoteste fonte 126/126 e EXE 126/126 all_passed (log do perfil; JSON do EXE nao gravado, resultado no godot.log).
- Proxima: re-auditoria 5.34 (presenca de inimigos/chefes, legibilidade loja/praca).
""")
app("CHANGELOG_VISUAL.md","- 5.33: revisao integral 14 telas + 3 em 960/2340; botao Construir azul -> primario dourado; marco export+QA 25/29/12 autoteste fonte/EXE 126/126.\n")
status="""# STATUS ATUAL - Desenvolvimento Visual Continuo (5.23+)

- Fase atual: 5.33 revisao integral CONCLUIDA + marco exportado; proxima re-auditoria 5.34
- Desenvolvimento: `01 Atual/p1_VISUAL_523`; base `p1_CITY_522` preservada; saves intactos, perfis isolados; disco 83,43 GB
- Concluido: 5.23 VFX; 5.24 cartas; 5.25 personagens; 5.26 cut-in; 5.27 inimigos; 5.28 Vespara; 5.29 cenario/mapa; 5.30 menu/barras; 5.31 audiovisual; 5.32 otimizacao (draws 194->98); 5.33 revisao integral (botao Construir dourado)
- Marco 2026-12-17: EXE 876276280 B sha256 9CDDA0E8...EFA, APK 794320503 B sha256 EA74D5FE...433 em build/VisualContinuous
- Testes marco: cidade 25/25, navegacao 29/29, expedicao 12/12, autoteste 126/126 fonte e EXE, orfaos 0; cliques 17/18 ultrawide conhecido
- Proxima acao: 5.34 presenca de inimigos/chefes + legibilidade loja/praca; seguir backlog por impacto
- Atualizado: 2026-12-17
"""
io.open(p+"\\STATUS_ATUAL.md","w",encoding="utf-8",newline="\n").write(status)
io.open(p+"\\PROXIMOS_PASSOS.md","w",encoding="utf-8",newline="\n").write("""# PROXIMOS PASSOS
1. 5.34 re-auditoria: presenca/iluminacao de inimigos e chefes, legibilidade da loja e da aba Praca.
2. Seguir backlog por impacto x exposicao / custo; marco export+QA a cada conjunto relevante.
3. Pendencia conhecida: cliques ultrawide 13/16 (cover) - ver BUGS_CONHECIDOS.md.
""")
print("DOCS533_OK")
