# Nocturne Covenant — Etapa 5.8 (Animações dos Personagens e Impacto Cinematográfico)

**Data:** 15 de dezembro de 2026  
**Arquivos principais:** `scripts/ui/CharacterExpressions.gd`, `scripts/ui/CharacterPresentation.gd`, `scripts/ui/BattleView.gd`, `scripts/core/SelfTestRunner.gd`

---

## 1. Evolução das animações de personagens (menos rigidez, mais personalidade)

### 1.1. Idle orgânico individualizado (`CharacterPresentation.gd`)
- **Oscilação postural independente da respiração:** Adicionada harmônica horizontal lenta (`posture_x = sin(breath_phase * 0.5) * mcurve.posture_x`, com amplitude individual por herói: Kaelen `0.9`, Rinne `1.4`, Vex `1.8`, Sera `2.2`), evitando o efeito rígido de sobe-e-desce uniforme.
- **Atrasos secundários entre camadas:** `back_hair`, `cloth`, `accessory`, `bangs` e `arm` agora recebem defasagens de fase próprias e acoplamento controlado ao foco (`focus_val`), preservando as restrições de segurança da Vex (`bangs_coupled`) e do Kaelen (`cloth_coupled`) e o `restore_cloak` da Sera em `Layer_torso`.
- **Reação ao estresse elevado / Colapso:** Quando `_stage_stress >= 0.65` ou `current_mood == "collapse"`, aplica-se micro-tensão sutil de postura e respiração acelerada (zerada em Movimento Reduzido).

### 1.2. Ataques com curvas de personalidade (`ACTION_MOTION_CURVES`)
Cada protagonista aplica sua própria curva de antecipação (`01_prepare`), aceleração (`02_drive`), impacto (`03_contact`), follow-through (`04_follow`) e recuperação (`05_recover`):
- **Rinne:** Base firme e pesada (`prep_dx=-5`, `hit_dx=+16`, inclinação contida `1.3°`).
- **Kaelen:** Recuo incisivo e estocada rápida (`prep_dx=-9`, `prep_rot=-1.8°`, `hit_dx=+22`, `hit_rot=+2.4°`, `hit_sc=+0.024`).
- **Sera:** Elevação arcana fluida (`prep_dy=-4`, `drive_dy=-9`, `hit_dy=-10`, arco suave sem peso bruto).
- **Vex:** Agachamento baixo e bote assimétrico (`prep_dy=+6`, `prep_rot=-2.2°`, `hit_dx=+24`, `hit_rot=+2.8°`).

---

## 2. Hitstop visual localizado e direção cinematográfica (`BattleView.gd`)

A variável `_hitstop_t` (anteriormente declarada sem uso na 5.6) foi implementada como **hitstop visual localizado**:
- **Impacto leve (`< 12` dano):** `24 ms` (`0.024s`)
- **Impacto médio (`12–21` dano):** `38 ms` (`0.038s`)
- **Impacto forte / Weak / Quebra (`>= 22` ou Break):** `55 ms` (`0.055s`)
- **Ativação de Suprema:** `48 ms` (`0.048s`)
- **Movimento Reduzido:** `0 ms` (completamente desativado).
- **Isolamento:** Durante `_hitstop_t > 0.0`, apenas `vis_dt` (avanço visual de `act_t`, recuo `knock_x` do inimigo e folhas `sheet_fx`) pausa por 1–3 quadros; entrada do jogador, áudio, RNG, timers de vitória/derrota e `card_fly` continuam em tempo real sem travamento.

---

## 3. Skills utilizadas nas Etapas 5.7 e 5.8

`godot-control-layout`, `godot-verify`, `animation-principles`, `motion-art-direction`, `60fps-animation`, `accessible-animation`, `micro-interaction`, `shader-glsl`, `shot-composition`, `color-motion` e `visual-asset-critic`.

---

## 4. Validação (83/83 testes + 29/29 reinícios + 0/10 leaks + 8 vídeos)

- **Autoteste projeto e Windows exportado:** `83 / 83` aprovados (`ref57_card_lighting_and_composition`, `ref57_card_animations_cycle`, `ref58_hitstop_and_hero_curves`, `ref58_extensible_sequence_contract` incluídos).
- **Cenários de reinício (`qa_restart.ps1`):** `29 / 29` aprovados (`0` falhas).
- **10 combates rápidos com áudio (`--verbose`):** `0 / 10` vazamentos `ObjectDB`.
- **APK Android:** assinado e verificado (`v2=true`, `v3=true`). Limitação: nenhum dispositivo Android físico conectado via ADB.
- **Resoluções validadas visualmente:** `960×540`, `1280×720`, `1600×900`, `1920×1080`.
