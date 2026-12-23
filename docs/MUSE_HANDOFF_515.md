# Fase 5.15 — Handoff

Cópia jogável: p1_MUSE_515 (de p1_MUSE_514). Originais novos:
NC_ASSETS_515. Entrega: build/Muse515/{Windows,Android,videos,evidencias,
performance,testes,relatorios}. Versões anteriores e p1 preservados; saves
reais intocados (perfis isolados em build/Muse515/testes/profile515).

Arquivos modificados: scripts/ui/CardLayeredArt.gd (reescrito),
CardLayerProfile.gd (perfis/luz/glints), BattleView.gd (transferência 6
componentes, cenários QA 5.15, guarda de validade), Sequence59.gd
(in-betweens MID515), scripts/core/SelfTestRunner.gd (ref515),
assets/fx/card_living515.gdshader (novo), 2 glints WebP, 32 quadros seq515
WebP, tools/qa515_*.gd, tools/perf515.gd, tools/record515.ps1,
tools/export515.ps1. Gameplay/balanceamento/RNG/economia/narrativa intactos.

Para o auditor (Codex): rode o autoteste no EXE e na fonte (106/106),
qa515_battles (12/12, logs limpos), qa515_interact (5/5), compare os vídeos
01/05 com a 5.14, confira os JSON brutos em performance/ e as folhas de
contato em evidencias/personagens. Reprodução: Godot 4.7.2 console,
--path p1_MUSE_515 com APPDATA isolado; scripts em tools/.
