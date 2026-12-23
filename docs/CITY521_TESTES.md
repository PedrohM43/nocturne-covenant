# CITY521 — Testes

- Autoteste fonte: **123/123** (120 preservados da 5.19 + 3 `ref521`:
  distritos/mapeamento/fallback, câmera dentro do mundo, qualidade/áudio).
- QA da cidade (`tools/qa_city521.tscn`): **25/25** — entrada, 16
  distritos, arte do manifesto, zoom/arraste/pinça simulada, retorno à
  visão geral, 6 interiores funcionais, ambiental sem botão falso,
  **50 transições mapa↔interior**, cliques rápidos, cancelamento Esc,
  abas existentes (personagens/praça/construir/esquadrão), presente e
  construção operacionais, retorno de expedição concluída, 4 níveis de
  qualidade, movimento reduzido, resize nas 6 resoluções, tour de
  navegação prolongada, persistência de save.
- Capturas: antes (5.19), depois (mestre e camadas), interior e as 6
  resoluções (960×540, 1280×720, 1600×900, 1920×1080, 1080×720,
  2340×1080) em `build/City521/evidencias/`.
- Vídeos: 22 nomeados em `build/City521/videos/` com contact sheets;
  comparação contém segmento real da 5.19 + segmento real da 5.21;
  retorno mostra expedição concluída voltando à cidade.
- Exportação testada no EXE (autoteste) e assinatura do APK verificada.
  Android físico não validado (sem aparelho autorizado).

## Refresh dos 4 interiores (2026-12-16)
- Autoteste fonte 123/123 e QA da cidade 25/25 (órfãos 0) após a
  atualização; autoteste no EXE reexportado 123/123; apksigner verify
  do APK OK (v2+v3). Capturas reais dos 4 interiores inspecionadas em
  build/City521/evidencias/refresh_interiores_*.png; capturas do EXE
  (refresh_exe_*) pixel-idênticas às da fonte.
