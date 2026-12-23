import io
P = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def app(rel, txt):
    with io.open(P + "\\" + rel, "a", encoding="utf-8", newline="") as f:
        f.write(txt)
def write(rel, txt):
    io.open(P + "\\" + rel, "w", encoding="utf-8", newline="").write(txt)

app("PROGRESSO_CONTINUO.md", "- 5.47 re-auditoria eventos/elites/derrota/interiores: HUD de combate abaixo da barra do run, burst de epifania ancorado no heroi (antes canto sobre HUD), evento centrado, marca dagua em interiores funcionais; capturas rev547 antes/depois inspecionadas; autoteste fonte all_passed.\n")
app("CHANGELOG_VISUAL.md", "\n## 5.47\n- BattleView root offset_top 64 (abaixo da barra do run 56) e hp_cluster 46: rotulo VIDA DA COMITIVA legivel.\n- _hero_anchor com guarda pre-layout: burst de epifania do turno 1 no heroi, nao no canto sobre o HUD.\n- EventView conteudo centrado na vertical; interiores funcionais com marca dagua discreta do icone (0.15).\n")
write("STATUS_ATUAL.md", """# STATUS ATUAL - Desenvolvimento Visual Continuo (5.23+)

- Fase atual: 5.47 CONCLUIDA; proxima 5.48 backlog/re-auditoria
- Desenvolvimento: `01 Atual/p1_VISUAL_523`; base `p1_CITY_522` preservada; saves intactos, perfis isolados; disco ~81 GB
- Concluido: 5.23 VFX; 5.24 cartas; 5.25 personagens; 5.26 cut-in; 5.27 inimigos; 5.28 Vespara; 5.29 cenario/mapa; 5.30 menu/barras; 5.31 audiovisual; 5.32 otimizacao draws 98; 5.33 revisao integral; 5.34 chefe legivel; 5.35 praca/loja; 5.36 construir icones; 5.37 rodape; 5.38 HUD; 5.39 menu/shell master; 5.40 interiores retratos; 5.41 emojis; 5.42 barra do run; 5.43 modais/acoes/marca dagua ambiental; 5.44 painel Cartas; 5.45 encontro/praca/construir/esquadrao; 5.46 recompensa/resumo/ato2; 5.47 re-auditoria eventos/elites/interiores (HUD abaixo da barra, burst epifania no heroi, evento centrado, marca dagua funcional)
- Marco 5.44: EXE/APK exportados; QA 25/25, 29/29, 12/12, autoteste fonte+EXE ok, orfaos 0. Autoteste fonte 5.47 all_passed
- Pendencias: cliques ultrawide 13/16 (cover, asset faltante); poses em ASSETS_NECESSARIOS.md sem creditos; Android fisico/toque pendentes; captura de derrota nao alcanca tela final (timing do hook)
- Proxima acao: 5.48 backlog impacto x exposicao/custo + re-auditoria periodica; marco export+QA no conjunto relevante
- Atualizado: 2026-12-17
""")
write("PROXIMOS_PASSOS.md", """# PROXIMOS PASSOS
1. 5.48 backlog impacto x exposicao / custo; re-auditoria periodica das telas restantes (loja detalhe, fogueira, formacao em resolucoes extremas).
2. Marco export+QA 25/29/12+autoteste fonte/EXE a cada conjunto relevante (tools/_marco544.ps1 modelo).
3. Pendencia conhecida: cliques ultrawide 13/16 (cover) - ver BUGS_CONHECIDOS.md.
""")
print("DOCS547 OK")
