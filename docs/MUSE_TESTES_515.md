# Fase 5.15 — Testes

- Autoteste fonte: 106/106 (102 anteriores preservados + 4 novos ref515:
  camadas/máscaras/blends por load, 24 componentes de energia, 32 quadros
  novos nas sequências, fallback de recurso ausente). Logs sem SCRIPT/SHADER
  ERROR. JSON em build/Muse515/testes/selftest_515.json.
- Interações por eventos reais do viewport (qa515_interact): 5/5 — hold
  modal não joga, encerrar turno bloqueado na inspeção, Esc fecha e primeiro
  clique joga, clique fecha, soltar sobre HUD cancela sem consumir.
- Batalhas completas (qa515_battles): 12/12 com battle_over=true — 10 normais
  (seeds 51500-52841, esquadrões variados, Epifanias resolvidas, Supremas,
  múltiplos alvos, inspeção repetida), 1 derrota real, 1 prolongada
  (20 cartas, 6 Supremas, 5 turnos). Órfãos 0. Log completo inspecionado.
- Luminância comparável à auditoria (inspeção, recorte x17-44% y26-90%,
  % <20/255): Vex 86,1% (5.14) → 28,8% (5.15); Kaelen média do quadro
  24,0 → 25,6 com lâmina legível; Sera near-white 0,02%.
- Resoluções 960x540/1280x720/1600x900/1920x1080 + proporção móvel 1080x720
  em evidencias/resolucoes; 38 artes verificadas (all38).
