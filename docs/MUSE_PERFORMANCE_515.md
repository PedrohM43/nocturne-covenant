# Fase 5.15 — Performance (dados brutos em build/Muse515/performance)

Método: tools/perf515.gd, mesmo cenário nas duas versões (mão com as 4
pilotos, hover, inspeção, jogadas/transferência, Suprema, fim de turno),
1280x720, gl_compatibility, vsync desligado, 3 execuções alternadas
5.14/5.15, tempos de quadro brutos (1860/execução) em JSON. Nunca Movie
Maker como FPS. Condições reais: CPU do PC variou durante a missão por carga
alheia (91% numa primeira bateria descartada, 27% no início da bateria
válida); os números abaixo são da bateria válida e devem ser lidos com essa
variância — a comparação alternada mitiga o viés.

| versão | frame médio (3 exec.) | P95 geral | draw calls repouso | texturas fim | órfãos |
|---|---|---|---|---|---|
| 5.14 | 17,79 / 13,18 / 14,97 ms | 27,36 / 22,05 / 24,86 ms | 309 | 200 MB | 0 |
| 5.15 | 14,59 / 13,81 / 14,56 ms | 24,06 / 24,11 / 26,90 ms | 289 | 206-208 MB | 0 |

Leitura: frame médio comparável ou melhor na 5.15 (compositor em passe único
reduziu draw calls 309→289), P95 dentro da variância, texturas +6-8 MB
(quadros novos + glints), memória estática igual (~66 MB), órfãos 0.
Picos de inspeção/Suprema por segmento nos JSON brutos.
