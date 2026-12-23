# Auditoria independente da 5.6

15/12/2026 · Windows · Godot 4.7.2 · RTX 3060

**Entrega parcial.** As duas falhas visuais prioritárias da 5.5 estão corrigidas nos cenários reproduzidos. Falta o refinamento específico das cartas. Esta auditoria só acrescentou documentação e evidências.

## O que falta antes da fase 6

1. **Cartas.** A comparação de scripts com build/Backup56/scripts mostra mudanças em cinco arquivos. BattleView.gd antecipa o carregamento de efeitos e altera redesenho, tremor e Supremas. As rotinas play_card, _rebuild_fanned_hand_nodes, _update_fanned_cards e _draw_card_fly permanecem iguais. O teste de disparo e contato já existia na 5.5. A [amostra do combate](revisao56/combate_completo_56.jpg) mostra cartas em uso, mas não comprova melhoria no ciclo completo. Próxima entrega sugerida — comparar lado a lado, com a mesma mão, compra, foco pelo mouse, seleção, cancelamento, uso, contato e descarte. Testar também em movimento reduzido. Registrar quadros de contato do personagem, efeito, reação e número de dano. Não alterar as regras do combate.
2. **Desempenho.** Medir o custo de abrir a batalha com o pré-carregamento e localizar os quadros mais lentos no profiler. O roteiro atual começa após a abertura. Avaliar carregar apenas efeitos necessários ao baralho e ao trio. Verificar em aparelho Android antes de decidir sobre compressão.
3. **Cobertura.** A variável _hitstop_t em BattleView.gd aparece apenas na declaração. Não há evidência de pausa de impacto nova por essa variável. A entrega não inclui vídeo dedicado ao ciclo das cartas. Esta revisão não validou manualmente derrota, todas as velocidades ou interação por toque.

## Verificações executadas

- Perfis temporários isolados. Godot com `--headless --path . --self-test <arquivo>` no [projeto](revisao56/src.json) e execução direta de NocturneCovenant.exe com `--headless --self-test <arquivo>` no [Windows](revisao56/win.json). Ambos com 78/78, sem ERROR ou WARNING. Os dois novos testes verificam o material do torso e a posição da faixa com atraso de 0,52 s.
- Capturas próprias com `--main-pack <exe> --qa-profile --fixed-fps 60` e adaptações temporárias de verify_56_visuals.gd. O [repouso da Sera](revisao56/56_repouso_1280x720.png) mostra o manto recomposto em relação à [5.5](revisao55/repouso.png). Na Suprema da Rinne, o [título](revisao56/56_suprema_f18_1280x720.png) sai [gradualmente](revisao56/56_suprema_f38_1280x720.png) antes do [brilho máximo](revisao56/56_suprema_f62_1280x720.png). A faixa dos outros três também ficou legível a 960×540 em [Vex](revisao56/56_suprema_f18_vex.png), [Kaelen](revisao56/56_suprema_f18_kaelen.png) e [Sera](revisao56/56_suprema_f18_sera.png).
- APK com CRC íntegro e assinatura v2/v3 confirmada por apksigner. Nenhum dispositivo em adb devices. Os registros entregues pelo agente mostram 29 reinícios, 150 verificações e 10 vitórias rápidas. Esses cenários foram conferidos pelos logs, sem repetição nesta auditoria.

## Desempenho comparado

[Roteiro](revisao56/perf.gd) com seed 52053, 1280×720, VSync desligado, 240 quadros, três cartas aceitas e encerramento do turno. Três execuções por versão via --main-pack. Valores em milissegundos.

| Pacote | Execuções | Média por execução | P95 por execução | Maior quadro | Texturas |
|---|---|---|---|---|---|
| 5.5 | [1](revisao56/perf1.json), [4](revisao56/perf4.json), [5](revisao56/perf5.json) | 6,45 / 6,05 / 5,33 | 8,32 / 8,72 / 7,97 | 53,79 | 146 MB |
| 5.6 | [2](revisao56/perf2.json), [3](revisao56/perf3.json), [6](revisao56/perf6.json) | 5,46 / 6,26 / 5,02 | 7,69 / 8,88 / 6,76 | 76,98 | 184 MB |

O P95 ficou abaixo de 16,67 ms em todas as amostras. O aumento de 38 MB foi consistente. A amostra curta não permite atribuir os picos ao pré-carregamento nem garantir 60 FPS constantes.
