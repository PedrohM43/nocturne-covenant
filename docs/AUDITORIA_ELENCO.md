# Auditoria do Elenco Vivo • 14/12/2026

Revisão independente da entrega local sobre 1170dbf. O projeto e o executável Windows passaram em 52/52 testes cada com `--headless --self-test` em perfil temporário. A inicialização com `--headless --quit-after 300` ficou sem erros. Em `tools/qa_restart.ps1`, passaram 29 cenários e 150 verificações. O único aviso e erro foram os esperados de backup_promote_fail. O apksigner confirmou v2 e v3. O ADB não listou aparelhos.

## Antes de ampliar os diálogos

1. Isolar as preferências no autoteste. [GameState](../scripts/core/GameState.gd#L305) redireciona o save de campanha, mas [SelfTestRunner](../scripts/core/SelfTestRunner.gd#L1188) grava configurações duas vezes no caminho comum. No perfil descartável sobrou settings.json com velocidade 1,8, volume 0,35 e movimento reduzido desativado. Direcionar leitura e escrita para um arquivo de teste. Verificar que um settings.json preexistente fica idêntico e que um perfil sem arquivo continua sem ele.
2. Completar o movimento reduzido na [formação](../scripts/ui/SquadFormation.gd#L310). A opção desativa partículas e movimentos do retrato, mas ainda há deslocamento de entrada e saída e zoom ao selecionar. Aplicar a posição final imediatamente nesse modo e manter destaque por cor e expressão. Testar troca rápida com a opção ligada.
3. Revisar o [combate em 960 × 540](elenco/resolucoes/960x540_battle.png). A carta ampliada cobre textos vizinhos e o Estresse tem corpo pequeno. Testar leitura e troca de foco por toque, inclusive com mão cheia.
4. Medir em Android físico. A [medição anterior](elenco/perf_before.json) e a [posterior](elenco/perf_after.json) mostram 64 para 90 MB de texturas no combate e 174 para 201 chamadas de desenho na formação. A cadência limitada a 75 Hz no PC não permite concluir que o custo de GPU permaneceu igual. Comparar tempo de quadro e memória em sessões prolongadas.

## Avaliação visual

Inspecionei o [painel](elenco/painel_32_expressoes.png) e amostras dos três vídeos entregues. A leitura da emoção é mais clara nos retratos da cidade. A diferença entre os estados neutro e determinado de Kaelen é sutil na escala do combate. Testar um enquadramento mais próximo nas falas antes de encomendar novas artes. As amostras não validam cada quadro de piscada.
