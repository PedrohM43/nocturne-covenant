# NOCTURNE COVENANT — Fase 5.9 | Performance (Muse)

## Antes (baseline documentado 5.7/5.8)

Fonte: `docs/HANDOFF_58.md` e `docs/REFINAMENTO_57.md` §4 — 3 execuções,
1280×720, RTX 3060, VSync desligado, roteiro `perf_acoes_54.gd`, semente
52053, 240 quadros, `--main-pack`:

- Média **5,98–6,10 ms**; **P95 7,84–8,84 ms**; máximo 31,50–62,13 ms.
- Memória de texturas **130 MB**; 0 nós órfãos; 164–167 FPS médios.
- Auditoria independente citada no briefing da 5.9: ~132 MB de texturas,
  P95 11,55–13,59 ms, maior pico 51,29 ms (metodologia distinta).

## Depois (5.9)

Método: cenário QA59 `perf` determinístico (semente 59059, VSync desligado,
1280×720, squad rinne/kaelen/sera; ataques, Suprema, dano ao esquadrão,
compra de cartas), 3 execuções, tempos de quadro medidos no processo,
texturas/draw calls/órfãos via monitores `Performance`. Brutos em
`build/Muse59/performance/perf59_run{1,2,3}.json|log`.

| Execução | Média | P50 | P95 | P99 | Máximo | Texturas | Draw calls | Órfãos |
|---|---|---|---|---|---|---|---|---|
| 1 | 3,31 ms | 3,13 | **4,56** | 5,78 | 35,25 | 183,3 MB | 336 | 0 |
| 2 | 3,27 ms | 3,01 | **4,82** | 6,41 | 33,28 | 182,2 MB | 302 | 0 |
| 3 | 3,46 ms | 3,23 | **5,12** | 6,41 | 43,89 | 176,6 MB | 351 | 0 |

Quadros medidos por execução: 3.223 / 3.270 / 3.077 (11 s sem VSync).
Cache de quadros de sequência ao fim: 23 / 28 / 14 (teto 56).

## Leitura

- **P95 4,56–5,12 ms**, bem abaixo da meta de 16,67 ms e sem regressão de
  frame time perceptível. A comparação direta com o baseline 5.7/5.8 é
  limitada por metodologia distinta (roteiro, nº de quadros e binário), mas
  não há sinal de piora: média e P95 menores, máximos na mesma ordem
  (33–44 ms vs. 31–62 ms), 0 órfãos nas três execuções.
- **Memória de texturas subiu de ~130 MB para 176,6–183,3 MB** no cenário
  exercitado (ataques de 2 heróis, Suprema, dano, compra). É o custo dos
  quadros/molduras/overlays/folhas novos residentes em cache. Sem a
  compressão VRAM aplicada aos 136 assets, o aumento seria muito maior.
  Recomendação futura: reduzir resolução de molduras/overlays/folhas de
  efeito (exibidos pequenos) se o orçamento Android exigir, medindo de novo.
- Draw calls 302–351 no quadro final do cenário (sem baseline comparável
  documentado).

## Medidas de contenção aplicadas

- Texturas sob demanda + cache LRU de quadros de sequência (teto 56);
  nenhuma pré-carga dos 108 quadros.
- Compressão VRAM (BPTC/ASTC) + mipmaps nos 136 assets novos.
- Spritesheets para efeitos de carta (6 folhas em vez de 48 texturas).
- Partículas texturizadas com teto (pool simples, sem emissão em repouso;
  Movimento Reduzido não emite).
- Materiais/overlays de carta em cache por caminho/dono.

## Limitações da medição

- Desktop RTX 3060 apenas; Android físico nunca executado (pendência antiga).
- Memória reportada é de texturas (`RENDER_TEXTURE_MEM_USED`), não VRAM total
  nem RAM do processo.
- Vídeos `--write-movie` não servem para frame time (custo de codificação);
  neles, o custo de renderização reportado pela engine é a referência
  complementar registrada nos logs QA59.
