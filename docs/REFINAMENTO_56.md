# Nocturne Covenant — Etapa 5.6 (Refinamento Visual, Animações e Otimização)

**Data:** 15 de dezembro de 2026  
**Engine:** Godot 4.7.2 (`Compatibility`, OpenGL 3.3 / GLES3)  
**Plataformas:** Windows (`x86_64`) e Android (`arm64-v8a`, depuração assinada v2/v3)  
**Backup pré-alteração:** `build/Backup56/` (116 arquivos: `scripts/` e `assets/fx/`)  
**Referência anterior preservada:** `build/Integracao55/`

---

## 1. Problemas encontrados e causas confirmadas

1. **Sera com tronco transparente em repouso (`docs/revisao55/repouso.png`):**
   - **Causa confirmada:** Em `CharacterExpressions.gd:310-313`, `hero_material()` ativa `restore_cloak = true` e vincula `source_art = assets/portraits/sera.webp` para recompor o vestido/manto escuro removido pelo `rembg` em `cut/sera.webp`. Na Etapa 5.5, `CharacterPresentation._clone_stage_material()` forçava `restore_cloak = false` em todas as 7 camadas — inclusive `Layer_torso`, deixando o tronco abaixo dos ombros transparente.
2. **Sobreposição da cúpula de `ego_rinne` sobre o título da Suprema (`docs/revisao55/suprema.png`, `ego.png`):**
   - **Causas confirmadas:** (a) O cut-in era desenhado dentro de `fx_canvas` (abaixo de `sheet_canvas` na árvore de nós), permitindo que o shader aditivo pintasse sobre o texto; (b) o atraso inicial (`0.18s`) disparava a cúpula dourada enquanto a faixa permanecia em tela (`1.05s`).
3. **Consultas repetidas e redesenho ocioso em combate:**
   - **Causas confirmadas:** `CharacterPresentation._layout_and_animate_rig()` e `CharacterExpressions.action_pose_for_time()` chamavam `ResourceLoader.exists()` a cada quadro durante ações; `BattleView._process()` e `SquadFormation._process()` disparavam `_layout_and_animate_rig()` duas vezes por quadro; `sheet_canvas` redesenhava mesmo ocioso; folhas `CARD_FX` do baralho eram decodificadas sob demanda no primeiro golpe.

---

## 2. Correções e melhorias implementadas

- **Personagens (`scripts/ui/CharacterPresentation.gd`, `scripts/ui/CharacterExpressions.gd`):**
  - Criado `_torso_mat` dedicado quando `base_mat` usa `restore_cloak = true` (Sera), restaurando o manto e vestido contínuos apenas em `Layer_torso` (sem afetar `Layer_head`/`face_atlas` e sem duplicar rosto).
  - Adicionada micro-interpolação cinética intra-pose (`01_prepare → 02_drive → 03_contact → 04_follow → 05_recover`) com antecipação, empuxo e acomodação suave nos 4 protagonistas.
  - Cache estático `_rig_exists_cache` / `_poses_exists_cache` e cache local `_pose_textures` eliminando `ResourceLoader.exists()` por quadro.
  - Parâmetro `skip_rig_update` em `CharacterPresentation.step()` para evitar recálculo duplicado no mesmo quadro em `BattleView` e `SquadFormation`.
- **Supremas e composição cinematográfica (`scripts/ui/BattleView.gd`):**
  - Criado `cutin_canvas` dedicado **acima** de `sheet_canvas` e `fly_canvas` (e abaixo dos modais), com escurecimento controlado do palco (`0.34 * ca`), escala responsiva para `960×540` a `1920×1080` e ritmo mais direto (`cutin_max_life = 0.72s`).
  - Separado no tempo o ápice dos VFX das 4 Supremas (`ego_delay = 0.52s` em modo normal; `0.0s` em Movimento Reduzido), garantindo leitura integral de *"Bastião Eterno de Kurogane"* no quadro 18 e manifestação livre da cúpula dourada após a saída da faixa (quadros 48–82), preservando todas as regras e aplicação imediata de escudo/dano.
  - Camera shake (`_shake_screen`) agora encerra tweens anteriores antes de criar novo, evitando acúmulo em cliques rápidos.
- **Pré-aquecimento e otimização (`scripts/ui/BattleView.gd`, `scripts/ui/SquadFormation.gd`):**
  - Pré-aquecimento em `_ready()` das folhas `CARD_FX` do baralho ativo e das Supremas do esquadrão ativo.
  - `sheet_canvas` e `cutin_canvas` agora só chamam `queue_redraw()` quando há animação ativa ou na transição de limpeza.
- **Regressão automatizada (`scripts/core/SelfTestRunner.gd`):**
  - Adicionados `ref56_sera_restore_cloak_active` e `ref56_cutin_above_sheet_and_separated` (total: **78 testes**).

---

## 3. Skills efetivamente utilizadas

Consultadas em `C:\Users\King\.gemini\config\plugins\codex-godot-essentials\skills\` e `C:\Users\King\.codex\skills\` e adaptadas ao Godot 4.7.2 / GDScript:
- `godot-control-layout` (layout responsivo do `cutin_canvas` e camadas de `Control` em `960×540` a `1920×1080`)
- `godot-verify` (validação via CLI `--headless`, `--self-test`, `--main-pack`, `--fixed-fps`)
- `animation-principles` (antecipação, empuxo, follow-through e curva de entrada/saída do cut-in)
- `motion-art-direction` (separação hierárquica entre faixa de cut-in e manifestação principal da Suprema)
- `60fps-animation` (eliminação de recálculos duplicados e `queue_redraw()` ociosos)
- `accessible-animation` (degradação em camadas no Movimento Reduzido mantendo informação emocional e leitura)
- `micro-interaction` (timing assimétrico de entrada/saída e prevenção de acúmulo de tweens)
- `shot-composition` (escurecimento controlado de fundo e hierarquia focal nas Supremas)
- `color-motion` (contraste de título/subtítulo e controle de brilho aditivo)
- `visual-asset-critic` (inspeção quadro a quadro antes/depois em `docs/revisao55/` vs `build/Refinamento56/evidencias/`)

---

## 4. Comparação de desempenho (3× execuções — 5.5 vs 5.6)

Mesmo roteiro (`perf_acoes_54.gd`), mesma semente (`52053`), `1280×720`, VSync desligado, 240 quadros, executáveis Windows (`--main-pack`) na mesma máquina (`NVIDIA GeForce RTX 3060`):

| Versão | Execução | Média (ms) | FPS equiv. | P95 (ms) | Máximo (ms) | Draw Calls | Texturas (VRAM) | Órfãos |
|---|---|---:|---:|---:|---:|---:|---:|---:|
| **5.5** | Run 1 | 5,85 | 170,8 | 7,85 | 56,81 | 312,4 | 146 MB | 0 |
| **5.5** | Run 2 | 4,75 | 210,7 | 6,61 | 44,80 | 315,1 | 146 MB | 0 |
| **5.5** | Run 3 | 4,58 | 218,1 | 5,27 | 52,55 | 316,5 | 146 MB | 0 |
| **5.6** | Run 1 | 5,16 | 193,9 | **6,90** | 66,61 | 315,2 | 184 MB | 0 |
| **5.6** | Run 2 | 5,18 | 193,1 | **6,85** | 50,38 | 314,7 | 184 MB | 0 |
| **5.6** | Run 3 | 4,94 | 202,6 | **7,24** | 64,83 | 316,1 | 184 MB | 0 |

- **P95:** Todas as 3 execuções ficaram entre **6,85 e 7,24 ms** (bem abaixo da meta de **16,67 ms** para 60 FPS).
- **Trade-off medido:** A memória de texturas subiu de 146 MB para 184 MB (+38 MB) devido ao pré-aquecimento em `_ready()` das folhas `CARD_FX` e `ego_*` do baralho/esquadrão ativo; o pico máximo de 50–66 ms corresponde à compilação inicial de pipeline/material na primeira execução do combate.

---

## 5. Validação e evidências

| Verificação | Resultado | Arquivo |
|---|---|---|
| Autoteste projeto (`--headless --self-test`) | **78 / 78 aprovados** | `build/Refinamento56/testes/selftest_projeto.json` |
| Autoteste Windows exportado (`--main-pack`) | **78 / 78 aprovados** | `build/Refinamento56/testes/selftest_windows.json` |
| Cenários de reinício (`tools/qa_restart.ps1`) | **29 / 29 aprovados (`0` falhas)** | `build/Refinamento56/testes/qa_restart_56.log` |
| 10 combates rápidos com som (`--verbose`) | **10 / 10 limpos (`0` leaks)** | `build/Refinamento56/testes/audio10/` |
| Assinatura APK (`apksigner verify`) | **Verificado (`v2=true`, `v3=true`)** | `build/Refinamento56/testes/apk_verify_56.txt` |
| Resoluções validadas visualmente | `960×540`, `1280×720`, `1600×900`, `1920×1080` | `build/Refinamento56/evidencias/resolucoes/` |
| Antes vs Depois (Sera + Suprema Rinne f18/f48/f82) | Validado visualmente | `build/Refinamento56/evidencias/antes/` e `depois/` |

### Pacotes e vídeos (`build/Refinamento56/`)
- **Windows:** `build/Refinamento56/Windows/NocturneCovenant.exe` (234,7 MB)
- **Android (debug assinado v2/v3):** `build/Refinamento56/Android/NocturneCovenant.apk` (159,3 MB)
- **Vídeos com áudio (`1280×720` @ 60 FPS, automatizados):**
  - `build/Refinamento56/videos/comparacao_55_vs_56.mp4` (2,35 MB — 5.5 esquerda vs 5.6 direita)
  - `build/Refinamento56/videos/personagens_e_supremas_56.mp4` (5,41 MB)
  - `build/Refinamento56/videos/combate_completo_56.mp4` (4,89 MB)
  - `build/Refinamento56/videos/movimento_reduzido_56.mp4` (1,32 MB)

---

## 6. Limitações remanescentes e recomendações para a Fase 6

1. **Android físico não testado:** Nenhum dispositivo conectado via `adb devices`; toda validação em execução foi realizada em desktop Windows, com APK verificado por `apksigner`.
2. **Redução futura de VRAM para mobile modesto:** Se desejar reduzir os 184 MB de texturas em celulares de entrada, comprimir também as folhas legadas em `assets/fx/*.webp.import` para `compress/mode=2` (VRAM Compressed) pode economizar ~30–45 MB adicionais sem remover o pré-aquecimento.
3. **Assets adicionais:** Nenhum asset novo foi necessário nesta etapa; os 54 assets da 5.5 + `restore_cloak` em `Layer_torso` resolveram integralmente a silhueta da Sera e as Supremas.
4. **Fase 6 (Diálogos cinematográficos):** O `CharacterPresentation` em `mode == "stage"` já entrega os 4 protagonistas articulados, expressões, piscadas e silhueta íntegra da Sera prontos para reutilização nas cenas de diálogo.
