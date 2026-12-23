# Fase 5.15 — Shaders

Novo: `assets/fx/card_living515.gdshader` — compositor multicamadas em passe
único para as 4 cartas piloto. Uniforms por camada (até 11): textura, blend
(0 alpha, 1 additive com teto suave, 2 screen real `1-(1-a)(1-b)`,
3 multiply ponderado por alpha, 4 emission gated pela máscara), opacidade,
profundidade, parallax, velocidade, fase, curva de pulso e intensidade.
Máscaras: luz localizada (cor/origem/força por piloto), emissão e depth
(deslocamento UV interno). Compressão suave de highlights (joelho 0,86)
evita estouro. `u_time` próprio permite congelar no movimento reduzido.
Compatível com gl_compatibility (Windows/Android), sem backbuffer.

Os shaders 5.14 (`card_layer_composite`, `card_depth_parallax`,
`card_energy_layer`, `card_light_response`) permanecem no projeto para as
demais cartas/compatibilidade; as pilotos usam o compositor 5.15.
Compilação validada nos logs (zero SHADER ERROR) e no autoteste ref515.
