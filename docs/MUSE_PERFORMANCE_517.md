# Performance 5.15 × 5.17
Mesmo cenário perf515/perf517, 1280x720, vsync off, 3 alternadas, dados brutos CSV+JSON em build/Muse517/performance.
Carga CPU registrada: 60% início, 22% fim (variável; outro trabalho no PC).
P95 por segmento: 5.15 3,53–7,42 ms; 5.17 2,88–7,04 ms — todos muito abaixo de 16,67 ms neste ambiente; médias 5.17 iguais ou melhores na maioria dos segmentos. Texturas 5.17 +4–14 MB (mais cartas/quadros). Órfãos 0.
Conclusão: o P95 de 24–27 ms da auditoria 5.15 era dominado por carga externa; otimizações 5.15.1 reduzem custo secundário sem sacrificar arte.
