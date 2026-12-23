# NOCTURNE COVENANT — Fase 5.10: Reconstrução das Animações das Cartas

Cópia de trabalho: `C:\Users\King\Downloads\p1_MUSE_510` (base aprovada
`p1_MUSE_59` e original `p1` somente leitura, preservados).
Zero geração de imagens. Nenhuma regra de gameplay foi alterada: custos, dano,
cura, escudos, probabilidades, RNG, progressão, economia, saves e narrativa
permanecem os da 5.9. A apresentação é que foi reconstruída.

## O que mudou, em uso real

### Materialidade (10 camadas coordenadas)
Cada carta da mão é um objeto físico com: (1) sombra projetada que cresce,
desloca e clareia com a altura/inclinação; (2) espessura/borda escura com
filete metálico atrás da face; (3) base; (4) ilustração viva; (5) efeitos
internos da pintura; (6) moldura ornamental com foil; (7) reflexo especular
que viaja com a inclinação; (8) título sobre gradiente adaptativo; (9) custo
e indicadores; (10) anel de seleção/mira. Sombra e espessura são dois `Panel`
reutilizados por UID (`_card_shadow_by_uid`), sem nós novos por frame.

### Perspectiva 3D
Inclinação projetiva por shader (`card_living_art.gdshader` +
`card_foil.gdshader` compartilham a mesma matemática): a UV é corrigida por
`uv' = c + d / (1 + tilt·d)`, o que encurta o lado afastado e alonga o lado
próximo, como um plano real girando. O cursor normalizado sobre a carta comanda
o tilt (6–10° horizontal, 4–8° vertical por perfil), com resposta suavizada
assimétrica (~90 ms de ataque, ~170 ms de retorno). A região lógica do botão
não se move: o ponteiro nunca "perde" a carta. Parallax interno de 2–6 px
desloca só as regiões luminosas da pintura. Em toque, o hover é substituído
pela seleção com elevação e o toque longo de inspeção da 5.9 foi preservado.

### Compra
O baralho reage (pulso), a carta se desprende mostrando o verso, voa em curva
de Bézier com rotação 3D (flip), revela a face, desacelera com overshoot
(`ease_out_back`) e se acomoda enquanto as vizinhas reorganizam o leque.
Duração por dono (0,30–0,42 s), stagger de 75 ms entre cartas, som de papel/
metal ao comprar. Compra múltipla e mão cheia (8) validadas em QA.

### Mão e hover
Leque adaptativo de 1 até o máximo: curvatura, rotação individual e
profundidade por posição; repouso praticamente imóvel (sem todas balançando).
No hover a carta eleva (40–48 px por perfil), amplia 1,26–1,30× (contida pela
altura livre para nunca vazar da tela), vem para a frente, as vizinhas afastam,
a moldura acende na cor do dono, um reflexo diagonal atravessa a face, a arte
interna ativa e o herói dono ganha destaque. Entrada e saída têm tempos
assimétricos; varrer o cursor pela mão não pisca nem trava (validado no vídeo
03). Som de hover por perfil com cooldown de 0,22 s.

### Arrastar e soltar (clique preservado)
Pressionar e mover além de 14 px inicia o arrastar: a carta segue o cursor com
inércia, rotação pela velocidade (±13°), sombra elevada e rastro luminoso.
Cartas direcionadas mostram mira curva até o alvo com anéis pulsantes; área
destaca todos os inimigos vivos; defensivas destacam o herói dono. Soltar sobre
um inimigo joga nele; soltar acima da mão joga no alvo atual; soltar em outro
lugar cancela e a carta retorna sem consumir energia (teste
`ref510_card_nodes_drag_flight`). O clique que encerra o arrastar é suprimido:
clique simples continua jogando a carta como antes, sem duplicação.

### Ativação cinematográfica
A carta real (não uma miniatura) sobe da mão em apresentação breve
(0,17–0,27 s por perfil; +0,09 s para epifania/custo ≥3), com a arte viva no
máximo e a luz varrendo a moldura. Só então o herói é disparado e a carta voa
até o alvo com rastro de energia; a duração do voo é o tempo de contato da
sequência do herói (`Sequence59`/`CharacterExpressions.sequence_contact_time`),
de modo que carta, golpe, reação e número chegam juntos. Comuns são rápidas;
especiais e Supremas mantêm o peso próprio. Nenhum dano é aplicado duas vezes:
a lógica continua sendo a de `play_card` da 5.9, apenas a apresentação do
herói é adiada até o fim da apresentação da carta.

### Descarte × exaustão
Descarte: a carta real curva até a pilha, gira, mostra o verso após a metade,
encolhe e pousa. Exaustão: a carta sobe, instabiliza e se dissolve na própria
superfície (shader de noise com limiar direcional e borda emissiva na cor do
dono) soltando partículas, sem resíduo. São imediatamente distinguíveis
(vídeo 10). O descarte de fim de turno usa as cartas reais com stagger.

### Legibilidade
A auditoria da 5.9 apontou títulos lavados sobre arte clara (Guarda do Farol).
Correções: gradiente de título com alpha adaptativo por carta (luminância
medida da faixa do título nas 38 artes; Guarda do Farol recebe a faixa mais
forte, 0,92), contorno e sombra tipográfica reforçados, título afastado da
ornamentação da moldura e artes reextraídas em 2× das folhas-mestre existentes
(336×504 em vez de 168×252 — recorte técnico, sem gerar imagem), o que elimina
o borrão da carta ampliada. Sem camada escura global: a luminosidade da 5.7
foi preservada.

### Correção da derrota (auditoria 5.9)
Herois derrotados voltavam à pose de repouso antes da transição de tela
(quadros 52→67 da auditoria). Agora, enquanto `defeat_pending` estiver ativo
(ou `victory_delay > 0` na vitória), o quadro final da sequência é retido
(`CardMotionProfiles.hold_final_pose`), respeitando Movimento Reduzido.
Teste de regressão `ref510_defeat_victory_hold` e vídeo 14.

### Áudio
Compra, hover (por perfil), seleção, cancelamento, confirmação, ativação,
descarte, dissolução e impacto têm sons sincronizados reaproveitando o banco
existente, com cooldowns anti-repetição e respeito ao volume. Sem vazamentos
(órfãos = 0 nas medições QA).

## Arquitetura
- `scripts/ui/CardMotionProfiles.gd` — dados e matemática pura testável:
  perfis por herói/carta, modos vivos, foco/proteção, luminância de título,
  Bézier, curvas, tilt, perspectiva, leque, timing de compra, rotação de
  arrastar, limiar de dissolução, retenção de pose final.
- `assets/fx/card_living_art.gdshader` — perspectiva + arte viva + foil +
  dissolução da ilustração (preserva o grade de cor da 5.7).
- `assets/fx/card_foil.gdshader` — mesma perspectiva para a moldura, especular
  metálico e energia do dono na ornamentação.
- `assets/fx/card_dissolve.gdshader` — dissolução reutilizável (noise, limiar
  direcional, borda emissiva).
- `scripts/ui/BattleView.gd` — integração (mão, hover, arrastar, voo,
  showcase, descarte/exaustão, QA510). Sistemas estáveis não foram reescritos.
- `assets/cards_hi/` — 38 artes em 2× recortadas das folhas-mestre.

## Acessibilidade
Movimento Reduzido minimiza inclinação/deslocamento, desliga tremores e
partículas internas e preserva o feedback (vídeo 13). Velocidade de batalha
acelerada validada. Toque: seleção por toque e toque longo de inspeção
preservados da 5.9; áreas de toque inalteradas.

## Limitações conhecidas
- A perspectiva é projetiva por shader sobre um plano: convincente no uso,
  mas a espessura é uma borda deslocada, não geometria 3D real.
- O arrastar por toque usa o mesmo limiar do mouse; não foi validado em
  aparelho físico (APK nunca executado em device, como na 5.9).
- Cinco artes reserva (sem carta jogável no CardDB) receberam perfil e
  validação visual, mas não entram em partida.
