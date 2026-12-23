# Auditoria independente da etapa 5.2

14/12/2026 · Godot 4.7.2 · Base local 1170dbf com alterações pendentes

## Corrigir antes da fase 6

1. **O efeito de exaustão interfere no baralho.** [Partículas](../scripts/ui/BattleView.gd#L4896) consomem a mesma sequência aleatória usada em [shuffle](../scripts/ui/BattleView.gd#L2334). No [teste isolado](animacoes/auditoria_rng.gd.txt), com semente 52052 e oito cópias numeradas da mesma carta, a mão foi [4, 6, 5, 0, 2] sem brasas e [4, 1, 3, 0, 7] com brasas, duas vezes por condição. O teste isolou o efeito e mediu a ordem das instâncias. Para repetir, copie o texto para um arquivo .gd temporário, isole APPDATA e LOCALAPPDATA em uma pasta nova e rode Godot na raiz com `--headless --path . --qa-profile --script <arquivo.gd>`. Usar RandomNumberGenerator exclusivo para efeitos, incluindo faíscas, e comparar as compras em velocidades e modos de movimento diferentes.
2. **O impacto aparece cedo.** Nos [quadros 128 a 148](animacoes/auditoria_impacto.png) do [vídeo 03](animacoes/videos/03_batalha_ritmo_normal.mp4), a vida já caiu de 120 para 115 no quadro 132, com a carta da Vex ainda junto à mão. [Som, reação e número](../scripts/ui/BattleView.gd#L2839) são disparados na resolução. O [contato](../scripts/ui/BattleView.gd#L738) só ocorre após 65 + 190 ms nominais em 1×. Manter a resolução lógica imediata e disparar a apresentação uma vez no contato. Testar também golpe fatal, área, ataques sucessivos e modo reduzido.
3. **A carta perde a aparência durante a saída.** [A miniatura](../scripts/ui/BattleView.gd#L4924) omite custo, título e descrição. O [centro de origem](../scripts/ui/BattleView.gd#L4745) soma metade do tamanho sem transformar esse vetor pela escala e rotação. Transformar o centro local para o espaço de fly_canvas e preservar o desenho inicial antes de simplificar a miniatura. Reduzir seu tamanho antes de cruzar o rosto do alvo. Conferir ainda os títulos parcialmente cobertos em [960 × 540](animacoes/resolucoes/960x540_battle_hover.png).

## Alcance da verificação

O projeto e o executável passaram em 64/64 testes cada com `--headless --self-test`. Inicialização por 300 quadros sem erros. O qa_restart.ps1 passou nos 29 cenários com 150 verificações. O único aviso e erro foram os esperados de backup_promote_fail. As preferências de teste ficaram em selftest_settings.json. Os hashes conferem com o relatório. APK verificado por apksigner v2 e v3. Nenhum aparelho no ADB.

O [teste de fim de batalha](../scripts/core/SelfTestRunner.gd#L1468) cobre vitória, sem simular derrota. O [teste de cancelamento](../scripts/core/SelfTestRunner.gd#L1528) verifica apenas a contagem de nós órfãos. Acrescentar asserções sobre energia, alvo, mão e pilhas. A gravação 03 usa uma mão montada, altera energia e encerra a cena após a troca de turno. Falta uma partida contínua até vitória ou derrota.

Inspecionei amostras dos quatro vídeos e a sequência da Vex quadro a quadro em intervalos de quatro quadros. Os dados de desempenho são da entrega, sem nova medição. O tempo médio de combate com foco passou de 4,29 para 7,60 ms e o percentil 95 de 6,16 para 9,71 ms. Repetir a medição com a mesma sequência e investigar o custo antes de adicionar mais efeitos.
