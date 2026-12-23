# CITY5211 — Testes

- Autoteste fonte: 126/126 (123 anteriores + 3 ref5211: polígonos/
  ícones/sequências, área segura, sem assets mortos).
- QA cidade (5.21B): 25/25, órfãos 0.
- QA cliques reais (novo): 18/18 — 16/16 distritos clicados por
  eventos reais do viewport em 960×540, 1280×720, 1600×900,
  1920×1080, 1080×720 e 2340×1080 (janela), roda, arraste, clique
  sob zoom+arraste, pinça por toques, teclado, lista, 6 funções
  abrindo a aba correta, ambientais sem botão falso, Esc.
- QA expedição real (novo): 12/12 por entrada — Muralhas (polígono)
  → interior → formação → Entrar na Espiral → nó do mapa → batalha
  jogada por entrada (cartas, Epifania, recompensa) até resultado
  natural → recuo confirmado → resumo → Retornar à Cidade-Farol →
  mapa aberto. Save antes/depois registrado no JSON (ciclo 1→2,
  salas 1, Cinzas 45→55, runs_completed 0→1). Nenhum finish_run
  forçado, vitória forçada, teleporte ou troca direta de estado.
- Gravador: diretor na raiz da árvore sobrevive às trocas de cena;
  _wait protegido contra árvore nula (erro do cenário 18 corrigido).
- Toque físico/Android: pendente sem aparelho (pinça por eventos de
  toque sintéticos do viewport, não gesto físico).
