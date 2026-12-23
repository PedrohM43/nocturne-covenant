# Antigravity | Nocturne Covenant | Etapa 5.4

Assuma a produção de arte 2D e a integração das animações no projeto C:\Users\King\Downloads\p1, Godot 4.7.2, GDScript, Windows e Android. Gere os assets, integre-os, corrija os problemas abaixo e valide o resultado dentro do jogo. Priorize as cartas e a atuação de Rinne, Sera, Vex e Kaelen. Deixe os diálogos cinematográficos da fase 6 para outra rodada.

## 1. Preserve a versão 5.3 e registre uma referência

Leia docs/VERIFICACAO_53.md, docs/REFINO_53.md e docs/AUDITORIA_ANIMACOES.md. Veja build/Refino53/Elenco.mp4 e Combate.mp4 e as capturas em docs/refino53. Confira o estado atual antes de aplicar instruções de relatórios anteriores. Faça uma cópia de segurança fora da árvore exportável, incluindo arquivos locais ainda sem commit. Preserve a versão 5.3, os originais, as 32 expressões, os salvamentos, os controles e as regras. Não publique externamente.

Inspecione scripts/ui/BattleView.gd, CharacterExpressions.gd, CharacterPresentation.gd, SquadFormation.gd, scripts/core/AudioManager.gd, CardDB.gd, TownDB.gd, SelfTestRunner.gd e os shaders em assets/fx. Registre a mão, os alvos, os tempos e o consumo de memória antes de modificar o jogo.

## 2. Fluxo de produção

Use a ferramenta de geração e edição de imagens disponível. Abra os arquivos reais e forneça as imagens ao gerador como referência em cada pedido. Trabalhe por personagem e por família de efeito. Gere cada quadro a partir de uma base aprovada e das poses vizinhas. Monte os atlas por código depois de validar os quadros individuais. Não confie em uma grade desenhada pelo gerador para determinar a posição exata das células.

Comece com uma sequência pequena que possa ser jogada de ponta a ponta. Use Guarda do Farol, Golpe de Contenção e a Suprema de Rinne. Faça a prévia no tamanho real de jogo, corrija falhas e só então expanda aos demais. Prossiga sem aguardar aprovação entre os lotes.

Mantenha os mestres e intermediários em build/Arte54/fontes, fora da exportação. Coloque em assets apenas o material final utilizado pelo jogo. Para cada asset, registre caminho, referências, dimensões, pivô, ordem das camadas, duração, método de composição e local de uso. Preserve as importações do Godot. Se faltar alguma ferramenta ou cota, registre quais imagens faltaram e deixe a arte anterior funcional. Não conte recolorações, duplicatas ou arquivos sem uso como novas animações.

## 3. Cartas e efeitos — primeira prioridade

### 3.1. Materiais das cartas

Referências obrigatórias em assets/ui/card_back.webp, assets/ui/card_frame.webp e nas ilustrações reais em assets/cards. O verso atual mede 168 × 252. A moldura original mede 1344 × 1792. Respeite os enquadramentos distintos e a largura variável da carta ampliada.

Produza três elementos reaproveitáveis em assets/ui/cards54/ com transparência real. O tamanho inicial sugerido dos mestres é 672 × 1008. Adapte a área útil aos controles reais.

| Arquivo | Uso |
|---|---|
| focus_border.png | Ornamentos finos nos cantos, contorno de metal envelhecido, centro vazio. Separar cantos e bordas para redimensionar sem deformação. |
| foil_mask.png | Máscara monocromática de filigrana para um reflexo breve na compra e seleção. O brilho atravessa só os detalhes metálicos. |
| deny_cost.png | Pequeno aro quebrado para o custo insuficiente, proporcional ao marcador real. Centro transparente. Identificável sem depender só de vermelho. |

**Prompt visual para cada material**

> Edite a partir da moldura e do verso anexados de Nocturne Covenant. Gere somente o componente solicitado, isolado, em vista frontal ortográfica, com a mesma linguagem gótica de metal escurecido, ouro antigo e filigranas delicadas. Preserve a leitura em tamanho pequeno. Centro livre, simetria intencional, contorno definido e transparência real onde não há ornamento. Não inclua personagens, letras, números, símbolos de custo, interface, fundo quadriculado, cenário, perspectiva ou marca-d'água. Para a máscara, use tons de cinza e restrinja o branco aos metais que recebem o reflexo.

Custos, nomes, descrições e números continuam sendo texto da engine. Mantenha o verso e a frente atuais durante a compra. Na seleção, eleve a carta, redistribua as vizinhas e acenda o dono. Ao jogar, mantenha o desenho original até a transição para a miniatura. Preserve a posição e rotação calculadas em 5.3.

### 3.2. Seis sequências de efeitos

O shader assets/fx/sheet_fx.gdshader usa composição aditiva e lê RGB. Para esse caminho use fundo preto puro RGB 0,0,0 e bordas pretas. Não use cinza, quadriculado ou brilho de tela inteira. Reserve alfa real para a interface e os recortes dos personagens. Não misture os dois métodos.

Use seis quadros quadrados por efeito, alinhados horizontalmente da esquerda para a direita. Gere mestres individuais de 512 × 512. Para a Suprema mantenha o padrão das outras folhas ego_*, 3072 × 512. Para os efeitos pequenos avalie 1536 × 256 após redução. Deixe margem interna, centro estável e nenhuma luz cortada ou vazando para a próxima célula. Faça interpolação de intensidade e deslocamento no código quando necessário.

| Arquivo proposto | Direção dos seis quadros | Tempo inicial |
|---|---|---|
| assets/fx/cards54/draw_glint.webp | Ponto dourado, duas faíscas, curva curta, arco aberto, resíduos, extinção. Nasce no monte. | 220 ms |
| assets/fx/cards54/dispatch.webp | Filete de luz, curva concentrada, ponta luminosa, rastro curto, dissolução e vazio. Acompanha a carta, orientado pela trajetória. | 190 ms |
| assets/fx/cards54/contact.webp | Núcleo mínimo, anel incompleto, expansão rápida, fragmentos finos, redução, extinção. Centro livre para o número. | 240 ms |
| assets/fx/cards54/discard.webp | Meia-lua fina junto à pilha, compressão, duas faíscas, contração, brilho residual e vazio. | 200 ms |
| assets/fx/cards54/exhaust.webp | Fissuras âmbar, borda acesa, partículas ascendentes, cinza dispersa, brasas raras e extinção. Combine com máscara de dissolução na carta. | 360 ms |
| assets/fx/ego_rinne.webp | Selo escarlate, base de luz, segmentos da muralha, cúpula de proteção, arco de brasas, dissipação. Bastião Eterno de Kurogane. | 950 ms |

**Prompt visual para cada quadro de efeito**

> Gere o quadro [N de 6] do efeito [NOME] conforme a progressão descrita. Use o quadro anterior e o estilo dos efeitos anexados como referência. Fantasia sombria anime, volume desenhado por luz, contraste controlado e silhueta limpa. Um único efeito isolado sobre preto absoluto. Câmera fixa, mesmo centro, mesma escala de referência e continuidade da direção entre quadros. Reserve 8% de margem. Preserve o centro de leitura durante o impacto. Sem personagem, mão, carta impressa, texto, números, cenário, borda ou marca-d'água.

Para a Suprema, use a geometria das muralhas de Kurogane e a fita da Rinne como motivo. A arte deve comunicar proteção coletiva. Verifique CARD_VFX e o caminho de execução da habilidade. Na versão auditada, ego_rinne está declarado, o arquivo está ausente e o ramo defensivo usa aegis. Conecte o efeito novo à Suprema correta e mantenha aegis como alternativa segura. Demonstre a ativação real sem duplicar som, escudo ou efeitos.

Não empilhe os seis efeitos em toda jogada. Selecione apenas os apropriados. O efeito de contato deve substituir ou complementar discretamente o efeito existente. Não exiba dois impactos para um único evento.

### 3.3. Corrigir a trajetória de descarte

Veja docs/refino53/verificacao/impact.png. O verso passa sobre os PV do alvo. Calcule a trajetória em coordenadas da camada de efeitos. Considere o tamanho da miniatura em cada trecho e os retângulos reais de PV, intenção, Estresse, números flutuantes, cartas e botão Encerrar Turno. Teste curvas alternativas. Se o espaço for insuficiente, dissolva a miniatura antes da região crítica e sinalize sua chegada junto à pilha. Não crie uma faixa opaca sobre a interface. Faça o mesmo para área, alvo da extremidade, carta fatal e vários descartes juntos.

## 4. Personagens — quatro conjuntos de arte

Anexe sempre os arquivos do mesmo ID em assets/portraits/ e assets/portraits/cut/. Use o recorte como base de registro, o retrato como referência de identidade, o atlas de expressões e hero_blinks.png para os olhos e a ilustração *_attack.webp para a pose de maior ação.

| ID | Tela-base do recorte | Movimento e detalhes |
|---|---|---|
| rinne | 600 × 804 | Postura protetora, antecipação curta, ombros firmes, fita vermelha e capa que continuam o movimento após a parada. |
| sera | 600 × 800 | Elevação gradual, gesto delicado da mão, cabelo prateado e tecido com atraso. Luz violeta concentrada na palma. |
| vex | 600 × 800 | Recuo baixo, avanço lateral rápido, mechas e tecido em contramovimento, retorno assimétrico. Rastro breve em magenta. |
| kaelen | 600 × 800 | Preparação com peso, rotação controlada dos ombros, avanço decidido e desaceleração. Capa pesada e reflexos frios. |

### 4.1. Camadas para repouso, foco e reação

Para cada ID, crie em assets/portraits/motion/<id>/ as camadas aplicáveis. Separe cabelo traseiro, torso e roupa, cabeça, franja, braço e mão visíveis, acessório principal e tecido solto. Preserve detalhes rígidos. Reconstrua somente as regiões escondidas reveladas pelo movimento. Não acrescente acessórios inexistentes.

Mantenha os mestres na mesma tela-base, com origem comum e alfa real. Se recortar as camadas para economizar memória, registre o deslocamento e o pivô exatos. Reconstrua o repouso sobre o original com sobreposição a 50% para identificar olhos duplicados, deslocamentos, buracos e halos.

**Prompt para extração de cada camada**

> A partir do recorte anexado, isole somente [CAMADA] de [PERSONAGEM]. Preserve os pixels visíveis, enquadramento, tamanho, penteado, anatomia, materiais, paleta e iluminação. Complete apenas as áreas ocultas necessárias ao pequeno movimento de [ARTICULAÇÃO]. Mantenha continuidade do traço e margem sob as juntas. Todo o restante deve ficar realmente transparente. Mesma câmera e origem da referência. Sem novo fundo, sombra projetada, luz adicional, mudança de perspectiva, lettering ou alteração da identidade.

### 4.2. Poses de ação

Para cada um dos quatro personagens, produza cinco poses coerentes com o gesto individual. Total de 20 poses finais. Use repouso existente como início e fim. A pose de maior ação pode ser uma adaptação da arte de ataque do próprio personagem, com isolamento e registro corretos.

| Arquivo | Instante de referência em 1× | Conteúdo |
|---|---|---|
| 01_prepare.png | 0–65 ms | Transferência de peso e intenção no olhar |
| 02_drive.png | 65–160 ms | Início da ação, com torso e braço conduzindo o movimento |
| 03_contact.png | Aproximadamente 255 ms | Silhueta mais forte, coordenada com o contato real |
| 04_follow.png | 280–360 ms | Continuação do gesto, roupa e cabelo ainda em movimento |
| 05_recover.png | 360–520 ms | Recuperação do equilíbrio e encaixe no repouso |

**Prompt para cada pose**

> Edite o personagem original [ID] usando as referências anexadas. Produza apenas a pose [FASE] do gesto [DESCRIÇÃO INDIVIDUAL]. Preserve rigorosamente identidade, inclinação característica do rosto, idade aparente, olhos, cabelo, figurino, proporções, acessórios e iluminação. Mantenha a base do corpo e o pivô do torso registrados no mesmo quadro. Ombros, cotovelos, pulsos e dedos precisam formar uma cadeia anatômica plausível. Mostre a transferência de peso e o atraso natural do cabelo e do tecido. A pose deve ligar visualmente [POSE ANTERIOR] a [POSE SEGUINTE]. Arte anime dark fantasy pintada, acabamento idêntico à referência, alfa verdadeiro. Sem cenário, texto, fumaça incorporada, partículas, membros duplicados ou deformação de rosto.

Inspecione individualmente rostos, mãos, juntas e silhuetas. Se as imagens não mantiverem consistência, corrija-as por edição localizada. Preserve a arte anterior em qualquer estado ainda inadequado. Não aplique automaticamente a máscara facial da pose neutra a um rosto deslocado. Calibre o registro por pose ou use o rosto já desenhado na ação. Retome a expressão emocional correta ao sair da pose.

### 4.3. Integração na Godot

Reutilize CharacterExpressions e CharacterPresentation. Centralize configuração de camadas, pivôs e tempos por personagem. Use nós articulados, AnimationPlayer ou solução equivalente. Mova cabeça, ombros, braços e tecido de forma independente. Evite ampliar ou deformar o retrato inteiro para fingir movimento. Combine os desenhos-chave com movimentos contínuos das partes. Evite dissoluções que deixem dois rostos visíveis.

Use o evento de contato da versão 5.3 como referência. Preserve o cálculo imediato das regras. Dano, custo e compra continuam sendo aplicados uma única vez. O movimento responde à velocidade do jogo. Preserve prioridade do Colapso, recuperação por Ecos, pausas e movimento reduzido. No modo reduzido use pose estável, expressão e cor. Evite repetir a animação ao passar entre cartas do mesmo dono.

## 5. Correções técnicas obrigatórias

1. **Aleatoriedade do áudio.** Em AudioManager.gd substitua os sorteios globais de variação de tom e síntese de ruído por RandomNumberGenerator privado. Não chame seed ou randomize global para corrigir isso. Verifique também as prévias de UI que chamam CardDB.make_card só para consultar nomes. Esse método gera UID com randi(). Prefira consultar dados sem mutação quando a tela precisa apenas de texto.
2. **Reprodução determinística.** Use docs/refino53/verificacao/audio.gd.txt. Com semente 52052, oito instâncias numeradas e cinco compras, a versão anterior retornou [7,3,1,0,5] sem som e [5,7,4,1,6] com som. Exija igualdade com áudio ativo, mudo, canais ocupados e diferentes ritmos de clique. Teste também as partículas. Compare a ordem, custos e Epifanias para as mesmas ações.
3. **Encerramento do áudio.** Reproduza o aviso em docs/refino53/verificacao/rapido.gd.txt. Investigue AudioStreamWAV e AudioStreamPlaybackWAV em --verbose. Verifique interrupção de novos sons, encerramento das vozes e liberação das referências antes da saída. Não esconda avisos nem considere aumentar o tempo de espera uma prova de solução. Faça dez encerramentos com áudio ativo e dez ciclos de troca de cena. Separe avisos de encerramento de crescimento real de memória.
4. **Desempenho.** Não carregue todos os mestres simultaneamente. Reutilize texturas, carregue apenas o conjunto necessário, descarte o que não é mais usado e registre o custo real de cada lote. Evite carregar arquivos dentro de _process. Compare a versão 5.3 com a nova usando a mesma semente, resolução, equipamento e roteiro. A referência local de combate com foco foi 3,97 ms médios, p95 de 6,12 ms e 96 MB de texturas. Meça também durante as ações.

## 6. Validação e entrega

Execute em perfis temporários isolados com APPDATA e LOCALAPPDATA redirecionados. Preserve os dados do jogador. Rode primeiro a linha de base e repita após integrar. Use Godot 4.7.2, --headless --self-test, tools/qa_restart.ps1 e os roteiros de docs/refino53. A versão 5.3 passou em 68 testes por ambiente e 29 cenários de reinício com 150 verificações. Acrescente testes específicos para as correções e para a ausência de assets. Analise logs e resultados individuais.

Teste em 960 × 540, 1280 × 720, 1600 × 720 e 1920 × 1080. Confira mão cheia, duplicatas, foco nas pontas, compra, toque longo, cancelamento, falta de energia, ataque rápido, defesa, suporte, área, exaustão, reembaralhamento, Suprema da Rinne, Colapso e golpe fatal. Inspecione quadros imediatamente antes, durante e depois do contato. Confira halos em fundo claro e escuro e legibilidade em tamanho real.

Entregue os seguintes arquivos sem sobrescrever versões anteriores.

- build/Arte54/NocturneCovenant.exe e NocturneCovenant.apk, com autoteste do Windows e verificação da assinatura Android. Informe se houve teste em aparelho físico.
- docs/arte54/manifesto.json com inventário dos arquivos efetivamente utilizados, origens, dimensões, pivôs, tempos e pendências.
- docs/arte54/ com painel das 20 poses, visualização das camadas separadas, seis folhas de efeitos, comparações antes/depois e resultados dos testes. Exclua evidências da exportação.
- build/Arte54/videos/ com demonstração de cada herói, comparação de cartas, Suprema da Rinne, uma batalha contínua até a vitória ou derrota e teste de movimento reduzido. Grave dentro do jogo com áudio. Identifique os trechos automatizados.
- docs/ARTE_ANIMACOES_54.md com decisões, arquivos modificados, medições, limitações e instruções de continuidade.

Se a cota de geração acabar, priorize a Suprema ausente, a legibilidade das cartas e o conjunto completo da Rinne. Continue as correções de código e os testes independentes das imagens. Diferencie claramente material gerado, material integrado e material verificado. Termine com links para os resultados e uma lista objetiva do que falta.
