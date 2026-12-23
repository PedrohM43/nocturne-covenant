import io
base=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def append(f,text):
    p=base+"\\"+f
    with io.open(p,"a",encoding="utf-8",newline="") as fh: fh.write(text)
append("PROGRESSO_CONTINUO.md","""
## 5.88-5.91 (2026-12-17) - ciclo encerrado por ordem do Pedro
- 5.88 motivos de recuperacao de save em portugues acentuado ao jogador (antes: json invalido/cycle invalido/relations ausente embutidos no aviso do menu) e & -> e nos 4 papeis dos protagonistas. Capturas rev588 antes/depois inspecionadas.
- 5.89 guias: presentes das partidas -> das incursões; Controles sem promessa "PC e Android prontos" (Android fisico nao validado); PA/EP por extenso na primeira mencao do guia tatico. Capturas rev589 antes/depois inspecionadas.
- 5.90 formacao do esquadrao com a pintura master atual de Vespeera (antes fundo antigo town_kurogane, divergente do menu/abas desde 5.39) e "Reduz em -1 EP" -> "Reduz em 1 EP" nos 4 potenciais. Incidente registrado: comentario do patch comeu um parenteses em SquadFormation (parse quebrado, capturas presas encerradas por PID+linha de comando, so processos proprios), corrigido e recapturado rev590 antes/depois inspecionado.
- Marco 5.91 pos-5.90: EXE 876304440 sha256 4E34C969...AE25, APK 794328695 sha256 5DC8EA1D...24C2, QA cidade 25/25 navegacao 29/29 expedicao 12/12 orfaos 0, autoteste 126/126 fonte (all_passed) e EXE exit 0 com all_passed:true no godot.log do perfil, disco ~72,0 GB. Perfil isolado alto/sem reduzido conferido em save.json e settings.json.
- PARADA: Pedro ordenou 2026-12-17 18:55 "pare quando terminar esse ciclo". Ciclo fechado em ponto funcional validado; nenhuma escrita pela metade; nao retomar automaticamente.
- Comando no PC: documentos de controle 5.88-5.91, normalizacao do perfil isolado e commit do ciclo.
""")
append("CHANGELOG_VISUAL.md","""
## 5.88-5.91
- Aviso de recuperacao de save sem ingles/sem acento; papeis dos protagonistas sem &.
- Guias com termo incursao, sem promessa Android nao validada, PA/EP por extenso.
- Formacao do esquadrao com a pintura master de Vespeera; potenciais sem dupla negacao.
- Marco 5.91 exportado e validado (QA 25/29/12, autoteste 126/126 fonte+EXE). Parada ordenada pelo Pedro ao fim deste ciclo.
""")
status="""# STATUS ATUAL - Desenvolvimento Visual Continuo (5.23+)

- Fase atual: 5.91 marco concluido; PARADO por ordem do Pedro (2026-12-17 18:55, "pare quando terminar esse ciclo") - nao retomar automaticamente
- Desenvolvimento: `01 Atual/p1_VISUAL_523`; base `p1_CITY_522` preservada; saves intactos, perfis isolados; disco ~72,0 GB
- Concluido: 5.23-5.87 (ver PROGRESSO_CONTINUO.md); 5.88 motivos de save em portugues e papeis sem &; 5.89 guias (incursoes, sem promessa Android, PA/EP por extenso); 5.90 formacao com pintura master de Vespeera e Reduz em 1 EP
- Marco 5.91: EXE 876304440 4E34C969...AE25, APK 794328695 5DC8EA1D...24C2, QA 25/29/12 orfaos 0, autoteste 126/126 fonte+EXE (godot.log do perfil)
- Pendencias: cliques ultrawide 13/16 (cover, asset faltante); poses e arte do Poco em ASSETS_NECESSARIOS.md sem creditos; Android fisico/toque pendentes; texto do resumo de derrota repete linhas da vitoria (decisao de texto)
- Retomada exata (somente se Pedro ordenar): 5.92 backlog impacto x exposicao/custo + re-auditoria periodica; marco no conjunto relevante (tools/_marco591.ps1 modelo); conferir save.json E settings.json do perfil antes de evidencias e normalizar ao fim; scripts PowerShell via arquivo .ps1 + -ExecutionPolicy Bypass -File; patch com comentario apos expressao exige conferir parenteses e git diff antes de capturar
- Atualizado: 2026-12-17
"""
io.open(base+r"\STATUS_ATUAL.md","w",encoding="utf-8",newline="").write(status)
prox="""# PROXIMOS PASSOS
PARADO por ordem do Pedro em 2026-12-17 18:55 ao fim do ciclo 5.88-5.91. Nao retomar automaticamente.
1. Somente se Pedro ordenar: 5.92 backlog impacto x exposicao / custo; re-auditoria periodica.
2. Marco export+QA 25/29/12+autoteste fonte/EXE a cada conjunto relevante (tools/_marco591.ps1 modelo).
3. Antes de gravar/benchmark: conferir save.json E settings.json do perfil isolado e normalizar ao fim.
4. Patch: conferir parenteses/comentarios e git diff --stat antes de capturar (incidente 5.90).
5. Pendencia conhecida: cliques ultrawide 13/16 (cover) - ver BUGS_CONHECIDOS.md.
"""
io.open(base+r"\PROXIMOS_PASSOS.md","w",encoding="utf-8",newline="").write(prox)
print("DOCS OK")
