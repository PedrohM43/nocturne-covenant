# Antigravity — somente artes e assets visuais para Nocturne Covenant

Sua entrega é exclusivamente de imagens prontas para outro agente animar e integrar. Este pedido substitui o escopo anterior da etapa 5.4. Produza as artes agora. Não altere o jogo. Não escreva código, scripts, shaders, cenas, arquivos de importação, manifestos ou relatórios. Não abra a Godot, não gere vídeos, não faça builds, testes de software ou correções técnicas. Toda a implementação será feita por outro agente.

Trabalhe exclusivamente na pasta de arte preparada para esta tarefa. Leia as imagens em referencias/ e grave somente imagens em entrega/. Preserve os originais. Use as ferramentas de geração e edição visual disponíveis. Não use senhas ou chaves externas. Não crie arquivos fictícios se alguma ferramenta estiver indisponível.

## Lote 1 — efeitos visuais das cartas e da Suprema

Comece por estes seis efeitos. Use referencias/fx/ como guia de cor, acabamento e sequência e referencias/cards/ para a linguagem das cartas. O jogo tem estética anime de fantasia sombria, luz recortada, metal envelhecido e partículas delicadas. Preserve boa leitura em tamanho pequeno. Não inclua interface, personagens, texto, números, moldura ou cenário nas folhas de efeitos.

Cada folha deve ter 3072 × 512 pixels, seis células quadradas de 512 × 512 em uma linha, em ordem da esquerda para a direita. Fundo preto puro RGB 0,0,0 para composição aditiva. Fixe a origem e mantenha margem de 8% em cada célula. Evite luz nas bordas e separadores. Produza seis estados distintos, com continuidade de forma e direção. Use WebP sem perdas ou PNG se o gerador não exportar WebP. Se não conseguir montar uma folha precisa, entregue os seis quadros PNG separados, numerados de 01 a 06 na pasta com o nome do efeito. O integrador poderá montar a folha.

| Destino dentro de entrega/ | Progressão visual |
|---|---|
| fx/ego_rinne.webp | Bastião Eterno de Kurogane. Selo escarlate, base luminosa, muralhas de luz, cúpula protetora, fita de brasas e cinzas que se apagam. Transmitir proteção coletiva. |
| fx/cards54/draw_glint.webp | Compra. Ponto de ouro antigo, faíscas duplas, curva, arco luminoso, poeira e extinção. |
| fx/cards54/dispatch.webp | Saída da mão. Filete fino, concentração, ponta luminosa para a direita, cauda afilada, fragmentação e dissipação. Rastro isolado, sem carta impressa. |
| fx/cards54/contact.webp | Contato. Pequena centelha, anel aberto, expansão, fragmentos radiais, resíduo e extinção. Deixe o centro livre para o número de dano. |
| fx/cards54/discard.webp | Descarte. Meia-lua baixa, compressão, duas faíscas, contração, brilho residual e extinção. |
| fx/cards54/exhaust.webp | Exaustão. Fissuras âmbar, contorno incandescente, brasas subindo, cinza dispersa, pontos isolados e extinção. |

Já existem moldura de foco, máscara de brilho e marcador de custo insuficiente em referencias/ui/cards54/. Não os refaça. Também preserve as ilustrações originais das cartas. A prioridade são os efeitos ausentes.

## Lote 2 — vinte poses dos personagens

Trabalhe na ordem Rinne, Sera, Vex e Kaelen. Para cada personagem, use como referências obrigatórias o recorte em referencias/portraits/cut/, o retrato, a arte de ataque e o atlas facial do mesmo personagem em referencias/portraits/. Use o recorte como guia de câmera e registro. Preserve identidade, olhos, cabelo, acessórios, anatomia, figurino, direção de luz e acabamento original.

Entregue cinco PNG RGBA separados em entrega/portraits/motion/<id>/. Use os IDs rinne, sera, vex e kaelen. Para Rinne, a tela é 600 × 804. Para os demais, 600 × 800. Mesmo enquadramento, mesma escala e base do corpo estável em todos os quadros. Fundo realmente transparente. Não recorte a tela pelo contorno individual. Evite partículas e luz ambiente incorporadas ao corpo.

1. 01_prepare.png — preparação, intenção no olhar e transferência de peso.
2. 02_drive.png — início da ação, com mudança clara de postura e participação de braços e ombros.
3. 03_contact.png — gesto máximo de ação, com silhueta legível. Use a arte de ataque como referência.
4. 04_follow.png — continuação do gesto com atraso natural do cabelo e do tecido.
5. 05_recover.png — recuperação do equilíbrio e transição para a pose original.

**Rinne** firma os ombros, avança com postura protetora e assenta o peso. A fita escarlate e a capa acompanham o movimento.

**Sera** eleva a mão com elegância e concentra uma luz violeta suave na palma. Cabelo e tecido flutuam com atraso.

**Vex** recua levemente, avança de lado e retorna de maneira assimétrica. Preserve o sorriso característico e a franja.

**Kaelen** concentra o peso, gira os ombros e faz um gesto decidido. A capa pesada termina o movimento depois do torso.

Não entregue a mesma imagem deslocada, espelhada, esticada ou recolorida como pose nova. Inspecione mãos, dedos, articulações e continuidade do rosto. Se alguma pose destoar, edite apenas a região necessária.

## Lote 3 — camadas visuais para articulação

Separe a arte de repouso de cada personagem nas camadas aplicáveis abaixo. Use a mesma pasta, tela-base e origem das poses. Todas as camadas devem ser PNG RGBA transparentes e se recompor na posição original sem deslocamento manual.

- back_hair.png — cabelo atrás do corpo.
- torso.png — tronco e roupa principal, sem duplicar braço ou cabeça.
- head.png — cabeça com rosto e olhos originais, sem a franja móvel.
- bangs.png — franja e mechas dianteiras.
- arm.png — braço e mão que conduzem o gesto.
- accessory.png — fita ou acessório móvel que exista no original.
- cloth.png — capa ou tecido solto.

Complete as pequenas áreas escondidas que ficam visíveis ao mover a peça. Mantenha o encaixe nas articulações. Não invente peças ausentes, não entregue camadas vazias e não inclua fundo quadriculado. Confira cada peça sobre fundos claros e escuros.

## Encerramento

Entregue somente imagens na pasta entrega/. Não copie nada para a pasta ativa do jogo. Responda no chat com a quantidade de imagens concluídas por lote, o caminho da entrega e eventuais pendências. Se a geração estiver limitada, preserve todo resultado válido e informe o bloqueio. Não substitua a produção visual por trabalho de programação.
