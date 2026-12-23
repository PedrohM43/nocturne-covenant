# PERFORMANCE 518
Método: perf518/perf517, mesmo computador/resolução 1280x720/renderer gl_compatibility/seed/equipe, VSync desativado, 3 rodadas alternadas, dados brutos CSV+JSON em build/Muse518/performance (2940 quadros/rodada 5.18, 1860 5.17). Sem headless/Movie Maker como FPS.
Resultados (P95 ms, rodadas 1/2/3; carga externa variável afetou ambas nas primeiras rodadas):
- Repouso 4 pilotos: 5.18 8,77/8,04/5,51 vs 5.17 8,18/5,25/6,85.
- Hover: 10,39/9,71/6,86 vs 9,47/7,77/7,39. Inspeção: 10,63/9,22/6,38 vs 9,53/7,69/5,74.
- Jogadas/transferência: 10,81/9,27/6,65 vs 9,49/8,13/5,91. Suprema: 14,17/10,83/8,14 vs 11,56/7,90/6,84.
- Cenários novos 5.18: mão 8 animadas P95 11,97/9,33/6,56; hover rápido 13,17/9,80/8,47; sinergia 19,52/11,54/13,01; movimento reduzido 10,33/5,45/6,37.
- Órfãos 0 em todos os segmentos. Texturas: 186 MB (pilotos, +4 vs 5.17) até ~230 MB após sinergia com mais cartas em cache (cache LRU 192, preload seletivo).
Leitura: custo comparável ao da 5.17 com 18 cartas animadas a mais; sem regressão significativa consistente; repetir em PC ocioso para FPS absoluto.
