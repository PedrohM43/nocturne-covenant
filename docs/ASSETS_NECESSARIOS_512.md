# ASSETS NECESSÁRIOS — Fase 5.12 (inventário futuro)

Nenhum asset pago foi gerado nesta fase. Os itens abaixo são os que o código
não consegue separar com qualidade suficiente das pinturas existentes; cada um
é opcional e só deve ser produzido se o Pedro aprovar uma rodada futura.

## 1. Sera — Chama do Véu (`sera_veil_flame`) — prioridade alta
- Original: `assets/cards_hi/sera_veil_flame.webp` (336×504).
- Problema: a chama violeta está pintada sobre a mão; línguas de fogo
  totalmente independentes exigiriam recorte com reconstrução do fundo atrás
  da chama, impossível sem inventar detalhe.
- Camada necessária: chama violeta isolada com alpha + fundo reconstruído sem
  a chama (mão e véu intactos).
- Dimensão/formato: 672×1008 PNG com transparência, mesmo enquadramento.
- Movimento pretendido: línguas subindo com velocidades próprias, energia
  acumulando sobre a mão estável.
- Prompt futuro: "dark gothic anime painting, violet magical flame tongues
  rising from an open hand, isolated on transparent background, same framing
  and palette as reference, no hand, no face, painterly, soft glow".

## 2. Rinne — Guarda do Farol (`rinne_beacon_guard`) — prioridade média
- Original: `assets/cards_hi/rinne_beacon_guard.webp`.
- Problema: arquitetura do fundo e escudo compartilham bordas; parallax
  profundo real pediria fundo sem personagem.
- Camada: fundo arquitetônico reconstruído + máscara emissiva do escudo.
- 672×1008 PNG; fundo opaco, máscara em tons de cinza.
- Movimento: névoa entre arcos, luz viajando no metal.
- Prompt: "gothic cathedral interior background painting, mist, cold light
  shafts, no characters, dark fantasy anime style, same palette as reference".

## 3. Kaelen — Golpe de Ferro (`kaelen_iron_slash`) — prioridade média
- Original: `assets/cards_hi/kaelen_iron_slash.webp`.
- Problema: brasas pintadas estão fundidas à lâmina; trajetórias totalmente
  livres pediriam camada de brasas/fumaça separada.
- Camada: fumaça carmesim transparente + brasas isoladas.
- 672×1008 PNG com alpha.
- Prompt: "crimson smoke wisps and glowing embers on transparent background,
  dark fantasy painterly, no weapon, no character".

## 4. Vex — Adaga Sorrateira (`vex_quick_dagger`) — prioridade média
- Original: `assets/cards_hi/vex_quick_dagger.webp`.
- Problema: fumaça espectral mistura-se ao fundo; dissipação de bordas real
  pediria véu separado.
- Camada: véu espectral transparente + fragmentos suspensos.
- 672×1008 PNG com alpha.
- Prompt: "spectral teal-violet smoke veil and floating shards on transparent
  background, dark gothic anime painting, no character".

## 5. Quadros intermediários de personagem — prioridade baixa
- Originais: 108 quadros em `assets/anim/`.
- Problema: algumas transições repouso→ataque ainda dependem de suavização de
  transform; quadros desenhados intermediários dariam continuidade total.
- Camada: 1 quadro intermediário por herói nas categorias attack/cast.
- Mesmo canvas/formato das folhas atuais, alpha.
- Prompt por herói a definir com a folha de referência do personagem.

## O que o código já resolve (não pedir geração)
- Movimento interno localizado das 38 artes (máscaras medidas + shader em
  camadas), partículas, reflexos, pulsação, concentração na ativação,
  inspeção ampliada, física das cartas e zonas de soltura.
