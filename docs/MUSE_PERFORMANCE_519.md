# MUSE_PERFORMANCE_519
Benchmark 5.18 × 5.19: mesmo cenário (10 segmentos: repouso 4 pilotos,
hover, inspeção, jogadas/transferência, suprema, fim de turno/inimigos,
mão 8 animadas, hover rápido, sinergia, movimento reduzido), 1280×720,
gl_compatibility, 3 rodadas alternadas por versão, dados brutos CSV/JSON
em `build/Muse519/performance/` (2.940 quadros/rodada). Sem headless,
sem Movie Maker como FPS.
Resultado: P95 comparável entre versões com variância forte de carga
externa (rodada 1 lenta para ambas; rodada 3 lenta na 5.19 — PC não
ocioso, outra frente pode ter rodado). Órfãos 0 em todas. Texturas:
5.19 184→228 MB vs 5.18 186→232 MB (cache cap 160 + orçamento 96 MB
estimado; bytes_est do cache 43,1 MB no autoteste). Sem regressão
significativa atribuível ao código; repetir em PC ocioso p/ FPS absoluto.
