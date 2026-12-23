# Etapa 5.3 — Cartas e atuação em combate

14 de dezembro de 2026 · Godot 4.7.2 · Nocturne Covenant · Projeto p1

## Como conferir

Abra o [executável Windows](../build/Refino53/NocturneCovenant.exe) ou o [APK de depuração](../build/Refino53/NocturneCovenant.apk). Os pacotes e as gravações ficam em build/Refino53, pasta local ignorada pelo Git. Os builds anteriores continuam disponíveis.

- A [demonstração dos quatro protagonistas](../build/Refino53/Elenco.mp4) usa mãos preparadas para analisar defesa, ataque, dano em área e transições de pose. O [roteiro](refino53/demo.gd.txt) está disponível para repetição.
- O [combate até a vitória](../build/Refino53/Combate.mp4) usa o baralho da partida com semente fixa. O roteiro posiciona o foco, simula cliques nas cartas, escolhe a primeira Epifania e encerra os turnos. As duas gravações são automatizadas em 1280 × 720 a 60 quadros por segundo.
- Confira os títulos da mão e a prévia em [960 × 540](refino53/960x540.png), [1280 × 720](refino53/1280x720.png), [1600 × 720](refino53/1600x720.png) e [1920 × 1080](refino53/1920x1080.png).

## Implementação

Em [BattleView](../scripts/ui/BattleView.gd), play_card continua resolvendo custos e regras imediatamente. A trajetória mantém uma cópia dos dados anteriores dos alvos e uma lista de efeitos de apresentação. O primeiro voo pendente para cada alvo determina os PV exibidos. O contato libera som, números, reação e barra do alvo. Cada voo entrega seus efeitos uma vez. O modo reduzido mantém o retorno imediato. Evitar incluir operações de jogo na fila de apresentação.

A carta real sai da mão sem aceitar nova entrada. A posição inicial usa a transformação completa até a camada de efeitos. A arte diminui e substitui a descrição durante o voo. A prévia reserva espaço para as cartas vizinhas. A apresentação só recalcula os textos ao mudar o foco, o modo compacto ou o estado atualizado da mão.

Os sorteios visuais usam o gerador independente de partículas. O [teste original](animacoes/auditoria_rng.gd.txt) agora produz [a mesma sequência nas quatro execuções](refino53/rng.log). A separação muda a sequência em relação à versão antiga, preservando as regras e o formato do save.

O [shader do palco](../assets/fx/hero_fade.gdshader) usa as quatro ilustrações de ataque existentes. O recorte diagonal destaca o responsável durante a ação. O pescoço recebe uma rotação localizada e o tecido acompanha a direção do gesto. O efeito cessa no modo reduzido e respeita o Colapso. Os quatro arquivos de importação de *_attack.webp limitam a dimensão maior a 480 px. As fontes originais continuam intactas. A solução usa poses ilustradas e máscaras, sem esqueleto completo nem quadros novos desenhados à mão.

## Validação e limites

- [Projeto](refino53/fonte.json) e [Windows](refino53/windows.json) passaram em 68/68 testes por ambiente com --headless --self-test. Os quatro testes novos em [SelfTestRunner](../scripts/core/SelfTestRunner.gd) cobrem sorteio, dois contatos sobrepostos, cancelamento por toque longo simulado e derrota durante o voo. A sequência de PV foi 120 → 115 → 107. A inicialização por 300 quadros terminou sem erro.
- [Reinícios](refino53/reinicios.json) passaram em 29/29 cenários com 150 verificações. A falha de gravação de backup_promote_fail foi induzida. O cenário preview_iron emitiu um aviso de duas instâncias ObjectDB ao sair. Três repetições isoladas com --verbose passaram sem reproduzir o aviso. [Resultado do cenário](refino53/iron.json).
- O [ensaio de cliques](refino53/cliques.txt) usou o pacote Windows com --main-pack e eventos de mouse simulados. Cada clique consumiu uma única ação. O combate terminou com vitória no quarto turno e 94 PV.
- [Assinaturas Android](refino53/apk.txt) v2 e v3 verificadas. Sem validação em celular físico.

## Desempenho e continuidade

Usei o mesmo [roteiro](refino53/perf.gd.txt) e semente 52053 com a Godot de console e --main-pack apontando para cada executável. O teste alternou o foco a cada 30 quadros em 1280 × 720, sem VSync, por 240 quadros. Os resultados de [5.2](refino53/antes.json) e [5.3](refino53/depois.json) são uma amostra em RTX 3060.

| Métrica em combate | 5.2 | 5.3 |
|---|---:|---:|
| Tempo médio por quadro | 3,83 ms | 3,97 ms |
| Percentil 95 | 5,41 ms | 6,12 ms |
| Texturas | 94 MB | 96 MB |
| Nós órfãos ao final | 0 | 0 |

O custo medido subiu levemente. Antes de ampliar os efeitos, medir em Android com mão cheia, ataques em sequência e movimento reduzido. Conferir cancelamento por toque real, monitorar o aviso de encerramento em execuções repetidas e avaliar peças de roupa e braços em camadas separadas se forem produzidas novas artes. A fase 6 segue fora desta entrega.
