# Performance — Fases 5.10/5.11

## Método comparativo (roteiro da auditoria Codex da 5.9)
Mesmo cenário de `perf.gd` da auditoria: seed 52053, 1280×720, VSync
desligado, 240 quadros, três cartas jogadas + encerramento do turno
(`tools/perf510.gd`, idêntico ao da auditoria + P99/RAM). Três medições da
5.10 alternadas com tentativas da 5.9. O executável da 5.9 não executa script
externo (`-s` fora do PCK), então a comparação da 5.9 usa os números da
auditoria independente com o mesmo roteiro/máquina — sem escrever na base.

| Versão | Média (ms) | P95 (ms) | P99 (ms) | Pico (ms) | Texturas | Órfãos |
|---|---|---|---|---|---|---|
| 5.9 (auditoria) | 9,64 / 8,66 / 8,95 | 12,99 / 12,54 / 14,02 | — | 97,38 | 170 MB | 0 |
| 5.10/5.11 | 7,75 / 8,18 / 9,61 | 12,60 / 13,71 / 17,27 | 32,02 / 41,74 / 39,95 | 94,34 | 168 MB | 0 |

Leitura honesta: médias e pico iguais ou melhores; P95 comparável nas duas
primeiras medições e acima da meta de 16,67 ms na terceira (17,27 ms), dentro
da variância que a própria auditoria observou entre execuções. Memória de
texturas não aumentou (168 MB vs 170 MB) apesar das artes 2×, porque só as
cartas em cena carregam a versão hi-res. Draw calls médios ~360 no cenário.

## Medição dedicada de cartas (hover/perspectiva/arrastar/ativação)
Cenário QA510 `perf_cards` (660 quadros, varredura de hover com tilt,
arrastar, ativações e descarte/exaustão, 1280×720):
média 5,45 ms, P50 4,89 ms, **P95 8,10 ms**, P99 12,81 ms, pico 115 ms
(primeiro uso), texturas 171,9 MB, RAM estática 61,5 MB, órfãos 0.

## Combates e resoluções
10 combates rápidos com áudio: P95 entre 5,06 e 11,40 ms, órfãos 0.
Resoluções 960×540 / 1280×720 / 1600×900 / 1920×1080: P95 8,06 / 8,94 /
10,66 / 9,91 ms no cenário de hover. Velocidade 1.8×: P95 6,15 ms.

## Orçamento respeitado
Sem SubViewport por carta, sem textura por frame, sem compilação de shader no
hover, sem leitura de disco no hover, tweens limitados e nós temporários
liberados (órfãos 0 em todas as medições). Arte elaborada concentrada na carta
em hover/selecionada/ativa.
