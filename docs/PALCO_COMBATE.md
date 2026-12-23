# Nocturne Covenant • apresentação dos heróis em combate

Entrega local sobre a rodada descrita em [CONTINUIDADE_NOCTURNE.md](CONTINUIDADE_NOCTURNE.md). O HEAD de referência é `1170dbf`. As duas rodadas estão na pasta de trabalho. Os binários mais recentes desta etapa estão em `build/Palco`.

## Direção e limites

O centro da formação começa mais próximo. Ao inspecionar uma carta jogável, seu dono avança, ganha luz na silhueta e no nome e passa à frente dos outros dois. O alcance lateral é menor na ponta direita para preservar os inimigos. O foco não altera a ordem das Supremas, o baralho nem os atributos do trio.

Os arquivos de origem terminam na cintura. O enquadramento preserva esses recortes. A respiração, a inclinação e os detalhes de tecido são movimentos procedurais em 2D. Uma versão até as coxas e expressões faciais independentes exigem arte adicional.

## Arquivos e decisões

- `scripts/ui/BattleView.gd` separa a formação da faixa fixa de nomes, postura e Estresse. Os perfis HERO_POSES e FABRIC_MASKS controlam ritmo, amplitude, avanço, inclinação e posição de tecidos. As figuras laterais têm 245 px de altura base e a central tem 270 px, limitadas pelo espaço livre. Rinne ganha 9 px para compensar a margem da arte. A referência anterior da textura era cerca de 200 px. O destaque usa um gerador aleatório próprio para as faíscas. A mira acompanha o herói. Nome da ação e dano saíram da frente de rostos e intenções.
- `assets/fx/hero_fade.gdshader` usa o alfa para iluminar a borda, luz fria no Ato 1 e violeta no Ato 2. A máscara de Sera perdia o tronco. O shader combina a parte inferior com o retrato original. Reavaliar a máscara se o enquadramento mudar.
- `scripts/core/SelfTestRunner.gd` verifica os quatro trios em 1280 e 1600 de largura. Os testes alternam o foco 24 vezes e verificam a ordem de desenho, o alinhamento e a estabilidade dos nomes.

## Evidências

[Repouso](palco/neutral.png) · [Rinne em foco](palco/rinne.png) · [Vex em ação](palco/strike.png) · [Sera em 20:9](palco/wide.png) · [Prévia em vídeo](../build/Palco/Palco.mp4)

O vídeo usa uma cena temporária de demonstração com mão preparada e entradas automáticas. Os efeitos e a resolução das cartas vêm do jogo. O projeto e os pacotes de distribuição não incluem essa cena.

[Fonte](palco/fonte.json) e [executável Windows](palco/windows.json) passaram em 34/34 etapas cada. Menu por 300 frames sem erros. Os [29 testes de reinício](palco/reinicios.json) passaram durante a rodada, antes do último ajuste visual da faixa de ação. A falha de promoção de save em backup_promote_fail é intencional. Assinatura v2/v3 do APK de depuração validada. Sem aparelho conectado ao ADB.

## Para o próximo agente

1. Partir da pasta de trabalho atual e usar os comandos de QA do relatório anterior com perfil descartável. Acrescentar `--card=rinne_beacon_guard --hover-card=0` antes de `--screenshot` para conferir o foco. Usar `--squad vex,kaelen,sera --card=vex_quick_dagger --play-first` para conferir a ação.
2. Verificar no celular o custo do shader, a troca rápida de foco, a leitura da barra de Estresse e a posição da faixa de ação com recortes de tela. Comparar Sera nas três posições. As capturas 20:9 vieram do desktop.
3. Se houver nova arte, calibrar sombra, margem do cabelo e máscaras locais antes de mudar as escalas. A seleção do trio e a apresentação das conversas permanecem para etapas separadas.
