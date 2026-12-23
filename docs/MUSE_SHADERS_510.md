# Shaders das Cartas — Fases 5.10/5.11

## `assets/fx/card_living_art.gdshader` (ilustração)
Preserva integralmente o grade de cor da 5.7 (exposure, gamma, midtone,
shadow, contraste, saturação, rolloff de highlights, desat, sheen, tint) e
adiciona, nesta ordem:
1. **Perspectiva projetiva** — `uv' = c + d/(1 + tilt·d)` com `tilt` vindo do
   cursor/estado; fora do quadro descarta (borda física aparece atrás).
2. **Parallax interno** — deslocamento proporcional à "profundidade" estimada
   pelo brilho da pintura (2–6 px), só no hover/showcase.
3. **Máscara de energia** — saturação × brilho × queda por distância ao foco
   medido da carta, atenuada no retângulo protegido (rosto/mão).
4. **Movimento localizado por modo** — BEAM (varredura), EMBER (deriva
   ascendente), FLAME (ondulação), WISP (fluxo lateral), ARCANE (órbita),
   ECHO (instabilidade), via ruído de valor barato e deslocamento UV apenas
   dentro da máscara.
5. **Pulso emissivo** apenas onde a pintura já tem energia + centelhas/motes
   internos limitados.
6. **Especular + Fresnel estilizado** respondendo ao tilt e ao estado.
7. **Dissolução de exaustão** — noise com limiar direcional e borda emissiva
   na cor do dono, sincronizada com a moldura.

Uniforms: `tilt`, `hover_amt`, `living_amt`, `mode`, `energy_col`, `focus`,
`protect_rect`, `flow`, `seed`, `dissolve_amt` (+ grade da 5.7).
Materiais são por carta (parâmetros próprios), shaders compartilhados; nada é
compilado no hover e nenhuma textura é criada por frame.

## `assets/fx/card_foil.gdshader` (moldura)
Mesma perspectiva da ilustração para a moldura acompanhar o plano; especular
metálico que viaja com o tilt; energia do dono percorrendo a ornamentação no
hover/showcase; dissolução compatível com a arte.

## `assets/fx/card_dissolve.gdshader` (reutilizável)
Dissolução genérica (noise, limiar direcional, borda emissiva) para qualquer
TextureRect; a exaustão da carta usa a dissolução integrada nos dois shaders
acima para arte e moldura dissolverem juntas.

## Custo
Sem SubViewport por carta, sem textura por frame, sem compilação repetitiva.
Arte elaborada (living máximo + partículas internas) é prioritária na carta em
hover/selecionada/ativa; em repouso o custo é o grade + máscara discreta.
Medições em `docs/MUSE_PERFORMANCE_510.md`.
