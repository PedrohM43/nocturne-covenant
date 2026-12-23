import sys
sys.stdout.reconfigure(encoding='utf-8',errors='replace')
P=r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
def append(rel,text):
    with open(P+"\\"+rel,"a",encoding="utf-8",newline="") as f: f.write(text)
append("PROGRESSO_CONTINUO.md", """
## 5.69 - Re-auditoria de movimento + texto ao jogador em portugues
- Videos 1280x720/60 por probe (attacks Rinne/Kaelen/Sera, attacks Vex, ultimates, reactions, cards) e folhas inspecionadas: ataques/Supremas/reacoes/cartas coesos, identidade por protagonista presente, cut-in em portugues.
- Defeito real: termo em ingles WEAK no floater de dano, no chip de estado do inimigo quebrado e no guia. Trocado por EXPOSTO (floater/chip/guia), sem mudar regra nem valor; video ultimates depois confirma EXPOSTO legivel no selo de quebra.
- Texto ao jogador sem acento corrigido: MALDICAO->MALDIÇÃO na inspecao de carta e 4 mensagens de recuperacao de save (expedicao/disponivel/ultima versao/gravacao). Autoteste fonte all_passed.
- Hashes duplicados de assets auditados: alem do Poco/Ponte ja registrado, so quadros repetidos de sequencia (beacon_beam/rain) e location_frame=location_plaque; nenhum outro evento duplicado.

## 5.70 - Menu/cidade em repouso + ObjectDB do Movie Maker
- Videos menu/cidade 10 s 1280x720/60 por probe e folhas inspecionadas; diferenca entre quadros medida: menu vivo (respiracao 3,5%/14 s + brasas), cidade discreta (atmosfera sutil, sem ruido nem grade).
- ObjectDB vazados ao sair (menu 2/cidade 4/cartas 2) so aparecem no modo --write-movie; saida normal com --verbose (menu 180 quadros, cidade 600) sem vazamento nem orfaos. Registrado como artefato de gravacao, nao defeito do jogador.
""")
append("CHANGELOG_VISUAL.md", """
- 5.69: re-auditoria de movimento em video (ataques/Supremas/reacoes/cartas); WEAK vira EXPOSTO (floater/chip/guia); acentos em MALDIÇÃO e mensagens de recuperacao de save.
- 5.70: menu/cidade em repouso em video com diferenca de quadros medida; ObjectDB vazado e so do Movie Maker (saida normal verbose limpa).
""")
print("DOCS571 OK")
append("PROGRESSO_CONTINUO.md", """
## Marco 5.71 - pos-5.70
- EXE 876293256 sha256 5249CCD4...A8DCE; APK 794328695 sha256 4E5D3991...9892D; QA cidade 25/25 navegacao 29/29 expedicao 12/12 orfaos 0; autoteste fonte all_passed e EXE exit 0 com all_passed:true no godot.log do perfil; disco ~76,0 GB.
- Comando no PC: 5.72 capturas epifania/cut-in/hover/mao cheia nos extremos, perfil isolado.

## 5.72 - Epifania/cut-in/hover/mao cheia nos extremos
- 8 capturas rev572_* (960x540 e 2340x1080) inspecionadas (epifania/cut-in/mao cheia 960 e hover ultrawide em tamanho real): modal de epifania legivel e centrado, cut-in em portugues integro, mao de 8 cartas no leque sem corte, hover com previa e alvo claros. Sem defeito novo; sem churn de codigo.
""")
append("CHANGELOG_VISUAL.md", "- 5.71: marco pos-5.70 exportado com QA/autoteste verdes. 5.72: epifania/cut-in/hover/mao cheia nos extremos sem defeito novo.\n")
status = """# STATUS ATUAL - Desenvolvimento Visual Continuo (5.23+)

- Fase atual: 5.72 concluida; proxima 5.73 backlog/re-auditoria
- Desenvolvimento: `01 Atual/p1_VISUAL_523`; base `p1_CITY_522` preservada; saves intactos, perfis isolados; disco ~76,0 GB
- Concluido: 5.23-5.68 (ver PROGRESSO_CONTINUO.md); 5.69 movimento em video + WEAK vira EXPOSTO e acentos ao jogador; 5.70 menu/cidade em repouso medidos, ObjectDB so do Movie Maker; marco 5.71 verde; 5.72 epifania/cut-in/hover/mao cheia nos extremos sem defeito
- Marco 5.71: EXE 876293256 5249CCD4...A8DCE, APK 794328695 4E5D3991...9892D, QA 25/29/12 orfaos 0, autoteste fonte+EXE all_passed
- Pendencias: cliques ultrawide 13/16 (cover, asset faltante); poses e arte do Poco em ASSETS_NECESSARIOS.md sem creditos; Android fisico/toque pendentes; texto do resumo de derrota repete linhas da vitoria (decisao de texto)
- Proxima acao: 5.73 backlog impacto x exposicao/custo + re-auditoria periodica; marco no conjunto relevante (tools/_marco571.ps1 modelo); conferir save.json E settings.json do perfil antes de evidencias e normalizar ao fim
- Atualizado: 2026-12-17
"""
open(P+r"\STATUS_ATUAL.md","w",encoding="utf-8",newline="").write(status)
prox = """# PROXIMOS PASSOS
1. 5.73 backlog impacto x exposicao / custo; re-auditoria periodica.
2. Marco export+QA 25/29/12+autoteste fonte/EXE a cada conjunto relevante (tools/_marco571.ps1 modelo).
3. Antes de gravar/benchmark: conferir save.json E settings.json do perfil isolado (flags de evidencia recontaminam o save) e normalizar ao fim.
4. Pendencia conhecida: cliques ultrawide 13/16 (cover) - ver BUGS_CONHECIDOS.md.
"""
open(P+r"\PROXIMOS_PASSOS.md","w",encoding="utf-8",newline="").write(prox)
print("STATUS572 OK")
