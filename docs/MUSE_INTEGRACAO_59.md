# NOCTURNE COVENANT — Fase 5.9 | Integração (Muse)

**Data:** 15 de dezembro de 2026
**Cópia de trabalho:** `C:\Users\King\Downloads\p1_MUSE_59` (independente; original `p1` preservado somente-leitura)
**Engine:** Godot 4.7.2-stable (console)
**Escopo:** integração artística e animação cinematográfica dos 178 assets da
`ProducaoVisual57`, sem geração de imagens e sem alterações de gameplay,
balanceamento, economia, progressão, saves, RNG ou narrativa. Fase 6 não iniciada.

## Resumo executivo

- Os **178 assets foram integrados** (108 quadros de personagem + 70 de carta),
  representados por **136 arquivos WebP** no projeto (os 48 quadros de efeitos
  de carta viraram 6 spritesheets de 8 quadros). Nenhum asset foi rejeitado;
  ver `MUSE_ASSETS_59.md` e `build/Muse59/relatorios/rastreabilidade_178.csv`.
- Novo sistema de sequências orientado por dados (`scripts/ui/Sequence59.gd`)
  registra, para os 4 protagonistas, ATTACK (10 quadros: 5 in-betweens novos
  intercalados com as 5 poses originais, contato no índice 5), DAMAGE, DEFENSE,
  CAST, ULTIMATE, EXHAUSTION, VICTORY e DEFEAT, com duração/pesos/escala/
  rotação/offset por quadro, evento de contato, prioridades e aliases de
  eventos reais do combate.
- Cartas ganharam molduras por dono (neutral/rinne/kaelen/sera/vex/ultimate),
  overlays aditivos (foil por dono, edge glow, selection glow, magic
  reflection), partículas texturizadas por dono e os 6 efeitos de ciclo
  (manifest, activation, disintegrate, exhaust, rare reveal, combo).
- Supremas com cut-in cinematográfico (0,88 s), escurecimento dos demais
  heróis, poses novas de concentração/carga/liberação e folha de efeito
  sincronizada ao quadro de liberação; a cúpula dourada da Rinne surge após a
  saída da faixa, sem cobrir “Bastião Eterno de Kurogane”.

## Arquitetura

| Arquivo | Papel |
|---|---|
| `scripts/ui/Sequence59.gd` (novo) | Dados das sequências: durações por personalidade, pesos de timing, contato/evento, escala/rotação/offset (alinhamento medido + deslocamento artístico), prioridades, aliases; registro preguiçoso sem carregar texturas. |
| `scripts/ui/CharacterExpressions.gd` | Contrato extensível da 5.8 evoluído: `has_sequence`, `sequence_duration`, `sequence_contact_time`, `resolve_sequence_frame` (loop/hold_last/rotação/fase/evento/progresso), cache LRU de quadros (teto 56). |
| `scripts/ui/CharacterPresentation.gd` | Toca a sequência fora de rest/focus, overlay cinético por fase, suavização de offset/escala/rotação com snap maior no contato; Movimento Reduzido permanece no rig articulado (contrato preservado). |
| `scripts/ui/BattleView.gd` | Registro das sequências, `_set_hero_act` com prioridades, durações por sequência, exaustão persistente em estresse crítico, vitória/derrota com sequências próprias, Supremas, molduras/overlays/efeitos/partículas de carta, driver QA59 determinístico. |
| `scripts/core/GameState.gd` | Flags `--qa59/--qa59-out/--qa59-shots/--qa59-speed`; perfil QA isolado (`save_qa.json`/`qa_settings.json`). |
| `scripts/ui/MainMenu.gd` | Entrada direta em combate para QA59/vídeo. |
| `scripts/core/SelfTestRunner.gd` | 6 testes novos `ref59_*` (83 → 89). |
| `project.godot` | `importer_defaults`: compressão VRAM (BPTC/ASTC) + mipmaps para os novos assets. |
| `tools/qa59_integrate_assets.py`, `tools/qa59_fix_imports.py` | Integração técnica dos assets (despill, limpeza de alpha, spritesheets, alinhamento) e correção dos `.import`. |

Prioridades de atuação: ultimate/victory/defeat 90 > attack 70 > damage 65
(dano real interrompe defesa/conjuração) > cast/defense 60 > exhaustion 40.
Aliases: `aoe→attack`, `support→cast`, `block→defense`, `hp_loss→damage`,
`stress→exhaustion`, `ego→ultimate`.

Mapeamento de cartas sem dano (apresentação): escudo puro ou bastião pesado
(escudo ≥ 15) = DEFENSE; carta sem dano com efeito ativo
(compra/energia/cura/debuff/bônus) e escudo < 15 = CAST. A Postura Fria do Kaelen
(escudo + bônus de ataque) classifica como CAST por esse critério; a defesa
dele vem da reação de bloqueio.

## Decisões artísticas

- **Timing acima de contagem:** pesos não uniformes seguram antecipação e
  contato; transições passam rápido. Sem crossfade entre poses (evita membros/
  rostos duplicados); continuidade vem de alinhamento medido (base e centro de
  massa), offsets amortecidos/suavizados e overlay cinético.
- **Personalidade no ritmo:** ataque Vex 0,50 s < Kaelen 0,54 s < Rinne 0,60 s
  < Sera 0,64 s; conjuração da Sera 0,72 s (ritualística) vs. Vex 0,48 s.
- **Sera preservada:** `restore_cloak`, `restore_sera_face`, teste
  `sera_face_detail`, olhos vermelhos/franja/torso intactos; rosto de repouso
  não é aplicado sobre pose de ação; despill removeu resíduo verde das bordas.
- **Cartas legíveis:** molduras/overlays em alpha moderado sobre a arte já
  corrigida na 5.7 (exposição/gamma preservados); efeitos de ciclo curtos
  (0,36–0,55 s) sincronizados aos eventos reais (compra/uso/descarte/exaustão).
- **Impacto sem exagero:** hitstop localizado da 5.8 mantido (0 ms em
  Movimento Reduzido), partículas com teto e sem emissão em repouso.

## Skills utilizadas

Skills locais do PC (`C:\Users\King\.codex\skills`, 12 lidas) e custom skills
do Muse (godot_2d_animation, sprite_animation, vfx_and_lighting_2d,
godot_particles, godot_shaders_basics, game_art_pipeline), aplicadas em
timing de animação, direção de movimento, partículas e pipeline de assets.

## Testes (resumo; detalhes em `build/Muse59/testes/`)

- Autoteste do projeto: **89/89** (83 anteriores preservados + 6 novos
  `ref59_*`), log sem ERROR/WARNING/SCRIPT ERROR/SHADER ERROR/Parse Error.
- Autoteste do executável Windows exportado: **89/89**.
- Persistência/reinicialização: `qa_restart.ps1` **29/29**, 0 falhas.
- Combates rápidos QA59: **10/10** concluídos (4 formações, órfãos 0, sem erros de log); velocidade acelerada 3× concluído sem erros.
- Fallback de assets ausentes, Movimento Reduzido, transições, cache limitado
  e prioridades cobertos pelos testes `ref59_*` e pelos cenários QA59/vídeos.
- Logs completos em `build/Muse59/testes/` inspecionados por
  ERROR/SCRIPT ERROR/SHADER ERROR/WARNING/Parse Error/Compile Error.

## Entregáveis

`build/Muse59/` com Windows, Android, evidências (antes/depois/personagens/
cartas/supremas/resoluções), 12 vídeos, performance, testes e relatórios.
Ver `MUSE_HANDOFF_59.md`.
