# Nocturne Covenant • segunda verificação de 13/12/2026

**Revisão atual f975a34**, após a19b8b5 e f975a34. A seção histórica abaixo descreve ce0017e. Para a próxima implementação use o [prompt atualizado](PROMPT_MELHORIAS.md).

## O que mudou

O jogo agora tem retomada de expedição, arquivo de backup, confirmação de retirada, proteção contra encerramento duplicado, inspeção de cartas, origem dos bônus no trio e alerta de rota com Elite. O script de captura deixou de encerrar todas as instâncias do Godot. Os dois eventos de Cinzas usam award_ash. A nova suíte confirmou a compra com mão cheia, a precedência do Eco letal, o bloqueio de Espaço no Guia, a reposição de Ecos no caso testado e um único avanço de ciclo em três chamadas de encerramento.

**Resultado de QA** em cópia separada do projeto, com nome de aplicativo exclusivo e Godot 4.7.2. A execução com `--headless --path . --self-test <saida.json>` retornou 25/25. A suíte provoca um erro de JSON ao testar o backup e emitiu aviso de duas instâncias ObjectDB ao sair. A inicialização com `--headless --path . --quit-after 300` terminou limpa. As sondas abaixo rodaram depois, em uma cena temporária, com processos separados para gravar e carregar. Uma sonda de combate encerrada com efeitos ativos também emitiu aviso de ObjectDB. Não foi medido vazamento em partida normal.

## Falhas que a suíte ainda não detecta

| Prioridade | Reprodução em f975a34 | Diagnóstico |
|---|---|---|
| P0 | Salvar dentro de uma sala, reiniciar, acionar Salvar & Fechar nas Opções antes de Continuar, reiniciar. No ciclo 7, has_resume passou de verdadeiro para falso. | MainMenu.gd 436–439 chama save_game. GameState.gd 904 grava run vazio enquanto o checkpoint está em run_resume e run_active ainda é falso. |
| P0 | Com principal inválido e backup válido, a primeira abertura recuperou a expedição. Saí sem gravar. A segunda abertura mostrou has_save=false e has_resume=false. | GameState.gd 992–1005 isola o principal e carrega a cópia só em memória. Na ausência do principal a função retorna antes de consultar o backup. O backup continuava disponível no disco. |
| P0 | Após registrar um evento, fechar e retomar. A engine acusa erro no construtor String em GameState.gd 876. resume_run ainda devolve sucesso, com restauração parcial. | EventView.gd 158–164 usa índices numéricos. O carregador tenta convertê-los em String. Contagem de salas, mortes e decisão de ato são restauradas depois da linha que falha. |
| P0 | Simulei uma Elite, perda de 20 PV e abertura da recompensa antes de escolher carta. O checkpoint inicial tinha 117 PV, 65 Estilhaços e 45 Cinzas. Ao reiniciar, a sala estava pendente com 97 PV, 113 Estilhaços, 67 Cinzas e lista de presentes da incursão vazia. | BattleView.gd 4449 em diante, GameState.gd 418 e 778. add_gift grava o estado intermediário antes de atualizar o histórico e concluir a sala. O jogador pode ter de repetir a luta com dano e créditos da tentativa anterior. Evento loot também retornou com saldo 110 em vez de 65 e sala pendente. |
| P1 | Golpe de Ferro contra Cavaleiro Sem Nome com Tenacidade 1 e contador 1. A inspeção indicou 8 de dano e reação 1. A execução retirou 22 PV e deixou contador 2. | BattleView.gd 3517 em diante calcula a prévia separadamente. A Quebra soma 10, eleva o golpe para 12 e atrasa a reação. O cálculo precisa considerar a ordem dos efeitos. |

## O que ainda precisa de verificação

- A leitura de GameState.gd mostra validação superficial do save. Um objeto vazio passa na verificação de versão e ciclo por valores padrão. Testar dados incompletos e IDs inválidos antes de substituir um backup. Em finish_run, modify_relation ainda grava durante o encerramento. Verificar interrupção entre essas gravações.
- Em [hand8](../tools/shots/hand8.png), as cartas em repouso escondem parte dos títulos e descrições vizinhos. Em [trio_open4](../tools/shots/trio_open4.png), o bônus de abertura aparece abaixo do turno, em texto pequeno. São capturas já existentes. Conferir foco e toque longo com oito cartas e duas criaturas.
- Os arquivos EXE e APK locais ainda têm data de 12/12. A verificação foi no código-fonte, sem instalação no Android, partida manual completa ou validação dos pacotes.

---

# Histórico da primeira avaliação • ce0017e

Base examinada em `C:/Users/King/Downloads/p1`, branch main, commit `ce0017e`, Godot 4.7.2. O [prompt de implementação](PROMPT_MELHORIAS.md) pode ser entregue separadamente.

## Veredito

O melhor argumento do jogo é poder reconhecer, na batalha, as consequências de quem você aproximou ou colocou em conflito na cidade. Hoje esse argumento compete com duas dificuldades. Algumas regras deixam de valer entre telas e o jogador precisa decidir sem enxergar o efeito inteiro da carta. Eu corrigiria isso antes de produzir outro ato, outro elenco ou outra rodada de recortes.

Um exemplo de experiência desejada é o jogador reconciliar dois aliados na Praça, ver o novo vínculo na montagem do trio, começar a batalha sabendo de onde vieram os 8 de Escudo e, ao voltar, encontrar uma fala sobre o que ocorreu. Os três primeiros passos têm suporte mecânico. Falta dar continuidade visível à história.

## O que existe

| Parte | O que verifiquei | Consequência para o design |
|---|---|---|
| Kurogane | 4 Ressonadores, 4 distritos, 3 potenciais por herói, 11 presentes, conversas, encontros e 4 eventos de dupla | Há 6 duplas possíveis. Kaelen–Vex e Rinne–Sera não têm cena própria na rotação atual. |
| Expedição | 3 de 4 heróis, 4 trios, 15 cartas iniciais antes da sinergia. Dois atos de 8 andares, com opção de encerrar vitorioso depois do primeiro | Registrar separadamente retorno após o Arauto e vitória sobre o Soberano ajuda a medir a dificuldade real. |
| Combate | PV e escudo coletivos, estresse individual, PA, EP, postura, Epifania, Tenacidade, reação por carta, Colapso e reconstrução | Há escolhas de ordem interessantes. A reação inimiga torna uma carta grátis potencialmente perigosa. Esse custo precisa aparecer antes do clique. |
| Conteúdo | 33 definições de carta, incluindo sinergias e trauma, 24 IDs nos grupos comuns de recompensa, 17 relíquias e 13 eventos, 4 exclusivos do Ato 2 | Cada herói oferece 6 IDs de recompensa, dos quais 3 já estão no seu baralho inicial. Para um trio, 9 dos 18 IDs são novidades frente à base. É uma contagem de IDs, não uma taxa observada de repetição. |
| Produção | 4 cenas principais, 5 autoloads, interface criada sobretudo por GDScript, renderização GL Compatibility, referência 1280×720, áudio procedural | Há infraestrutura de teste e direção visual consistente. A maior concentração de regras e apresentação está em BattleView.gd, com 4.277 linhas. TownScene.gd tem 1.553. |

## Falhas reproduzidas na engine

Os caminhos abaixo são relativos a `scripts/`. As linhas se referem ao commit analisado. Os testes de borda usaram estados preparados em memória. A retirada foi testada com eventos de mouse enviados ao viewport.

| Prioridade | Reprodução e resultado | Correção e prova de aceite |
|---|---|---|
| P0 • progresso | Introduzi JSON incompleto no perfil descartável e reiniciei. O parser registrou erro na linha 705. Em seguida apareceu um save novo com os valores iniciais. Em perfil vazio, reset_campaign já marca has_save como verdadeiro. | Em core/GameState.gd 93–100, 217–264 e 669–733, distinguir ausente, inválido e válido. Preservar arquivo inválido, oferecer recuperação, validar tipos e versão, gravar primeiro em temporário e conservar cópia válida. Só habilitar Continuar após campanha criada. |
| P0 • fim duplicado | No mapa, cliquei em Recuar e novamente na mesma posição com o resumo aberto. O ciclo foi 1 → 2 → 3. O fundo e o contêiner deixam o clique passar. | ui/RunScene.gd 177–187 e 535–580, core/GameState.gd 517. Bloquear entradas abaixo, confirmar retirada com consequências e tornar finish_run idempotente. Repetir cliques e sinais deve produzir um único ciclo, crédito e ajuste de relações. |
| P1 • Colapso | Provoquei Colapso de Kaelen, encerrei a luta com vitória e instanciei a seguinte. Ele continuava em Colapso, exigia 2 Ecos e havia 0 na mão mais pilha. | ui/BattleView.gd 260–265, 784, 1897, 2305–2338, 2506. Definir progresso individual persistente durante a incursão. Repor somente os Ecos devidos, inclusive após evento e Coroa. Testar dois aliados, um Eco já gasto e cura na fogueira. |
| P1 • comandos | Com o Guia visível, Espaço mudou o turno de 1 para 2. | ui/BattleView.gd 3327 e ui/RunScene.gd. Unificar bloqueio para teclado, mouse e toque. Esc fecha a camada superior. Testar também pilhas, baralho, resumo e os 0,55 s antes da escolha de Epifania. |
| P1 • resolução | Com 4 PV, um Eco na mão e último inimigo a 1 PV com Corrosão 1, o fim do turno deixou 0 PV, victory_delay=0,85 e defeat_pending=false. | ui/BattleView.gd 2388–2434. A vitória local é disparada antes da verificação dos PV. RunScene ainda pode reconhecer derrota depois. Definir precedência única antes de cura e recompensa. Sugestão de regra é derrota ao dano letal do Eco. |
| P1 • compra | Com 8 cartas e 5 na pilha, joguei sera_abyss_pact. A mão terminou em 7 e a pilha permaneceu em 5. A própria carta ocupava o espaço durante a compra. | ui/BattleView.gd 1923 e 2219–2228. Liberar a vaga antes da compra, manter a carta em resolução fora do reembaralhamento. Com limite 8, testar mãos de 6, 7 e 8, compra de 2 e 3 e pilha vazia. |
| P1 • resumo | Evento ash_hp levou Cinzas de 45 a 85, com run_ash_earned ainda em 0. | ui/EventView.gd 362 e 419 devem usar core/GameState.gd 483, award_ash. Revisar presentes da loja em ui/ShopView.gd 271. Conferir saldo, resumo e recarga. |

## Riscos e divergências encontrados no código

**Continuidade.** O save v2 preserva a cidade, o trio e configurações. Não serializa a incursão ativa, mapa, nó, cartas, relíquias, PV ou estresse. Continuar abre a cidade em MainMenu.gd 228–230. Alguns ganhos são gravados durante a incursão. Isso permite separar o prêmio do custo de terminar o ciclo. É especialmente importante no celular. Recomendo retomada em limites de sala, com estado pré-sala e sorteios estáveis, compromisso único de prêmios e tratamento explícito da escolha entre atos. Preservar os saves v2 e testar encerramento do processo em cada transição.

**Confiabilidade das regras.** Estes pontos foram lidos no código e merecem testes dedicados antes de mudar valores.

| Contrato | Implementação observada | Ação sugerida |
|---|---|---|
| Taverna anuncia +3 por nível | TownDB.gd 267 diverge de TownScene.gd 881 e BattleView.gd 2094, que usam 2 + nível | Preservar +3/+4/+5 e gerar a descrição a partir da fórmula. |
| Postura de Kaelen promete +4 no primeiro ataque | BattleView.gd 1901, 2117 e 2439 usam bônus coletivo até o fim do turno | Separar primeiro ataque e bônus por turno. Especificar dono e quando consome. |
| Primeiro potencial de Rinne promete +3 Escudo | BattleView.gd 2117 também dá +2 de dano genérico com potencial ≥1 | Conferir dano e escudo com e sem potencial para cada herói. |
| Estilhaço de Espelho promete compra em cada turno | BattleView.gd 1912 não soma turn_bonus_draw(), ao contrário da linha 2442 | Cobrir turno 1, Ampulheta, Encontro e teto de mão. |
| Estresse mostrado ao jogador | BattleView.gd 2323–2326 mostra delta pedido. GameState.gd 632 aplica mitigação e limite | Exibir diferença real antes/depois, inclusive ao chegar a 100. |
| Sussurro da Maré pertence a Sera | EventView.gd 309 o concede mesmo sem Sera. GameState.add_stress ignora dono ausente | Testar o trio padrão sem Sera. Definir dono válido ou alternativa de evento sem perder o custo. |
| Identidade do chefe | MapView.gd fixa Arauto na legenda. BattleView.gd 750 usa o mesmo ciclo de quatro intenções para os dois chefes | Corrigir legenda por ato. Depois dar ao Soberano um padrão próprio, antecipável. |

## Experiência visual e controle

Examinei as capturas locais existentes [combate](../tools/shots/final_base.png), [foco](../tools/shots/final_hover.png), [cidade](../tools/shots/cidade2.png), [mapa](../tools/shots/mapa2.png) e [recompensa](../tools/shots/qa_reward7.png). São arquivos ignorados pelo Git e podem faltar em outro checkout.

- **Preservar** a cidade com marcos iluminados, as silhuetas soltas, poses de foco, linha até o alvo, paleta escura, ouro limitado, artes de cartas e linguagem dos modais. O painel de recompensa já mostra descrições inteiras e é uma boa referência para inspeção.
- **Prioridade visual máxima** é a leitura da mão. Mesmo em foco, Corte Sombrio termina em “Causa 12 de dano...” e esconde os 12 de estresse. O corte é explícito em BattleView.gd 3232–3239. No foco, toque longo ou navegação por teclado, apresentar texto completo, custo efetivo, alvo, dano após modificadores, escudo, estresse real e se a próxima carta provoca reação. Não antecipar sorteios ocultos. Soltar após inspecionar deve continuar sem jogar.
- **Hierarquia**. A faixa superior repete PV do grupo, tem baixo contraste aparente e concorre com o palco. Reservar destaque para PA, intenção inimiga, reação iminente e botão de turno. Diferenciar Tenacidade de PV por forma e legenda. Preferir “Voltar à cidade”, “Suprema” e “Encontro” de modo uniforme. README indica 1–7, mas há 1–8 e Q/W/E.
- **Mapa**. Em mapa2, Evento Sombrio e Combate quase se fundem no andar 6. Aumentar contraste de rotas futuras e destacar caminhos acessíveis ao apontar. Em cidade2, sinalizar a primeira conversa disponível e explicar o que significa o ponto de exclamação.
- **Medição**. UI_REPORT.md informa separação de luminosidade inimiga de 24,4 / 21,6 / 21,5 para meta 22. As composições variam. Comparar a mesma criatura, fundo e semente antes de ajustar contornos. As notas de contraste não garantem que o texto esteja completo.
- **Android**. Há toque emulado e área segura aplicada em TownScene e RunScene. Verificar também menu, recortes, botão Voltar, pausa e retomada. Ensaiar 16:9 e 20:9, 5 e 8 cartas e dois inimigos. Medir tempo de quadro em dispositivo antes de otimizar partículas ou shaders. Oferecer redução de tremor e flashes.

## Direção de design e economia

1. **Primeiros minutos.** Orientar por contexto, com opção de pular. Uma conversa, uma escolha de trio com previsão dos bônus, uma defesa contra intenção visível e uma demonstração de reação antecipada. Explicar EP quando a primeira Suprema ficar disponível. Evitar uma página obrigatória de regras.
2. **Vínculos.** Harmonia exige soma ≥20 e dá 8 de escudo. Tensão depende de uma dupla ≤−25 ou total ≤−20. A penalidade ao alternar donos usa ≤−20. Carta especial exige melhor vínculo ≥35. Mostrar no trio quem ativou cada efeito e por que. Exibir a consequência na primeira ocorrência. Testar limites e coexistência antes de uniformizar limiares.
3. **História que acompanha a partida.** Guardar um fato curto por incursão, por exemplo quem reconstruiu a mente ou qual dupla venceu o Arauto. Usar esse fato em uma fala de retorno. Completar as duas duplas ausentes antes de acrescentar elenco. Esperança hoje é atualizada e exibida, sem efeito de jogo evidente nas leituras. Um primeiro uso de baixo risco seria variar a cidade e seus diálogos por faixa.
4. **Progressão.** Uma retirada imediata passa pelo mesmo finish_run(false) da derrota, dá +3 de afeição e +2 de inimizade ao trio, renova ações da cidade e pode gerar presente do Jardim. Mesmo após impedir o clique duplicado, medir o incentivo a expedições vazias. Considerar atrelar benefícios a uma sala concluída, deixando o custo claro antes de retirar.
5. **Variedade.** Os combates comuns sorteiam três formações por ato e repetem o padrão por categoria. Manter a leitura das intenções e diferenciar o segundo ato com uma escolha própria. Exemplo de protótipo para o Soberano é marcar um herói e permitir quebrar Tenacidade para cancelar uma pressão mental anunciada. Testar com os quatro trios antes de aumentar PV.
6. **Rotas.** Gerei 1.000 mapas com seed(12345) no gerador real. Em 265 mapas, ao menos um nó do andar 6 só levava à Elite central do andar 7. Foram 344 de 4.000 nós. Isso não mede a frequência entre jogadores. Se o risco for intencional, sinalizar na escolha anterior. Se o descanso for garantido por rota, validar cada saída.
7. **Balanceamento.** Medir por trio e nível da cidade, com sementes repetíveis. Registrar turnos, PV, estresse, reações, Ecos, cartas escolhidas/puladas, gastos, retiradas, mortes e ato alcançado. Usar dados locais de QA. O autoteste não mede taxa de vitória. Sem essas amostras seria prematuro afirmar que o jogo está fácil ou difícil.

## Engenharia, distribuição e limites

- Separar gradualmente cálculo de carta, aplicação e apresentação. A mesma função de cálculo deve alimentar prévia e execução. Manter GameState como responsável por transições únicas. Extrair um módulo por vez, com testes. Evitar reescrever o palco.
- A loja pondera relíquias, mas o evento e a Elite escolhem uniformemente. A Coroa pode vir antes do Arauto e o código prevê o Anel como alternativa. Documentar a política antes de alterar probabilidades.
- Windows e APK locais têm data de 12/12. O commit é de 13/12. Isso impede presumir equivalência. Jogar.bat depende de um caminho absoluto do usuário. O preset exporta all_resources e não exclui explicitamente tools/shots. Inspecionar pacote e recursos de trabalho antes de publicar. Marcar builds com commit e testar instalação limpa.
- Não rodar tools/ui_shot.ps1 em sessão compartilhada como está. Ele encerra todos os processos Godot que encontrar. Limitar ao PID criado pelo próprio script, criar diretório de saída e isolar perfil. O autoteste também reseta e grava campanha.
- Verificação em cópia temporária com nome de aplicativo separado, scripts e cenas copiados e assets locais referenciados. Antes das sondas, executei `Godot_v4.7.2-stable_win64_console.exe --headless --path . --self-test <saida.json>` com `all_passed=true` em 17 etapas e `--headless --path . --quit-after 300` sem erros. Depois usei uma cena de teste temporária para os casos acima. Duas sondas encerradas durante a cena emitiram avisos de ObjectDB na saída. Isso não comprova vazamento durante uma sessão normal. O erro de JSON foi provocado no perfil descartável.
- Sem partida manual completa, teste em aparelho, medição de FPS, audição da mixagem ou validação dos binários exportados. As capturas são evidência de quadros estáticos. A análise não certifica todas as combinações de cartas nem todos os finais.
