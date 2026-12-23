# Antigravity — Nocturne Covenant | Etapa 5.5

Implemente e valide as animações das cartas e dos quatro protagonistas no projeto `C:\Users\King\Downloads\p1`, Godot 4.7.2, GDScript, Windows e Android. A produção artística já foi entregue. Use os arquivos locais. Priorize o combate, a leitura das cartas e a sincronização entre gesto e impacto. Entregue código funcional, pacotes jogáveis e evidências visuais. Deixe a fase 6 de diálogos para depois.

## Comece pelo estado atual

1. Leia `docs/REVISAO_ARTES_54.md`, `docs/VERIFICACAO_54.md` e `docs/REFINO_53.md`. Os documentos anteriores descrevem momentos diferentes. Confirme os arquivos reais antes de decidir o que falta.
2. Confira o Git e preserve as alterações locais, inclusive arquivos sem commit. Faça backup dos arquivos que vai alterar e da entrega visual fora da árvore exportável. Não apague nem mova os originais. Mantenha `build/Arte54/` como referência jogável. Não publique o projeto.
3. Rode a linha de base em perfil descartável e grave uma sequência curta reproduzível. Use a mesma semente, mão, resolução e velocidade na comparação posterior. Consulte os roteiros de `build/Arte54/tools/` e `docs/refino53/`.

## Importe as artes certas

A origem é `build/ProducaoGemini/`, pasta ignorada pelo Git. O jogo exportado precisa funcionar sem essa pasta. Copie os 54 arquivos de produção abaixo para os destinos relativos à raiz do projeto. Onde houver `<id>`, use rinne, sera, vex e kaelen.

| Origem dentro de build/ProducaoGemini | Destino | Quantidade |
|---|---|---:|
| spritesheets/ego_rinne.webp | assets/fx/ego_rinne.webp | 1 |
| spritesheets/draw_glint.webp, dispatch.webp, contact.webp, discard.webp e exhaust.webp | assets/fx/cards54/ com os mesmos nomes | 5 |
| personagens/<id>/poses/*.png | assets/portraits/motion/<id>/ | 20 |
| personagens/<id>/camadas/*.png | assets/portraits/motion/<id>/ | 28 |

Os PNG de poses e camadas ficam juntos no diretório de cada personagem. Confira conflitos antes de copiar. Exclua scripts Python, prévias, descartes, artes-base e os 36 quadros de 2048 × 2048 da exportação. Preserve os mestres para futuros ajustes. Importe no Godot, confira os arquivos .import e teste a carga no pacote exportado.

## Primeiro marco — Rinne em combate

Implemente primeiro Guarda do Farol, Golpe de Contenção e Bastião Eterno de Kurogane. Grave e inspecione em velocidade normal e quadro a quadro. Confirme que a direção da fita, a escala da cabeça e a posição do torso não saltam entre os desenhos. Ajuste os pontos de registro antes de aplicar a solução aos outros protagonistas. Continue sem esperar aprovação entre as etapas.

## Cartas e efeitos

Trabalhe sobre `scripts/ui/BattleView.gd`, respeitando CARD_VFX, _vfx_frames, _launch_card_flight, _move_card_face, _draw_card_fly, _present_contact e _pick_clean_discard_control. As seis folhas têm 3072 × 512, seis células horizontais de 512 × 512 e fundo preto para o shader aditivo `assets/fx/sheet_fx.gdshader`. Confira filtragem e vazamento de luz entre células, especialmente em draw_glint.

| Evento | Resultado esperado |
|---|---|
| Compra | card54_draw aparece na saída do monte. Distribua o brilho entre as compras sem disparar seis clarões sobrepostos. |
| Lançamento | card54_dispatch já está registrado. Implemente sua reprodução. O rastro deve acompanhar o centro real da miniatura, orientar-se pela tangente da curva e desaparecer no contato. Use o relógio do voo e evite criar uma instância por quadro. |
| Contato | card54_contact deixa os números visíveis. Sincronize a pose de contato, o som, a reação e a atualização visual dos PV. Evite duplicar o golpe com os efeitos legados. |
| Descarte | card54_discard sinaliza a chegada na pilha. Mantenha a curva segura ou a dissolução local quando faltar espaço. Verifique PV, Estresse, intenções, números flutuantes e cartas vizinhas. |
| Exaustão | card54_exhaust acompanha a dissolução da carta. A carta exaurida não deve aparecer na pilha de descarte. |
| Suprema | A habilidade real da Rinne deve tocar ego_rinne uma vez. Preserve aegis como alternativa quando a folha estiver indisponível. Suavize a saída da cúpula, ainda visível no sexto quadro. |

Preserve o comportamento de clique, toque longo, cancelamento, navegação por teclado e prévia. Não altere custos, combate, cartas, economia, salvamentos ou sorteios. A resolução lógica permanece em play_card. Nenhum callback de animação deve repetir dano, cura, compra ou gasto de energia. Em jogadas simultâneas, mantenha a ordem dos impactos e os PV intermediários. Bloqueie efeitos de jogadas recusadas. Limpe referências em troca de cena, morte do alvo, vitória e derrota.

## Personagens

Reutilize `scripts/ui/CharacterExpressions.gd`, `CharacterPresentation.gd`, `SquadFormation.gd` e `assets/fx/hero_fade.gdshader`. Já existem caminhos, pivôs e tempos de referência. Ligue-os à exibição real. Valide as sete camadas individualmente, pois has_motion_rig verifica apenas torso e cabeça. Garanta retorno ao retrato original se faltar uma peça essencial.

**Repouso e seleção.** Comece com a ordem de baixo para cima `back_hair → cloth → torso → arm → accessory → head → bangs`. Use a tela original de 600 × 804 para Rinne e 600 × 800 para os demais. Aplique pivôs no espaço da arte antes de escalar para a tela. Faça respiração discreta no torso, pequeno movimento da cabeça, atraso do tecido e da franja. Evite movimento duplicado entre nós e shader. Preserve as 32 expressões, as piscadas e a prioridade do Colapso. Reutilize na formação quando o enquadramento permitir. Preserve os retratos da cidade.

**Ação.** Use os cinco desenhos na sequência `01_prepare → 02_drive → 03_contact → 04_follow → 05_recover`. Os intervalos iniciais em 1× são 0–65, 65–160, 160–280, 280–360 e 360–520 ms. Alinhe o ápice de 03_contact com o contato real da carta, em torno de 255 ms. Alguns gestos anteriores duram menos de 520 ms. Garanta que a recuperação seja exibida e que a velocidade do jogo seja aplicada só uma vez. Preserve a direção do gesto sem espelhar detalhes assimétricos. Evite dois rostos sobrepostos ou a máscara facial neutra sobre uma pose deslocada. Retome a fase de respiração e a emoção corretas ao terminar.

Use movimentos específicos para defesa, apoio, dano e recuperação. Reserve as poses ofensivas para ações compatíveis. Para os desenhos ainda incompletos mantenha a apresentação 5.4 como alternativa. Ajuste amplitude e ordem de cada camada conforme a arte.

- Rinne — postura estável, fita e capa com atraso. Conferir a continuidade da fita entre 02 e 03.
- Sera — gestos suaves. Revisar a mão, a renda e o véu em fundo claro. A magia removida do recorte precisa de tratamento separado se deixar uma lacuna.
- Vex — antecipação curta e retorno assimétrico. Revisar as junções do ombro e da franja.
- Kaelen — movimento com peso. Evitar expor áreas reconstruídas sob a capa e o cachecol.

Com Movimento Reduzido ligado, substitua voos, zoom, tremores e flashes por respostas estáveis. Preserve a informação de seleção, alvo, custo, dano e estado emocional. Pause camadas ocultas. Evite carregar ou recortar texturas a cada quadro. Meça o consumo após trocar o elenco e após encerrar o combate.

## Corrija as pendências técnicas

1. Em `scripts/core/SelfTestRunner.gd`, art54_missing_assets_safe exige hoje que as poses e camadas de Rinne estejam ausentes. Substitua essa dependência por uma simulação local de recurso ausente. Teste também o caminho real com artes presentes, incluindo a identificação exata de ego_rinne e as cinco poses exibidas por herói. Não remova cobertura para obter aprovação.
2. Reproduza o aviso intermitente de AudioStreamWAV e AudioStreamPlaybackWAV relatado em `docs/VERIFICACAO_54.md`. Investigue a liberação de vozes em `scripts/core/AudioManager.gd`. Preserve o gerador aleatório privado. Repita dez processos de combate rápido com som ativo e examine os logs até o encerramento. Não oculte avisos nem confunda zero nós órfãos com ausência de objetos retidos.

## Critérios para encerrar

- Use perfis temporários exclusivos com APPDATA e LOCALAPPDATA isolados antes de abrir o jogo. Localize Godot 4.7.2 e execute --headless --self-test no projeto e no Windows exportado. A referência anterior é de 73 testes por ambiente, mais 29 cenários de reinício e 150 verificações em tools/qa_restart.ps1. Acrescente testes de regressão para a integração.
- Teste mão cheia, duplicatas, foco nas duas pontas, cancelamento, energia insuficiente, cliques rápidos, alvo eliminado, área, defesa, suporte, reembaralhamento, exaustão, Colapso, recuperação, interrupção por modal e golpe fatal. Compare o resultado lógico com a referência.
- Inspecione 960 × 540, 1280 × 720, 1600 × 720 e 1920 × 1080. Verifique em 30 e 60 FPS e nas velocidades de combate do jogo. Compare tempo médio, percentil 95, memória de texturas e chamadas de desenho antes e depois, mantendo as mesmas condições. Avalie também ataques consecutivos.
- Exporte Windows e APK de depuração em `build/Integracao55/`. Verifique a assinatura do APK. Informe separadamente o que foi testado em Android físico e o que foi simulado no desktop.
- Grave em `build/Integracao55/videos/` a comparação da mesma sequência em 5.4 e 5.5, os quatro protagonistas em repouso e ação, a Suprema real de Rinne, uma batalha completa sem cortes e Movimento Reduzido. Use áudio e identifique as sequências automatizadas.
- Salve em `docs/INTEGRACAO_55.md` o resumo das mudanças, evidências, testes, medições, arquivos efetivamente exibidos e limitações. Informe quais camadas foram restringidas, quais alternativas foram usadas e por quê.

Implemente, execute, inspecione e corrija. Não encerre apenas com planejamento. Se uma arte exigir retoque, preserve a original, documente o defeito com captura e continue a integração das demais. Ao final, forneça links locais para os pacotes, vídeos e relatório.
