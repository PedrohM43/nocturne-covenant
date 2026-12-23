import io
base = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def append(path, text):
    with io.open(path, "a", encoding="utf-8", newline="") as f: f.write(text)
append(base + r"\PROGRESSO_CONTINUO.md", """
## 5.43 re-auditoria modais/personagens/interiores ambientais (2026-12-17)
- Hook --menu-help criado; capturas rev543_* antes/depois: opcoes/ajuda/confirmar, aba Personagens, 10 interiores ambientais, folha inspecionada.
- Defeitos reais: opcoes com titulo azul e vazio inferior; acoes do ressonador cortadas no card; painel ambiental meio vazio.
- Correcoes: titulo dourado + botao Qualidade de Vespara nas opcoes (config existente); acoes em uma linha sem prefixo fonte 10; marca dagua do icone do distrito (alpha 0,30) so nos ambientais. Recapturas inspecionadas; autoteste fonte 126/126.
## 5.44 subpaineis de Personagens (2026-12-17)
- Hook charview:dialogo/potencial/cartas; capturas rev544_* antes/depois inspecionadas.
- Defeito real: painel Cartas VAZIO (ScrollContainer colapsava largura do filho). Correcao: VBox direto sem scroll; 5 cartas iniciais visiveis na recaptura.
- Dialogo e potencial coesos e legiveis sem correcao.
## Marco pos-5.44 (2026-12-17)
- EXE 876287736 sha256 674BEF77...247; APK 794324599 DA9BAC22...F87; disco 81,32 GB.
- QA cidade 25/25, navegacao 29/29, expedicao 12/12, orfaos 0; autoteste fonte all_passed e EXE exit 0 (resultado no godot.log do perfil).
- Proxima: 5.45 backlog impacto (re-auditoria telas restantes: encontro/date, praca pares detalhe, construir detalhe) e marco no conjunto.
""")
append(base + r"\CHANGELOG_VISUAL.md", "- 5.43 opcoes com qualidade de Vespara/titulo dourado, acoes sem corte, marca dagua ambiental; 5.44 painel Cartas corrigido (estava vazio).\n")
status = """# STATUS ATUAL - Desenvolvimento Visual Continuo (5.23+)

- Fase atual: 5.44 CONCLUIDA; marco pos-5.44 CONCLUIDO; proxima 5.45 backlog/re-auditoria
- Desenvolvimento: `01 Atual/p1_VISUAL_523`; base `p1_CITY_522` preservada; saves intactos, perfis isolados; disco 81,3 GB
- Concluido: 5.23 VFX; 5.24 cartas; 5.25 personagens; 5.26 cut-in; 5.27 inimigos; 5.28 Vespara; 5.29 cenario/mapa; 5.30 menu/barras; 5.31 audiovisual; 5.32 otimizacao draws 98; 5.33 revisao integral; 5.34 chefe legivel; 5.35 praca/loja; 5.36 construir icones; 5.37 rodape; 5.38 HUD; 5.39 menu/shell master; 5.40 interiores retratos; 5.41 emojis; 5.42 barra do run; 5.43 modais/acoes/marca dagua ambiental; 5.44 painel Cartas corrigido (estava vazio)
- Marco 5.44: EXE 876287736 sha256 674BEF77...247, APK 794324599 DA9BAC22...F87; QA 25/25, 29/29, 12/12, autoteste fonte+EXE ok, orfaos 0
- Pendencias: cliques ultrawide 13/16 (cover, asset faltante); poses em ASSETS_NECESSARIOS.md sem creditos; Android fisico/toque pendentes
- Proxima acao: 5.45 re-auditoria encontro/praca detalhe/construir detalhe + backlog impacto; marco no conjunto
- Atualizado: 2026-12-17
"""
io.open(base + r"\STATUS_ATUAL.md", "w", encoding="utf-8", newline="").write(status)
prox = """# PROXIMOS PASSOS
1. 5.45 re-auditoria: encontro (date) da aba Personagens, detalhe de pares na Praca, detalhe de construcao; hooks de captura se faltarem.
2. Backlog impacto x exposicao / custo; interiores funcionais restantes atmosfera por local.
3. Marco export+QA a cada conjunto relevante; autoteste EXE via Start-Process -Wait, resultado no godot.log do perfil.
4. Pendencia conhecida: cliques ultrawide 13/16 (cover) - ver BUGS_CONHECIDOS.md.
"""
io.open(base + r"\PROXIMOS_PASSOS.md", "w", encoding="utf-8", newline="").write(prox)
print("docs ok")
