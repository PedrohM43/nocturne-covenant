# PROGRESSO CONTÍNUO — Nocturne Covenant 5.23+

## 2026-12-17 — Início do modo contínuo
- Verificação somente leitura: base `p1_CITY_522` presente, destino livre, disco 88,29 GB; processos Godot de outro projeto em execução (não tocados).
- Comando no PC: cópia independente enxuta `p1_VISUAL_523` via robocopy /XJ sem caches/builds/junções (3.521 arquivos, 166,4 MB). Base e saves intactos.
- Estrutura `build/VisualContinuous/` criada; perfil de teste isolado.
- Auditoria de código iniciada: BattleView.gd (343 KB) já possui hitstop localizado, slash/impact/ring/proj/sheet FX, cut-ins, voo de cartas, telegrafia de intenção. Lacuna principal: efeitos de impacto ainda genéricos por cor, sem assinatura de movimento/forma por protagonista; defesa/cura/estados com apresentação simples.

## 2026-12-17 — Auditoria + primeira fundação VFX (5.23)
- Auditoria visual inicial: menu (painel retangular genérico, título forte), cidade (marcadores discretos demais — confirmado), combate (impactos breves/genéricos por cor), mapa de expedição escuro. Vídeos/capturas "antes" em build/VisualContinuous.
- Implementado `scripts/ui/vfx/CombatVFX523.gd`: impacto com identidade por protagonista (Kaelen arco pesado+onda+brasas com gravidade; Sera fios violeta-carmesim convergentes+véu+fagulhas lentas; Rinne arco âmbar+fragmentos ascendentes; Vex três cortes sombrios em sequência+fragmentos escuros), barreira de escudo em facetas + rachadura no bloqueio, cura com motes ascendentes/transferência, auras de estado (corrosão/vulnerável/estresse/quebra). Ganchos mínimos no BattleView no instante do contato; movimento reduzido reduz partículas; sem alterar regras.
- Cidade: marcadores com disco de contraste, aro e brilho mais presentes (legíveis sem virar placa) — antes/depois capturado.
- Validação visual: vídeos depois_ataques_523, depois_reacoes_523, depois_vex_523 (1280x720/60 reais via probe — resolução de gravação 1080p ainda a investigar, não declarada). Efeitos visíveis nos frames; sem SCRIPT ERROR.
- Autoteste: headless não concluiu em ~25 min (CPU progredindo, sem JSON); relançado com janela em perfil isolado, em execução. Registrar resultado ao fechar.

## 2026-12-17 — Validação fechada do primeiro ciclo
- QA cidade 25/25, navegação/cliques 29/29, expedição real 12/12 (perfil isolado).
- Autoteste 126/126 em 41 s. Causa das esperas anteriores: PowerShell dividia `--self-test= <path>` em dois argumentos, alvo vazio e menu parado; forma correta é argumento único `"--self-test=<path>"`. Print por etapa mantido no SelfTestRunner.
- Menu principal vivo: brasas ascendentes + respiração lenta do fundo (respeita movimento reduzido), vídeo depois_menu_523 inspecionado.
- Export checkpoint: EXE 876.217.096 B SHA-256 43AF6D2E...DEE6F; APK 794.303.932 B SHA-256 EF1C8120...6C7; disco 83,45 GB livres. Autoteste no EXE ainda não executado.
- Próximo ciclo: refinamento de impacto (antecipação/contato), 5.24 cartas, resolução real de gravação, autoteste no EXE.

## 2026-12-17 - Ciclo 2 da 5.23 (retomada)
- Comando no PC: instala CombatVFX523 ampliado (charge/projectile) e gancho minimo em play_card, so apresentacao, sem tocar regras/saves/base.
- Comando no PC: grava cenario attacks (rinne,kaelen,sera) e vex para validar charge/projectile, perfil isolado.
- Comando no PC: autoteste fonte ciclo 2 (argumento unico) em perfil isolado.
- Comando no PC: teste curto de gravacao 1080p via override.cfg temporario (removido ao fim).
- Comando no PC: atualiza record_battle523.ps1 (-FullHD via override temporario) e regrava ciclo2 em 1080p.
- Comando no PC: benchmark combate qa59=perf em 523 e base 522 (execucao somente, perfil isolado), 2 rodadas alternadas.
- Comando no PC: export checkpoint ciclo 2 (Windows+Android) via export523.ps1.
- Comando no PC: autoteste no EXE exportado (argumento unico), perfil isolado.
- Charge/projectile validados em video depois_ciclo2_ataques (720p real) + folha densa: antecipacao no heroi, projetil chegando no contato, impacto sincronizado; sem SCRIPT ERROR. Perfil qa_settings: alto, reduced_motion=false, speed=1.0.
- Autoteste fonte 126/126 all_passed (selftest_ciclo2.json).
- Gravacao: viewport do projeto e 1280x720 (canvas_items/expand); --resolution nao muda o Movie Maker. 1080p REAL provado via override.cfg temporario de viewport 1920x1080 (probe mjpeg 1920x1080/60; record_battle523.ps1 -FullHD). Porem em viewport 1920x1080 o layout de combate NAO escala (personagens pequenos, mao cortada) - bug registrado; evidencias de combate seguem 720p reais declaradas ate correcao de escala (5.30/5.32).
- Benchmark combate qa59=perf 2 rodadas alternadas (brutos em performance/bench_combate_*): 523 avg 5,58/5,31 ms P95 8,17/8,01; 522 avg 5,09/5,00 P95 6,77/6,96; orfaos 0. Cenario nao identico entre versoes (poses/ordem diferem) - comparacao indicativa, custo ~+0,4 ms avg, P95 bem abaixo de 16,7 ms.
- Export checkpoint ciclo 2: EXE 876.238.616 B SHA-256 37B12334...08F40; APK 794.312.124 B SHA-256 21EB8425...0AB; disco 83,23 GB.
- Autoteste no EXE exportado: 126/126 all_passed (SELFTEST RESULT no log; JSON extraido para testes/selftest_exe_ciclo2.json; EXE nao grava o arquivo no caminho absoluto, so imprime).
- Proximo: auditoria de cartas 5.24 (33 jogaveis + reserva, legibilidade/iluminacao) e implementacao premium.

## 2026-12-17 - 5.24 cartas: auditoria + sinergias premium
- Auditoria 38 artes medida (luminancia media/pixels<20): mais escuras vex_thousand_fangs 21,2/67,6%, vex_zero_edge 21,4/65,6%, kaelen_blood_vow 21,6/52,3%, vex_quick_dagger 22,7/62,3%; mais claras rinne_contain_strike 78,0, rinne_calm_breath 73,7. Listas DARK/BRIGHT do grading conferem com a medicao; exposure/gamma/midtone ja calibrados, indisponivel so dessatura parcial sem apagar arte. Sem filtro global novo.
- Comando no PC: sinergias ganham apresentacao premium na mao (borda dourada, living/foil reforcados) em _sync_hand_card_visuals, so apresentacao.
- Comando no PC: grava cenario attacks para validar sinergia premium e regressao visual.
- Comando no PC: autoteste fonte ciclo 2 (argumento unico) em perfil isolado.
- Sinergia premium validada em video depois_524_cartas (720p real, folha inspecionada, sem regressao; mao legivel).
- Autoteste fonte apos 5.24: 126 etapas, all_passed=True.
- Proximo ciclo: 5.25 personagens (respiracao/piscadas/movimento secundario articulado; registrar poses faltantes) e depois 5.26 EGO/sinergias em ativacao.

## 5.25 personagens (2026-12-17)
CharacterPresentation: curva de respiracao assimetrica, transferencia de peso irregular com contra-rotacao/acomodacao, antecipacao na selecao, lag secundario acoplado a velocidade do tronco, slump gradual estresse/colapso. Videos chars525_antes/depois 720p probe, folha inspecionada, autoteste fonte 126/126. Poses faltantes em ASSETS_NECESSARIOS.md. Export+QA 25/29/12 no proximo marco.

## 5.26 EGO/sinergias (2026-12-17)
Cut-in de sinergia agora dual: parceiro derivado de synergy_pair (fallback por carta), retrato entra pela direita, linhas convergentes nas duas cores, titulo SINERGIA, duracao 0.85s, movimento reduzido sem convergencia. QA --cutin-synergy congela para captura (_sheet_cutin526 inspecionada). Autoteste fonte 126/126.

## Marco pos-5.26 (2026-12-17)
Export Windows EXE 876249880 B sha256 C8B21AF7F87849FB704214D480A5931D148829CE8C5A5FBFD9CDD30559E479A8; APK 794312124 B sha256 AB613EDC90FCC337EFDDA2A01095263B5807713B1EBBA03DDFEEFD32F210E9C2. QA cidade 25/25, navegacao 29/29, expedicao 12/12; autoteste 126/126 fonte e EXE (log). Disco 83,21 GB.

## 5.27 inimigos/chefes (2026-12-17)
Break blend gradual (afunda/inclina/dessatura/comprime), intencao pulsa com action_cd<=1, entrada fade+deslize (chefe 1.1s), derrota dissolve afundando 0.9s. Video inimigos527 victory inspecionado, autoteste 126/126.

## 5.28 Vespara (2026-12-17)
Hotspot glow/disco/aro/anel/icone reforcados; CityLighting warm 0.20 emission 0.17 base distrito 0.07/0.04 hover 0.20. Capturas vespera528_* 18 arquivos 6 resolucoes+interiores, geral inspecionada. Autoteste 126/126.

## 5.30 P0 escala (2026-12-17)
Diagnostico com probe SCALE530: override de gravacao muda base; jogador real escala via stretch. Fator manual revertido. Proxima: 5.29 cenarios/mapa, 5.30 UI/menus, 5.31 audiovisual, 5.32 otimizacao, 5.33 revisao integral.

## 5.29 cenarios/mapa (retomada 2026-12-17)
- Comando no PC: instala ScenarioAmbience529 (nevoa/brasas por ato no combate) + mapa vivo (pulso/fluxo/marcador/trilha), so apresentacao em p1_VISUAL_523.
- Comando no PC: grava combate depois_529_cenario e roda autoteste fonte, perfil isolado.
- Comando no PC: corrige tipo de trail_edge no MapView (parse error no log) e regrava.
- Comando no PC: reforca levemente nevoa/brasas 5.29 apos inspecao da folha.
- Comando no PC: QA expedicao 12/12 (exercita mapa vivo) + autoteste fonte, perfil isolado.
- Comando no PC: grava QA expedicao (mapa vivo) e roda autoteste fonte, perfil isolado.
- Comando no PC: clareia painel/veu/arestas do mapa apos inspecao (legibilidade) e regrava QA expedicao.

## 5.29 cenarios/mapa CONCLUIDA (2026-12-17 retomada)
- ScenarioAmbience529: nevoa baixa em bandas + brasas/poeira ascendentes por ato (ato1 frio, ato2 violeta/brasa), qualidade e movimento reduzido respeitados; folha depois_529_cenario inspecionada, alpha reforcado apos primeira leitura.
- Mapa vivo: nos disponiveis pulsam, fluxo luminoso nas arestas ativas, trilha percorrida mais clara, marcador dourado da posicao atual; painel/veu clareados apos inspecao (legibilidade). Frame mapa529_depois inspecionado.
- QA expedicao 12/12 (x3, inclui gravacao), autoteste fonte 126/126 all_passed, sem SCRIPT ERROR. Parse error trail_edge corrigido no caminho.
- Proxima: 5.30 UI/menus/UX.

## 5.30 UI/menus (2026-12-17)
- Comando no PC: captura menu principal atual (antes) em perfil isolado.
- Comando no PC: menu 5.30 (painel translucido, entrada em cascata, hover dourado) + grava entrada do menu.
- Comando no PC: barras HP/tenacidade/estresse com tween suave 5.30 + grava combate.
- Comando no PC: autoteste fonte pos-5.30, perfil isolado.

## Marco pos-5.30 (2026-12-17)
- Comando no PC: export Windows/Android do marco (export523.ps1), perfil isolado.
- Comando no PC: QA cidade/navegacao/expedicao + autoteste no EXE do marco, perfil isolado.
- Comando no PC: repete QA cliques 5211 (falha ultrawide 13/16) p/ distinguir flake de regressao.
- Comando no PC: QA cidade 25 (qa_city521) + autoteste EXE aguardando processo.

## 5.30 UI/menus + marco (2026-12-17)
- Menu: painel translucido (0.82), entrada em cascata (painel surge + itens), hover dourado nos botoes; folha _sheet_menu530 + menu530_antes/depois inspecionados.
- Barras HP/tenacidade/estresse/esquadrao com tween suave (_tween_bar530); floaters ja tinham pop/faixas. Video depois_530_barras sem SCRIPT ERROR.
- Autoteste fonte 126/126 all_passed.
- MARCO: EXE 876271848 B sha256 0167A0B6...800; APK 794320503 B sha256 83EE501B...916; disco 82,82 GB.
- QA marco: cidade 25/25, navegacao 29/29, expedicao 12/12, autoteste EXE 126/126 (log). Cliques reais 17/18: falha deterministica ultrawide 2340x1080 13/16 (cathedral/watcher_room fechado, lower_docks sem ponto) = recorte cover documentado desde 5.22, nao regressao 5.29/5.30; registrado em BUGS_CONHECIDOS.md sem enfraquecer o teste.
- Proxima: 5.31 integracao audiovisual, 5.32 otimizacao, 5.33 revisao integral.
- 5.31: hover/selecao sonoros menu+mapa (dedupe/limites ja existiam); comando QA expedicao.
- 5.31 CONCLUIDA: hover menu/mapa + clique de no sonoros; QA expedicao 12/12 sem SCRIPT ERROR. Proxima 5.32 otimizacao.
- Comando no PC: benchmark 5.32 cidade+combate em 523 e base 522, 2 rodadas alternadas, perfil isolado (qualidade alto), carga externa VALDORNE=6 processos Godot.
- Comando no PC: benchmark 5.32 cidade via cena perf_city522.tscn em 523/522, 2 rodadas alternadas (carga VALDORNE=0).
- Comando no PC: captura antes 5.32, assa marcador do hotspot em textura (menos draw calls), captura depois, bench cidade e autoteste, perfil isolado.
- Comando no PC: atualiza documentos de controle da 5.32 e checkpoint git.

## 5.32 otimizacao/estabilidade (2026-12-17 retomada)
- Benchmark alternado 2 rodadas 523 vs 522 (dados brutos em performance/bench532_*): cidade repouso 523 4,15/4,11 ms draws 194 vs 522 3,76/3,70 draws 130; combate 523 avg 5,82/4,39 p95 8,12/6,78 draws 428/364 vs 522 avg 4,85/3,93 p95 6,99/5,93 draws 356 (carga externa VALDORNE=6 processos no combate, 0 na cidade). Orfaos 0 em tudo, RAM ~55 MB, texturas cidade ~201 MB.
- Causa do custo da cidade: marcador 5.28 desenhava 5 primitivas por distrito. Correcao: glow+disco+aro assados em textura 76x76 por distrito no setup (CityHotspot._bake_marker), mesmo visual (folha _sheet_532_marcador inspecionada antes/depois).
- Pos-otimizacao (bench532b): repouso 2,93/3,19 ms (341/313 fps) draws 98 - abaixo dos 130 da 5.22; navegacao 3,17/3,16 draws 100; interior 2,21/1,77 draws 141; baixo 3,27/2,64; reduzido 0,90/0,91. P95 repouso 3,92/4,18 ms.
- Qualidades verificadas no codigo: particulas 1.0/0.55/0.25/0.12, populacao 26/16/8/6, nevoa 4/3/2/1 planos, chuva/reflexos so alto/medio, parallax fora no reduzido.
- Autoteste fonte pos-5.32: all_passed=True (126). Sem SCRIPT ERROR/ObjectDB nos logs novos.
- Proxima: 5.33 revisao artistica integral (todas as telas, 6 resolucoes), correcoes, marco export+QA.
- Comando no PC: capturas 5.33 de todas as telas (menu/cidade/abas/mapa/combate/chefe/elite/fogueira/loja/evento/resumo/recompensa) em 720p + menu/combate/mapa em 960x540 e 2340x1080, perfil isolado.
- Comando no PC: 5.33 corrige botao Construir azul generico para primario dourado, recaptura aba e autoteste, perfil isolado.
- Comando no PC: marco pos-5.33 export Windows/Android + QA cidade/navegacao/expedicao + autoteste EXE, perfil isolado.
- Comando no PC: autoteste EXE marco 5.33 (padrao -- separador), perfil isolado.
- Comando no PC: documentos 5.33/marco e checkpoint git.

## 5.33 revisao artistica integral (2026-12-17 retomada)
- Capturas rev533_* de 14 telas em 1280x720 (menu/cidade/abas 2-4/mapa/combate/chefe/elite/fogueira/loja/evento/resumo/recompensa) + menu/combate/mapa em 960x540 e 2340x1080; folha _sheet_533_telas inspecionada + combate/aba3/fogueira em tamanho real.
- Autocritica: cidade/combate/mapa/esquadrao/fogueira/resumo coesos e legiveis; defeito real unico: botoes Construir/Aprimorar em azul claro generico destoando da identidade gotica. Correcao: role_button primario dourado (unico style_button azul do jogo), recaptura rev533_aba3_depois inspecionada, autoteste fonte 126/126.
- Observacoes sem correcao (registradas p/ 5.34): aba Praca densa/escura, loja escura, presenca do chefe discreta, captura do menu no frame inicial da cascata.
## Marco pos-5.33 (2026-12-17)
- EXE 876276280 B sha256 9CDDA0E8...EFA; APK 794320503 B sha256 EA74D5FE...433; disco 83,43 GB.
- QA cidade 25/25, navegacao 29/29, expedicao 12/12, orfaos 0; autoteste fonte 126/126 e EXE 126/126 all_passed (log do perfil; JSON do EXE nao gravado, resultado no godot.log).
- Proxima: re-auditoria 5.34 (presenca de inimigos/chefes, legibilidade loja/praca).
- Comando no PC: 5.34 presenca de chefe/elite (backlight/halo por tier, poco reduzido no chefe), recaptura chefe+combate e autoteste, perfil isolado.
- Comando no PC: concluir 5.34 com lift de modulate so no tier boss em BattleView (linha do modulate por frame), recaptura do chefe e autoteste, perfil isolado.
- 5.34 CONCLUIDA: lift modulate boss Color(1.38,1.30,1.34) no modulate por frame (sem hit-flash de inimigo a resetar), chefe legivel em rev534_chefe_lift inspecionado vs depois; autoteste 126/126.
- Comando no PC: 5.35 praca/loja (retratos maiores com nome, paineis translucidos, presentes com raridade e nome Vespara), recapturas e autoteste, perfil isolado.
- Comando no PC: corrigir ancoragem do nome no retrato da praca e recapturar.
- Comando no PC: nome da praca em VBox sob o retrato (PanelContainer forcava tela cheia) e recaptura.
- Comando no PC: marco pos-5.33 export Windows/Android + QA cidade/navegacao/expedicao + autoteste EXE, perfil isolado.
- Comando no PC: autoteste do EXE isolado pos-marco 5.35 (log do perfil conferido de imediato).
- Comando no PC: autoteste EXE via Start-Process -Wait (forma validada no ciclo 2).
- 5.35 CONCLUIDA + marco: praca retratos 196x236 com nome, paineis translucidos, escolhas 56px; loja PRESENTES PARA VESPERA com raridade e estado vazio (painel vazio era reveal da captura, frame 15->75); EXE 876278872 sha256 2AACDDD7...8DB APK 794324599 9D4A0602...57B; QA 25/25 29/29 12/12 orfaos 0; autoteste 126/126 fonte e EXE (Start-Process -Wait, all_passed no godot.log).
- Comando no PC: 5.36 construir com icones de distrito+pips, resumo/fogueira sem emoji e Vespara, recapturas e autoteste.
- Comando no PC: corrigir insercao do icone 5.36 (ancora casou na matriz) e encerrar autoteste proprio travado por parse error.
- Comando no PC: restaurar tab linha 1179 TownScene.
- 5.36 CONCLUIDA: construir com icones desenhados de distrito + pips de nivel + paineis translucidos; fogueira/resumo sem emoji, resumo Vespara; recapturas inspecionadas; autoteste fonte 126/126. Nota: ancora de patch casou na matriz e quebrou parse temporariamente, corrigido e revalidado.
- Comando no PC: capturas re-auditoria 5.37 personagens/resumo, perfil isolado.
- Comando no PC: 5.37 rodape da cidade 50->58px (conteudo 54px cortava botoes), status mais legivel, recaptura e autoteste.
- Comando no PC: rodape cidade 58->68px (botoes ainda vazavam) e recaptura.
- 5.37 CONCLUIDA: rodape da cidade 50->68px (botoes cortados), status 13px; resumo conferido Vespara sem emoji; recaptura inspecionada com crop; autoteste 126/126.
- Comando no PC: capturas re-auditoria 5.38 combate/elite.
- Comando no PC: 5.38 contorno no rotulo Vida da Comitiva e margem do HUD de combate, recaptura e autoteste.
- 5.38 CONCLUIDA: contorno Vida da Comitiva; combate/elite re-auditados (burst de particulas no canto e transitorio); autoteste 126/126. Marco pos-5.38 a seguir.
- Comando no PC: marco pos-5.33 export Windows/Android + QA cidade/navegacao/expedicao + autoteste EXE, perfil isolado.
- MARCO pos-5.38: EXE 876280072 sha256 6D1F8248...35A7 APK 794324599 D77173EE...D173; QA 25/25 29/29 12/12 orfaos 0; autoteste fonte 126/126 e EXE exit 0 (all_passed no godot.log do perfil).
- Comando no PC: capturas 5.39 (antes) menu/personagens/praca/construir/expedicao em 720p, perfil isolado.
- Comando no PC: 5.39 envia MainMenu/TownScene editados (hook town1 personagens, captura menu apos entrada, fundo master de Vespa no menu e shell das abas).
- Comando no PC: capturas 5.39 (depois) menu/personagens/praca/construir/expedicao em 720p, perfil isolado.
- Comando no PC: 5.39 timer captura menu + acoes/presentes sem emoji na aba Personagens; recaptura depois2.
- Comando no PC: capturas 5.39 (depois2) menu/personagens/praca/construir/expedicao em 720p, perfil isolado.
- Comando no PC: capturas 5.39 (depois2) menu/personagens/praca/construir/expedicao em 720p, perfil isolado.
- Comando no PC: 5.40 hook interior + retratos com nome/lift no painel do interior.
- Comando no PC: capturas 5.40 interiores taverna/jardim/praca/forja/farol/muralhas (depois) 720p, perfil isolado.
- Comando no PC: marco pos-5.40 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado.
- Comando no PC: 5.41 mute SOM/MUDO em texto e loja sem emoji de presente.
- Comando no PC: capturas 5.39 (depois541) menu/personagens/praca/construir/expedicao em 720p, perfil isolado.
- 5.39-5.41 concluidas e inspecionadas (menu/personagens/praca/interiores); marco pos-5.40 QA 25/29/12 autoteste 126/126 fonte+EXE.
- Comando no PC: commit git 5.39-5.41 + marco pos-5.40.
- Comando no PC: capturas 5.42 loja/evento/fogueira/mapa/combate (antes) 720p, perfil isolado.
- Comando no PC: 5.42 fundo void na barra do run (cinza padrao vazava) + borda dourada.
- Comando no PC: capturas 5.42 loja/evento/fogueira/mapa/combate (depois) 720p, perfil isolado.
- Comando no PC: 5.42 captura da loja apos reveal escalonado.
- Comando no PC: capturas 5.42 loja/evento/fogueira/mapa/combate (depois2) 720p, perfil isolado.
- Comando no PC: autoteste fonte pos-5.42 + docs + commit.
- 5.42 concluida e inspecionada (loja/evento/fogueira/mapa/combate antes/depois).
- Comando no PC: 5.43 hook --menu-help (modal de ajuda) p/ captura de re-auditoria.
- Comando no PC: capturas 5.43 modais menu/personagens/interiores ambientais (antes) 720p, perfil isolado.
- Comando no PC: 5.43 opcoes com qualidade de Vespara+titulo dourado, acoes do ressonador sem corte, marca dagua nos interiores ambientais.
- Comando no PC: capturas 5.43 modais menu/personagens/interiores ambientais (depois) 720p, perfil isolado.
- Comando no PC: 5.43 ajuste fino acoes/marca dagua + recaptura personagens/catedral.
- Comando no PC: autoteste fonte pos-5.43, perfil isolado.
- Comando no PC: 5.44 hook charview dialogo/potencial/cartas.
- Comando no PC: capturas 5.44 dialogo/potencial/cartas (antes) 720p, perfil isolado.
- Comando no PC: 5.44 corrige painel Cartas vazio (scroll colapsava largura) e recaptura.
- Comando no PC: capturas 5.44 dialogo/potencial/cartas (depois) 720p, perfil isolado.
- Comando no PC: marco pos-5.44 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado.
- Comando no PC: documentos 5.43/5.44/marco e checkpoint git.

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
- Comando no PC: 5.45 hook charview encontro.
- Comando no PC: capturas 5.45 encontro/praca/construir (antes) 720p, perfil isolado.
- Comando no PC: 5.45 rodape Construir dourado/13px, esquadrao nao-selecionado mais claro, recaptura.
- Comando no PC: capturas 5.45 encontro/praca/construir (depois) 720p, perfil isolado.
- Comando no PC: autoteste fonte pos-5.45 + documentos + checkpoint git, perfil isolado.

## 5.45 encontro/praca/construir/esquadrao (2026-12-17)
- Hook charview:encontro; capturas rev545_* antes/depois inspecionadas: encontro/praca coesos sem correcao.
- Ajustes: rodape Construir titulos ciano->dourado e corpo 12->13px; esquadrao nao-selecionado dim 0,78->0,86 (Kaelen legivel).
- Autoteste fonte pos-5.45 registrado abaixo; proxima 5.46 backlog impacto.
- Comando no PC: capturas 5.46 recompensa/resumo/ato2/chefe2 (antes) 720p, perfil isolado.
- Comando no PC: 5.46 captura recompensa frame 64->110 (battle_speed 1.0) e recaptura.
- Comando no PC: 5.46 remove emoji da recompensa + autoteste + documentos + git.

## 5.46 recompensa/resumo/ato2/chefe2 (2026-12-17)
- Capturas rev546_* inspecionadas: ato2/chefe2/resumo coesos; recompensa pegava o clarao (shot_frame 64->240 em battle_speed 1.0), painel legivel na recaptura.
- Emoji residual removido da linha Presente para a cidade na recompensa.
- Autoteste fonte pos-5.46 registrado; proxima 5.47 backlog impacto.
- Comando no PC: capturas 5.47 re-auditoria eventos/elites/derrota/interiores funcionais (antes) 720p, perfil isolado.
- Comando no PC: patch 5.47 HUD/evento/interior (tools/_patch547.py).
- Comando no PC: capturas 5.47 re-auditoria eventos/elites/derrota/interiores funcionais (depois) 720p, perfil isolado.
- Comando no PC: autoteste fonte 5.47.
- 5.47 re-auditoria eventos/elites/derrota/interiores: HUD de combate abaixo da barra do run, burst de epifania ancorado no heroi (antes canto sobre HUD), evento centrado, marca dagua em interiores funcionais; capturas rev547 antes/depois inspecionadas; autoteste fonte all_passed.
- Comando no PC: capturas 5.48 loja/fogueira/mapa extremos (antes), perfil isolado.
- Comando no PC: marco pos-5.44 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado.
- 5.48 re-auditoria loja/fogueira/mapa/extremos coesos (capturas rev548 inspecionadas); marco pos-5.47: EXE 876288616 sha256 85EA274D...FE02, APK 794324599 E6C14601...C662; QA 25/25 29/29 12/12 orfaos 0; autoteste 126/126 fonte e EXE.
- Comando no PC: capturas 5.49 re-auditoria dialogos/formacao/pilhas/guia/resolucoes (antes), perfil isolado.
- Comando no PC: 5.49 guia dourado sem referencias externas, pilha legivel, marca dagua no dialogo (tools/_patch549.py).
- Comando no PC: capturas 5.49 re-auditoria dialogos/formacao/pilhas/guia/resolucoes (depois), perfil isolado.
- Comando no PC: 5.49 ajuste fino prompt do dialogo + recaptura dialogo/encontro, perfil isolado.
- Comando no PC: capturas 5.49 re-auditoria dialogos/formacao/pilhas/guia/resolucoes (depois2), perfil isolado.
- Comando no PC: 5.49 marca dagua sem holder (colapsava labels) + recaptura, perfil isolado.
- Comando no PC: capturas 5.49 re-auditoria dialogos/formacao/pilhas/guia/resolucoes (depois3), perfil isolado.
- Comando no PC: autoteste fonte pos-5.49 + documentos + checkpoint git, perfil isolado.


## 5.49 re-auditoria dialogos/formacao/pilhas/guia/resolucoes (2026-12-17)
- Capturas rev549_* antes/depois/depois3 inspecionadas: dialogo, encontro, formacao (town4), pilhas compra/descarte, guia, dialogo 1600x900, formacao 1920x1080, combate/cidade 1080x720, cidade 1600x900. Formacao e extremos coesos sem correcao.
- Defeitos reais: guia rapido com titulo azul generico e referencias a outros jogos no texto ao jogador (idem guia tatico); pilha com nome da carta pequeno sobre arte clara; dialogo/encontro com vazio morto sob as escolhas.
- Correcoes: titulo do guia dourado e textos sem referencias externas; pilha com arte mais velada e nome 15px; marca dagua discreta do retrato (alpha 0,08) atras do dialogo. Regressao intermediaria (holder colapsava labels) corrigida e recapturada.
- Autoteste fonte pos-5.49 registrado no log; proxima 5.50 backlog impacto.
- Comando no PC: capturas 5.50 reduzido/qualidade baixa/subpaineis/opcoes (antes), perfil isolado.
- Comando no PC: 5.50 marca dagua unica painel direito + normaliza perfil isolado contaminado (medio/reduzido) + recaptura, perfil isolado.
- Comando no PC: capturas 5.50 reduzido/qualidade baixa/subpaineis/opcoes (depois), perfil isolado.
- Comando no PC: capturas 5.49 re-auditoria dialogos/formacao/pilhas/guia/resolucoes (depois550), perfil isolado.
- Comando no PC: autoteste fonte pos-5.50 + documentos + normaliza perfil + checkpoint git, perfil isolado.


## 5.50 reduzido/qualidades/subpaineis/opcoes (2026-12-17)
- Capturas rev550_* antes/depois inspecionadas: cidade/combate reduzido, cidade baixa/media, potencial, cartas, opcoes, confirmar. Cidade baixa coesa; potencial/cartas com vazio morto sob o conteudo.
- Achado: perfil isolado contaminado (save.json medio + reduced_motion true) - evidencias recentes rodaram nesse estado; flags de evidência recontaminam o save ao sair. Perfil normalizado para alto/false ao fim do ciclo; conferir save.json alem de settings.json antes de gravar/benchmark.
- Correcao: marca dagua unica do retrato (alpha 0,07) atras de todo o painel direito de Personagens, substituindo a do dialogo da 5.49; recapturas potencial/dialogo inspecionadas.
- Autoteste fonte pos-5.50 registrado no log; proxima 5.51 backlog impacto / marco no conjunto.
- Comando no PC: marco pos-5.50 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado.
- Comando no PC: documentos marco 5.51 + normaliza perfil + checkpoint git.


## Marco pos-5.50 / 5.51 (2026-12-17)
- EXE 876289272 sha256 0295B33F...7E63; APK 794324599 1F4A6A89...C0E; disco 79,93 GB.
- QA cidade 25/25, navegacao 29/29, expedicao 12/12, orfaos 0; autoteste fonte all_passed e EXE exit 0 (resultado no godot.log do perfil).
- Proxima: 5.52 backlog impacto x exposicao/custo + re-auditoria periodica.
- Comando no PC: capturas 5.52 re-auditoria praca/construir/menu/interiores/resumo (antes), perfil isolado alto/sem reduzido.
- Comando no PC: 5.52 cabecalhos dourados praca/potencial/construir + recaptura, perfil isolado.
- Comando no PC: capturas 5.52 re-auditoria praca/construir/menu/interiores/resumo (depois), perfil isolado alto/sem reduzido.
- Comando no PC: autoteste fonte pos-5.52 + documentos + normaliza perfil + checkpoint git, perfil isolado.


## 5.52 re-auditoria praca/construir/menu/interiores/resumo (2026-12-17)
- Capturas rev552_* antes/depois inspecionadas: praca, construir, menu, resumo, praca 960x540, construir 2340x1080, taverna 960x540, forja 2340x1080. Menu/resumo/construir/extremos coesos sem correcao.
- Defeito real: cabecalhos azuis genericos restantes (Vinculos entre o elenco, Arvore de Potencial, Cinzas disponiveis, feedback da praca) - dourados; acento arcano mantido so em detalhe pequeno e borda de dialogo.
- Autoteste fonte pos-5.52 registrado no log; proxima 5.53 backlog impacto.
- Comando no PC: capturas 5.53 re-auditoria combate/chefe/elite/fogueira/loja/evento/personagem/mapa (antes), perfil isolado alto/sem reduzido conferido.
- Comando no PC: 5.53 chefes legiveis poco/backlight/corte/lift tier boss (tools/_patch553.py).
- Comando no PC: capturas 5.53 re-auditoria combate/chefe/elite/fogueira/loja/evento/personagem/mapa (depois), perfil isolado alto/sem reduzido conferido.
- Comando no PC: 5.53b contraste final do chefe (tools/_patch553b.py) + recaptura.
- Comando no PC: capturas 5.53 re-auditoria combate/chefe/elite/fogueira/loja/evento/personagem/mapa (depois2), perfil isolado alto/sem reduzido conferido.
- Comando no PC: autoteste fonte pos-5.53, perfil isolado.
- Comando no PC: documentos 5.53 + checkpoint git, perfil isolado.

## 5.53 re-auditoria combate/chefe/elite/fogueira/loja/evento/mapa (2026-12-17)
- Capturas rev553_* antes/depois/depois2 inspecionadas (folha + chefe ato2 tamanho real): combate/elite/fogueira/loja/evento/personagens/mapa/extremos coesos sem correcao.
- Defeito real: Soberano do Eclipse quase invisivel (arte fumaca lum p50 0,025; corte luma apagava 63% e poco do chefe era o mais fraco contra nevoa clara). Correcao so apresentacao tier boss: poco 0,46->0,86, backlight 0,52->0,34, halo 0,34->0,50, corte luma gentil (0,002/0,022), lift quente 1,95/1,70/1,55. Silhueta legivel na recaptura; arte segue fumaca por natureza.
- Autoteste fonte pos-5.53 all_passed; proxima 5.54 backlog impacto / marco no conjunto relevante.
- Comando no PC: marco pos-5.53 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado alto/sem reduzido conferido.

## Marco pos-5.53 / 5.54 (2026-12-17)
- EXE 876289432 sha256 5C4AB3A1...A1; APK 794324599 0313C6AB...07; disco 79,47 GB.
- QA cidade 25/25, navegacao 29/29, expedicao 12/12, orfaos 0; autoteste fonte all_passed e EXE exit 0.
- Proxima: 5.55 backlog impacto x exposicao/custo + re-auditoria periodica.
- Comando no PC: capturas 5.55 re-auditoria interiores restantes/abas/resumo/ato2 (antes), perfil isolado alto/sem reduzido conferido.
- Comando no PC: 5.55 marca dagua interior presente + descricao maior (tools/_patch555.py) + recaptura.
- Comando no PC: capturas 5.55 re-auditoria interiores restantes/abas/resumo/ato2 (depois), perfil isolado alto/sem reduzido conferido.
- Comando no PC: autoteste fonte pos-5.55 + documentos + normaliza perfil + checkpoint git, perfil isolado.

## 5.55 re-auditoria interiores restantes/formacao/ato2 (2026-12-17)
- Capturas rev555_* antes/depois inspecionadas (folha 12 + catedral tamanho real): formacao e ato2 coesos; interiores com pintura forte.
- Defeito real: painel ambiental com vazio morto no meio (marca dagua alpha 0,30 quase invisivel). Correcao: alpha 0,58, altura 300, descricao 15px; recaptura com identidade do distrito presente sem botao falso.
- Autoteste fonte pos-5.55 registrado; proxima 5.56 backlog impacto / marco no conjunto relevante.
- Comando no PC: instala tools/_shots556.ps1 para capturas de re-auditoria 5.56 no perfil isolado.
- Comando no PC: capturas 5.56 re-auditoria eventos/estados de combate e carta (antes), perfil isolado alto/sem reduzido conferido.
- Comando no PC: instala tools/_sheet556.py e gera folha de contato das capturas 5.56 para inspecao.
- Comando no PC: 5.56 ajusta timing de captura QA de epifania/hover/mao/status/telegrafia para estados assentados e recaptura.
- Comando no PC: capturas 5.56 re-auditoria eventos/estados de combate e carta (depois), perfil isolado alto/sem reduzido conferido.
- Comando no PC: autoteste fonte pos-5.56, perfil isolado.
- Comando no PC: documentos 5.56 + normaliza perfil isolado + checkpoint git.

## 5.56 re-auditoria eventos/estados de combate e carta (2026-12-17)
- Capturas rev556_* antes/depois inspecionadas (folha 12 + evento/epifania/hover/mao8 tamanho real): eventos 3/7/11 e extremos coesos; modal de epifania assentado legivel com arte e escolhas claras.
- Defeito real de evidencia: epifania/hover/mao8/status/telegrafia eram capturados no frame 30/42, durante compra/fade, parecendo cartas de perfil e modal transparente. Correcao so no hook QA: estados persistentes e epifania no frame 90; recapturas assentadas sem SCRIPT ERROR.
- Autoteste fonte pos-5.56 all_passed; proxima 5.57 backlog impacto / marco no conjunto relevante.
- Comando no PC: instala tools/_shots557.ps1 e _sheet557.py para re-auditoria 5.57.
- Comando no PC: capturas 5.57 re-auditoria abas/extremos/modais (antes), perfil isolado alto/sem reduzido conferido.
- Comando no PC: 5.57 ajusta timing QA da recompensa e recaptura abas/extremos/modais.
- Comando no PC: capturas 5.57 re-auditoria abas/extremos/modais (depois), perfil isolado alto/sem reduzido conferido.
- Comando no PC: 5.57 centra conteudo do modal de recompensa e recaptura para conferir.
- Comando no PC: instala tools/_marco558.ps1 e executa marco pos-5.57.
- Comando no PC: marco pos-5.57 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado alto/sem reduzido conferido.
- Comando no PC: documentos 5.57/5.58 + normaliza perfil isolado + checkpoint git.

## 5.57 re-auditoria abas/extremos/modais (2026-12-17)
- Capturas rev557_* antes/depois/depois2 inspecionadas (folha 13 + recompensa/town1/loja/pilha tamanho real): abas em 960, loja/mapa/fogueira/resumo/opcoes/ajuda/guia/pilha coesos.
- Defeitos reais: recompensa em 960 capturada antes do painel (frame 240 vencia o delay em FPS alto) e vazio morto sob o botao pular. Correcoes: hook QA da recompensa no frame 420 e conteudo do modal centrado na vertical; recaptura legivel e equilibrada.
- Proxima 5.58 marco / backlog impacto.

## Marco pos-5.57 / 5.58 (2026-12-17)
- EXE 876289688 sha256 5FFD1873...AE5; APK 794324599 sha256 6D9AF9A7...9FF.
- QA cidade/navegacao/expedicao e autoteste fonte/EXE registrados no log do marco.
- Proxima: 5.59 backlog impacto x exposicao/custo + re-auditoria periodica.
- Comando no PC: instala tools/_shots559.ps1 + _sheet559.py e captura extremos 5.59 (antes).
- Comando no PC: instala tools/_patch559.py, aplica timing QA 5.59 e recaptura extremos (depois).
- Comando no PC: autoteste fonte 5.59 + documentos + normaliza perfil + checkpoint git.

## 5.59 - extremos de chefes/elites/menu/cidade assentados
- 11 capturas antes/depois (boss960, boss2/elite2/battle/cathedral/town/menu ultrawide, elite/act2/tavern/menu 960) inspecionadas em folha e tamanho real (boss960, townultra).
- Defeito real: captura QA padrao de combate no quadro 30 pegava a compra no meio (cartas de costas/de lado) em boss/elite/ato2/batalha. Timing padrao 30->90 em BattleView (casos especiais intactos); recaptura assentada, mao legivel, chefes legiveis nos extremos, cidade ultrawide integra sem bordas vazias.
- Autoteste fonte apos a mudanca: ver testes/selftest559_fonte.log.
- Comando no PC: instala tools/_shots560.ps1 + _sheet560.py e captura personagens/interiores/mapa extremos 5.60 (antes).
- Comando no PC: instala tools/_shots560b.ps1 e captura subpaineis de Personagens nos extremos.
- Comando no PC: documentos 5.60 + normaliza perfil + checkpoint git.

## 5.60 - Personagens/subpaineis/interiores/mapa nos extremos
- 14 capturas inspecionadas (folha + dialogo960/cartasultra/sera960 em tamanho real): subpaineis dialogo/encontro/potencial/cartas legiveis nos extremos, interiores forja/jardim/vigia integros, mapa ultrawide sem bordas vazias. charview e subpainel (nao personagem) - registrado para nao repetir a confusao.
- Sem defeito real novo; nenhuma mudanca de codigo (nao inventar churn). Autoteste nao repetido sem mudanca de codigo; marco 5.58 segue a referencia exportada.
- Comando no PC: 5.61 capturas antes (resumo vitoria/derrota extremos + cinzas da derrota) no perfil isolado alto/sem reduzido.
- Comando no PC: 5.61 patch selo do resumo + hooks summary-defeat/retreat (so apresentacao/QA).

## 5.61 - Selo do resumo + derrota capturavel
- Defeito real: SummarySeal existia (preload + SEAL_SIZE) mas nunca era instanciado; resumo dos tres desfechos sem identidade. Selo instanciado no topo do painel: coroa (vitoria), escudo rachado (retirada), lamina partida (derrota).
- Hooks summary-defeat:/summary-retreat: criados; pendencia de evidencia da tela final de derrota resolvida. 8 capturas depois inspecionadas (folha + derrota/vitoria em tamanho real), extremos 960/ultrawide integros.
- Observacao registrada sem alterar texto: corpo do resumo de derrota repete as linhas de avanco de ciclo da vitoria (decisao de texto/historia, fora do escopo visual).
- Comando no PC: 5.62 hook deck: + capturas antes baralho/retirada/ato2 extremos, perfil isolado.
- Comando no PC: 5.62 titulo/borda do modal do baralho dourados + recapturas depois.

## 5.62 - Baralho/retirada/Ato 2 nos extremos
- Hook deck: criado; 7 capturas antes/depois inspecionadas (folha + baralho em tamanho real). Retirada e modal do Ato 2 coesos sem correcao.
- Defeito real: titulo e borda do modal do baralho e rotulo de reliquias da barra em azul generico (ARCANE) - dourados (ACCENT); acento arcano mantido so na borda pequena do tooltip de reliquia.
- Comando no PC: marco 5.63 export+QA pos-5.62 (script derivado do 558).
- Comando no PC: marco pos-5.62 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado alto/sem reduzido conferido.

## 5.63 - Marco pos-5.62
- EXE 876291800 sha256 9C447776...319E; APK 794328695 sha256 29D63E10...2AB; QA cidade 25/25 navegacao 29/29 expedicao 12/12 orfaos 0; autoteste fonte all_passed e EXE exit 0; disco ~76,9 GB.
- Comando no PC: 5.64 capturas antes pilhas/guia extremos + auditoria preloads mortos (nenhum), perfil isolado.

## 5.64 - Pilhas/guia nos extremos + auditoria de preloads
- 7 capturas inspecionadas (folha + guia em tamanho real): pilha de compra/descarte (vazia com estado honesto) e guia tatico legiveis em 960/1280/ultrawide, sem defeito novo; sem churn de codigo.
- Auditoria de preloads const nao usados em scripts/: nenhum morto restante (o selo da 5.61 era o caso). ARCANE restante e acento funcional (escudo/ego), nao cabecalho.
- 5.65 eventos restantes (2/3/4/6/7/8/10/11/12) + combate com Sera/hover/cut-in inspecionados (folha rev565 antes/depois + cut-in/evento em tamanho real): cut-in em portugues (MANIFESTACAO DO EGO, banner Suprema), painel de evento 470->432, arte duplicada poco/ponte (hash identico) mitigada com recorte submerso e registrada em ASSETS_NECESSARIOS.md com prompt. Autoteste fonte all_passed.
- 5.66 abas ultrawide/qualidades da cidade/reduzido/modal Ato2/turnos inspecionados (folha rev566 antes/depois): aba Personagens com vazio morto inferior em janela alta - retrato e cartoes da lista expandem verticalmente; demais coesos. Autoteste fonte all_passed.
- Comando no PC: marco pos-5.66 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado alto/sem reduzido conferido.
- Marco 5.67 pos-5.66: EXE 876293240 sha256 724E876D...FB5A7, APK 794328695 sha256 13363086...B926, QA 25/29/12 orfaos 0, autoteste fonte e EXE all_passed (godot.log do perfil), disco 76,3 GB.
- 5.68 extremos menu/resumo/derrota/loja/fogueira/mapa/baralho (960x540 e ultrawide) inspecionados em folha rev568: coesos, sem defeito novo, sem churn de codigo.
- Comando no PC: 5.69 re-auditoria de movimento (videos attacks/ultimates/reactions/cards + folhas) e varredura de texto ao jogador sem acento, perfil isolado alto/sem reduzido conferido em save.json e settings.json.
- Comando no PC: 5.69 patch texto ao jogador (EXPOSTO, acentos de recuperacao, MALDICAO) e remocao das sondas temporarias.
- Comando no PC: 5.69 video ultimates depois do patch + autoteste fonte, perfil isolado.
- Comando no PC: 5.70 videos menu/cidade em repouso para re-auditoria de vida/atmosfera, perfil isolado alto/sem reduzido.
- Comando no PC: 5.70 investigar ObjectDB vazados ao sair com --verbose (menu/cidade), perfil isolado.
- Comando no PC: instala tools/_marco571.ps1 derivado do 567 para o marco pos-5.70.
- Comando no PC: marco pos-5.70 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado alto/sem reduzido conferido.
- Comando no PC: 5.72 capturas epifania/cut-in/hover/mao cheia nos extremos, perfil isolado alto/sem reduzido.

## 5.69 - Re-auditoria de movimento + texto ao jogador em portugues
- Videos 1280x720/60 por probe (attacks Rinne/Kaelen/Sera, attacks Vex, ultimates, reactions, cards) e folhas inspecionadas: ataques/Supremas/reacoes/cartas coesos, identidade por protagonista presente, cut-in em portugues.
- Defeito real: termo em ingles WEAK no floater de dano, no chip de estado do inimigo quebrado e no guia. Trocado por EXPOSTO (floater/chip/guia), sem mudar regra nem valor; video ultimates depois confirma EXPOSTO legivel no selo de quebra.
- Texto ao jogador sem acento corrigido: MALDICAO->MALDIÇÃO na inspecao de carta e 4 mensagens de recuperacao de save (expedicao/disponivel/ultima versao/gravacao). Autoteste fonte all_passed.
- Hashes duplicados de assets auditados: alem do Poco/Ponte ja registrado, so quadros repetidos de sequencia (beacon_beam/rain) e location_frame=location_plaque; nenhum outro evento duplicado.

## 5.70 - Menu/cidade em repouso + ObjectDB do Movie Maker
- Videos menu/cidade 10 s 1280x720/60 por probe e folhas inspecionadas; diferenca entre quadros medida: menu vivo (respiracao 3,5%/14 s + brasas), cidade discreta (atmosfera sutil, sem ruido nem grade).
- ObjectDB vazados ao sair (menu 2/cidade 4/cartas 2) so aparecem no modo --write-movie; saida normal com --verbose (menu 180 quadros, cidade 600) sem vazamento nem orfaos. Registrado como artefato de gravacao, nao defeito do jogador.

## Marco 5.71 - pos-5.70
- EXE 876293256 sha256 5249CCD4...A8DCE; APK 794328695 sha256 4E5D3991...9892D; QA cidade 25/25 navegacao 29/29 expedicao 12/12 orfaos 0; autoteste fonte all_passed e EXE exit 0 com all_passed:true no godot.log do perfil; disco ~76,0 GB.
- Comando no PC: 5.72 capturas epifania/cut-in/hover/mao cheia nos extremos, perfil isolado.

## 5.72 - Epifania/cut-in/hover/mao cheia nos extremos
- 8 capturas rev572_* (960x540 e 2340x1080) inspecionadas (epifania/cut-in/mao cheia 960 e hover ultrawide em tamanho real): modal de epifania legivel e centrado, cut-in em portugues integro, mao de 8 cartas no leque sem corte, hover com previa e alvo claros. Sem defeito novo; sem churn de codigo.
- Comando no PC: 5.73 hook QA --focus-qa (foco em Novo Jogo) para capturar o antes do anel de foco de teclado, perfil isolado alto/sem reduzido conferido.
- Comando no PC: 5.73 anel de foco de teclado distinto do hover em ThemeUI.style_button + capturas depois.
- Comando no PC: 5.74 capturas do modal de opcoes (antes) para auditar o slider de volume sem tema.
- Comando no PC: 5.74 tema do slider de volume (trilha/preenchimento/puxador) + capturas depois.
- Comando no PC: marco 5.75 pos-5.74 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado alto/sem reduzido conferido.
- Comando no PC: marco pos-5.74 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado alto/sem reduzido conferido.
- Comando no PC: 5.76 capturas da ajuda (antes) para auditar barra de rolagem e tooltip padrao.
- Comando no PC: 5.76 tema global de rolagem/tooltip, foco nos botoes do topo do run e respiro nos rotulos da barra + capturas depois.
- Comando no PC: autoteste fonte pos-5.76 no perfil isolado.
- Comando no PC: documentos de controle 5.73-5.76, normalizacao do perfil isolado e commit do ciclo.
- 5.73 foco de teclado: focus=hover substituido por anel dourado vazado (ThemeUI.focus_ring) + font_focus_color; hook --focus-qa; rev573 antes/depois inspecionados (foco antes quase invisivel, depois legivel em 960/1280/ultrawide).
- 5.74 slider de volume tematizado (ThemeUI.style_slider): trilha carvao, preenchimento dourado, puxador losango; rev574 antes/depois inspecionados.
- Marco 5.75: EXE 876298344 sha256 315E729C...3092, APK 794328695 sha256 75A1A88E...5469; QA cidade 25/25 navegacao 29/29 expedicao 12/12 orfaos 0; autoteste 126/126 fonte e EXE all_passed no godot.log do perfil.
- 5.76 tema global V/HScrollBar + TooltipPanel/Label em install_theme (cinza padrao fora do baralho), foco nos botoes do topo do run via focus_ring, respiro Ato/Andar; rev576 antes/depois inspecionados; autoteste fonte all_passed pos-5.76.
- Comando no PC: marco pos-5.79 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado alto/sem reduzido conferido.

## 5.77-5.80 (2026-12-17)
- 5.77: "Ego Skill" em ingles ao jogador corrigido para "Suprema" (4 descricoes de potencial em TownDB, cabecalho do cartao em TownScene, ajuda do menu). Capturas rev577 potencial/ajuda antes/depois (960/1280/ultrawide) inspecionadas; autoteste fonte all_passed.
- 5.78: cursor de maozinha em todo botao do tema (ThemeUI.style_button), botoes do topo do run e tile da pilha; tile da pilha com anel de foco distinto do hover (focus=hover residual). Capturas rev578 pilha antes/depois inspecionadas.
- 5.79: tile da pilha mostrava tipo cru em ingles (ATTACK/SKILL); agora _type_pt (ATAQUE/HABILIDADE/MALDICAO). Captura rev579 depois inspecionada.
- Marco 5.80: EXE 876303400 EA35F5BC...7391, APK 794328695 D97D0729...9989, QA 25/29/12 orfaos 0, autoteste fonte+EXE all_passed (godot.log do perfil), disco ~74,0 GB.
- Comando no PC: 5.81 capturas antes resumo/baralho/opcoes/combate, perfil isolado alto/sem reduzido conferido.
- Comando no PC: 5.81/5.82 patch textos ao jogador (run/Kurogane/acentos) e foco/cursor botoes planos e inimigo.
- Comando no PC: 5.81 correcao do patch (restaurar EventView/SquadFormation do git e reaplicar pares explicitos; TownDB em scripts/core).
- Comando no PC: 5.81 capturas depois resumo/baralho/opcoes/combate, perfil isolado alto/sem reduzido conferido.
- Comando no PC: 5.83 respiro titulo baralho, guia rapido sem & e cores heraldicas, rotulo de flags 11px.
- Comando no PC: autoteste fonte pos-5.83 no perfil isolado.
- Comando no PC: marco pos-5.83 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado alto/sem reduzido conferido.
- Comando no PC: documentos de controle 5.81-5.84, normalizacao do perfil isolado e commit do ciclo.

## 5.81-5.84 (2026-12-17)
- 5.81 textos ao jogador: "run"->"incursao" (evento, TownDB, botao Ato 2), "ESQUADRAO"->"ESQUADRAO" com til, "incursao" acentuado, "Touch/&"->"toque/e", "Salvar & Fechar"->"Salvar e fechar", Kurogane residual na UI do resumo/Ato 2 -> Vespeera (dialogo/cartas/eventos mantidos). Capturas rev581 antes/depois inspecionadas em folha.
- Incidente registrado: patch com array de um par achatou no PowerShell e trocou p->e em EventView; detectado no git diff, arquivo restaurado do git e reaplicado com pares explicitos (diff final pequeno). SquadFormation idem restaurado/reaplicado.
- 5.82 foco/cursor: botoes planos velocidade/Guia e pick da formacao com anel de foco + maozinha; inimigo com foco visivel (Tab alterna alvo) e maozinha (antes focus=none).
- 5.83 respiro no titulo do baralho, guia rapido sem & e cores menos neon, rotulo de flags 10->11px. Autoteste fonte all_passed.
- Marco 5.84: EXE 876304408 7F599055...B319C, APK 794328765 63EACB36...6ADD, QA 25/29/12 orfaos 0, autoteste fonte+EXE all_passed (godot.log do perfil), disco ~73,7 GB.
- Comando no PC: remover TownDB.gd vazio criado pelo patch falho e sondas _audit581 temporarias; emendar commit.
- Comando no PC: instala tools/_shots585.ps1 e captura baralho/Ato 2 (antes do conserto de mojibake), perfil isolado alto/sem reduzido conferido.
- Comando no PC: 5.85 corrige mojibake em texto ao jogador (incursao/Vespera/ESQUADRAO) e 'para a Town' -> 'para Vespera', so texto de apresentacao.
- Comando no PC: 5.86 acentua razoes de falha de gravacao exibidas ao jogador (save_error), sem tocar logica de save.
- Comando no PC: 5.86 rotulo de intencao do chefe por extenso e & -> e em loja/feedback, so texto.
- Comando no PC: instala tools/_shots586.ps1 e captura loja/chefe depois dos textos 5.85/5.86, perfil isolado conferido.
- Comando no PC: autoteste fonte pos-5.86 no perfil isolado.
- Comando no PC: instala tools/_marco587.ps1 derivado do 584 para o marco pos-5.86.
- Comando no PC: marco pos-5.86 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado alto/sem reduzido conferido.

## 5.85-5.87 (2026-12-17)
- 5.85 mojibake em texto ao jogador corrigido (10 textos): incursao/Vespera/ESQUADRAO em TownDB/EventView/RunScene (titulo do baralho, modal do Ato 2, retirada, resumo, evento, reliquia, construcao) e 'para a Town' -> 'para Vespera'. Capturas rev585 baralho antes/depois inspecionadas (titulo ESQUADRAO legivel); diff pequeno conferido.
- 5.86 razoes de falha de gravacao exibidas ao jogador acentuadas (save_error em GameState, sem tocar logica de save); rotulo de intencao do chefe '+14 & 10' -> '+14 Escudo - 10 dano' por extenso; & -> e em loja (RELIQUIAS E PURIFICACAO), feedback de vinculo e guia tatico. Capturas rev586 loja/chefe inspecionadas; autoteste fonte all_passed.
- Marco 5.87 pos-5.86: EXE 876304312 sha256 31DC5CA8...355F2, APK 794328695 sha256 D474EB1E...0CBB, QA cidade 25/25 navegacao 29/29 expedicao 12/12 orfaos 0, autoteste 126/126 fonte (JSON) e EXE (godot.log do perfil, 126 passos all_passed), disco ~73,1 GB. Nota: a sessao local reiniciou durante o marco; conclusao verificada nos arquivos/logs do PC, sem repetir exportacao.
- Comando no PC: documentos de controle 5.85-5.87, normalizacao do perfil isolado e commit do ciclo.
- Comando no PC: 5.88 capturas antes (Personagens/menu) e auditoria de motivos de save/papeis, perfil isolado conferido.
- Comando no PC: 5.88 motivos de recuperacao de save em portugues acentuado e & -> e nos papeis, so texto.
- Comando no PC: 5.88 capturas depois + autoteste fonte, perfil isolado.
- Comando no PC: 5.89 capturas antes das ajudas, perfil isolado conferido.
- Comando no PC: 5.89 textos das ajudas (incursoes, controles sem promessa Android, PA/EP por extenso), so texto.
- Comando no PC: 5.90 captura antes do potencial, perfil isolado conferido.
- Comando no PC: 5.90 capturas antes da formacao (fundo antigo?), perfil isolado.
- Comando no PC: 5.90 formacao com pintura master de Vespeera e Reduz em 1 EP, so apresentacao/texto.
- Comando no PC: encerrar captura 5.90 depois presa (processo proprio identificado por PID+linha de comando).
- Comando no PC: corrigir parenteses do patch 5.90 em SquadFormation e encerrar capturas proprias presas pelo parse.
- Comando no PC: 5.90 recapturas depois apos correcao de parenteses, perfil isolado.
- Comando no PC: instala tools/_marco591.ps1 derivado do 587 para o marco pos-5.90.
- Comando no PC: marco pos-5.90 export Windows/Android + QA cidade/navegacao/expedicao + autoteste fonte e EXE, perfil isolado alto/sem reduzido conferido.
- Comando no PC: documentos finais do ciclo e commit, por ordem de parada do Pedro.

## 5.88-5.91 (2026-12-17) - ciclo encerrado por ordem do Pedro
- 5.88 motivos de recuperacao de save em portugues acentuado ao jogador (antes: json invalido/cycle invalido/relations ausente embutidos no aviso do menu) e & -> e nos 4 papeis dos protagonistas. Capturas rev588 antes/depois inspecionadas.
- 5.89 guias: presentes das partidas -> das incursões; Controles sem promessa "PC e Android prontos" (Android fisico nao validado); PA/EP por extenso na primeira mencao do guia tatico. Capturas rev589 antes/depois inspecionadas.
- 5.90 formacao do esquadrao com a pintura master atual de Vespeera (antes fundo antigo town_kurogane, divergente do menu/abas desde 5.39) e "Reduz em -1 EP" -> "Reduz em 1 EP" nos 4 potenciais. Incidente registrado: comentario do patch comeu um parenteses em SquadFormation (parse quebrado, capturas presas encerradas por PID+linha de comando, so processos proprios), corrigido e recapturado rev590 antes/depois inspecionado.
- Marco 5.91 pos-5.90: EXE 876304440 sha256 4E34C969...AE25, APK 794328695 sha256 5DC8EA1D...24C2, QA cidade 25/25 navegacao 29/29 expedicao 12/12 orfaos 0, autoteste 126/126 fonte (all_passed) e EXE exit 0 com all_passed:true no godot.log do perfil, disco ~72,0 GB. Perfil isolado alto/sem reduzido conferido em save.json e settings.json.
- PARADA: Pedro ordenou 2026-12-17 18:55 "pare quando terminar esse ciclo". Ciclo fechado em ponto funcional validado; nenhuma escrita pela metade; nao retomar automaticamente.
- Comando no PC: documentos de controle 5.88-5.91, normalizacao do perfil isolado e commit do ciclo.
- Comando no PC (5.92): criar branch fase592-mao-legivel a partir de 03740ea, pastas de evidencia build\Fase592 e copia preservada do EXE 5.91 com hash, sem tocar saves reais.
- Comando no PC (5.92): reproduzir no EXE 5.91 mao de 5 (--debug-hand) e 8 (--hand8-qa) em 1280x720 com perfil isolado profile592, capturas e logs em build\Fase592.
- Comando no PC (5.92): repetir reproducao EXE 5.91 com invocacao direta (aspas corretas no caminho com espacos) para gravar as capturas antes.
- Comando no PC (5.92): reproducao EXE 5.91 via Start-Process -Wait com ArgumentList unico citado, mao 5 e 8 em 1280x720.
- Comando no PC (5.92): reproducao EXE 5.91 via Start-Process -Wait com ArgumentList unico citado, mao 5 e 8 em 1280x720.
- Comando no PC (5.92): rodar QA novos qa_hand592/qa_city592 na base 03740ea (devem falhar), logs/json/capturas antes preservados em build\Fase592.
- 5.92 achados: soma de minimos do VBox de combate = 642 (topo 54 + meio/inimigo 356 + bandeja 216 + separacoes 16). No jogo real a BattleView vive abaixo da barra de incursao de 56 px (RunScene), mas o VBox ainda reservava offset_top=64 'abaixo da barra': reserva dupla, disponivel 592, deficit 50, bandeja y=550/fundo 766 em 1280x720. QA isolado da BattleView passava (38/38) por nao reproduzir o shell; sera corrigido para o caminho RunScene.
- 5.92 cidade ultrawide: cabecalho do mapa mede 80 px (margens PAD 16+16 do painel + margem 7+7 + botao 34), nao os 48 pretendidos; cathedral (marcador y=79,6) e watcher_room (y=48,9) ficam sob o cabecalho e nao abrem no primeiro clique; lower_docks (y=680,7) sob o rodape, fora da vista, sem indicacao. Lista abre lower_docks; arraste abre os tres; foco+Enter na lista falhou.
- Comando no PC (5.92): atualizar tools/qa_hand592 (caminho RunScene real), adicionar autotestes mao_592/cidade_592 ao SelfTestRunner e roda-los na base para preservar a falha antes da correcao.
- Comando no PC (5.92): aplicar correcoes - BattleView (reserva dupla 64->8, inimigo 356->344, heroi 300->292, contraste do efeito/nome compacto), CityView (cabecalho 80->48 e rodape sem margens PAD duplicadas, indicacao fora da vista clicavel, foco da lista) e rodar QA depois.
- Comando no PC (5.92): QA mao depois 38/38 (bandeja y=496, fundo 712, soma 630); cidade 16/17, falta lista por teclado - Enter sintetico so apertava, Button ativa ao soltar; corrigir QA/autoteste para apertar+soltar com physical_keycode e chip mais fino, rodar cidade+autoteste depois.
- Comando no PC (5.92): cidade QA 17/17; autoteste cidade ainda falhava com cabecalho=56 (margens PAD dos botoes ghost); afinar botoes ghost e rerodar autoteste fonte.
- Comando no PC (5.92): marco 5.92 - export Windows/Android para build\Fase592 (sem tocar no 5.91), QA existentes cidade25/navegacao29/expedicao12, QA cidade592 final, autoteste no EXE novo, hashes.
- Comando no PC (5.92): capturas EXE antes (5.91 preservado) e depois (5.92) mao 5/8 em 1280x720 real, mesma receita.
- Comando no PC (5.92): gravacao de combate 1280x720 real (Movie Maker, sem override FullHD) para build\Fase592\videos, perfil isolado conferido alto/sem reduzido.
- Comando no PC (5.92): normalizar perfil isolado profile592 para alto/sem movimento reduzido apos QA/gravacao.
- Comando no PC (5.92): fechar ciclo - relatorio em build\Fase592\relatorios, STATUS/CHANGELOG/BUGS/HANDOFF/PROXIMOS atualizados, commit na branch fase592-mao-legivel, parar para revisao.
- Comando no PC (5.93): criar branch local fase593-progressao-validada a partir de 0c18392 e pastas build/Fase593 (Windows/Android/testes/videos/screenshots/saves_isolados/performance/balanceamento/relatorios) + perfil isolado profile593; 5.92 e executaveis preservados.
- Comando no PC (5.93): revalidacao 5.92 - qa_hand592 e qa_city592 no perfil isolado profile593, evidencias em build/Fase593/testes.
- Comando no PC (5.93): instalar tools/qa_agent593.gd+.tscn (agente de QA que joga pelas interfaces reais) e rodar tentativa rapida seed 593001 no perfil isolado.
- Comando no PC (5.93): cenarios do agente QA (core) em perfis isolados, evidencias em build/Fase593/testes.
- Comando no PC (5.93): aplicar correcoes de defeitos comprovados (ampulheta, ecos, colapso por estresse, no uma vez, textos de desfecho, QA exato) e instalar qa_agent593/qa_save593.
- Comando no PC (5.93): teste de integridade de saves qa_save593 no perfil isolado.
- Comando no PC (5.93): teste de integridade de saves qa_save593 no perfil isolado.
- Comando no PC (5.93): teste de integridade de saves qa_save593 no perfil isolado.
- Comando no PC (5.93): cenarios do agente QA (core) em perfis isolados, evidencias em build/Fase593/testes.
- Comando no PC (5.93): corrigir D01 (normalizacao do checkpoint apagava x/col dos nos do mapa; retomada quebrava no MapView).
- Comando no PC (5.93): cenarios do agente QA (core) em perfis isolados, evidencias em build/Fase593/testes.
- Comando no PC (5.93): cenario do agente vitoria_menu_d no perfil isolado.
- Comando no PC (5.93): corrigir tipagem do patch D01 (parse error no GameState).
- Comando no PC (5.93): cenario do agente vitoria_menu_e no perfil isolado.
- Comando no PC (5.93): corrigir tipagem nx_pos do patch D01.
- Comando no PC (5.93): teste de integridade de saves qa_save593 no perfil isolado.
- Comando no PC (5.93): cenarios do agente QA (core) em perfis isolados, evidencias em build/Fase593/testes.
- Comando no PC (5.93): cenario do agente vitoria_menu_g no perfil isolado.
- Comando no PC (5.93): cenarios do agente QA (core) em perfis isolados, evidencias em build/Fase593/testes.
- Comando no PC (5.93): balanceamento preliminar - 32 expedicoes do agente (4 trios x 8 sementes) em paralelo com perfis isolados proprios.
- Comando no PC (5.93): balanceamento preliminar - 32 expedicoes do agente (4 trios x 8 sementes) em paralelo com perfis isolados proprios.
- Comando no PC (5.93): regressao completa na fonte, export Windows/Android para build/Fase593, autoteste no EXE, hashes (5.92 preservada).
- Comando no PC (5.93): repetir qa_hand592 isolado (falha inspecao_e_esc sob contencao).
- Comando no PC (5.93): normalizar perfil isolado (alto, sem movimento reduzido, velocidade 1) e repetir qa_hand592.
- Comando no PC (5.93): repetir qa_hand592 isolado (falha inspecao_e_esc sob contencao).
- Comando no PC (5.93): testar qa_hand592 na base 0c18392 (arquivos restaurados temporariamente e reaplicados).
- Comando no PC (5.93): reaplicar patches 5.93 apos teste na base (diff salvo em UTF-16 nao aplicou).
- Comando no PC (5.93): gravacao 10_derrota_natural (Movie Maker 1280x720, agente pelas interfaces reais, perfil isolado de video).
- Comando no PC (5.93): gravacao 09_vitoria_natural (Movie Maker 1280x720, agente pelas interfaces reais, perfil isolado de video).
- Comando no PC (5.93): gravacao 11_recuo (Movie Maker 1280x720, agente pelas interfaces reais, perfil isolado de video).
- Comando no PC (5.93): gravacao 12a_parada (Movie Maker 1280x720, agente pelas interfaces reais, perfil isolado de video).
- Comando no PC (5.93): gravacao 12b_retomada (Movie Maker 1280x720, agente pelas interfaces reais, perfil isolado de video).
- Comando no PC (5.93): estabilidade - 5 ciclos cidade/formacao/expedicao/combate/recuo/cidade no mesmo perfil isolado.
- Comando no PC (5.93): folhas de contato e recortes dos videos 01-08/13/14 a partir da gravacao integral 09, concat 12, probes.
- Comando no PC (5.93): recortes 01-08/13 da gravacao integral 09, 14 copia integral, 12 concatenacao parada+retomada, probes finais.
- Comando no PC (5.93): instalar 13 relatorios em build/Fase593/relatorios, atualizar documentos de controle, normalizar perfil isolado e commit local da fase.
- Comando no PC (5.93): remover scripts de patch temporarios da raiz do projeto.
- Comando no PC (5.93.1): marco final - bateria completa, mao 5x, autoteste fonte, export Windows/Android para build\Fase5931, autoteste no EXE, hashes e disco.
- Comando no PC (5.93.1): normalizar perfil isolado (alto, sem movimento reduzido, velocidade 1), gravar combate 1280x720 real e screenshots de mao/inspecao para build\Fase5931.
- 5.93.1 CONCLUIDA e parada para revisao: saves/transacoes/textos/inspecao corrigidos, bateria completa verde, EXE/APK em build\Fase5931, Obsidian atualizado. Nao iniciar 5.94 sem ordem.
