# CHANGELOG VISUAL
- 5.23 (em andamento): cópia de desenvolvimento criada; auditoria iniciada.
- 5.23: CombatVFX523 (impacto/escudo/cura/estados com identidade), marcadores de Véspera legíveis, checkpoint git e106f23.
- 5.23 ciclo 2: charge de antecipacao + projetil com cauda por identidade sincronizados ao contato; record -FullHD 1080p real; autoteste EXE 126/126; benchmark combate vs 5.22.
- 5.24: auditoria de luminancia das 38 artes; sinergias premium na mao (borda dourada, living 0.38).
- 5.25: personagens vivos (respiracao assimetrica, peso por eventos, antecipacao, lag por velocidade, postura de exaustao); autoteste 126/126.
- 5.26: cut-in dual de sinergia (dois retratos, energia convergente, nomes do par); EGO inalterado; autoteste 126/126.
- 5.27: inimigos (postura de quebra gradual, telegrafia pulsante, entrada de chefe, dissolucao na derrota); autoteste 126/126.
- 5.28: marcadores de Vespara mais legiveis + iluminacao localizada reforcada; capturas 6 resolucoes inspecionadas; autoteste 126/126.
- 5.29: atmosfera de cenario por ato (nevoa/brasas) + mapa vivo (pulso/fluxo/trilha/marcador) e legibilidade do mapa; QA expedicao 12/12, autoteste 126/126.
- 5.30: menu translucido com entrada em cascata e hover dourado; barras com tween suave; marco export+QA 25/29/12 autoteste fonte/EXE 126/126 (cliques 17/18 ultrawide conhecido).
- 5.31: integracao audiovisual - hover/selecao sonoros no menu e mapa (dedupe 70ms/3 vozes/volumes ja existiam); QA expedicao 12/12.
- 5.32: marcador de distrito assado em textura (draws cidade 194->98, repouso ~341 fps); benchmark cidade/combate vs 5.22 com dados brutos; orfaos 0.
- 5.33: revisao integral 14 telas + 3 em 960/2340; botao Construir azul -> primario dourado; marco export+QA 25/29/12 autoteste fonte/EXE 126/126.
- 5.34 presenca de chefe/elite: backlight/halo por tier, poco reduzido no chefe, lift de modulate so boss.
- 5.35 praca/loja legiveis; marco export+QA verde.
- 5.36 construir/fogueira/resumo sem emoji generico.
- 5.37 rodape da cidade sem corte.
- 5.38 legibilidade HUD combate.
- 5.39 menu e shell das abas com pintura master de Vespa; hook town1 personagens; captura de menu apos cascata; acoes/presentes sem emoji.
- 5.40 interiores: retratos com nome e lift (Kaelen); hook interior:<distrito> para captura.
- 5.41 mute SOM/MUDO em texto (cidade/mapa); loja sem emoji de presente. Marco pos-5.40 export+QA verde.
- 5.42 barra superior do run: fundo void atras (cinza padrao vazava), alpha 0.72, borda dourada; captura da loja apos reveal.
- 5.43 opcoes com qualidade de Vespara/titulo dourado, acoes sem corte, marca dagua ambiental; 5.44 painel Cartas corrigido (estava vazio).
- 5.45 rodape Construir dourado/legivel; esquadrao nao-selecionado mais claro.
- 5.46 captura de recompensa no painel; emoji residual da recompensa removido.

## 5.47
- BattleView root offset_top 64 (abaixo da barra do run 56) e hp_cluster 46: rotulo VIDA DA COMITIVA legivel.
- _hero_anchor com guarda pre-layout: burst de epifania do turno 1 no heroi, nao no canto sobre o HUD.
- EventView conteudo centrado na vertical; interiores funcionais com marca dagua discreta do icone (0.15).

## 5.48
- Re-auditoria loja/fogueira/mapa 2340/loja e combate 960: coesos, sem correcao necessaria.
- Marco export+QA pos-5.47 verde (25/29/12, autoteste fonte+EXE 126/126).
- 5.53: chefe do ato 2 legivel (poco/backlight/halo/corte luma/lift tier boss).
- 5.55: marca dagua do interior presente, descricao maior.
- 5.56: timing de captura QA assentado (epifania/hover/mao/status/telegrafia); eventos re-auditados coesos.
- 5.57: recompensa assentada e centrada; abas/extremos/modais re-auditados coesos.
- 5.58: marco pos-5.57 exportado com QA/autoteste.

- 5.59: extremos chefes/elites/menu/cidade inspecionados; captura QA padrao de combate assentada (quadro 90).

- 5.60: Personagens/subpaineis/interiores/mapa nos extremos inspecionados, sem defeito novo.

- 5.61: selo heraldico do resumo instanciado nos tres desfechos; hooks summary-defeat/retreat.

- 5.62: modal do baralho dourado; hook deck:; retirada/Ato 2 re-auditados.

- 5.64: pilhas/guia extremos re-auditados sem defeito; nenhum preload morto.
- 5.65: cut-in da Suprema em portugues; painel de evento mais justo; Poco das Moedas diferenciado da Ponte de Ossos (arte duplicada registrada).
- 5.66: aba Personagens preenche janela alta (retrato e lista expandem).

- 5.69: re-auditoria de movimento em video (ataques/Supremas/reacoes/cartas); WEAK vira EXPOSTO (floater/chip/guia); acentos em MALDIÇÃO e mensagens de recuperacao de save.
- 5.70: menu/cidade em repouso em video com diferenca de quadros medida; ObjectDB vazado e so do Movie Maker (saida normal verbose limpa).
- 5.71: marco pos-5.70 exportado com QA/autoteste verdes. 5.72: epifania/cut-in/hover/mao cheia nos extremos sem defeito novo.

## 5.73-5.76
- Anel de foco de teclado dourado distinto do hover em todos os botoes tematizados e no topo do run.
- Slider de volume no tema do jogo (trilha, preenchimento e puxador em losango).
- Barras de rolagem e tooltips no tema global; rotulos Ato/Andar com respiro.
- Marco 5.75 exportado e validado (QA 25/29/12, autoteste fonte+EXE).

## 5.85-5.87
- Mojibake removido do texto ao jogador (incursao/Vespera/ESQUADRAO) e 'Town' residual virando Vespera.
- Falha de gravacao acentuada; intencao do chefe por extenso; & vira e em loja/feedback/guia.
- Marco 5.87 exportado e validado (QA 25/29/12, autoteste 126/126 fonte+EXE).

## 5.88-5.91
- Aviso de recuperacao de save sem ingles/sem acento; papeis dos protagonistas sem &.
- Guias com termo incursao, sem promessa Android nao validada, PA/EP por extenso.
- Formacao do esquadrao com a pintura master de Vespeera; potenciais sem dupla negacao.
- Marco 5.91 exportado e validado (QA 25/29/12, autoteste 126/126 fonte+EXE). Parada ordenada pelo Pedro ao fim deste ciclo.
- 5.92 (escopo fechado, branch fase592-mao-legivel): mao legivel (reserva dupla 64->8, soma minimos 642->630, bandeja y=496/fundo 712 em 1280x720, custo/nome/efeito em repouso, foco, Encerrar turno inteiro, 1/5/8 x 6 resolucoes, arraste/inspecao/cancelamento) e cidade verificavel (cabecalho 80->48, rodape 86->60, ultrawide primeiro clique 15/15 visiveis, lower_docks indicado com chip/lista/arraste, lista por teclado); QA mao 38/38, cidade 17/17, autoteste 128/128 fonte+EXE, QA 25/29/12; EXE/APK em build/Fase592, 5.91 preservado; parado para revisao.
