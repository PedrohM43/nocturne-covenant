# CARTAS 5.12 — interação, apresentação, física

## Bugs da auditoria 5.10 — corrigidos e validados
- **5.1 Clique perdido após cancelar** — causa: `_input` consumia a liberação
  do arraste (`set_input_as_handled`), o Button nunca recebia `button_up` e
  ficava pressionado; o clique seguinte era perdido. Correção: a liberação
  chega ao Button, `pressed` é suprimido uma única vez por
  `_drag_consumed_click`, e botões vizinhos (Encerrar Turno, inimigos, Ego,
  Guia, velocidade, pilhas) têm guarda anti-clique-fantasma.
  Evidência: `click2.gd` da auditoria — cancelar 9/3/56, **primeiro clique
  joga** 8/2/48. `tools/qa512_bugs.gd` 7/7 com eventos reais do viewport.
- **5.2 Uso acidental** — zonas válidas explícitas desenhadas durante o
  arraste: direcionada só confirma sobre inimigo válido; área sobre a zona
  dos inimigos; defensiva/suporte sobre a zona do esquadrão. HUD, vazio e
  bordas cancelam. Evidência: `empty.gd` soltar em (560,80) mantém 9/3/56.
- **5.3 Carta fora da tela** — centro visual limitado à área segura
  considerando escala/rotação (`clamp_drag_center`); cursor lógico livre.

## Máquina de estados
`CardInteractionController`: IDLE→HOVER→PRESSED→DRAGGING→CONFIRMED/CANCELLED→IDLE,
classificação pura de zonas e clamp testáveis isolados.

## Apresentação
Ilustração protagonista: hover mostra só faixa-resumo compacta (~24% da
altura, 2 linhas); descrição integral e prévia numérica saíram da carta.
Inspeção ampliada (`CardInspectionView`, clique direito/toque longo/tecla I):
arte hi-res, painel lateral com descrição completa + prévia, fundo escurecido,
movimento interno máximo, fecha com clique/Esc.

## Física
`CardPhysics`: mola amortecida posição/rotação (substeps 240 Hz, independente
de FPS); arrastar firme (340/0.92), hover (210/0.86), retorno (150/0.88);
Movimento Reduzido usa resposta crítica contida. Snap em dt grande preserva
o leque de 8 cartas.

## Ativação
Showcase concentra energia no foco da ilustração (`activation_amt`), curva de
transferência carta→personagem com orbe de energia, voo sincronizado ao
contato via Sequence59 (inalterado).

Status: IMPLEMENTADO E VALIDADO (autoteste 99/99, bugs 7/7, vídeos 07/08/09/14).
