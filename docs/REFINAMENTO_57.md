# Nocturne Covenant — Etapa 5.7 (Iluminação, Composição e Animações das Cartas)

**Data:** 15 de dezembro de 2026  
**Engine:** Godot 4.7.2 (`Compatibility`, OpenGL 3.3 / GLES3)  
**Backup pré-alteração:** `build/Backup57/` (116 arquivos; `build/ProducaoVisual57/` intocada)  
**Referência anterior:** `build/Refinamento56/`

---

## 1. Diagnóstico das 38 ilustrações e causas da escuridão

Uma auditoria de luminância nas 38 artes em `assets/cards/*.webp` mediu luminância média geral de **0,171**, com 8 ilustrações naturalmente muito escuras (`mean` entre `0,084` e `0,110`, `p50` de `0,035–0,089`): `vex_thousand_fangs`, `vex_zero_edge`, `kaelen_blood_vow`, `vex_quick_dagger`, `vex_spare`, `vex_shadow_dance`, `kaelen_spare` e `dark_tide_whisper`. As 4 mais claras ficaram entre `0,262` e `0,306` (`rinne_contain_strike`, `rinne_calm_breath`, `rinne_anchor_pulse`, `rinne_ash_bastion`).

Em `scripts/ui/BattleView.gd` (versão 5.6), seis fatores empilhados escureciam ainda mais as cartas:
1. Shader `desat_material` aplicando **78% de dessaturação** até em cartas jogáveis em repouso (`amount = 0.78`).
2. `veil` geral escuro de **12%** sobre toda a ilustração.
3. `top_shade` de **86%** cobrindo **72 px** do topo e `bottom_shade` de **94%** cobrindo **72 px** da base.
4. `desc_panel` com fundo opaco de **92%** (`120 px` de altura no hover, cobrindo >60% da carta).
5. Modulação da arte por `UITokens.TEXT` (em vez de branco neutro) e alpha `0.68` quando indisponível.

---

## 2. Valores de iluminação: Antes (5.6) vs Depois (5.7)

| Parâmetro visual | 5.6 (Antes) | 5.7 (Depois) |
|---|---|---|
| Shader de grading (`assets/fx/card_art_grade.gdshader`) | Inexistente (`desat = 0.78` em repouso) | Ativo com perfis adaptativos (`DARK`, `DEFAULT`, `BRIGHT`) |
| Exposição / Gamma / Midtones (padrão) | `1.00 / 1.00 / 0.00` | `1.28 / 0.82 / +0.13` (`1.44 / 0.76 / +0.17` nas 8 mais escuras; `1.12 / 0.92 / +0.06` nas 4 mais claras) |
| Camada escura geral (`veil`) | `12%` (`0.12`) | **`2%`** (`0.02`) |
| Gradiente superior (`top_shade`) | `86%` · `72 px` | **`46%`** · `54 px` |
| Gradiente inferior (`bottom_shade`) | `94%` · `72 px` | **`62%`** · `54 px` |
| Painel de descrição (`desc_panel`) | `92%` · `120 px` no hover | **`56%` repouso / `72%` hover** · `92 px` no hover |
| Modulação da ilustração | `UITokens.TEXT` | **`Color.WHITE` neutro** (incluindo `_draw_mini_card`) |
| Carta indisponível | `alpha = 0.68` | **`alpha = 0.86` + `desat = 0.45`** + custo em destaque vermelho + `deny_ring` |
| Identidade cromática do personagem | Apenas borda sutil | Filete superior de `2 px` + borda heráldica por protagonista |

Evidência comparativa idêntica (mesmas 5 cartas, semente `57001`, `1280×720`):
- Antes (5.6): `build/Refinamento57/evidencias/iluminacao/cards_antes_56.png`
- Depois (5.7): `build/Refinamento57/evidencias/iluminacao/cards_depois_57.png`

---

## 3. Reconstrução das animações das cartas (`scripts/ui/BattleView.gd`)

- **Compra (`CARD_DRAW_DUR = 0.28s`, `CARD_DRAW_STAGGER = 0.046s`):** arco Bézier mais expressivo (`-74 * fit`), giro horizontal revelando a face em `0.48`, rotação `-18° → target_rot`, **acomodação elástica (`settle_t = 0.14s`)** ao pousar na mão e varredura diagonal de reflexo metálico (`sheen_pos`).
- **Hover (`CARD_HOVER_DUR = 0.13s`):** elevação de `32 px`, ampliação de **15%** (`focus_scale = 1.15`), correção de inclinação, afastamento simétrico das vizinhas com `_rest_slot_rects` estável (zero tremor de hitbox), borda luminosa e reflexo diagonal no shader (`sheen_pos` + `+7%` exposure).
- **Seleção / Pressão:** compressão tátil (`scale × 0.96`, `y + 3.5 px`) durante o clique antes do lançamento.
- **Utilização (`_move_card_face`, `_draw_card_fly`):** antecipação mais forte (`1.10×`), aceleração `pow(t, 1.32)` até o contato real (`0.255s`), sincronizada com `card54_dispatch`, pose `03_contact` e `card54_contact`.
- **Descarte e Exaustão:** descarte em arco seguro fora das zonas protegidas (`CARD_DISCARD_DUR = 0.22s`); exaustão distinta (`CARD_EXHAUST_DUR = 0.34s`) com estreitamento horizontal, deriva ascendente (`-38 px`), aro âmbar/carmesim e folha `card54_exhaust` sem entrar na pilha de descarte.

---

## 4. Desempenho e VRAM (3× execuções — 5.6 vs 5.7/5.8)

Mesmo roteiro (`perf_acoes_54.gd`), semente `52053`, `1280×720`, VSync desligado, 240 quadros, RTX 3060 (`--main-pack`):

| Versão | Execuções | Média (ms) | P95 (ms) | Máximo (ms) | VRAM (Texturas) | Órfãos |
|---|---|---:|---:|---:|---:|---:|
| **5.6** | 3× | 4,94 – 5,18 | 6,85 – 7,24 | 50,38 – 66,61 | 184 MB | 0 |
| **5.7/5.8** | 3× | 5,98 – 6,10 | **7,84 – 8,84** | **31,50 – 62,13** | **130 MB (-54 MB)** | **0** |

A compressão VRAM (`compress/mode=2`) aplicada às 21 folhas legadas em `assets/fx/` e a remoção do pré-carregamento antecipado das folhas pesadas `ego_*` reduziram a memória de texturas em **54 MB** (`184 → 130 MB`), mantendo P95 muito abaixo de `16,67 ms` (164–167 FPS médios) e picos a quente em ~31–32 ms.
