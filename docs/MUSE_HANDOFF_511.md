# Handoff — Fases 5.10/5.11 (Cartas Vivas)

## Onde está
- Cópia entregue: `C:\Users\King\Downloads\p1_MUSE_510`
- Base aprovada somente leitura: `C:\Users\King\Downloads\p1_MUSE_59`
- Original somente leitura: `C:\Users\King\Downloads\p1`
- Entregáveis: `build/Muse510/{Windows,Android,evidencias,videos,performance,testes,relatorios}`
- Documentação: `docs/MUSE_CARTAS_510.md`, `MUSE_LIVING_ART_511.md`,
  `MUSE_SHADERS_510.md`, `MUSE_PERFORMANCE_510.md`, este handoff.

## Como rodar / validar
- Jogar: `build/Muse510/Windows/NocturneCovenant.exe`
- Autoteste do projeto: `tools/run510.ps1 -Mode selftest` (94/94)
- Vídeos QA: `tools/record510.ps1` (14 vídeos em `build/Muse510/videos`)
- QA complementar: `tools/qa510_extra.ps1` (resoluções, mão 8, 38 cartas,
  perf de cartas, velocidade, 10 combates)
- Performance comparativa: `tools/perf510.ps1`
- Exports: `tools/export510.ps1`
- Cenários QA510: `--qa510=pilot_rinne|pilot_kaelen|pilot_sera|pilot_vex|draw|hover3d|drag|activation|discard_exhaust|sync|combat|reduced|victory_defeat|perf_cards|hand8|all38|idle`
  com `--qa510-out=` e `--qa510-shots=`, sempre com perfil isolado.

## O que foi entregue
Materialidade em 10 camadas, perspectiva 3D por shader seguindo o cursor,
compra com verso/Bézier/overshoot, leque adaptativo, hover premium com arte
interna ativa e dono destacado, arrastar-e-soltar com mira curva preservando o
clique, ativação com showcase da carta real sincronizada ao contato da
sequência do herói, descarte curvo com verso × exaustão por dissolução shader,
ilustrações vivas localizadas por identidade (Rinne/Kaelen/Sera/Vex/sinergia/
eco) nas 38 artes, legibilidade adaptativa de título, artes 2× das mestres,
correção da retenção da pose de derrota/vitória, áudio sincronizado,
Movimento Reduzido e velocidade preservados.

## Testes reais
- Autoteste projeto 94/94 e executável Windows 94/94 (89 da 5.9 preservados
  + 5 `ref510_*`; dois testes antigos tiveram só os passos de tempo adaptados
  à nova duração showcase+voo, asserções inalteradas).
- Reinicialização/persistência 29/29, 10 combates com áudio, batalhas
  consecutivas nos cenários QA, órfãos 0 em todas as medições.
- 14 vídeos 1280×720/60 FPS com áudio, cada um demonstrando sua interação.
- EXE Windows e APK Android debug assinado gerados; APK nunca executado em
  aparelho físico (validar antes de distribuir, como na 5.9).

## Limitações e pendências reais
- P95 comparativo teve uma medição em 17,27 ms (meta 16,67); média/pico
  iguais ou melhores que a 5.9 e medição dedicada de cartas em 8,10 ms.
- Perspectiva é projetiva por shader; espessura é borda deslocada, não 3D real.
- Arrastar por toque não validado em aparelho físico.
- 5 artes reserva têm perfil/validação, mas não são cartas jogáveis.
- Nenhuma arte nova foi gerada; camadas pintadas separadas seriam um ganho
  futuro opcional (documentado em MUSE_LIVING_ART_511.md).
- Fase 6 não iniciada. Gameplay/balanceamento/RNG/economia/saves intactos.
