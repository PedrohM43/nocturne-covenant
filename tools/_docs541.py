import pathlib
p = pathlib.Path(r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523")
(p / "STATUS_ATUAL.md").write_text("""# STATUS ATUAL - Desenvolvimento Visual Continuo (5.23+)

- Fase atual: 5.41 CONCLUIDA; marco pos-5.40 CONCLUIDO; proxima 5.42 backlog/re-auditoria
- Desenvolvimento: `01 Atual/p1_VISUAL_523`; base `p1_CITY_522` preservada; saves intactos, perfis isolados; disco 82,2 GB
- Concluido: 5.23 VFX; 5.24 cartas; 5.25 personagens; 5.26 cut-in; 5.27 inimigos; 5.28 Vespara; 5.29 cenario/mapa; 5.30 menu/barras; 5.31 audiovisual; 5.32 otimizacao draws 98; 5.33 revisao integral; 5.34 chefe legivel; 5.35 praca/loja; 5.36 construir/fogueira/resumo; 5.37 rodape cidade; 5.38 HUD combate; 5.39 menu/shell com master de Vespa + hook town1 + captura pos-entrada; 5.40 interiores retratos com nome/lift + hook interior; 5.41 mute SOM/MUDO e loja sem emoji
- Marco 5.40: EXE 876282744 sha256 AEA6B14C...CE37, APK 794324599 824C4FB4...B6F54; QA 25/25, 29/29, 12/12, autoteste 126/126 fonte e EXE, orfaos 0
- Pendencias: cliques ultrawide 13/16 (cover, asset faltante); poses em ASSETS_NECESSARIOS.md sem creditos; Android fisico/toque pendentes
- Proxima acao: 5.42 re-auditoria telas restantes (opcoes/ajuda/dialogo/potencial/loja/evento) + backlog impacto; marco no conjunto
- Atualizado: 2026-12-17
""", encoding="utf-8")
with open(p / "CHANGELOG_VISUAL.md", "a", encoding="utf-8") as f:
    f.write("- 5.39 menu e shell das abas com pintura master de Vespa; hook town1 personagens; captura de menu apos cascata; acoes/presentes sem emoji.\n")
    f.write("- 5.40 interiores: retratos com nome e lift (Kaelen); hook interior:<distrito> para captura.\n")
    f.write("- 5.41 mute SOM/MUDO em texto (cidade/mapa); loja sem emoji de presente. Marco pos-5.40 export+QA verde.\n")
(p / "PROXIMOS_PASSOS.md").write_text("""# PROXIMOS PASSOS
1. 5.42 re-auditoria: opcoes/ajuda/confirmar do menu, dialogo/potencial/cartas da aba Personagens, loja/evento/fogueira atuais.
2. Interiores restantes um a um (ambientais) e atmosfera por local.
3. Marco export+QA a cada conjunto relevante; autoteste EXE via Start-Process -Wait, resultado no godot.log do perfil.
4. Pendencia conhecida: cliques ultrawide 13/16 (cover) - ver BUGS_CONHECIDOS.md.
""", encoding="utf-8")
with open(p / "PROGRESSO_CONTINUO.md", "a", encoding="utf-8") as f:
    f.write("- 5.39-5.41 concluidas e inspecionadas (menu/personagens/praca/interiores); marco pos-5.40 QA 25/29/12 autoteste 126/126 fonte+EXE.\n")
print("docs ok")
