# Nocturne Covenant — Etapa 5.4: Arte 2D, Áudio Determinístico e Integração de Animações

**Data:** 14/12/2026  
**Engine:** Godot 4.7.2 (`gl_compatibility`, Windows e Android)  
**Escopo:** Correções técnicas obrigatórias (RNG privado de áudio, consulta sem mutação, encerramento limpo sem avisos `ObjectDB`), materiais de interface das cartas, correção da trajetória de descarte (evitando PV/HUD), preparação da Suprema da Rinne (`ego_rinne`) e infraestrutura de camadas/poses articuladas dos 4 protagonistas, além de validação completa. A Fase 6 (diálogos cinematográficos) permanece separada para próxima rodada.

---

## 1. Disponibilidade de Cota de Geração por IA e Regra de Transparência

Durante a etapa 5.4, todos os canais de geração por IA disponíveis foram verificados e estavam indisponíveis:
- **Subagente `image-generator` (Nano Banana):** retornou `RESOURCE_EXHAUSTED` (HTTP 429, reset em `1h06m–18h49m`).
- **Chave `GEMINI_API_KEY` do ambiente:** Tier gratuito com limite `0 requests per day` nos modelos `gemini-nano-banana-3` e `gemini-nano-banana-2.1`.
- **Muse (`https://muse.ai/`) no navegador:** sessão expirada/deslogada (`AUTH_REQUIRED`).

Seguindo rigorosamente as instruções da Etapa 5.4:
- **Não** foram criadas falsas folhas de VFX, falsas ilustrações pintadas ou recolorações disfarçadas.
- Os três componentes de interface em `assets/ui/cards54/` (`focus_border.png`, `foil_mask.png`, `deny_cost.png`) foram **editados diretamente a partir da moldura original `assets/ui/card_frame.webp`** (com transparência real, inspeção em fundo claro e escuro e mestres salvos em `build/Arte54/fontes/cards54/`).
- Todas as correções técnicas de áudio, determinismo, trajetória de descarte, shader, arquitetura `CharacterExpressions`/`BattleView`, captura de resoluções, gravações com áudio, testes e builds foram implementadas e validadas integralmente, mantendo os assets anteriores 100% funcionais.

---

## 2. O que foi Gerado, Integrado e Verificado vs. Pendente

| Item | Estado real | Origem / Detalhes |
|---|---|---|
| `assets/ui/cards54/focus_border.png` (`672×1008`) | **Editado, integrado e verificado** | Extraído de `card_frame.webp`, centro transparente real, `NinePatchRect` escalado `0.22×` posicionado **atrás** de `cvb` para não cobrir custo/título. |
| `assets/ui/cards54/foil_mask.png` (`672×1008`) | **Editado, integrado e verificado** | Máscara monocromática das filigranas de `card_frame.webp`, brilho aditivo curto na chegada da compra e ao entrar em foco (desativado em Movimento Reduzido). |
| `assets/ui/cards54/deny_cost.png` (`128×128`) | **Editado, integrado e verificado** | Aro metálico duplo partido em duas fissuras diagonais extraído de `card_frame.webp`, visível no marcador de custo quando falta PA (sem depender só de cor vermelha). |
| Correção de trajetória de descarte + `discard_sweep` | **Implementado e verificado** | `_protected_ui_rects()`, `_pick_clean_discard_control()` e dissolução antecipada segura antes dos retângulos de PV/Tenacidade/Intenção/Mão/Encerrar Turno, com pulso na pilha `discard_gauge`. |
| Correção de aleatoriedade do áudio (`AudioManager.gd`) | **Corrigido e verificado** | `_sfx_rng` privado em `play()`, `_synth_cutin()`, `_synth_tone()` e `_synth_chord()`. Mãos idênticas `[7, 3, 1, 0, 5]` com som ativo, mudo, canais ocupados e ritmos variados. |
| Consulta sem mutação (`CardDB.gd` / `BattleView.gd`) | **Corrigido e verificado** | `CardDB.card_def(card_id)` somente leitura em `_trio_effect_text()`, sem chamar `randi()` ao renderizar sinopse do trio. |
| Encerramento limpo do áudio (`AudioManager.gd`) | **Corrigido e verificado** | `stop_and_release()`, trava `_shutting_down`, limpeza de `stream = null`, `AudioServer.lock()/unlock()` e espera até playbacks encerrarem. **0 vazamentos** em 10 execuções consecutivas de `rapido.gd` com `--headless --verbose`. |
| Shader de pose sem rosto duplo (`hero_fade.gdshader`) | **Corrigido e verificado** | Mistura nítida na zona facial (`face_dist_raw`) durante transição de `action_art`, eliminando fantasma 50%/50% de dois rostos. |
| Hook `ego_rinne` + `CARD_VFX` `cards54` | **Integrado com fallback seguro** | `use_ego_skill("rinne")` usa `ego_rinne` se presente e cai com segurança em `aegis` (sem duplicar som/escudo/efeitos). `draw_glint`, `dispatch`, `contact`, `discard`, `exhaust` registrados sob demanda. |
| Infraestrutura articulada `motion/<id>/` (`CharacterExpressions.gd`) | **Integrado com fallback seguro** | `MOTION_LAYERS`, `ACTION_POSE_KEYS` (`01_prepare`..`05_recover`), `MOTION_PIVOTS` e carregamento sob demanda com cache. Fallback limpo para `cut/<id>.webp` + `*_attack.webp` + atlas de 32 expressões. |
| **Pendências por esgotamento de cota IA:** | **Pendente** | 1) `assets/fx/ego_rinne.webp` (`3072×512`); 2) 5 folhas em `assets/fx/cards54/` (`draw_glint`, `dispatch`, `contact`, `discard`, `exhaust`); 3) Camadas em `assets/portraits/motion/<id>/` e 20 poses de ação (`01_prepare`..`05_recover` × 4 heróis). |

Inventário estruturado completo em [manifesto.json](arte54/manifesto.json).

---

## 3. Arquivos Modificados e Criados

- **Código e shaders:**
  - [AudioManager.gd](../scripts/core/AudioManager.gd)
  - [CardDB.gd](../scripts/core/CardDB.gd)
  - [BattleView.gd](../scripts/ui/BattleView.gd)
  - [CharacterExpressions.gd](../scripts/ui/CharacterExpressions.gd)
  - [hero_fade.gdshader](../assets/fx/hero_fade.gdshader)
  - [SelfTestRunner.gd](../scripts/core/SelfTestRunner.gd) (`68 -> 73` testes)
- **Assets finais adicionados:**
  - [focus_border.png](../assets/ui/cards54/focus_border.png) (`.import` incluído)
  - [foil_mask.png](../assets/ui/cards54/foil_mask.png) (`.import` incluído)
  - [deny_cost.png](../assets/ui/cards54/deny_cost.png) (`.import` incluído)
- **Mestres e ferramentas fora da exportação (`build/Arte54/`):**
  - Backup pré-5.4 em `build/backup_pre_54_20261214/`
  - Mestres e scripts em `build/Arte54/fontes/cards54/` e `build/Arte54/tools/`

---

## 4. Resultados dos Testes Automatizados e Determinismo (Perfis Isolados)

| Verificação | Resultado | Evidência |
|---|---|---|
| `--self-test` na fonte | **73/73 aprovados** (`all_passed=true`, `exit=0`) | [fonte.json](arte54/fonte.json) |
| `--self-test` no EXE Windows | **73/73 aprovados** (`all_passed=true`, `exit=0`) | [windows.json](arte54/windows.json) |
| Boot real `--quit-after 300` (`1280×720`) | **Aprovado** (`exit=0`) | Executado na validação |
| Cenários de reinício (`tools/qa_restart.ps1`) | **29/29 cenários aprovados** (`0` falhas) | [reinicios.json](arte54/reinicios.json) |
| Teste de semente `52052` (`audio.gd`) | `[7, 3, 1, 0, 5]` idêntico com som ativo e mudo | Validado em `audio.gd` + `art54_audio_seed_determinism` |
| 10 execuções de `rapido.gd` (`--headless --verbose`) | **10/10 limpas** (`0` instâncias `AudioStreamWAV`/`PlaybackWAV` vazadas) | Validado antes e integrado em `art54_scene_churn_audio_active_leaks` |
| Assinatura APK (`apksigner verify --verbose`) | **Verificado** (`v2=true`, `v3=true`) | [apk.txt](arte54/apk.txt) |

---

## 5. Desempenho Sem VSync (5.3 vs. 5.4 — Semente `52053`, RTX 3060, `1280×720`)

Mesmo roteiro `docs/refino53/perf.gd.txt`: [perf_base_53.json](arte54/perf_base_53.json) vs [perf_54.json](arte54/perf_54.json) e [perf_acoes_54.json](arte54/perf_acoes_54.json).

| Cena | 5.3 (ms médio / p95 / tex MB) | 5.4 (ms médio / p95 / tex MB) | Nós órfãos |
|---|---:|---:|---:|
| `town_characters` | `1,54 ms` / `2,25 ms` / `36 MB` | `1,48 ms` / `1,95 ms` / `36 MB` | `0` |
| `squad_formation` | `2,69 ms` / `3,63 ms` / `56 MB` | `2,61 ms` / `3,68 ms` / `56 MB` | `0` |
| `battle_active_hover` | `3,61 ms` / `5,69 ms` / `100 MB` | `3,59 ms` / `4,95 ms` / `104 MB` | `0` |
| `battle_during_actions` (5.4) | — | `4,69 ms` (`213,1 FPS`) / `5,52 ms` / `120 MB` | `0` |

---

## 6. Evidências Visuais, Vídeos com Áudio e Builds (`build/Arte54/`)

- **4 Resoluções inspecionadas (`docs/arte54/resolucoes/`):** [960×540](arte54/resolucoes/960x540.png), [1280×720](arte54/resolucoes/1280x720.png), [1600×720](arte54/resolucoes/1600x720.png), [1920×1080](arte54/resolucoes/1920x1080.png).
- **Verificações visuais específicas (`docs/arte54/verificacao/` e `docs/arte54/`):**
  - [cards54_materials_check.png](arte54/cards54_materials_check.png) (fundo escuro e claro)
  - [impact_54.png](arte54/verificacao/impact_54.png) (descarte não cruza `135` de PV; comparação direta com [impact.png](refino53/verificacao/impact.png))
  - [deny_cost_in_game.png](arte54/verificacao/deny_cost_in_game.png) (`deny_cost.png` visível com PA 0)
  - [suprema_rinne.png](arte54/verificacao/suprema_rinne.png) e [batalha_continua_vitoria.png](arte54/verificacao/batalha_continua_vitoria.png)
- **Vídeos automatizados gravados dentro do jogo com áudio real (`build/Arte54/videos/`):**
  1. [01_herois_e_suprema_rinne.mp4](../build/Arte54/videos/01_herois_e_suprema_rinne.mp4) (`seq_herois_suprema.gd` — Rinne, Suprema, Sera, Kaelen, Vex)
  2. [02_comparacao_cartas_53_54.mp4](../build/Arte54/videos/02_comparacao_cartas_53_54.mp4) (`antes_ref.mp4` vs `ref_seq.gd` em 5.4 com áudio)
  3. [03_batalha_continua_vitoria.mp4](../build/Arte54/videos/03_batalha_continua_vitoria.mp4) (`seq_batalha_continua.gd` — partida contínua com semente fixa até `COMBATE VENCIDO!`)
  4. [04_movimento_reduzido.mp4](../build/Arte54/videos/04_movimento_reduzido.mp4) (`seq_reduzido_54.gd` — troca em Formação + combate com Movimento Reduzido)
- **Builds em `build/Arte54/` (versões anteriores preservadas):**
  - [NocturneCovenant.exe](../build/Arte54/NocturneCovenant.exe) (`205.181.576` bytes, SHA-256 `91B88046B19AD17B058D4E5DFBDBC6A11CB0FE241C102CF5A2506497966EBD15`)
  - [NocturneCovenant.apk](../build/Arte54/NocturneCovenant.apk) (`123.674.492` bytes, SHA-256 `DF64795DB9DC43C417D35CD783EC7B9A1C2093460D63DC0CB17CEBA15D8A128E`, assinatura v2/v3 verificada; nenhum dispositivo Android conectado ao ADB)

---

## 7. Continuidade para a Próxima Rodada

1. **Quando a cota de geração de imagens retornar (ou com login no Muse):** gerar prioritariamente:
   - `assets/fx/ego_rinne.webp` (`3072×512`, 6 quadros sobre preto puro `RGB 0,0,0`)
   - As 5 folhas `assets/fx/cards54/{draw_glint,dispatch,contact,discard,exhaust}.webp`
   - As camadas recortadas e 5 poses de ação em `assets/portraits/motion/rinne/` (seguida por `sera/`, `vex/`, `kaelen/`), ligando o controlador articulado nos nós já preparados por `CharacterExpressions.MOTION_LAYERS` / `ACTION_POSE_KEYS`.
2. **Teste físico Android:** validar área segura (*cutout*), toque longo de inspeção e som no aparelho real via `adb install build/Arte54/NocturneCovenant.apk`.
