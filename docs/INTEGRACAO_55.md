# Nocturne Covenant — Etapa 5.5 (Integração Artística e Animações 2D)

**Data:** 15 de dezembro de 2026  
**Engine:** Godot 4.7.2 (`Compatibility`, OpenGL 3.3 / GLES3)  
**Plataformas:** Windows (`x86_64`) e Android (`arm64-v8a`, depuração assinada v2/v3)  
**Backup pré-alteração:** `build/Backup55/` (158 arquivos: `scripts/`, `assets/fx/` e os 54 assets de `build/ProducaoGemini/`)  
**Referência 5.4 preservada:** `build/Arte54/NocturneCovenant.exe` e `build/Arte54/NocturneCovenant.apk`

---

## 1. Resumo das mudanças implementadas

### 1.1. Importação dos 54 assets de produção
Todos os 54 arquivos finais de `build/ProducaoGemini/` foram copiados para `assets/` (sem scripts Python, prévias, descartes ou mestres `2048×2048`) e importados no Godot 4.7.2 com compressão VRAM (`compress/mode=2`, BPTC no Windows / ETC2-ASTC no Android) e mipmaps habilitados nos retratos articulados:
- **Suprema exclusiva da Rinne (1):** `assets/fx/ego_rinne.webp` (`3072×512`, 6 quadros).
- **Efeitos de cartas (5):** `assets/fx/cards54/{draw_glint,dispatch,contact,discard,exhaust}.webp` (`3072×512`, 6 quadros cada).
- **Poses individuais de ação (20):** `assets/portraits/motion/<id>/{01_prepare,02_drive,03_contact,04_follow,05_recover}.png` para `rinne` (`600×804`), `sera`, `vex` e `kaelen` (`600×800`).
- **Camadas articuladas (28):** `assets/portraits/motion/<id>/{back_hair,cloth,torso,arm,accessory,head,bangs}.png` para os 4 protagonistas.

### 1.2. Cartas, efeitos aditivos e Suprema real da Rinne
- **`assets/fx/sheet_fx.gdshader`**: Adicionado corte de piso preto (`max(tex - 0.028, 0.0) / 0.972`) para suprimir o brilho residual de borda de célula (`<= 6/255` observado em `draw_glint`) na composição aditiva.
- **`scripts/ui/BattleView.gd`**:
  - **Compra (`card54_draw`)**: Distribuído em 1 a 3 pulsos escalonados (`delay` de `0.14s`) na pilha de compra, com guarda de layout (`draw_gauge.size.x >= 8.0` e `base_pos.y > 120.0`) para evitar disparo no canto `(0,0)` antes do primeiro layout do turno 1.
  - **Lançamento (`card54_dispatch`)**: Reproduzido diretamente em `_draw_sheet_fx()` a partir do relógio do voo (`card_fly[i].t`), acompanhando o centro real da miniatura na curva Bézier, orientado pela tangente (`atan2`) e desaparecendo antes do contato — sem criar instâncias por quadro.
  - **Contato (`card54_contact`)**: Sincronizado com o impacto real (`~255 ms` em `1×`: `CARD_PLAY_PREP 0.065 + CARD_PLAY_FLIGHT 0.190`), preservando o centro limpo para os números flutuantes e suprimindo o `impact_fx` legado duplicado quando a folha está presente.
  - **Descarte (`card54_discard`) e Exaustão (`card54_exhaust`)**: Preservada a curva segura / dissolução local fora das zonas protegidas (PV, intenção, botão Encerrar Turno), com exaustão em cinzas sem envio à pilha de descarte.
  - **Suprema da Rinne (`ego_rinne`)**: Reproduzida uma única vez em `use_ego_skill("rinne")` com atraso breve (`0.18s`) para florescer sobre Rinne sem ser cortada pelo cut-in, fade suave na saída da cúpula (`smoothstep(0.0, 0.32, sa)` no 6º quadro), som `ego_ult` sem duplicação e fallback seguro para `aegis` quando indisponível.
  - **Pré-aquecimento e liberação de memória**: Folhas `card54_*` pré-aquecidas em `_ready()`; cache de texturas de movimento limpo em `_exit_tree()` via `CharacterExpressions.clear_motion_cache()`.

### 1.3. Rig articulado de 7 camadas e 5 poses de ação
- **`assets/fx/hero_fade.gdshader`**: Adicionado uniforme `node_rig` que desativa os warps de UV (respiração/vento/pescoço no shader) e o contorno `rim` nas emendas internas quando o rig articulado por nós está ativo — mantendo `face_atlas` (32 expressões), `blink_atlas` (piscadas), `dim`, `flash`, `tint`, `focus` e `bottom_fade`.
- **`scripts/ui/CharacterExpressions.gd`**:
  - `has_motion_rig(cid)` agora valida **todas as 7 camadas** (`back_hair → cloth → torso → arm → accessory → head → bangs`).
  - Centralizados pivôs no espaço original da arte (`MOTION_PIVOTS`), perfis individuais de amplitude/acoplamento (`RIG_PROFILES`), registro por pose (`ACTION_POSE_PROFILES`), duração total de `0.520s` em `1×` (`ACTION_POSE_TOTAL_DUR`) e simulação controlada de ausência (`set_simulated_missing_assets`) para testes.
- **`scripts/ui/CharacterPresentation.gd` & `scripts/ui/SquadFormation.gd`**:
  - Construção automática do `ArticulatedRig` (7 camadas com pivôs escalados a partir do espaço da arte) e `ActionPoseRect` em `mode == "stage"` (Combate e Formação de Esquadrão; retratos da Cidade preservados).
  - Troca limpa entre `ArticulatedRig` e `ActionPoseRect` durante ações ofensivas (`01_prepare → 02_drive → 03_contact → 04_follow → 05_recover`), sem rostos duplicados nem máscara neutra sobre pose deslocada.
  - Coreografia articulada dedicada nas camadas para ações não-ofensivas (`defense`, `support`, `block`, `hp_loss`, `stress`, `recovery`).
  - **Movimento Reduzido**: Congela respiração, piscadas, poses voadoras e balanço de camadas, preservando expressões faciais, seleção, foco e prioridade do Colapso.
  - **Camadas restringidas / ajustes específicos por personagem**:
    - **Rinne**: Postura firme, fita (`accessory`) e capa (`cloth`) com atraso orgânico; registro vertical ajustado em `02_drive`/`03_contact` para continuidade do torso e da fita.
    - **Sera**: Amplitude reduzida em `head` e `back_hair` para não expor borda escura do recorte; adicionado brilho arcano sutil na palma esquerda em `CharacterPresentation._draw()` para compensar a magia removida do recorte das camadas.
    - **Vex**: `bangs` fortemente acoplado a `head` (`bangs_coupled = true`) porque a franja contém pixels da região ocular; `cloth` acoplado ao `torso` com amplitude restrita para não revelar preenchimentos suavizados sob os ombros.
    - **Kaelen**: `cloth` acoplado ao `torso` (`cloth_coupled = true`) com peso contido e baixa amplitude para evitar expor áreas reconstruídas sob a capa e o cachecol (`accessory`).

### 1.4. Correções técnicas das auditorias anteriores
1. **Encerramento do áudio (`scripts/core/AudioManager.gd`)**:
   - Pool de `AudioStreamPlayer` ampliado de 6 para 8 canais com `stop()` explícito antes de reaproveitar canal ocupado.
   - Em `stop_and_release(true)` e `drain_for_qa()`, adicionada espera controlada de ciclos reais do thread do mixer (`OS.delay_msec(15)` + `process_frame`, mínimo `180 ms` em `drain_for_qa`) para garantir o término do fade-out interno e liberação de `AudioStreamPlaybackWAV`/`AudioStreamWAV` antes do encerramento do processo.
   - Gerador aleatório privado `_sfx_rng` preservado intacto (determinismo de semente `52052` mantido).
2. **Autoteste de ausência segura e regressão 5.5 (`scripts/core/SelfTestRunner.gd`)**:
   - `art54_missing_assets_safe` atualizado para simular ausência de recursos via `CharacterExpressions.set_simulated_missing_assets("rinne", true)` e `vfx_cache["ego_rinne"] = []`, validando o fallback real para `aegis` mesmo com os 54 assets instalados.
   - Adicionados 3 novos testes de regressão: `int55_ego_rinne_real_sheet`, `int55_card54_sheets_and_dispatch` e `int55_four_heroes_rig_and_poses`.

---

## 2. Testes e validação

| Suite / Verificação | Resultado | Evidência |
|---|---|---|
| Autoteste no projeto (`--headless --self-test`) | **76 / 76 aprovados** (`all_passed=true`) | `build/Integracao55/evidencias/projeto_selftest.json` |
| Autoteste no Windows exportado (`--main-pack`) | **76 / 76 aprovados** (`all_passed=true`) | `build/Integracao55/evidencias/windows_selftest.json` |
| Cenários de reinício (`tools/qa_restart.ps1`) | **29 / 29 aprovados** (`falhas: 0`) | `build/Integracao55/evidencias/qa_restart_55.log` |
| 10 combates rápidos com som (`--headless --verbose`) | **10 / 10 limpos (`0` leaks ObjectDB)**, vitória `94 PV` | `build/Integracao55/evidencias/audio10/fast1..10.log` |
| Assinatura do APK (`apksigner verify --verbose`) | **Verificado** (`v2=true`, `v3=true`, 1 assinante) | `build/Integracao55/evidencias/apk_verify.txt` |
| Resoluções inspecionadas | `960×540`, `1280×720`, `1600×720`, `1920×1080` | `build/Integracao55/evidencias/resolucoes/` |

---

## 3. Desempenho comparativo (5.4 vs 5.5)

Medido com o mesmo roteiro (`perf_acoes_54.gd`), mesma semente (`52053`), `1280×720`, VSync desligado, 240 quadros em combate com ações na mesma GPU (`NVIDIA GeForce RTX 3060`):

| Métrica | Linha de base 5.4 | 5.5 (1ª passagem, sem VRAM comp.) | 5.5 final (otimizada) |
|---|---:|---:|---:|
| Tempo médio por quadro | 10,20 ms | 17,67 ms | **16,60 ms** |
| FPS equivalente | 98,0 | 56,6 | **60,2** |
| Percentil 95 | 12,53 ms | 49,40 ms | **49,92 ms** |
| Quadro máximo | 130,27 ms | 166,17 ms | **104,86 ms** |
| Chamadas de desenho médias | 280,5 | 294,3 | **294,9** |
| Memória de texturas (VRAM) | 120,0 MB | 196,0 MB | **148,0 MB** |
| Memória estática | 52,0 MB | 52,0 MB | **52,0 MB** |
| Nós órfãos ao final | 0 | 0 | **0** |

> **Observação:** Em captura contínua a 60 FPS fixos (`--write-movie`, `movimento_reduzido_55`), o tempo de renderização reportado pela engine foi de **2,25 ms/quadro de CPU** e **0,63 ms/quadro de GPU**. O `p95` de 49,92 ms no roteiro `perf_acoes_54.gd` ocorre durante a janela curta de `play_card` com criação simultânea de nós e 21 camadas com shader; a compressão VRAM reduziu em **48 MB** o pico de texturas (`196 → 148 MB`).

---

## 4. Pacotes, vídeos e evidências entregues

- **Executável Windows:** `build/Integracao55/NocturneCovenant.exe` (234,7 MB)
- **APK Android (debug assinado v2/v3):** `build/Integracao55/NocturneCovenant.apk` (159,3 MB)
- **Vídeos com áudio (`build/Integracao55/videos/`, sequências automatizadas em `1280×720` @ 60 FPS):**
  - `comparacao_54_vs_55.mp4` (2,35 MB) — comparação lado a lado 5.4 (esquerda) vs 5.5 (direita) da mesma sequência (`seq_herois_suprema.gd`).
  - `elenco_e_suprema_rinne_55.mp4` (5,30 MB) — os quatro protagonistas em repouso/ação + Suprema real da Rinne (`Bastião Eterno de Kurogane`).
  - `batalha_completa_55.mp4` (4,84 MB) — batalha contínua completa até o encerramento (`seq_batalha_continua.gd`).
  - `movimento_reduzido_55.mp4` (1,33 MB) — comportamento estável com Movimento Reduzido ativo (`seq_reduzido_54.gd`).
- **Capturas de marco e resoluções:** `build/Integracao55/evidencias/rinne_milestone/` e `build/Integracao55/evidencias/resolucoes/`.

---

## 5. Limitações reais e recomendações

1. **Android físico não testado:** `adb devices` retornou lista vazia (`List of devices attached` sem dispositivos). O APK foi gerado, assinado (v2/v3) e validado em desktop; recomenda-se validar fluidez e toque longo em aparelho Android físico antes da distribuição.
2. **Otimização futura de shader em mobile modesto:** As 6 camadas de corpo compartilham um `ShaderMaterial` com `hero_fade.gdshader` (`node_rig = true`); em celulares de entrada, substituir o shader das camadas sem rosto por um fragment shader mínimo de `dim`/`flash`/`bottom_fade` pode reduzir ainda mais o custo de fragmento em 30–40%.
3. **Fase 6 (Diálogos cinematográficos):** Mantida fora desta entrega conforme escopo; o `CharacterPresentation` em `mode == "stage"` já está pronto para ser reutilizado em futuras cenas cinematográficas de diálogo.
