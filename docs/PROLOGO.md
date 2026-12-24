# A última chama

O caminho começa em **Novo Jogo**. Use um perfil de teste se já existe uma campanha. Confirmar o reinício no perfil habitual substitui o save, como nas versões anteriores. Campanhas antigas não precisam passar pela abertura.

## Como jogar

- Na [tela de título](../scripts/ui/MainMenu.gd), o nome do trecho salvo aparece sob **Continuar**. Sem campanha, o primeiro botão abre a cozinha. A confirmação de reinício começa em **Cancelar**. Use Tab, as setas e Enter ou o mouse. Esc fecha o guia ou a confirmação e salva as opções ao sair delas.
- Em **Opções**, o movimento reduzido imobiliza a água, as luzes e as partículas da [costa](../scripts/ui/TitleShore.gd) e dispensa a passagem do farol à janela da cozinha. É possível ajustar essas preferências antes de iniciar uma campanha.

- Clique em **Avançar**, use Espaço ou deixe a leitura automática ligada. As interações aguardam o jogador.
- Na cozinha, observe a cadeira durante o clarão e toque na xícara. Na praia, erga a lanterna e leia o bilhete.
- Na subida, repare na agulha do pescador. Use **1** e **2**, o mouse ou as setas e Enter para escolher entre as ruas. Um erro oferece uma pista e permite repetir.
- **Esc** permite pular diálogos. Antes da luta, leva à Sentinela. Depois da vitória, registra Lúcia e leva à taverna. Na taverna ou na Torre, o salto para na primeira ordem.
- No combate, clique nas cartas ou use os números. A Sentinela Oca tem 56 PV. Depois da recompensa, anote o nome de Lúcia e volte a Véspera.

### Se a Sentinela interromper a partida

O [retorno à escada](../scripts/ui/SentinelReturn.gd) oferece **Tentar de novo** e **Retornar à Cidade-Farol**. A primeira opção inicia outra expedição direto na luta. A segunda deixa o Vigia conversar, rever o trio e entrar na Espiral pelas Muralhas. Nos dois casos, a próxima vitória sobre a Sentinela continua pela padaria de Lúcia. A cozinha, a lanterna e a rua já foram resolvidas.

Recuar sem concluir uma sala mantém o ciclo e as ações da cidade. A derrota tem as consequências normais de fim de incursão e avança o ciclo uma vez. A nova tentativa prepara um novo baralho com a formação atual. Se aparecer **Tentar gravar**, conclua a gravação antes de escolher um destino. Para navegar com o teclado, use Tab ou as setas e confirme com Enter. O primeiro toque de Espaço que vinha do combate não escolhe por você.

A marca `sentinel_retry` identifica somente uma campanha em que o prólogo foi interrompido na luta. Saves antigos sem essa marca continuam na cidade. Como a ausência da marca também era normal nas campanhas anteriores ao prólogo, o jogo não tenta adivinhar se uma campanha antiga perdeu a história.

## A primeira ordem

1. Na taverna, bata duas vezes na mesa. A pausa e a resposta também têm indicações visuais. Na Torre, aproxime a lanterna para ouvir a Fiadora.
2. Na vista de Véspera, clique no distrito ou use **1** e **2** ou as setas **←** e **→**. Leia a prévia da ordem. Troque o destino livremente ou use **Esc** para cancelar a prévia. Confirme pelo botão ou com **Enter**. A leitura automática nunca escolhe por você.
3. Se enviar a Guarda, ouça Kenji e complete o pregão. Se consultar o Arquivo, ajude Inês a recompor a lista de rações. A prova obtida muda a chegada ao banco do cais e deixa uma lembrança no respectivo distrito.
4. No início do Capítulo I, conheça o Almirante, empreste o lápis a Nina e vire o cartaz. Ao recolher a lanterna, ouça as batidas na alça.

## A janela de Bram

1. Na Forja, examine a alça. Clique no rebite ou no botão para ouvir o metal. Solte a segunda chapa e mostre a gravação a Sera. No Jardim do Véu, erga a lanterna para voltar à mesma expedição.
2. Escolha a próxima sala. Lojas, eventos e fogueiras preservam a pista. Na primeira luta seguinte, cada carta efetivada acende um vidro até o limite de quatro. Os vidros permanecem acesos entre turnos. Ganhar mais cedo completa a janela. Cartas inválidas, compras, inspeções e Supremas não acendem vidros. Não há custo ou prêmio adicional.
3. Depois da vitória e da recompensa, o Vigia pode **1 · Tocar o vidro** ou **2 · Usar a pista**. A Guarda permite repetir o pregão. O Arquivo permite ler o endereço. A resposta é gravada quando o jogador escolhe. A leitura automática aguarda a decisão.
4. A rua do cais leva à Cisterna dos Ecos. Escolha **Reunir o conselho**. Depois da expedição, a Forja de Memórias guarda a resposta à janela.

**Pular cena** abre uma confirmação. A partir de Nina, os saltos seguem para a Forja, o Jardim e a expedição, nessa ordem. Pular a visão sem responder deixa uma nota neutra. Os encontros de amizade ou romance e o especial do Vigia continuam no [documento de design](GDD.md).

## Quem fica

1. Vire as duas pedras de dominó que Maren guardou. No conselho, veja o que se apaga no mapa e ouça a proposta de Sera. A fala de Rinne reflete a resposta à janela.
2. Selecione **1 · Escoltar até a taverna** ou **2 · Vigiar das janelas** com o mouse, os números ou as setas. A prévia apresenta o risco e permite trocar de opção. **Esc** desfaz a prévia. Confirme no botão da ordem ou com **Enter**. A leitura automática sempre para aqui.
3. Na escolta, veja o que Nina faz quando Maren conta os lugares. Na vigília, acompanhe Nina e Lívia à janela. As duas escolhas preservam a formação e os recursos da sala.
4. Depois que o trio sai, abra o mapa e clique no desenho de Nina ou em **Escrever Almirante**. Entregue o papel a Sera. Se você já terminou o quarto andar, prossiga para a Cisterna. Antes disso, volte ao mapa.
5. O **Caderno do Vigia** abre na anotação mais recente. Feche com **Voltar ao mapa** ou **Esc**. Em Véspera, visite o Conselho e, conforme a ordem, a Taverna das Cinzas ou a Praça dos Laços.

O salto de diálogo para na decisão ou no desenho de Nina. A tinta, a dobra e a entrega seguem no modo de leitura manual. Com movimento reduzido, as ações aparecem diretamente em seu estado final.

## A Cisterna dos Ecos

1. Termine o quarto andar e **Quem fica**, em qualquer ordem. A cena começa no caminho de volta ao mapa. Quem completou as duas etapas na versão anterior entra pelo botão **Continuar**. O reflexo no sal depende da ordem de proteção do cais.
2. Toque no brilho ao lado da mão de Vex ou escolha **Limpar o vidro**. Observe a colher de Nina se quiser. Para avançar, siga a mão que segura a xícara.
3. Espere as duas batidas. Responda uma de cada vez, clicando no vidro ou usando **Espaço**. Não há tempo limite ou penalidade de ritmo. Os dois losangos registram as batidas mesmo com o som desligado.
4. Pergunte o nome, selecione a xícara e guarde a folha com a promessa. A água invade a galeria. É possível ouvir de novo o assobio antes de sair.
5. No mapa, abra o caderno para rever a descoberta, o conselho, a lanterna e a primeira ordem. Em Véspera, volte à **Cisterna do Leste** para ler a lembrança.

Use **Espaço** ou **1** para a ação principal e **2** para a ação opcional, quando houver. **Enter** ativa o botão em foco. **Esc** abre ou cancela a confirmação de salto nos trechos que admitem avanço. O modo automático espera os gestos do jogador. Movimento reduzido conserva os pontos de interação, legendas e marcadores sem a aproximação em movimento.

Vex, Kaelen e Rinne só aparecem quando estão no trio. Na ausência de Vex ou Kaelen, a orientação passa ao Vigia. Sem Rinne, a investigação guarda o som para o retorno à cidade. A pista sobre o paradeiro do pescador permanece em aberto.

## A testemunha

1. Conclua o quinto andar e a Cisterna. Chegar por combate, elite, loja, evento ou fogueira funciona. Se a investigação começou mais tarde, a visita segue a saída da Cisterna. O Vigia reúne os quatro na Taverna das Cinzas. A formação da expedição continua a mesma.
2. Escolha **1** para abrir o caderno de Maren ou **2** para examinar o registro. Os livros também respondem ao clique. A ordem fica gravada. Se Sera esteve na expedição, ela explica como Inês obteve o registro.
3. Examine a data, compare as assinaturas e folheie o livro. Use **Abrir o caderno** para conferir o que Bento pediu no outro lado do vidro. O Vigia pode ler a promessa antes de ouvir a conclusão de Sera.
4. Observe o que Vex faz ao ouvir o nome de Lívia. Pergunte pela manga de Sera. Desdobre o papel e examine a palavra em azul. Quando a maçaneta girar, use **Abrir a porta**. A visita seguinte começa aqui.
5. Ao voltar ao mapa depois de Lívia, use **Caderno do Vigia**. A segunda página reúne a descoberta de Sera e os dois livros. Depois da expedição, há uma lembrança na Taverna das Cinzas.

**Espaço** ou **1** ativa o avanço quando o botão está visível. **Enter** ativa o controle selecionado. O modo automático espera a escolha de livro e as ações de investigação. **Esc** pede confirmação para saltar os trechos que permitem isso. O modo de movimento reduzido mostra as páginas e a escrita completas.

## O sapato esquerdo

1. Receba Lívia na Taverna das Cinzas. Quem fez a escolta ouve Kaelen falar da cadeira. Na vigília, Rinne reconhece a luz da janela.
2. Escute o que Caio achou do sapato. Clique no laço ou use **Olhar o laço**. Espere a mão de Lívia terminar o gesto.
3. Escolha **1 · Dizer o nome** ou **2 · Mostrar o mapa**. Lívia escuta o nome da filha nos dois caminhos. Se o Vigia mostrar a estrela, ela se lembrará disso na praia.
4. Espere com Lívia. Quando ouvir o sino, compare o chá de Sera com a água no sapato. Use **Examinar a água** ou clique no reflexo.
5. Ao sair, o mapa mostra o caminho à Fenda e o caderno abre na página do sapato. Há seis páginas, da pista mais recente à primeira ordem.

## O Arauto da Maré Zero

Entre no oitavo andar do Ato 1. A [entrada do chefe](../scripts/ui/HeraldArrival.gd) acontece antes da distribuição das cartas. A frase da cozinha só reaparece se o jogador já viu o sapato. Use **Ir para a luta**, **Espaço**, **Enter** ou **Esc** depois da abertura do comando. A [nave inundada](../scripts/d1/HeraldArena.gd) reage aos golpes do grupo. A rachadura progride conforme a vida perdida. A luz da vitória parte do sino.

Nas Supremas ofensivas de Kaelen e Vex no palco da campanha, o cálculo acontece ao confirmar o comando. A exibição de vida, dano, quebra e morte espera o contato da arma, inclusive com movimento reduzido. O ponto vem da [animação da Suprema](../scripts/d1/HeroSupremaCutin.gd). O [combate](../scripts/ui/BattleView.gd) protege a fila até o contato.

## Uma coisa que aconteceu depois

1. Após a vitória, clique nas pegadas ou use **Seguir as pegadas**. O que Vex encontra na praia vem da conversa do cais.
2. Abra o mapa e procure a estrela. Empreste o lápis a Lívia. Espere o desenho e ponha o mapa na água.
3. **1 · O nome do caranguejo** permite comparar o som com uma lembrança do cais. **2 · O chapéu novo** vai direto à pergunta sobre o desenho. Os dois caminhos deixam o jogador escutar a resposta nova.
4. Observe Lívia antes de escolher **Decidir o próximo ato**. Voltar a Véspera encerra a expedição com vitória e deixa uma lembrança no quarto do Vigia. Descer abre o Ato 2 com a mesma expedição e uma sétima página no caderno.

Nas duas cenas, clique no ponto assinalado ou no botão correspondente. **Espaço** e **1** avançam onde há ação única. **1** e **2** escolhem entre as respostas. **Enter** confirma o botão em foco. **Esc** abre ou cancela a confirmação de salto nos trechos que admitem avanço. A leitura automática pausa nos gestos e nas perguntas. O movimento reduzido encurta as transições e mantém as pistas.

## Integração

A [cena](../scenes/Prologue.tscn) utiliza o [roteiro e os controles](../scripts/ui/Prologue.gd) e o [palco](../scripts/ui/PrologueStage.gd). As ilustrações em [assets/prologue](../assets/prologue) incluem a cozinha, o encosto da cadeira e o pescador criados para a abertura. A praia, a escadaria, a padaria, a lanterna e os quatro retratos vêm do acervo do projeto.

O campo opcional `prologue_stage` marca o início de cada trecho. A cozinha, a praia e a rua usam o save da campanha. O nó central de combate do primeiro andar usa o mesmo baralho, sala, recompensa e checkpoint da expedição. Essa primeira formação é Kaelen, Rinne e Vex, com Sera orientando o Vigia.

| Etapa salva | O que **Continuar** abre |
| --- | --- |
| `sentinel` | A batalha da primeira sala com a semente original |
| `sentinel_retry` | Véspera, com uma nova tentativa na escada ao iniciar a expedição |
| `lucia` | A conversa após a recompensa |
| `tavern`, `tower`, `order` | A taverna, a posse ou a escolha ainda aberta |
| `report` | O resultado da ordem já confirmada |
| `nina` | O início do encontro no banco do cais |
| `forge`, `garden` | A Forja de Bram ou o Jardim do Véu |
| `passage` | A visão da janela. Com resposta já gravada, retoma na fala escolhida. |
| `recorded` | O conselho ou a Cisterna, quando pendentes. Nos demais casos, a expedição. |

A ordem e a entrada em `report` são gravadas juntas. O campo opcional `watch_order` vale `guard` ou `archive`. Sobrevive ao retorno à cidade e é limpo ao recomeçar a campanha. Jogos antigos com `recorded` sem ordem mantêm a anotação original de Lúcia. A retomada abre o começo do trecho salvo. Não grava cada fala.

Antes da segunda sala, uma campanha anterior com ordem confirmada pode usar **Visitar a Forja** no mapa. Não há visita retroativa obrigatória. Ao sair do Jardim, `lantern_stage` passa a `lit`. Se a luta for interrompida, os vidros recomeçam com a sala. Se houver derrota ou recuo, a pista fica disponível na primeira luta da próxima expedição. Ao fechar a visão, o estado passa a `seen` e a sequência não se repete. A resposta em `lantern_reply` vale `touch`, `guard` ou `archive`. Os campos opcionais são limpos em uma campanha nova.

O [palco da Forja](../scripts/ui/ForgeStage.gd) compõe as pinturas, a mão de Bram, o martelo e a chapa de cobre com os [recursos da Forja](../assets/forja). O [indicador no combate](../scripts/ui/LanternCue.gd) reutiliza a [mesma janela](../scripts/ui/LanternWindow.gd). A última batida de uma carta dispara o efeito visual. O painel de recompensas preserva seu tempo normal. Se a primeira luta seguinte for o chefe, a investigação continua até a praia antes da escolha do Ato 2. A questão de recuperação de gravação após o chefe continua separada.

O evento aleatório da cisterna pode cair antes da luta. Até a revelação, o texto apresenta **A galeria das vozes**. Depois dela, apresenta **O canal da Cisterna**. As falas acompanham a ordem do conselho e, após a cena IV, a xícara. O sorteio, a arte, as três opções e os valores continuam os mesmos.

O [controle da visita](../scripts/ui/FirstOrder.gd) usa o [roteiro](../scripts/ui/FirstVisitText.gd) e o [palco de Véspera](../scripts/ui/VesperaStage.gd). O [caderno](../scripts/ui/WatchJournal.gd) reaproveita o [desenho de Nina](../scripts/ui/WatchPaper.gd). As pinturas de Maren, Nina e da carta náutica foram criadas para esta cena. O retrato usado para Inês vem do lote L54 de personagens do projeto. As batidas são dois efeitos de madeira, gravados em arquivos separados para responder ao toque e à pausa. As demais ambiências vêm do próprio jogo.

### Continuidade do conselho

Ao terminar a visão, o jogo grava a janela vista e a entrada no [conselho](../scenes/Council.tscn) no mesmo checkpoint. Campanhas com a janela já vista podem usar **Reunir conselho** no mapa após uma sala concluída do Ato 1. A gravação conserva o bloco da expedição. Se o chefe já foi vencido e a escolha do Ato 2 foi gravada, o jogo reabre essa escolha após a Cisterna e a visita à taverna.

| Campo `council_stage` | Ao continuar |
| --- | --- |
| `brief` | A conversa com Maren e a reunião |
| `order` | A escolha das famílias, sem seleção anterior |
| `answer` | A resposta do cais à ordem confirmada |
| `note` | O pedido de Sera antes de escrever |
| `sealed` | A entrega do bilhete já escrito |
| `done` | A expedição ou a cidade, com a memória do conselho |

O campo `watch_plan` vale `escort` ou `windows` a partir de `answer`. Ele é independente de `watch_order` e de `lantern_reply`. Uma ordem inválida em cena pendente devolve a decisão ao jogador. Os campos são opcionais e uma nova campanha limpa ambos. A retomada de uma falha de gravação regrava o estado escolhido. Os dados de combate continuam sob responsabilidade de `GameState`.

O [roteiro](../scripts/ui/CouncilText.gd), os [controles](../scripts/ui/Council.gd), o [palco](../scripts/ui/CouncilStage.gd) e a [caligrafia](../scripts/ui/VigiaInk.gd) reutilizam o mapa de Nina. A [arte do conselho](../assets/council) reúne seis novas ilustrações, dois cenários dos lotes L87 e L109 e quatro efeitos de som. O texto do evento opcional da Cisterna recorda a ordem, preservando as três escolhas e seus valores.

### Continuidade da Cisterna

A [cena](../scenes/Cistern.tscn) usa [falas](../scripts/ui/CisternText.gd), [entradas](../scripts/ui/Cistern.gd), [palco](../scripts/ui/CisternStage.gd), [articulação das mãos](../scripts/ui/CisternHands.gd), [caligrafia](../scripts/ui/CisternNote.gd) e [efeitos de vidro e água](../assets/cistern/glass.gdshader). As 12 pinturas e os dois sons de água e encanamento ficam em [assets/cistern](../assets/cistern). As batidas retomam os sons da taverna. A caneta usa o som da escrita do conselho.

| Campo `cistern_stage` | Ao continuar |
| --- | --- |
| `glass` | O reflexo da ordem e a marca de sal |
| `supper` | A ceia com os quatro lugares |
| `signal` | A primeira batida debaixo da mesa |
| `voice` | A pergunta ao pescador |
| `name` | O pedido e a escrita da promessa |
| `flood` | O retorno da água e o assobio |
| `done` | O fluxo da expedição ou da cidade. A cozinha não se repete. |

A cena é gravada em seis pontos. Fechar no meio de um gesto reinicia aquele trecho. A entrada acompanha o registro da sala concluída ou do conselho tardio. Em um mapa salvo na versão anterior, a cena fica disponível com o conselho válido e uma sala já concluída a partir do quarto andar do Ato 1. O jogo verifica andar, sala, vida e ato antes de retomar. O botão de nova tentativa repete a gravação pendente. Não há nova concessão de cartas, relíquias ou recursos. Uma nova campanha limpa o registro.

### Continuidade de A testemunha

A [cena](../scenes/Witness.tscn) combina [controles](../scripts/ui/Witness.gd), [texto](../scripts/ui/WitnessText.gd) e [palco](../scripts/ui/WitnessStage.gd). Os [livros](../scripts/ui/WitnessLedger.gd) mostram a assinatura de Bento, diferente da letra em que o Vigia registrou a promessa. No [bilhete](../scripts/ui/WitnessInk.gd), a tinta reaproveita o traço do conselho. Há cinco [pinturas e dois efeitos sonoros novos](../assets/witness) e uma retomada do plano da manga do conselho.

| Campo `witness_stage` | O que o jogador encontra ao continuar |
| --- | --- |
| `table` | Sera e Maren com os dois livros |
| `score` ou `receipt` | O primeiro livro escolhido |
| `both` | O segundo livro |
| `match` | Comparação de assinaturas, contagem e promessa |
| `people` | O grupo discutindo como dar a notícia |
| `cuff` | A pergunta sobre a manga |
| `blue` | A escrita e a visita à porta |
| `done` | A visita de Lívia ou a etapa seguinte já gravada |

O campo `witness_first` guarda o primeiro livro. Uma interrupção retoma o começo do trecho atual. Uma campanha antiga pode entrar depois de uma sala concluída a partir do quinto andar, com a Cisterna terminada. A validação verifica ato, sala, andar, vida e estado da escolha de ato. Uma leitura contraditória reabre a mesa. Uma falha de gravação oferece nova tentativa com a mesma expedição. O botão **Novo Jogo** reinicia as pistas.

### Continuidade da Maré Zero

A [cena de Lívia](../scenes/Tide.tscn) compartilha [controles](../scripts/ui/Tide.gd), [falas](../scripts/ui/TideText.gd), [palco](../scripts/ui/TideStage.gd) e [desenho](../scripts/ui/TideDrawing.gd) entre a taverna e a praia. A [encruzilhada](../scripts/ui/TideCrossing.gd) e o [regresso](../scripts/ui/TideHome.gd) aparecem no fluxo de [RunScene](../scripts/ui/RunScene.gd). [assets/mare](../assets/mare) reúne 15 pinturas, 13 efeitos sonoros e três shaders. A [costa](../assets/mare/horizon.png) e a [luz do farol](../assets/mare/beacon.gdshader) são a abertura. As outras 14 pinturas e os efeitos de água e da nave iluminam o restante do capítulo.

| Campo `tide_stage` | Ao continuar |
| --- | --- |
| `arrival` | Lívia chega à taverna |
| `thread` | O laço do sapato |
| `name` | O pedido, ainda sem resposta |
| `ring` | A resposta escolhida e o sino |
| `trail` | Expedição em andamento até a vitória sobre o Arauto |
| `sand` | A chegada à praia |
| `star` | A estrela de Nina no mapa |
| `question` | O desenho, a tinta e a pergunta |
| `answer` | A última resposta e o fim do capítulo |
| `done` | A decisão de ato, a expedição ou a cidade, conforme a escolha já feita |

O campo `tide_reply` guarda `say` ou `show`. O jogo retoma o início do trecho. A opção de ouvir um eco primeiro vale para aquela leitura. Ao reabrir `question`, o jogador pode perguntar de novo. A opção do sapato continua gravada. Um erro ao gravar a passagem entre trechos oferece outra tentativa com a mesma decisão. Uma campanha nova limpa ambos os campos.

Uma campanha que terminava no bilhete azul pode receber Lívia no próximo intervalo válido depois do quinto andar. Quando a primeira luta após o Jardim for o próprio Arauto, a revelação da janela, o conselho e as cenas pendentes vêm antes da decisão de ato. Rinne reconhece a lembrança do sino e Lívia segue com o Vigia para a praia. A retomada das cenas não cobre uma interrupção entre a gravação da sala concluída e a gravação da escolha pendente do Ato 2. Esse risco geral continua em aberto.

## Verificação

Use um diretório de dados isolado. Os testes abaixo usam o arquivo de QA e podem substituir o progresso de um teste anterior. Na segunda execução, substitua o diretório de saída por um local existente.

```shell
godot --headless --path . res://tools/qa_prologue.tscn -- --qa-profile
godot --path . --resolution 1280x720 res://tools/qa_agent593.tscn -- --qa-profile --entry=menu --fresh=1 --seed=593001 --timescale=2.35 --fast=1 --mode=win --descend=0 --order=guard --use-clue --out=resultado.json
```

O primeiro teste prepara estados e provoca 25 falhas de gravação. Cada tentativa simulada emite um aviso e um erro de gravação. Confira também se há outros erros no log. O segundo usa comandos do jogador para percorrer o Ato 1, vencer o chefe e voltar à cidade. Confira `outcome`, `checks_passed`, `checks_total`, `lantern_reply`, `watch_plan`, `cistern_stage`, `witness_first`, `witness_stage`, `tide_reply` e `tide_stage` no JSON. Troque para `--order=archive` para a outra rota. Retire `--use-clue` para tocar o vidro. Para leitura automática com as animações normais, use `--prologue-auto --timescale=1 --fast=0`.

Para testar a retomada, use `--visit-stop=forge`, `--visit-stop=garden` ou `--visit-stop=passage`. O resultado esperado nesse caso é `parado_para_recarga`. Reabra no mesmo perfil com `--entry=continue --fresh=0` sem a parada na visita. Com `--stop-after-rooms=1`, a partida para no mapa após o Jardim e permite conferir a página inicial da lanterna.

Para o conselho, acrescente `--plan=escort` ou `--plan=windows` ao teste por cliques. Em partida nova, escolha uma rota que inclua um combate após o Jardim. Para testar uma gravação anterior com a janela vista, use `--entry=continue --fresh=0 --start-council`. O parâmetro `--council-stop=brief` aceita também `order`, `answer`, `note` e `sealed`. Remova a parada ao retomar e mantenha o plano escolhido. Estes parâmetros pertencem à cena de QA. Use sempre perfil isolado e `--qa-profile`.

Para a Cisterna, use `--cistern-stop=glass` ou substitua `glass` por um dos outros cinco pontos de retomada. Reabra com `--entry=continue --fresh=0` sem a parada da cena. Use `--stop-after-rooms=4` para conferir o caderno ao retornar ao mapa dessa semente. Há três opções independentes de teste, `--inspect-spoon` para observar Nina, `--hear-again` para repetir o assobio e `--cistern-keys` para usar o teclado na cena.

Na taverna, use `--witness-stop=table` ou um dos outros trechos da tabela. Com `--receipt-first`, o piloto abre o registro antes do caderno de Maren. Com `--witness-keys`, usa o teclado. Para retomar, remova a parada e rode `--entry=continue --fresh=0` no mesmo perfil.

Para testar o prólogo, a primeira visita e o conselho com Espaço e as duas ruas com **1** e **2**, use `--story-keys` no piloto. Confira também se o log ficou sem `SCRIPT ERROR`, inclusive ao avançar a última fala de uma cena. Na encruzilhada, as setas ou Tab escolhem uma opção e Enter a confirma. A tela começa com foco neutro.

Para as cenas de Lívia, use `--tide-stop=arrival`, `thread`, `name`, `ring`, `sand`, `star`, `question` ou `answer`. Acrescente `--tide-show` para mostrar o mapa, `--tide-echo` para começar pela lembrança e `--tide-keys` para usar o teclado. Com `--stop-after-rooms=5`, verifique as seis páginas depois do sino. Na decisão final, use `--descend=0` para voltar ou `--descend=1 --stop-after-rooms=8` para verificar o mapa do Ato 2.

Para comparar a entrada do Arauto com e sem a cartela, use duas cópias de um mesmo perfil de teste no sétimo andar. Ative `--bell-frames` nas duas e `--skip-herald` em uma. Compare a semente, a vida, a intenção e a primeira mão registradas em `ABERTURA_ARAUTO`. A opção `--read-cards` mantém a prévia de cada carta durante a gravação.

Para testar uma carta na mão durante a Suprema, rode `godot --path . --resolution 1280x720 --script res://tools/qa_arraste_suprema.gd -- --qa-profile` com um perfil de QA vazio. O ensaio prepara a sala e os pontos de Ego. Simula arrastar, usar Q, W ou E e soltar. Confere a mão, os PA, a liberação do próximo gesto e a tentativa com EP insuficientes.
