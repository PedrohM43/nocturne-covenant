# Antigravity • Etapa 5.2 — Animação das cartas e dos personagens

Implemente e valide esta etapa diretamente em C:\Users\King\Downloads\p1, no Nocturne Covenant, Godot 4.7.2, GDScript, Windows e Android. Trabalhe em português brasileiro. Reserve aproximadamente 60% do esforço para as cartas e 40% para os personagens. O principal resultado deve ser perceptível durante uma partida normal. Deixe a reformulação dos diálogos da fase 6 para depois.

## Direção de movimento

Quero que, mesmo sem som, o jogador consiga identificar qual carta saiu da mão, quem agiu, onde a ação chegou e qual foi o resultado. A carta inicia o movimento, o personagem assume a ação e o alvo reage. Use antecipação curta, aceleração, impacto e repouso. Em cada instante, escolha um único foco visual. Preserve a estética gótica e a leitura de custos, cartas, vida, Estresse e intenções.

## Primeiro, registre o estado atual

Confira Git, arquivos locais e alterações sem commit. Faça uma cópia de segurança fora do diretório exportável. Preserve as melhorias anteriores e os pacotes em build/Elenco. Leia docs/AUDITORIA_ELENCO.md, docs/ELENCO_VIVO.md e docs/PALCO_COMBATE.md. Assista aos vídeos em docs/elenco/videos e reproduza o combate. Grave uma sequência de referência com a mesma mão, resolução e velocidade que usará na comparação final.

Em scripts/ui/BattleView.gd, examine _draw_cards, _rebuild_fanned_hand_nodes, _update_fanned_cards, _plan_card, play_card, _launch_card_flight, _draw_card_fly, _animate_hero_highlight, _animate_hero_dash e _pose_hero. Já existem leque, ampliação, voo, avanço do herói e efeitos. Identifique saltos, sobreposições e movimentos redundantes antes de alterar. Confira CharacterPresentation.gd, CharacterExpressions.gd, SquadFormation.gd, TownScene.gd e os shaders hero_fade e portrait_alive.

## 1. Cartas • prioridade máxima

1. **Compra e abertura da mão.** Faça cada carta surgir da posição real do monte, seguir um arco curto e assentar no seu espaço. Use o verso durante o percurso se a arte estiver disponível. Revele a frente na chegada, preservando a leitura do texto. Experimente 180–260 ms por carta com 30–45 ms entre saídas. Limite a espera total em mãos grandes. Em compras adicionais, anime apenas as cartas novas.
2. **Leque e leitura.** Ao focar, eleve e endireite a carta em 100–150 ms. Afaste as vizinhas só o necessário. Preserve custo e identificação das adjacentes e mantenha a carta inteira dentro da tela, inclusive nas extremidades. Corrija a sobreposição observada em docs/elenco/resolucoes/960x540_battle.png. Estabilize a área de interação para que o próprio movimento não provoque alternância de foco. Ao sair, retorne suavemente a partir da posição atual.
3. **Seleção e alvo.** Preserve os controles existentes de mouse e toque. No celular, garanta que a prévia possa ser consultada sem gastar a carta por acidente. Destaque o protagonista associado, o alvo válido e a previsão já calculada pelo jogo. Para área, defesa, suporte e cartas neutras, mostre os destinatários corretos. Não invente um dono para cartas sem personagem. Se faltar energia, dê uma resposta curta junto ao custo, sem iniciar o ataque. Cancelar ou trocar de alvo deve limpar a prévia.
4. **Jogada confirmada.** Após a validação de play_card, capture a geometria e a aparência da carta antes de removê-la da mão. A cópia visual deve nascer exatamente na posição, escala e rotação exibidas, inclusive durante uma transição. Use uma pequena preparação de 50–80 ms e uma trajetória de 140–220 ms. Faça a energia visual passar ao personagem e chegar ao alvo com um único impacto. Sincronize a reação e os números com o contato. Evite que a carta ampliada cubra o rosto ou o resultado.
5. **Destino e reorganização.** Mostre o destino real de cada carta. Descarte segue para a pilha, exaustão se desfaz em cinzas e cartas retidas permanecem quando a regra existir. No fim do turno, agrupe o descarte para manter o ritmo. Ao reembaralhar, sinalize a transferência entre pilhas. Reposicione as remanescentes em 140–200 ms, sem reconstrução visual brusca, piscadas ou repetição da compra.
6. **Variedade.** Diferencie ações pela forma e pelo ritmo. Ataque direto tem trajetória rápida e precisa. Defesa forma uma barreira junto ao beneficiado. Suporte tem expansão suave. Ações de área partem de uma origem e atingem vários alvos legíveis. Reserve os efeitos mais intensos para momentos raros. Use cartas reais do jogo para validar cada categoria.

## 2. Personagens • movimento com personalidade

Trabalhe os quatro protagonistas, principalmente no combate. Reutilize a mesma linguagem na formação e na cidade quando fizer sentido. Preserve as 32 expressões e as piscadas existentes.

| Personagem | Preparação e ação | Retorno e assinatura |
|---|---|---|
| Rinne | Firma a postura e avança pouco, como quem protege o grupo | Assenta o peso com firmeza, com poucas brasas escarlates |
| Sera | Elevação suave e concentração de luz violeta | Retorno gradual, com arco mágico que se dissipa |
| Vex | Antecipação curta e deslocamento lateral rápido | Retorno assimétrico, com rastro breve de sombra |
| Kaelen | Pausa curta de concentração, seguida de avanço decidido | Desaceleração com peso e um arco frio de eclipse |

- Ao passar pelas cartas, destaque o dono com luz e postura. Reserve o movimento completo para a confirmação. Evite reiniciar a animação ao passar entre duas cartas do mesmo herói.
- Separe repouso, foco, preparação, ação, reação e recuperação. Preserve a prioridade do Colapso e a recuperação por Ecos. Retome a respiração na fase atual, sem reiniciar o ciclo a cada ação.
- Diferencie bloqueio, perda real de vida e Estresse. Respeite a vida compartilhada do grupo. Evite sugerir dano individual quando a regra não identifica um ferido. Reaja também no inimigo atingido e mantenha visíveis as intenções e os valores.
- Para ampliar a atuação, use camadas articuladas, poses desenhadas ou quadros adicionais quando houver recursos adequados. Preserve as artes originais. Evite esticar o retrato inteiro, deformar olhos e armaduras ou simular articulações com distorção plana. Se faltarem camadas, limite o movimento ao que a arte sustenta e registre a pendência.
- Na formação, refine a entrada, seleção e troca. Na cidade, confira piscadas, cabelo e expressão durante respostas rápidas. Preserve o layout atual dos diálogos.

## 3. Implementação e acessibilidade

- Prototipe primeiro uma sequência completa com uma carta da Rinne e outra de Sera. Grave, inspecione em velocidade normal e lenta, corrija e expanda para Vex e Kaelen na mesma execução.
- Separe o estado das regras da apresentação. play_card continua sendo a autoridade. Nenhum tween, sinal de término ou quadro de impacto pode aplicar dano, custo ou compra novamente. Não aguarde animações para gravar o estado. Não altere balanceamento, sorteios, saves ou controles sem necessidade.
- Identifique cada instância visual de carta durante a reorganização. Há cartas repetidas e índices mudam após hand.remove_at. Preserve as posições das sobreviventes. Calcule trajetórias no mesmo espaço de coordenadas. Cópias visuais devem ignorar entrada.
- Garanta interrupção segura em cliques rápidos, abertura de modais, fim de turno, morte do último inimigo, vitória, derrota e saída da cena. Limpe efeitos e referências inválidas. Evite filas longas, tweens concorrentes e travas que sobrevivam à animação.
- Respeite a velocidade de combate sem aplicar o multiplicador duas vezes. Use delta e teste a 30 e 60 FPS. Os tempos sugeridos são pontos de partida. O jogador deve conseguir jogar em sequência sem esperar pelo acabamento de cada efeito.
- Com Movimento Reduzido, substitua trajetórias longas, zoom, tremor, rastros, deslocamentos e flashes por mudanças curtas de contorno, cor ou opacidade. Inclua entrada e saída da formação. Mantenha legíveis o dono, o alvo, o custo, o resultado e as expressões.
- Controle alocações e partículas. Use recursos compartilhados quando seguro e mantenha parâmetros individuais de material. Meça memória de texturas, chamadas de desenho e tempo de quadro antes e depois nas mesmas condições. A média limitada pelo VSync não demonstra o custo de GPU.

## 4. Critérios de aceitação

Teste mão com uma carta, mão cheia, duplicatas, primeira e última posições, compra durante a jogada, energia insuficiente, alvo inválido, troca de foco rápida, cancelamento, descarte, exaustão, reembaralhamento, dano em área, bloqueio, Colapso, recuperação, vitória e derrota durante efeitos. Inclua repetição rápida de ações e troca de cena. Compare energia, mão, pilhas, vida, Estresse e alvo com a referência. Cada jogada válida deve resolver exatamente uma vez. Uma jogada recusada deve preservar o estado.

Verifique 960×540, 1280×720, 1600×720 e 1920×1080. Inspecione o movimento em vídeo e quadro a quadro na compra, no contato e no descarte. Registre qualquer corte de texto, salto de posição ou perda de foco e corrija antes da entrega.

Use perfis temporários exclusivos, com APPDATA e LOCALAPPDATA isolados antes de abrir a Godot ou o executável. O autoteste atual grava settings.json. Preserve as preferências reais do jogador. Rode a linha de base de 52 testes no projeto e no Windows, os 29 cenários de tools/qa_restart.ps1 e novos testes de regressão. Leia os logs. Verifique o APK com apksigner. Identifique separadamente o que foi medido em aparelho Android físico e o que foi simulado.

## 5. Entrega

Salve os novos pacotes em build/Animacoes e o relatório em docs/ANIMACOES_CARTAS_PERSONAGENS.md. Inclua arquivos alterados, tempos ajustáveis, resultados, limitações e recomendações. Em docs/animacoes, entregue os seguintes vídeos reais do jogo, com links no relatório.

1. Antes e depois da mesma sequência, com compra, foco nas extremidades, jogada e descarte.
2. Uma ação de cada protagonista, com o alvo e o efeito no mesmo enquadramento.
3. Uma batalha em ritmo normal, sem cortes, com mão cheia e jogadas rápidas.
4. A mesma interação com Movimento Reduzido, incluindo uma troca na formação.

Ao encerrar, indique quais melhorias ficaram visíveis, quais testes passaram e o que falta validar. Não publique externamente e não inicie a fase 6.
