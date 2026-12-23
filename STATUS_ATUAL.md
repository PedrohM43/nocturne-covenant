# STATUS ATUAL — NOCTURNE COVENANT

Fase 5.93.1 (Estabilidade, Integridade dos Saves e Correções Críticas)
CONCLUÍDA e parada para revisão do Pedro. Branch local
`fase5931-estabilidade` (base `3aa91e6`, 5.93); merge é decisão do Pedro.
Não retomar modo contínuo nem iniciar 5.94 sem ordem dele.

- Saves: identidade de campanha (backup nunca ressuscita campanha
  apagada), Novo Jogo transacional, validação reforçada com quarentena,
  versão futura protegida, nenhuma falha de gravação ignorada
  (rollback + mensagem + retry seguro).
- Transações exatamente uma vez (loja/evento/fogueira/recompensa/
  epifania/cidade/Ato 2/menu); recuo em sala não concluída desfaz
  ganhos dela; textos D08–D11 e descrições de cartas/Supremas fiéis.
- Inspeção: causa do 37/38 era espera fixa do teste; mão 38/38 em
  cinco execuções consecutivas; inspeção teclado/mouse/toque 3/3.
- Testes: autoteste 128/128 fonte e EXE; cidade 17/25/29; expedição
  12/12; saves 15/15 + 34/34; transações 12/12; estabilidade 30 ciclos
  sem crescimento (órfãos 0). Progressão: vitória/derrota/recuos/
  retomar/quatro trios por interfaces reais.
- Builds em `build\Fase5931` (EXE 876.388.472 B SHA-256 78C0E053…8259;
  APK 794.357.367 B SHA-256 754B034A…DA5, apksigner v2+v3); 10
  relatórios em `build\Fase5931\relatorios`; vídeo 1280×720/60 por probe.
- Obsidian: 12 notas em `C:\King\Codex\Nocturne Covenant\` + bloco
  manual no Chat 02 (vínculo original preservado).
- Pendências/decisões: alternativa do D03, sinergia com dono ausente,
  relíquias de chefe fora do chefe, balanceamento, merge, 5.94,
  Android físico/toque, arte do Poço/poses, Cais Baixo ultrawide.
