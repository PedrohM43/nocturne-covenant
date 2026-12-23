# Relatório — P0 de persistência e P1 de prévia (2026-12-13)

Base auditada: `f975a34`. Entrega local, sem push e sem substituir builds.
Este documento não altera `docs/ANALISE_NOCTURNE.md` nem `docs/PROMPT_MELHORIAS.md`.

## Resultado por item

| # | Reprovação na auditoria | Antes (base `f975a34`) | Depois (esta entrega) | Evidência |
|---|---|---|---|---|
| P0 1 | Salvar opções no menu apagava a expedição pendente | `save_game()` com `run_active=false` gravava `run` vazio; Continuar sumia | `_persisted_run()` devolve `run_resume` quando a run não está ativa; salvar opções preserva o checkpoint | `options_save`, `reopen_resume`, `reopen_again`: PV 97, seed e nó `f1_n0` e deck 15 iguais em três aberturas |
| P0 2 | Backup não recuperava principal ausente/inválido; falha de gravação silenciosa | Principal ruim podia virar save novo ou ser sobrescrito; `.bak` não era promovido; erro só no console | Principal inválido é isolado em `.corrupt-<data>`, backup validado restaura o principal, backup é preservado; `.tmp` validado é adotado sem principal/backup; falha de promoção preenche `save_error` e mantém o principal byte a byte | `backup_recover` (ciclo 9/Cinzas 321 restaurados, backup mantido, aviso), `backup_tmp` (temporário promovido e consumido), `backup_promote_fail` (erro visível, principal intacto) |
| P0 3 | Evento com índices inteiros quebrava a retomada; restauração parcial era declarada sucesso | `_apply_run_dict` fazia `String(int)` em `run_event_seen` e abortava o bloco; checkpoint parcial podia ser descartado | Índices normalizados com `_int_of`; `resume_run()` valida o bloco inteiro antes de aplicar; campanha válida com run inválido abre a cidade, preserva `.corrupt-run-<data>` e avisa | `events` grava 6 salas/9 mortes; `events_verify` restaura Ato 2, índices `int` e pendência; `pending_verify` retoma o Ato 2; `run_partial` mantém ciclo 9 e descarta só a expedição |
| P0 4 | Recompensa de Elite gravava sala parcialmente resolvida | `add_gift`/`modify_relation` chamavam `save_game()` no meio da recompensa; interromper antes da escolha deixava créditos no disco | Mutações de recompensa são silenciosas; um único `complete_current_node()` grava créditos, relíquia, presente, carta e avanço juntos; retomada antes da decisão volta ao início da sala | `reward_interrupt` (memória 113 Estilhaços/67 Cinzas), `reward_verify` (disco e retomada em 117 PV/65 Estilhaços/45 Cinzas/presentes vazios), `reward_complete` (um commit), `reward_after` (sem duplicar; ciclo +1 e afeto +8 uma vez) |
| P1 | Prévia não correspondia à execução | Inspeção mostrava 8 de dano e `REAÇÃO 1`; execução tirava 22, deixava contador 2 | `_plan_card`/`_plan_card_target` alimentam inspeção e execução; ordem Quebra (10) → dano em WEAK (12) → contador 2 | `preview_iron`: `12 DANO · QUEBRA +10 (+2⏳) · REAÇÃO 2`, plano `[12]`, execução 22 PV, contador 2, sem reação imediata; autoteste `card_preview_matches_execution` |

## Arquivos alterados

- `scripts/core/GameState.gd` — checkpoint de sala, `_persisted_run`, retomada validada, leitura/gravação atômica, recuperação de backup/tmp, `.corrupt-*`, `save_error`/`save_issue`, CLI `--qa-step`/`--qa-out`.
- `scripts/core/QaHarness.gd` (novo) — 29 passos de QA com processo novo da engine e perfil descartável.
- `scripts/core/SelfTestRunner.gd` — regressões `card_preview_matches_execution` e `inspect_keyboard_and_long_press` (27 etapas).
- `scripts/ui/BattleView.gd` — plano compartilhado de prévia/execução, `BREAK_DAMAGE`, ordem de Quebra/WEAK/contador; `run_event_seen` inteiro.
- `scripts/ui/EventView.gd` — índice de evento como `int`.
- `scripts/ui/MainMenu.gd` — avisos de falha de save, Continuar sem trocar de cena em erro, hook do harness.
- `scripts/ui/RunScene.gd` — aviso de falha de gravação durante a expedição.
- `tools/qa_restart.ps1` (novo) — driver de reinícios reais, com APPDATA descartável e corrupção de arquivos entre passos.
- `MEMORY.md`, `README.md`, `UI_REPORT.md`, este relatório.

## Verificação executada

| Verificação | Comando | Resultado |
|---|---|---|
| Autoteste | `Godot_v4.7.2-stable_win64_console.exe --headless --path . --self-test <json>` | **27/27**, exit 0 |
| Persistência com reinício real | `powershell -NoProfile -ExecutionPolicy Bypass -File tools\qa_restart.ps1` | **29/29 passos**, exit 0 |
| Menu headless | `--headless --path . --quit-after 300` | exit 0, sem `SCRIPT ERROR` |
| Captura 16:9 | `tools/ui_shot.ps1 -Nome preview_8cards_16x9 -Extra "--hand8-qa --hover-card 7 --debug-vfx"` | 8 cartas em foco, custo/nome/descrição/prévia visíveis; auditoria 10/11 |
| Captura 20:9 | mesma captura com `--resolution 960x432` | 8 cartas e prévia visíveis; o auditor automático usa regiões de 1280×720 e reprova a própria conversão nesse tamanho (limitação da ferramenta, não do layout) |

Cada passo do harness grava JSON com `step`, `checks`, `user_dir`, `save_file` e o log do processo. O driver recusa perfil fora de `%TEMP%` e confere `user://` contra `NC_QA_HOME` antes de qualquer escrita.

## Avisos investigados

- `ERROR: Parse JSON failed` no autoteste: **intencional**. A etapa `save_integrity` grava `{ isso nao e json` para provar a recuperação pelo backup.
- `WARNING: N ObjectDB instances were leaked at exit`: `AudioStreamWAV` e `AudioStreamPlaybackWAV` vivos no encerramento (áudio procedural), não nós do jogo nem estado de save. Com `--verbose` o aviso desaparece; não é `SCRIPT ERROR` e não bloqueia (exit 0).
- Nenhum `SCRIPT ERROR` nos 29 passos, no autoteste ou nos 300 frames do menu.

## Sem teste

- **Android real:** `adb devices` vazio.
- **Arte nova do Vex via Muse:** MCP `muse` desconectado.
- **Métricas automáticas em 20:9:** o pipeline de regiões não acompanha a resolução reduzida; a conferência foi visual.

## Capturas

- `tools/shots/preview_8cards_16x9.png`
- `tools/shots/preview_8cards_20x9.png`
