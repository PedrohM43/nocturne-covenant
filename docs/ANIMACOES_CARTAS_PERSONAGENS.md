# Nocturne Covenant — Etapa 5.2: Animação das Cartas e dos Personagens

**Data:** 14/12/2026  
**Engine:** Godot 4.7.2 (`gl_compatibility`, Windows e Android)  
**Escopo:** Melhoria visual, tátil e cinematográfica das cartas (~60%) e da atuação dos quatro protagonistas (~40%), isolamento de `settings.json` nos autotestes e fechamento completo do **Movimento Reduzido** (incluindo `SquadFormation`). Fase 6 (diálogos cinematográficos) preservada para a próxima etapa.

---

## 1. Arquivos Criados e Modificados

| Arquivo | Tipo | Resumo das alterações |
|---|---|---|
| [BattleView.gd](../scripts/ui/BattleView.gd) | Modificado | Sistema completo de animação de cartas (UID único por instância, reutilização de nós para reflow sem piscar, compra da pilha `draw_gauge` com giro do verso oficial `card_back.webp`, leque responsivo com distribuição proporcional livre de sobreposição em `960×540`..`1920×1080`, guarda de hover anti-tremulação, recusa por PA insuficiente, mira para ataque/AoE/defesa/suporte/neutra, voo em 3 fases `prep -> flight -> discard/exhaust`, descarte agrupado no fim do turno e reembaralhamento visual). Máquina de estados cinética por herói (`rest`, `focus`, `action`, `reaction`, `recovery`) com curvas próprias para **Rinne**, **Sera**, **Vex** e **Kaelen**, preservação contínua de `breath_phase`, reações diferenciadas para **Bloqueio**, **Dano de PV compartilhado** e **Estresse individual**, e impacto inimigo isolado na arte (`tex`) sem mover intenções/PV/Tenacidade. |
| [SquadFormation.gd](../scripts/ui/SquadFormation.gd) | Modificado | Refino da entrada/saída de troca e suporte completo ao **Movimento Reduzido** (sem slide-in, sem fantasma de saída e sem zoom de seleção; mantém realce de cor, brilho, coroa e expressões faciais — resolve item #2 de `AUDITORIA_ELENCO.md`). |
| [GameState.gd](../scripts/core/GameState.gd) | Modificado | Adicionado `settings_path` redirecionado para `user://selftest_settings.json` em `--self-test`, `user://qa_settings.json` em `--qa-profile` e `user://qa/settings.json` em `cli_qa_step`, impedindo escrita em `user://settings.json` do jogador durante QA (resolve item #1 de `AUDITORIA_ELENCO.md`). |
| [SelfTestRunner.gd](../scripts/core/SelfTestRunner.gd) | Modificado | Adicionada suíte `_check_animacoes_etapa_5_2()` com **12 novos testes** (`52 -> 64` verificações totais). |
| [CONTINUIDADE_NOCTURNE.md](CONTINUIDADE_NOCTURNE.md) | Atualizado | Registro da entrega da Etapa 5.2, evidências e novos builds em `build/Animacoes/`. |

Backup pré-alterações preservado em `build/backup_pre_animacoes_20261214/`.

---

## 2. Parâmetros e Tempos Afináveis (`scripts/ui/BattleView.gd`)

Todas as durações estão centralizadas como constantes no topo de `BattleView.gd` e respeitam `GameState.battle_speed` sem aplicação duplicada:

| Constante | Valor | Papel |
|---|---|---|
| `CARD_DRAW_DUR` | `0.22 s` | Arco Bézier de compra (`draw_gauge` -> slot) com giro do verso `card_back.webp` na primeira metade. |
| `CARD_DRAW_STAGGER` | `0.036 s` | Cadência escalonada entre cartas compradas. |
| `CARD_DRAW_MAX_TOTAL` | `0.34 s` | Teto de espera total em compras grandes para não travar o ritmo. |
| `CARD_HOVER_DUR` | `0.13 s` | Elevação, endireitamento e abertura da prévia no foco. |
| `CARD_REFLOW_DUR` | `0.17 s` | Acomodação suave das cartas remanescentes por UID após uma jogada. |
| `CARD_PLAY_PREP` | `0.065 s` | Antecipação vertical e brilho de borda antes do lançamento. |
| `CARD_PLAY_FLIGHT` | `0.19 s` | Trajeto conduzido pelo herói atuante até o impacto (ataque, AoE ramificado, barreira de defesa ou expansão de suporte). |
| `CARD_DISCARD_DUR` | `0.20 s` | Retorno da carta usada (ou varredura agrupada do fim de turno) até `discard_gauge`. |
| `CARD_EXHAUST_DUR` | `0.28 s` | Dissolução em brasas/cinzas para cartas com `exhaust: true`. |
| `CARD_RESHUFFLE_DUR` | `0.26 s` | Transferência visual de fichas com verso de `discard_gauge` para `draw_gauge`. |
| `CARD_DENY_DUR` | `0.24 s` | Recusa curta no custo da carta e no indicador `PA` sem alterar estado ou disparar herói. |

---

## 3. Direção Cinética Individual dos Protagonistas

A atuação corporal é aditiva em `_pose_hero()` e nunca reinicia `CharacterPresentation.breath_phase`:

- **Rinne (Âncora Escarlate):** base firme (`0.46 s`), breve recuo ancorado, avanço protetor contido e assentamento sólido; brasas escarlates discretas.
- **Sera (Herege do Véu):** elevação vertical suave (`-19 px` no ápice, `0.50 s`), inclinação arcana controlada e descida gradual com concentração violeta.
- **Vex (Sombra Risonha):** recuo curto agachado (`-12 px, +6 px`), investida lateral veloz (`+36 px`) com rastro sombrio (`echo = 0.28`) e retorno assimétrico ágil (`0.40 s`).
- **Kaelen (Carrasco Silencioso):** pausa de tensão focada (`24%` iniciais), avanço pesado e decisivo (`+30 px`, `scale 1.05`) e desaceleração controlada (`0.48 s`).

**Reações diferenciadas:**
- **Bloqueio (`BLOQUEIO`):** postura firme (`act_kind = "block"`) + flash ciano suave e anel arcano, **sem** expressão `hurt`.
- **Perda real de PV do esquadrão:** recuo compartilhado (`act_kind = "hp_loss"`) + expressão `hurt` no trio (sem inventar um único ferido).
- **Estresse individual:** microtremor contido (`act_kind = "stress"`) restrito exclusivamente ao herói atingido.
- **Colapso e Recuperação:** Colapso mantém prioridade `100`; Reconstrução Mental aciona estado `recovery` com elevação suave e expressão `happy`.

---

## 4. Resultados dos Testes Automatizados (Perfil Isolado em `%TEMP%`)

Todos os testes foram executados com `APPDATA` e `LOCALAPPDATA` redirecionados para pastas descartáveis em `%TEMP%`, sem tocar no perfil real do jogador:

| Suíte | Resultado | Evidência |
|---|---|---|
| `--self-test` na fonte (pós-ajuste final) | **64/64 aprovados** (`all_passed=true`, `exit=0`) | [fonte.json](animacoes/fonte.json) |
| `--self-test` no executável Windows exportado | **64/64 aprovados** (`all_passed=true`, `exit=0`) | [windows.json](animacoes/windows.json) |
| Boot real `--quit-after 300` (`1280×720`) | **Aprovado** (`exit=0`, zero erros) | Executado na validação |
| Cenários de reinício (`tools/qa_restart.ps1`) | **29/29 processos aprovados** (`0` falhas) | [reinicios.json](animacoes/reinicios.json) |
| Assinatura APK (`apksigner verify --verbose`) | **Verificado** (`v2=true`, `v3=true`, `exit=0`) | [apk_verify.txt](animacoes/apk_verify.txt) |

Novas verificações cobertas em `SelfTestRunner.gd`: `anim_settings_isolation`, `anim_hand_1_and_8_edges`, `anim_uid_reflow_and_midturn_draw`, `anim_insufficient_energy`, `anim_play_categories_and_dest`, `anim_end_turn_discard_and_reshuffle`, `anim_hero_acting_and_same_owner_hover`, `anim_block_hp_stress_reactions`, `anim_collapse_recovery_priority`, `anim_victory_defeat_mid_flight`, `anim_reduced_motion_battle_and_squad`, `anim_rapid_spam_and_cancel`.

---

## 5. Evidências Visuais e Vídeos Reais (60 FPS)

### 5.1. Vídeos obrigatórios (`docs/animacoes/videos/` e cópia em `build/Animacoes/videos/`)

1. **Antes × Depois (lado a lado, mesma sequência determinística):** [01_antes_depois.mp4](animacoes/videos/01_antes_depois.mp4) (`1,49 MB`, 60 FPS)
2. **Ação de cada protagonista (Rinne, Sera, Kaelen, Vex) com alvo e efeito em quadro:** [02_acoes_protagonistas.mp4](animacoes/videos/02_acoes_protagonistas.mp4) (`5,25 MB`, 60 FPS)
3. **Batalha completa sem cortes em ritmo normal (`1x`, mão cheia de 8 cartas, exaustão, AoE, compra meio-turno, PA insuficiente, descarte e reembaralhamento):** [03_batalha_ritmo_normal.mp4](animacoes/videos/03_batalha_ritmo_normal.mp4) (`5,63 MB`, 60 FPS)
4. **Movimento Reduzido (troca real em `SquadFormation` + combate sem trajetórias longas, zoom ou fantasmas):** [04_movimento_reduzido.mp4](animacoes/videos/04_movimento_reduzido.mp4) (`1,51 MB`, 60 FPS)

### 5.2. Inspeção nas 4 resoluções (`docs/animacoes/resolucoes/`)

- [960×540](animacoes/resolucoes/960x540_battle_hover.png) — sobreposição anterior sobre chips de custo corrigida por repartição proporcional à esquerda/direita da carta em foco.
- [1280×720](animacoes/resolucoes/1280x720_battle_hover.png) — leque, prévia numérica, mira curva e medidores `COMPRA`/`DESCARTE` 100% livres.
- [1600×720](animacoes/resolucoes/1600x720_battle_hover.png) — proporção panorâmica Android (`20:9`) simulada no desktop sem cortes verticais.
- [1920×1080](animacoes/resolucoes/1920x1080_battle_hover.png) — nitidez e espaçamento preservados em Full HD.

Quadros-chave extraídos dos vídeos também foram inspecionados visualmente em [docs/animacoes/frames/](animacoes/frames/).

---

## 6. Desempenho Sem VSync (Antes × Depois)

Medido na mesma máquina (NVIDIA GeForce RTX 3060, `gl_compatibility`, `VSYNC_DISABLED`, 240 quadros por cena):  
[perf_before_uncapped.json](animacoes/perf_before_uncapped.json) vs [perf_after_uncapped.json](animacoes/perf_after_uncapped.json).

| Cena | Antes (ms médio / FPS equiv.) | Depois (ms médio / FPS equiv.) | p95 (Antes -> Depois) | Draw calls (Antes -> Depois) | Nós órfãos |
|---|---:|---:|---:|---:|---:|
| `town_characters` | `3,44 ms` (`290,7 FPS`) | `3,31 ms` (`302,2 FPS`) | `8,37 ms -> 5,20 ms` | `139,0 -> 139,0` | `0 -> 0` |
| `squad_formation` | `7,34 ms` (`136,2 FPS`) | `5,66 ms` (`176,6 FPS`) | `16,60 ms -> 7,99 ms` | `202,0 -> 202,0` | `0 -> 0` |
| `battle_active_hover` | `4,29 ms` (`233,1 FPS`) | `7,60 ms` (`131,5 FPS`) | `6,16 ms -> 9,71 ms` | `263,5 -> 236,6` | `0 -> 0` |

Memória de textura (`36 / 56 / 90 MB`) e memória estática (`46 / 48 / 54 MB`) permaneceram idênticas, sem vazamentos (`0` nós órfãos). Em `battle_active_hover`, o número médio de *draw calls* caiu em `26,9`, mantendo mais de `130 FPS` livres sem VSync (e tempo real de GPU de `0,79–2,12 ms/quadro` nas gravações em 60 FPS).

---

## 7. Builds Gerados (`build/Animacoes/`)

Todos os builds anteriores (`build/Elenco/`, `build/Rinne/`, `build/Formacao/`, `build/Palco/`, `build/Verificacao-1170dbf/`) foram preservados intactos.

| Artefato | Tamanho | SHA-256 |
|---|---:|---|
| [NocturneCovenant.exe](../build/Animacoes/NocturneCovenant.exe) | `207.048.952` bytes | `F1A589C0DB6681132A2BD02A76B166F6BB46D00481A981DCA24645815863355C` |
| [NocturneCovenant.apk](../build/Animacoes/NocturneCovenant.apk) | `125.586.685` bytes | `3DEC2DD428B08ADBF45579095C0EB8C9D09A32752C5FDE4DD7630110E6792BEA` |

---

## 8. Limitações Reais e Próximos Passos

1. **Android físico não testado:** `adb devices` não listou nenhum aparelho conectado. A proporção `1600×720` (`20:9`) foi validada em desktop e a assinatura do APK foi verificada (`v2`/`v3`), mas toque real, área segura (*cutout*) e desempenho térmico em aparelho físico continuam pendentes.
2. **Fase 6 (Diálogos Cinematográficos):** não iniciada nesta rodada conforme escopo. A base de expressões (`CharacterExpressions`), apresentações vivas (`CharacterPresentation`), isolamento de `settings.json` e Movimento Reduzido completo já está pronta para a Fase 6.
