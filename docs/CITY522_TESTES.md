# CITY522 — Testes

- Autoteste fonte: 126/126 (teste obsoleto de área segura substituído
  por `ref522_cover_fullscreen`: cover sem letterbox + foco alcançável
  em 960x540/1280x720/1080x720/2340x1080). Autoteste no EXE: ver
  `testes/selftest_windows522.json`.
- QA cidade: 25/25. QA navegação/cliques reais 522: 29/29 — 16/16
  distritos por eventos reais em 6 resoluções, roda, arraste, clique
  sob zoom+arraste, pinça por toques, teclado, lista, 6 funções,
  Esc + novos: interface antiga oculta, tela cheia cover, colisão de
  rótulos, limites de câmera/ultrawide, resize durante navegação,
  50 ciclos de interiores, cancelamento de transição, cliques
  rápidos, movimento reduzido, órfãos.
- QA expedição real: 12/12 por entrada buscando resultado natural e
  retorno à cidade; sem finish_run forçado/teleporte/estado direto e
  sem alterar dificuldade.
- Toque físico/Android: pendente sem aparelho (pinça por eventos de
  toque do viewport).
