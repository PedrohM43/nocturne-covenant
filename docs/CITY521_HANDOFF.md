# CITY521 — Handoff

- Base preservada: `01 Atual/p1_MUSE_519`. Trabalho: `01 Atual/p1_CITY_521`.
  Entrega: `p1_CITY_521/build/City521/{Windows,Android,videos,evidencias,
  performance,testes,relatorios,manifest}`.
- Para atualizar assets do Muse: `powershell -ExecutionPolicy Bypass
  -File tools/city521_import_assets.ps1`, depois importar o projeto.
- QA: `res://tools/qa_city521.tscn` (25 verificações). Benchmark:
  `res://tools/perf_city521.tscn`. Vídeos: `tools/record_city521.ps1`.
  Exportação: `tools/export_city521.ps1`.
- CLI úteis: `--city-district=<id>`, `--city-quality=alto|medio|baixo|reduzido`.
- Não implementar Fase 6 sem autorização; não tornar cartas reserva
  jogáveis; menores só na história.
- Refresh 2026-12-16: 4 interiores editados integrados e builds
  reexportados (EXE SHA-256 6B08A922...F863D, APK BEB143E6...50FEE).
  Evidências refresh_interiores_*/refresh_exe_* em evidencias/;
  logs *_refresh em testes/. Próxima rodada: conjuntos 06/07/08/09/
  10/11/04 substituindo desenhos em código.
