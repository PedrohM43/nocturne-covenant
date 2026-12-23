# NOCTURNE COVENANT — Fase 5.9 | Animações (Muse)

## Sistema

Sequências orientadas por dados registradas por `Sequence59.register_all()`
sobre o contrato extensível da 5.8 (`register_action_sequence` /
`resolve_sequence_frame` / `action_pose_for_time` / `action_motion_curve`).
Cada quadro define duração (peso de timing), offset de alinhamento medido +
deslocamento artístico, escala, rotação, pivot, fase e evento
(contact/recoil/guard/release/critical/pose/down). Transições sem crossfade
para não duplicar membros/rostos; suavização de offset/escala/rotação na
apresentação com snap maior no contato. Cache LRU de quadros com teto de 56;
texturas sob demanda, nada pré-carregado em massa. Fallback: sequência
ausente/arquivo ausente/asset simulado ausente devolve `{}` e a apresentação
cai nas 5 poses originais ou no rig articulado de 7 camadas. Movimento
Reduzido ignora sequências e partículas texturizadas, mantendo expressões e
rig (contrato anterior preservado e testado).

## Categorias por personagem (27 quadros novos cada)

| Categoria | Quadros novos | Uso em eventos reais |
|---|---|---|
| ATTACK | 5 in-betweens (+5 poses originais = 10) | cartas de dano (`attack`/`aoe`), contato no índice 5 sincronizado a efeito/reação/feedback |
| DAMAGE | 3 | perda real de PV (`hp_loss`), interrompe defesa/conjuração |
| DEFENSE | 3 | bloqueio com escudo (`block`) e cartas de escudo puro/bastião |
| CAST | 4 | cartas de suporte com efeito ativo (`support`); Postura Fria do Kaelen = CAST pelo critério de efeito ativo |
| ULTIMATE | 4 | Supremas/Ego (`ego`), cut-in + folha de efeito no quadro de liberação |
| EXHAUSTION | 2 | estresse alto/crítico (`stress`), postura persistente em estresse crítico |
| VICTORY | 3 | vitória (hold no quadro final) |
| DEFEAT | 3 | derrota/colapso (hold no quadro final) |

## Personalidade (duração total a 1×)

| Herói | Ataque | Dano | Defesa | Conjuração | Suprema | Exaustão | Vitória | Derrota |
|---|---|---|---|---|---|---|---|---|
| Rinne (firme, peso, recuperação controlada) | 0,60 | 0,46 | 0,52 | 0,62 | 1,05 | 0,70 | 0,95 | 1,15 |
| Kaelen (incisivo, antecipação curta, inércia) | 0,54 | 0,40 | 0,44 | 0,52 | 0,95 | 0,62 | 0,85 | 1,05 |
| Sera (fluida, ritualística, secundário em cabelo/roupa) | 0,64 | 0,50 | 0,56 | 0,72 | 1,15 | 0,78 | 1,05 | 1,20 |
| Vex (ágil, precisa, recuperação veloz) | 0,50 | 0,36 | 0,40 | 0,48 | 0,88 | 0,55 | 0,80 | 1,00 |

Curvas cinéticas individuais da 5.8 (`ACTION_MOTION_CURVES`) continuam
modulando deslocamento/rotação por fase (prep/drive/contact/follow/recover).

## Continuidade anatômica

Alinhamento medido por quadro (bbox + centro de massa vs. retrato de repouso),
offsets amortecidos e suavizados por categoria, registrados em
`build/Muse59/relatorios/alinhamento_seq59.json` e embutidos em
`Sequence59.ALIGN`. Validação visual em velocidade normal e em folhas de
contato densas (equivalente a câmera lenta) dos vídeos QA59: ataque da Rinne
sem saltos de escala nem rostos duplicados; cabeça/ombros estáveis entre
in-betweens e poses originais.

Validação por cenário QA59 (poses efetivamente exibidas registradas em
`build/Muse59/testes/qa59_*.json`): cada herói exibiu as 10 poses de ataque,
3 de defesa, 4 de conjuração, 3 de dano e 4 de Suprema no seu vídeo
individual; reações exibiram dano/defesa/conjuração/exaustão nos 3 heróis;
vitória e derrota exibiram as 3 poses de cada categoria; Movimento Reduzido
não exibiu nenhuma pose de sequência (cache 0). Folhas de contato em
`build/Muse59/evidencias/personagens/` inspecionadas visualmente (Rinne em
detalhe quadro a quadro; Sera/Vex/cartas/Supremas/resoluções por folha).

## Supremas cinematográficas

Sequência por herói: destaque + escurecimento dos demais → pose de
concentração (01_focus) → faixa legível da habilidade (cut-in 0,88 s) →
carga (02_charge) → liberação (03_release) sincronizada à folha de efeito
`ego_*` (Rinne ≈0,553 s; cúpula após a saída da faixa, título “Bastião Eterno
de Kurogane” nunca coberto) → impacto/reação dos alvos → recuperação
(04_recover) → retorno ao combate. Partículas texturizadas na cor do dono e
hitstop localizado conforme a 5.8.

## Cartas

Compra com arco/rotação/settle (5.7) + efeito `card_manifest`; hover com
elevação, ampliação, edge glow e reflexo mágico (overlay); seleção com
selection glow e indicação de alvos; utilização sincronizada à antecipação do
personagem e ao contato (`card_activation`, combo quando aplicável);
descarte com trajetória e `card_disintegrate`; exaustão distinta com
`card_exhaust`; revelação rara com `card_rare_reveal`. Molduras por dono e
foil aditivo em alpha moderado preservam título, custo, descrição e arte.
