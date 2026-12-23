# -*- coding: utf-8 -*-
import io
p = r"C:\Users\King\Downloads\Nocturne Covenant\01 Atual\p1_VISUAL_523"
prog = """

## 5.49 re-auditoria dialogos/formacao/pilhas/guia/resolucoes (2026-12-17)
- Capturas rev549_* antes/depois/depois3 inspecionadas: dialogo, encontro, formacao (town4), pilhas compra/descarte, guia, dialogo 1600x900, formacao 1920x1080, combate/cidade 1080x720, cidade 1600x900. Formacao e extremos coesos sem correcao.
- Defeitos reais: guia rapido com titulo azul generico e referencias a outros jogos no texto ao jogador (idem guia tatico); pilha com nome da carta pequeno sobre arte clara; dialogo/encontro com vazio morto sob as escolhas.
- Correcoes: titulo do guia dourado e textos sem referencias externas; pilha com arte mais velada e nome 15px; marca dagua discreta do retrato (alpha 0,08) atras do dialogo. Regressao intermediaria (holder colapsava labels) corrigida e recapturada.
- Autoteste fonte pos-5.49 registrado no log; proxima 5.50 backlog impacto.
"""
io.open(p + r"\PROGRESSO_CONTINUO.md", "a", encoding="utf-8", newline="").write(prog)
status = """# STATUS ATUAL - Desenvolvimento Visual Continuo (5.23+)

- Fase atual: 5.49 CONCLUIDA (re-auditoria dialogos/formacao/pilhas/guia/resolucoes); proxima 5.50 backlog/re-auditoria
- Desenvolvimento: `01 Atual/p1_VISUAL_523`; base `p1_CITY_522` preservada; saves intactos, perfis isolados; disco ~80,5 GB
- Concluido: 5.23 VFX; 5.24 cartas; 5.25 personagens; 5.26 cut-in; 5.27 inimigos; 5.28 Vespara; 5.29 cenario/mapa; 5.30 menu/barras; 5.31 audiovisual; 5.32 otimizacao draws 98; 5.33 revisao integral; 5.34 chefe legivel; 5.35 praca/loja; 5.36 construir icones; 5.37 rodape; 5.38 HUD; 5.39 menu/shell master; 5.40 interiores retratos; 5.41 emojis; 5.42 barra do run; 5.43 modais/acoes/marca dagua ambiental; 5.44 painel Cartas; 5.45 encontro/praca/construir/esquadrao; 5.46 recompensa/resumo/ato2; 5.47 re-auditoria eventos/elites/interiores; 5.48 extremos e marco; 5.49 guia dourado sem referencias externas, pilha legivel, marca dagua no dialogo
- Marco 5.48: EXE 876288616 85EA274D...FE02, APK 794324599 E6C14601...C662, QA 25/29/12 orfaos 0, autoteste 126/126 fonte+EXE
- Pendencias: cliques ultrawide 13/16 (cover, asset faltante); poses em ASSETS_NECESSARIOS.md sem creditos; Android fisico/toque pendentes; captura de derrota nao alcanca tela final (timing do hook)
- Proxima acao: 5.50 backlog impacto x exposicao/custo + re-auditoria periodica; marco export+QA no conjunto relevante (tools/_marco548.ps1 modelo)
- Atualizado: 2026-12-17
"""
io.open(p + r"\STATUS_ATUAL.md", "w", encoding="utf-8", newline="").write(status)
prox = """# PROXIMOS PASSOS
1. 5.50 backlog impacto x exposicao / custo; re-auditoria periodica (telas restantes, qualidades, movimento reduzido).
2. Marco export+QA 25/29/12+autoteste fonte/EXE a cada conjunto relevante (tools/_marco548.ps1 modelo).
3. Pendencia conhecida: cliques ultrawide 13/16 (cover) - ver BUGS_CONHECIDOS.md.
"""
io.open(p + r"\PROXIMOS_PASSOS.md", "w", encoding="utf-8", newline="").write(prox)
print("DOCS549 DONE")
