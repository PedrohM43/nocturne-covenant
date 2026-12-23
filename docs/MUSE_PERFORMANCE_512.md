# PERFORMANCE 5.12 — comparativo com a 5.10

Método: `perf.gd` da auditoria independente, `--main-pack` nos executáveis,
1280×720, seed 52053, 240 quadros, 3 medições alternadas por versão, sem
conversão de vídeo simultânea. Saídas em `build/Muse512/performance/`.

| Versão | Média (ms) | P95 (ms) | P99 (ms) | Pico (ms) | Texturas | Draw calls | Órfãos |
|---|---|---|---|---|---|---|---|
| 5.10 #1 | 5,65 | 7,70 | 30,68 | 65,75 | 152 MB | 302,7 | 0 |
| 5.12 #1 | 5,96 | 7,94 | 25,36 | 49,28 | 152 MB | 301,8 | 0 |
| 5.10 #2 | 5,28 | 7,90 | 23,52 | 46,30 | 152 MB | 302,7 | 0 |
| 5.12 #2 | 5,46 | 7,54 | 25,36 | 49,88 | 152 MB | 301,8 | 0 |
| 5.10 #3 | 6,02 | 8,87 | 36,89 | 47,79 | 152 MB | 302,7 | 0 |
| 5.12 #3 | 5,54 | 7,61 | 26,48 | 46,33 | 152 MB | 301,8 | 0 |

Cenário dedicado `perf512` (mão cheia de 8, hover rápido, arrastar/cancelar,
inspeção, ativações, movimento interno): média 8,36 ms, P50 7,90, **P95
11,59 ms**, P99 15,87, pico 117,23 (primeiro uso/compilação), texturas
173,1 MB, órfãos 0.

Otimizações: qualidade do shader por estado (repouso sem camadas L1/L3),
sem SubViewport por carta, materiais duplicados só na inspeção, parâmetros
de shader só quando hover/arrastar/amounts ativos (preservado da 5.10).
P95 bem abaixo de 16,67 ms nas duas versões nesta rodada limpa; a auditoria
havia medido até 18,15 ms com validação paralela. Sem crescimento progressivo
observado; órfãos 0 em todos os cenários.

Status: IMPLEMENTADO E VALIDADO.
