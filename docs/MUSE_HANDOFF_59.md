# NOCTURNE COVENANT — Fase 5.9 | Handoff (Muse)

**Cópia entregue:** `C:\Users\King\Downloads\p1_MUSE_59`
**Original:** `C:\Users\King\Downloads\p1` — preservado, somente leitura
durante toda a missão; saves reais não alterados (perfis QA isolados com
`APPDATA` redirecionado). Nenhuma imagem gerada; gameplay/balanceamento/RNG/
economia/progressão/narrativa intactos; Fase 6 não iniciada; nada publicado
externamente.

## O que foi entregue

- Integração completa dos 178 assets (136 WebP), sistema de sequências
  orientado por dados, 8 categorias de animação por herói ligadas a eventos
  reais, cartas com molduras/overlays/partículas/efeitos de ciclo, Supremas
  cinematográficas individuais. Detalhes: `MUSE_INTEGRACAO_59.md`,
  `MUSE_ANIMACOES_59.md`, `MUSE_ASSETS_59.md`, `MUSE_PERFORMANCE_59.md`.
- `build/Muse59/Windows/` — executável Windows funcional (`NocturneCovenant.exe` 353.570.264 bytes, autoteste do executável 89/89).
- `build/Muse59/Android/` — `NocturneCovenant.apk` debug 272.015.618 bytes, assinatura v2/v3 verificada, `com.kurogane.nocturnecovenant`, minSdk 24, targetSdk 36, arm64-v8a; não executado em aparelho físico.
- `build/Muse59/videos/` — 12 vídeos 1280×720/60 FPS com áudio:
  01_rinne, 02_kaelen, 03_sera, 04_vex, 05_animacoes_ataques,
  06_dano_defesa_conjuracao, 07_supremas, 08_cartas, 09_vitoria_derrota,
  10_combate_completo, 11_movimento_reduzido, 12_comparacao_original_muse
  (antes 5.7 × depois 5.9 lado a lado).
- `build/Muse59/evidencias/` — antes/depois/personagens/cartas/supremas/
  resolucoes (960×540, 1280×720, 1600×900, 1920×1080) + folhas de contato.
- `build/Muse59/testes/`, `build/Muse59/performance/`,
  `build/Muse59/relatorios/` (rastreabilidade dos 178, alinhamento).

## Testes

- Autoteste do projeto: **89/89** (83 anteriores preservados + 6 novos
  `ref59_*`), log sem ERROR/WARNING/SCRIPT ERROR/SHADER ERROR/Parse Error.
- Autoteste do executável Windows exportado: **89/89**.
- Persistência/reinicialização: `qa_restart.ps1` **29/29**, 0 falhas.
- Combates rápidos QA59: **10/10** concluídos (4 formações, órfãos 0, sem erros de log); velocidade acelerada 3× concluído sem erros.
- Fallback de assets ausentes, Movimento Reduzido, transições, cache limitado
  e prioridades cobertos pelos testes `ref59_*` e pelos cenários QA59/vídeos.
- Logs completos em `build/Muse59/testes/` inspecionados por
  ERROR/SCRIPT ERROR/SHADER ERROR/WARNING/Parse Error/Compile Error.

## Arquivos modificados/criados (código)

Criados: `scripts/ui/Sequence59.gd` (+ `.uid` gerado pelo editor),
`tools/qa59_integrate_assets.py`, `tools/qa59_fix_imports.py`,
`docs/MUSE_*_59.md`, assets em `assets/portraits/motion/<cid>/seq/`,
`assets/ui/cards59/`, `assets/fx/cards59/`, entregáveis em `build/Muse59/`.
Modificados: `scripts/ui/BattleView.gd`, `scripts/ui/CharacterExpressions.gd`,
`scripts/ui/CharacterPresentation.gd`, `scripts/ui/MainMenu.gd`,
`scripts/core/GameState.gd`, `scripts/core/SelfTestRunner.gd` (+6 testes),
`project.godot` (importer_defaults VRAM/mipmaps).

## Limitações e pendências reais

- Android nunca executado em aparelho físico (pendência herdada); toque
  longo, VRAM e fluidez em dispositivo real seguem por validar.
- Ressalvas artísticas herdadas dos assets (Sera vitória/derrota próximas,
  Vex derrota como exaustão sentada, efeitos de carta de arte-ápice única).
- Disco C: com pouco espaço livre durante a missão; vídeos em bitrate
  moderado (CRF 20) e AVI brutos apagados após conversão.
- Memória de texturas ~177–183 MB no cenário de performance (antes ~130 MB); executável/APK maiores que os da 5.7/5.8 (353,6 MB / 272,0 MB vs. 240,7 MB / 165,2 MB) pelo conteúdo novo residente no pacote.

## Recomendações

1. Auditoria independente comparando `p1` × `p1_MUSE_59` (vídeo 12 e
   evidências antes/depois como ponto de partida).
2. Teste físico Android e, se aprovado, keystore de release própria.
3. Considerar poses adicionais só com nova rodada de arte aprovada.
4. Só então iniciar a Fase 6.
