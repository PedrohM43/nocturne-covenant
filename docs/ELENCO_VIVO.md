# Elenco Vivo • Relatório Técnico e Artístico (Etapas 4–8)

**Projeto:** Nocturne Covenant (`C:/Users/King/Downloads/p1`) · **Engine:** Godot 4.7.2 (GL Compatibility) · **Data:** 14 de dezembro de 2026 · **Base Git:** `1170dbf` + melhorias locais preservadas.

---

## 1. Diagnóstico inicial

Na inspeção inicial da base de trabalho (`1170dbf` com alterações locais não commitadas das Etapas 1–3):
- Apenas **Rinne** possuía variações faciais ([rinne_faces.png](file:///C:/Users/King/Downloads/p1/assets/portraits/rinne_faces.png), atlas 4 × 2 com `neutral`, `happy`, `angry`, `sad`, `surprised`, `determined`, `hurt`, `collapse`).
- **Kaelen**, **Sera** e **Vex** ainda exibiam retratos inteiramente estáticos na Cidade (`TownScene`), na Formação (`SquadFormation`) e no Combate (`BattleView`), com múltiplas condicionais `== "rinne"` e `== "sera"` espalhadas entre `ThemeUI.gd`, `TownScene.gd`, `SquadFormation.gd` e `BattleView.gd`.
- A simulação de respiração no palco usava escala uniforme vertical (`port.scale = Vector2(zoom, zoom + breath / height)` em `BattleView.gd` e deslocamento rígido `breath * 2.0` em `SquadFormation.gd`).
- Não existiam artes dedicadas de olhos fechados para piscadas naturais, nem sistema de partículas/assinatura visual individual por protagonista, nem preferência de **Movimento Reduzido**.
- **Linha de base antes das alterações:**
  - `40/40` testes aprovados em `--self-test` (`fonte.json`) e `29/29` cenários (`150` checagens) aprovados em `tools/qa_restart.ps1`.
  - Telemetria baseline em [perf_before.json](file:///C:/Users/King/Downloads/p1/docs/elenco/perf_before.json) (180 quadros cada na NVIDIA GeForce RTX 3060, VSync ~75 Hz): `town_characters` (`13.28 ms`, `130.0` draw calls, `26.0 MB` textura), `squad_formation` (`13.33 ms`, `174.0` draw calls, `32.0 MB` textura), `battle_view` (`13.31 ms`, `222.2` draw calls, `64.0 MB` textura), `0` nós órfãos.
- Foi criado backup completo pré-alterações em `build/backup_pre_elenco_20261214/` preservando todos os scripts, cenas, shaders, retratos originais, documentação e diff de trabalho.

---

## 2. Alterações implementadas

### Etapa 4 — Sistema Completo de Expressões Faciais (32/32 + Integração Emocional)
- Produção das **24 novas variações faciais** para **Sera**, **Vex** e **Kaelen** ([sera_faces.png](file:///C:/Users/King/Downloads/p1/assets/portraits/sera_faces.png), [vex_faces.png](file:///C:/Users/King/Downloads/p1/assets/portraits/vex_faces.png), [kaelen_faces.png](file:///C:/Users/King/Downloads/p1/assets/portraits/kaelen_faces.png)), preservando identidade, inclinação original da cabeça (`Sera -28,0°`, `Vex +36,9°`, `Kaelen +22,8°`), traço anime dark fantasy gótico, cicatriz, adereços, figurino e iluminação sobre os recortes canônicos `444×444`.
- Produção do atlas dedicado de olhos fechados [hero_blinks.png](file:///C:/Users/King/Downloads/p1/assets/portraits/hero_blinks.png) (`888×888`, grade 2 × 2 para `Kaelen`, `Sera`, `Rinne`, `Vex`) para piscadas sem distorção anatômica.
- Arquitetura centralizada em [CharacterExpressions.gd](file:///C:/Users/King/Downloads/p1/scripts/ui/CharacterExpressions.gd) e [CharacterPresentation.gd](file:///C:/Users/King/Downloads/p1/scripts/ui/CharacterPresentation.gd), removendo lógicas específicas por ID espalhadas pelas telas e garantindo fallback seguro caso qualquer recurso esteja ausente.
- Integração emocional completa:
  - **Cidade ([TownDB.gd](file:///C:/Users/King/Downloads/p1/scripts/core/TownDB.gd), [TownScene.gd](file:///C:/Users/King/Downloads/p1/scripts/ui/TownScene.gd)):** 60 escolhas de conversa/encontro (5 variantes × 3 opções × 4 heróis) e 16 reações de presentes mapeadas em português brasileiro para `happy`, `surprised`, `angry` e `neutral`, estado de repouso afetivo/hostil (`resolve_town_rest_mood`), reação de desbloqueio de segredo (`>= 40`), desbloqueio de Potencial (`determined`), cartões de reação para todos os 4 protagonistas e retratos vivos nos eventos da Praça (`Tab 2`).
  - **Formação ([SquadFormation.gd](file:///C:/Users/King/Downloads/p1/scripts/ui/SquadFormation.gd)):** os 3 titulares + reserva usam `CharacterPresentation` e `resolve_formation_mood` (`determined` ao selecionar, `happy` por Encontro ou afeição `>= 65`, `angry` por inimizade `>= 50`).
  - **Combate ([BattleView.gd](file:///C:/Users/King/Downloads/p1/scripts/ui/BattleView.gd)):** todos os heróis reagem em tempo real à abertura (`determined`), seleção/foco/habilidade/Ego (`determined`), atrito de Tensão (`angry`), Epifania (`surprised`), Estresse `>= 80` (`sad`), dano (`hurt`), Colapso com prioridade absoluta (`collapse` + cut-in), Reconstrução Mental / remoção por Suprema de Rinne (`happy` + cut-in), Vitória (`happy`) e Derrota (`sad`), preservando integralmente o contrato existente da Rinne (`_rinne_mood`).

### Etapa 5 — Personagens Vivos
- **Respiração orgânica em shader** localizada no torso e ombros (`3,2–5,2 s` de período com fases independentes e modulação por estresse/ferimento), substituindo o alongamento vertical uniforme antigo do nó.
- **Piscada natural irregular** (`2,5–7,0 s`, duração `120–150 ms`, fechamento rápido em 40% e abertura suave em 60%, chance de piscada dupla `10–24%`, desabilitada automaticamente durante expressões de olhos já fechados/semicerrados como `rinne/happy` e `hurt`).
- **Movimento secundário localizado** em mechas soltas, fitas e capas por zonas `fabric` / `fabric_b`, protegido por máscaras duplas (`face_shield` e `rigid_mask`) para manter rosto, olhos, cicatrizes e ombreiras/adagas rígidos.
- **Reações de seleção/foco sem acúmulo de tweens:** amortecimento exponencial contínuo em `CharacterPresentation.step()`, estável sob cliques rápidos.
- **Assinaturas visuais individuais sutis** desenhadas por `CharacterPresentation._draw()`: brasas e cinzas quentes (**Rinne**), arcos rúnicos e motas arcanas violetas (**Sera**), fragmentos escuros e brilhos magenta (**Vex**), arco de eclipse frio e partículas espectrais (**Kaelen**).

### Etapa 6 — Qualidade Técnica & Acessibilidade
- Cache estático de texturas, `AtlasTexture` e `ShaderMaterial` em `CharacterExpressions` (zero carregamento por frame).
- Interrupção automática de animação e piscadas quando o nó está invisível (`not is_visible_in_tree()` ou mapa da cidade aberto).
- Opção **Movimento Reduzido** (`GameState.reduced_motion`) persistida em `user://settings.json` e acessível em **Opções** ([MainMenu.gd](file:///C:/Users/King/Downloads/p1/scripts/ui/MainMenu.gd)) ou via flag `--reduced-motion`, congelando respiração, piscadas, brisa, abalo de tela e partículas ambientais enquanto preserva todas as expressões e transições emocionais (`130–180 ms`).

---

## 3. Arquivos criados e modificados

### Criados
- `scripts/ui/CharacterExpressions.gd` — Configuração centralizada por herói, caches estáticos, mapeamento UV/máscaras, resolvedores de prioridade emocional e fallback seguro.
- `scripts/ui/CharacterPresentation.gd` — Controlador vivo (`step`), máquina de estados de piscada/piscada dupla, transição de humor, foco amortecido e assinaturas visuais em `_draw()`.
- `assets/fx/portrait_alive.gdshader` — Shader leve para close-ups 4 × 2 na Cidade (respiração de ombros, brisa lateral, crossfade e piscada).
- `assets/portraits/sera_faces.png` (`1776×888`, 8 expressões).
- `assets/portraits/vex_faces.png` (`1776×888`, 8 expressões).
- `assets/portraits/kaelen_faces.png` (`1776×888`, 8 expressões).
- `assets/portraits/hero_blinks.png` (`888×888`, 4 piscadas em grade 2 × 2).
- `docs/ELENCO_VIVO.md` e artefatos de QA/evidência em `docs/elenco/`.

### Modificados
- `assets/fx/hero_fade.gdshader` — Generalizado para os 4 heróis com máscaras elípticas rotacionadas, crossfade (`face_index_prev`/`face_blend`), piscada, respiração anatômica e `motion_scale`.
- `scripts/ui/ThemeUI.gd` — Delegação limpa de `MOODS`, `portrait_for` e `hero_material` para `CharacterExpressions`.
- `scripts/core/GameState.gd` — Adição de `reduced_motion` (`settings.json` e `--reduced-motion`), `--qa-res=WxH` mantendo compatibilidade estrita com `SAVE_VERSION = 3`.
- `scripts/ui/MainMenu.gd` — Botão de alternância **Movimento Reduzido** na janela de Opções.
- `scripts/core/TownDB.gd` — Tags `mood` em diálogos/encontros de `kaelen`, `sera` e `vex` + reações personalizadas de presentes em PT-BR (Rinne preservada).
- `scripts/ui/TownScene.gd` — Retratos vivos e expressões para todos os protagonistas na Aba Personagens e na Aba Praça (pares), detecção de segredo e limpeza de estado em troca de abas.
- `scripts/ui/SquadFormation.gd` — Generalização do palco de formação com `CharacterPresentation` e pausa por invisibilidade/movimento reduzido.
- `scripts/ui/BattleView.gd` — Integração completa das expressões e animações vivas para todo o trio em combate, substituição da escala uniforme de respiração e suporte completo a `reduced_motion`.
- `scripts/core/SelfTestRunner.gd` — Ajuste de `rinne_atlas` para testar fallback em personagem sem atlas + adição de 12 novos testes automatizados (`elenco_*`).
- `export_presets.cfg` — Exclusão de `tools/shots/*` e `docs/*` no `exclude_filter` para evitar empacotamento de capturas de QA nos builds finais.

*(As alterações locais anteriores de `AudioManager.gd`, `QaHarness.gd`, `RunScene.gd` e arquivos existentes em `docs/` foram integralmente preservadas; builds antigos em `build/Palco`, `build/Formacao`, `build/Rinne` e `build/Verificacao-1170dbf` permanecem intactos.)*

---

## 4. Arquitetura do sistema

```text
  GameState (estresse, colapso, afeicao, inimizade, vinculos, reduced_motion)
         │
         ▼
  CharacterExpressions (configuracao por ID + cache de texturas/shaders + prioridades)
    ├── resolve_combat_mood(cid, pain, ready, extra)
    ├── resolve_formation_mood(cid, is_selected)
    ├── resolve_town_rest_mood(cid)
    └── hero_material() / portrait_material() / portrait_for()
         │
         ▼
  CharacterPresentation (Control por instancia de heroi em cena)
    ├── _step_blink()  ──▶ piscada simples / dupla e pausas
    ├── respiracao + wind_time + focus_val (amortecimento exponencial)
    ├── _push_uniforms() ──▶ ShaderMaterial (hero_fade.gdshader / portrait_alive.gdshader)
    └── _draw()          ──▶ assinatura visual individual sutil
```

**Ordem de prioridade emocional em combate (`resolve_combat_mood`):**
`Colapso (100)` > `Dano / Hurt (85)` > `Derrota (82)` > `Recuperação / Vitória (80)` > `Ação / Seleção / Ego (75)` > `Epifania (72)` > `Atrito entre Rivais (70)` > `Estresse ≥ 80 (65)` > `Abertura de Combate (60)` > `Neutra (0)`.

**Política de fallback seguro:**
Se um atlas facial (`<id>_faces.png`), `hero_blinks.png` ou shader estiver indisponível, `CharacterExpressions.portrait_for` retorna o retrato original (`<id>.webp`) e `hero_material`/`portrait_material` desativam apenas os samplers ausentes sem lançar erro nem travar UI ou combate.

---

## 5. Explicação dos shaders

### [hero_fade.gdshader](file:///C:/Users/King/Downloads/p1/assets/fx/hero_fade.gdshader) (Palco de Combate e Formação)
1. **Respiração anatômica localizada:** calcula peso vertical `torso_w = smoothstep(0.34, 0.50, UV.y) * (1.0 - 0.35 * smoothstep(0.84, 1.0, UV.y))` e expansão sutil dos ombros `shoulder_expand = sin(UV.y * PI) * (UV.x - 0.5) * 0.65`, mantendo a cabeça com acompanhamento mínimo (`0.16`) em vez de esticar todo o sprite.
2. **Escudo rígido anti-deformação:** `face_shield` (elipse rotacionada pelo ângulo da cabeça) e `rigid_mask` (ombreiras, placa torácica, adagas) bloqueiam os vetores de balanço secundário `sway_a` e `sway_b` das duas zonas `fabric` / `fabric_b`.
3. **Recorte facial com ângulo da cabeça e crossfade:** transforma coordenadas da figura `600×800` em coordenadas `444×444` via `(point - face_origin) * face_scale + cell_anchor`, amostra `face_index` e `face_index_prev` interpolando suavemente por `smoothstep(0.0, 1.0, face_blend)` dentro de uma elipse rotacionada (`rot_ellipse_dist` por `face_mask_angle`).
4. **Camada de piscada:** dentro da elipse rotacionada dos olhos (`eye_center`, `eye_radii`, `eye_angle`), mistura suavemente a célula `blink_cell` de `hero_blinks.png` multiplicada por `motion_scale`.
5. **Iluminação e leitura de palco:** preserva o recorte suave inferior (`bottom_fade`), bordas laterais, `restore_cloak` da Sera, luz de recorte (`rim light`), `dim` de desfoque em aliados fora de ação e `flash` de impacto.

### [portrait_alive.gdshader](file:///C:/Users/King/Downloads/p1/assets/fx/portrait_alive.gdshader) (Retratos Close-Up da Cidade e Praça)
Opera diretamente dentro da célula `444×444` (`cell_uv_rect` em `AtlasTexture`), aplicando respiração no terço inferior (ombros/gola) sem deslocar os olhos, brisa discreta nas mechas laterais protegendo a elipse central do rosto (`face_d`), crossfade entre células e sobreposição de piscada via `blink_atlas`.

---

## 6. Configurações individuais dos personagens

| Personagem | Atlas | Ângulo da Cabeça | `eye_center` / `eye_radii` (`444 px`) | Respiração | Piscada / Dupla | Transição / Seleção / Repouso / Dano | Zonas Vivas & Assinatura |
|---|---|---|---|---|---|---|---|
| **Rinne** | `rinne_faces.png` (`600×804`) | `0°` (olhos `-2,5°`) | `(203, 198)` / `(88, 30)` | `3,9 s` (`amp 0.0048`) | `2,8–6,2 s` (`130 ms`, `18%` dupla); `closed=["happy"]` | `150 / 220 / 340 / 550 ms` | Fita e pontas da capa; **brasas e cinzas escarlates** |
| **Sera** | `sera_faces.png` (`600×800`) | `-28,0°` | `(208, 193)` / `(86, 29)` | `4,6 s` (`amp 0.0054`) | `3,2–6,8 s` (`150 ms`, `14%` dupla) | `180 / 250 / 380 / 480 ms` | Véu lateral, mechas longas (`restore_cloak`); **arcos rúnicos e névoa violeta** |
| **Vex** | `vex_faces.png` (`600×800`) | `+36,9°` | `(236,5, 204,5)` / `(82, 29)` | `3,2 s` (`amp 0.0046`) | `2,5–5,6 s` (`120 ms`, `24%` dupla) | `130 / 190 / 280 / 420 ms` | Maria-chiquinha e mechas; adaga/ombreira rígidas; **fragmentos sombrios e brilhos magenta** |
| **Kaelen** | `kaelen_faces.png` (`600×800`) | `+22,8°` | `(260, 164,5)` / `(78, 27)` | `5,2 s` (`amp 0.0044`) | `3,5–7,0 s` (`140 ms`, `10%` dupla) | `170 / 240 / 360 / 400 ms` | Cachecol e dobra da capa; ombreira de aço fixa; **arco de eclipse frio e partículas espectrais** |

*(Em todos os quatro personagens, `"hurt"` integra `half_eye_moods` para evitar piscada sobre olhos já semicerrados em dor.)*

---

## 7. Resultados dos testes

Todos os testes abaixo foram executados **após a última edição de código/configuração**, utilizando exclusivamente diretórios descartáveis no `$env:TEMP` como `$env:APPDATA`:

| Verificação | Resultado | Evidência / Observação |
|---|---|---|
| **Autoteste do projeto (`--headless --self-test`)** | **52 / 52 aprovados** (`all_passed=true`) | [fonte.json](file:///C:/Users/King/Downloads/p1/docs/elenco/fonte.json) — 40 testes originais + 12 novos (`elenco_*`) |
| **Autoteste do executável Windows exportado** | **52 / 52 aprovados** (`all_passed=true`) | [windows.json](file:///C:/Users/King/Downloads/p1/docs/elenco/windows.json) — saída sincronizada `exit 0` |
| **Cenários de reinício e persistência (`tools/qa_restart.ps1`)** | **29 / 29 processos aprovados** (`0` falhas, `150` verificações) | [reinicios.json](file:///C:/Users/King/Downloads/p1/docs/elenco/reinicios.json) |
| **Execução headless prolongada (`--quit-after 300`)** | **Aprovado (`exit 0`)** | Menu principal por 300 quadros sem erros de script ou vazamentos |
| **Assinatura do APK (`apksigner verify --verbose`)** | **Verificado** (`v2=true`, `v3=true`) | [apk_verify.txt](file:///C:/Users/King/Downloads/p1/docs/elenco/apk_verify.txt) |
| **Dispositivo Android via ADB (`adb devices`)** | **Nenhum conectado** | [adb_devices.txt](file:///C:/Users/King/Downloads/p1/docs/elenco/adb_devices.txt) |

**Cobertura dos 12 novos testes automatizados (`_check_full_cast_expressions_and_living`):**
`elenco_atlas_32`, `elenco_missing_fallback`, `elenco_transitions`, `elenco_collapse_priority`, `elenco_recovery`, `elenco_city_dialogues`, `elenco_city_gifts`, `elenco_rapid_selection`, `elenco_living_anim_pause`, `elenco_reduced_motion`, `elenco_square_pair_moods`, `elenco_scene_churn_leaks`.

**Builds finais e hashes SHA-256:**
- Windows: [NocturneCovenant.exe](file:///C:/Users/King/Downloads/p1/build/Elenco/NocturneCovenant.exe) (`206.929.944` bytes / ~`197,3 MiB`, SHA-256 `B5E8BB41F82B8032E9B5094C668C577D42C1D88FDA13F92FDA66C002512F6FA7`)
- Android: [NocturneCovenant.apk](file:///C:/Users/King/Downloads/p1/build/Elenco/NocturneCovenant.apk) (`125.549.821` bytes / ~`119,7 MiB`, SHA-256 `D0C7B539DB1BEFC3E4D341478364659D8BA9F599191B47AFD515803E80647252`)

---

## 8. Evidências visuais

### Painéis, comparações e fichas individuais
- [Painel completo das 32 expressões + 4 piscadas](file:///C:/Users/King/Downloads/p1/docs/elenco/painel_32_expressoes.png)
- [Comparação visual Antes × Depois](file:///C:/Users/King/Downloads/p1/docs/elenco/comparacao_antes_depois.png)
- Fichas por protagonista: [Kaelen](file:///C:/Users/King/Downloads/p1/docs/elenco/protagonistas/kaelen.png) · [Sera](file:///C:/Users/King/Downloads/p1/docs/elenco/protagonistas/sera.png) · [Rinne](file:///C:/Users/King/Downloads/p1/docs/elenco/protagonistas/rinne.png) · [Vex](file:///C:/Users/King/Downloads/p1/docs/elenco/protagonistas/vex.png)

### Capturas nas 4 resoluções obrigatórias (`docs/elenco/resolucoes/`)
- **960 × 540:** [Cidade](file:///C:/Users/King/Downloads/p1/docs/elenco/resolucoes/960x540_town_sera.png) · [Formação](file:///C:/Users/King/Downloads/p1/docs/elenco/resolucoes/960x540_formation.png) · [Combate](file:///C:/Users/King/Downloads/p1/docs/elenco/resolucoes/960x540_battle.png)
- **1280 × 720:** [Cidade](file:///C:/Users/King/Downloads/p1/docs/elenco/resolucoes/1280x720_town_sera.png) · [Formação](file:///C:/Users/King/Downloads/p1/docs/elenco/resolucoes/1280x720_formation.png) · [Combate](file:///C:/Users/King/Downloads/p1/docs/elenco/resolucoes/1280x720_battle.png)
- **1600 × 720 (20:9):** [Cidade](file:///C:/Users/King/Downloads/p1/docs/elenco/resolucoes/1600x720_town_sera.png) · [Formação](file:///C:/Users/King/Downloads/p1/docs/elenco/resolucoes/1600x720_formation.png) · [Combate](file:///C:/Users/King/Downloads/p1/docs/elenco/resolucoes/1600x720_battle.png)
- **1920 × 1080:** [Cidade](file:///C:/Users/King/Downloads/p1/docs/elenco/resolucoes/1920x1080_town_sera.png) · [Formação](file:///C:/Users/King/Downloads/p1/docs/elenco/resolucoes/1920x1080_formation.png) · [Combate](file:///C:/Users/King/Downloads/p1/docs/elenco/resolucoes/1920x1080_battle.png)

### Vídeos reais em execução (60 FPS, `1280×720`, H.264)
- [Animações em repouso (respiração, piscadas e assinaturas)](file:///C:/Users/King/Downloads/p1/docs/elenco/videos/animacoes_repouso.mp4) (`2.500.758` bytes · cópia em [build/Elenco/videos](file:///C:/Users/King/Downloads/p1/build/Elenco/videos/animacoes_repouso.mp4))
- [Reações emocionais na Cidade e Praça](file:///C:/Users/King/Downloads/p1/docs/elenco/videos/reacoes_emocionais.mp4) (`1.666.575` bytes · cópia em [build/Elenco/videos](file:///C:/Users/King/Downloads/p1/build/Elenco/videos/reacoes_emocionais.mp4))
- [Combate completo com o elenco vivo](file:///C:/Users/King/Downloads/p1/docs/elenco/videos/combate_elenco.mp4) (`4.248.125` bytes · cópia em [build/Elenco/videos](file:///C:/Users/King/Downloads/p1/build/Elenco/videos/combate_elenco.mp4))
- Quadros-chave inspecionados em [docs/elenco/frames_video](file:///C:/Users/King/Downloads/p1/docs/elenco/frames_video).

---

## 9. Impacto no desempenho

Medições executadas com `build/work_elenco/perf_probe.gd` por `180` quadros em cada cena (GL Compatibility, NVIDIA GeForce RTX 3060, VSync ativo em ~75 Hz):

| Cena | Métrica | Antes (`perf_before`) | Depois (`perf_after`) | Movimento Reduzido (`perf_after_reduced_motion`) |
|---|---|---|---|---|
| **Cidade (`town_characters`)** | Frame médio / máx (`ms`) | `13,28 / 13,60` | `13,33 / 13,66` | `13,29 / 13,86` |
| | Draw calls | `130,0` | `139,0` | `139,0` |
| | Memória textura / estática (`MB`) | `26,0 / 46,0` | `36,0 / 46,0` | `36,0 / 46,0` |
| **Formação (`squad_formation`)** | Frame médio / máx (`ms`) | `13,33 / 14,11` | `13,32 / 13,80` | `13,33 / 13,63` |
| | Draw calls | `174,0` | `201,0` | `201,0` |
| | Memória textura / estática (`MB`) | `32,0 / 48,0` | `56,0 / 48,0` | `56,0 / 48,0` |
| **Combate (`battle_view`)** | Frame médio / máx (`ms`) | `13,31 / 13,61` | `13,33 / 13,89` | `13,32 / 13,71` |
| | Draw calls | `222,2` | `222,2` | `249,2` *(onda com inimigos extras)* |
| | Memória textura / estática (`MB`) | `64,0 / 54,0` | `90,0 / 54,0` | `90,0 / 54,0` |
| **Nós órfãos ao final** | `OBJECT_ORPHAN_NODE_COUNT` | `0` | `0` | `0` |

O impacto em CPU/GPU por frame foi essencialmente nulo dentro da cadência do monitor (`~13,3 ms`, `75 FPS` estáveis, zero aumento na memória estática e zero nós órfãos), com incremento controlado de `+10 a +26 MB` em memória de textura pelos novos atlas `1776×888` / `888×888` reutilizados em cache estático.

---

## 10. Problemas encontrados e resolvidos durante a execução

1. **Coordenadas oculares do Kaelen desalinhadas no primeiro cálculo:** o mapeamento inicial derivado de proporções gerais deixava `eye_center` ~25 px abaixo e à esquerda dos olhos reais; foi recalculado diretamente por diferença pixel-a-pixel com os edits e verificado geometricamente contra `face_mask` para garantir cobertura de `98–100%`.
2. **Vazamento de cor nos cantos oculares em piscadas inclinadas (`Sera -28°`, `Vex +36,9°`):** a elipse inicial (`eye_radii` estreito) cortava as pontas dos cílios; ampliou-se `eye_radii` e ajustou-se `smoothstep(0.68, 1.0, ed)` com inspeção em zoom `2×`.
3. **Referência direta de autoload `GameState` em classe `CharacterPresentation`:** falhou ao executar `--script build/work_elenco/record_demo.gd` antes do carregamento completo da árvore de autoloads; resolvido com `_is_reduced_motion()` consultando `Engine.get_main_loop().root.get_node_or_null("GameState")`.
4. **Pacote inicial de exportação inchado por `tools/shots/` (`252 MB`):** o filtro padrão `all_resources` incluía capturas antigas de QA no `.exe`/`.apk`; atualizado `exclude_filter` em `export_presets.cfg`, reduzindo o `.apk` de `323,6 MB` para `125,5 MB` e o `.exe` de `404,9 MB` para `206,9 MB`.
5. **Execução assíncrona do `.exe` Windows sem console no PowerShell:** `NocturneCovenant.exe` com `debug/export_console_wrapper=0` retorna o prompt antes do fim dos testes se chamado diretamente; validado com `Start-Process -Wait -PassThru`.

---

## 11. Limitações reais

1. **Execução em dispositivo Android físico não realizada:** `adb devices` não retornou nenhum aparelho ou emulador conectado; o APK `arm64-v8a` teve sua compilação, empacotamento e assinatura v2/v3 validados via `apksigner`, mas testes visuais/toque e FPS reais em celular seguem pendentes em aparelho físico.
2. **Piscada do Kaelen (`hero_blinks.png` quadrante superior esquerdo):** exatamente na 13ª arte (`kaelen_blink`), a ferramenta `image-generator` atingiu o limite diário (`HTTP 429`), após já ter gerado as 8 expressões do Kaelen e o `blink` da Rinne. Em vez de deixar o Kaelen sem piscar ou usar deformação de UV, a pálpebra fechada foi pintada cirurgicamente em `craft_kaelen_blink.py` (inpainting harmônico com a sombra orbital real, preservação das mechas frontais e cicatriz contínua + cílios em superamostragem `4×`) e inspecionada em zoom até atingir fidelidade anatômica. Se desejado futuramente, pode ser substituída por uma passada pura de IA reutilizando o montador `assemble_atlas.py`.
3. **Resolução `1920×1080` capturada via `SubViewport`:** como a janela com bordas do sistema ajusta a área útil ao monitor e barra de tarefas, a captura exata `1920×1080` foi renderizada via `SubViewport` (`size=1920×1080`, `size_2d_override=1280×720`) reproduzindo fielmente `canvas_items + expand`.

---

## 12. Pendências

- Validação presencial em hardware Android real (FPS sustentado em dispositivo modesto, área segura de notch/gestos, resposta tátil nas cartas e legibilidade).
- Revisão humana opcional de [hero_blinks.png](file:///C:/Users/King/Downloads/p1/assets/portraits/hero_blinks.png) caso queira regenerar especificamente o quadro de piscada do Kaelen via IA generativa após o reset da cota (`~22h40m`).
- Decisão de versionamento Git (as mudanças e novos arquivos permanecem apenas na árvore de trabalho local, sem commit/push conforme instrução).

---

## 13. Instruções para outro agente continuar

1. **Preservar o estado local:** não executar `git checkout`, `git reset` ou descartar alterações não commitadas.
2. **Reproduzir a suíte completa sem poluir o `%APPDATA%` do jogador:**
   ```powershell
   $g = "C:\Users\King\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
   $q = Join-Path $env:TEMP ("NocturneQA-" + [guid]::NewGuid())
   New-Item -ItemType Directory -Path "$q\restarts" | Out-Null
   $prev = $env:APPDATA
   try {
       $env:APPDATA = $q
       & $g --headless --path . --self-test "$q\fonte.json"
       & $g --headless --path . --quit-after 300
       powershell -NoProfile -ExecutionPolicy Bypass -File tools\qa_restart.ps1 -Godot $g -ProfileDir "$q\restarts"
       $p = Start-Process (Resolve-Path "build\Elenco\NocturneCovenant.exe").Path -ArgumentList "--headless","--self-test","$q\windows.json" -Wait -PassThru -NoNewWindow
       Write-Output "WinEXE exit=$($p.ExitCode)"
   } finally {
       $env:APPDATA = $prev
       Remove-Item -Recurse -Force $q -ErrorAction SilentlyContinue
   }
   ```
3. **Ajustar qualquer expressão ou geometria facial:** editar as artes brutas `build/work_elenco/raw_<cid>_<mood>.png` ou as elipses de `build/work_elenco/assemble_atlas.py`, rodar `python build\work_elenco\assemble_atlas.py <cid|blinks>`, sincronizar os mesmos valores em `scripts/ui/CharacterExpressions.gd` e reimportar no Godot (`--import`) garantindo `mipmaps/generate=true`.

---

## 14. Recomendações para a próxima etapa (Diálogos Cinematográficos)

1. **Reutilizar `CharacterPresentation` diretamente no palco de diálogo:** a cena de diálogo cinematográfico já pode instanciar retratos em corpo médio (`hero_fade.gdshader`, `mode="stage"`) ou close-up (`portrait_alive.gdshader`, `mode="portrait"`) recebendo diretamente `mood` linha por linha e aplicando foco/escurecimento (`dim`) entre interlocutores ativos.
2. **Eventos inline de emoção por batida de fala (`timeline` simples):** permitir marcadores como `"mood": "surprised"` ou pulsos curtos (`focus`, micro-tremor ou assinatura arcana mais intensa) durante revelações de segredo e falas de retorno da expedição.
3. **Lip-sync leve opcional no shader ou alternância discreta de abertura:** se desejar fala viva no futuro sem novas artes, adicionar um parâmetro `talk_val` controlado em cadência silábica ou aproveitar as variações já prontas para pontuar interjeições sem deformar o maxilar.
4. **Respeitar `GameState.reduced_motion` em entradas de câmera/texto:** manter avanços instantâneos de câmera/pergaminho quando `reduced_motion == true`, preservando sempre a troca de expressão facial (`face_blend`) e o destaque de quem fala.
