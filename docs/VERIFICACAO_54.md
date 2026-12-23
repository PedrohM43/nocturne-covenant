# Verificação independente da etapa 5.4

14/12/2026 · Nocturne Covenant · Godot 4.7.2 · Entrega parcial

## O que ainda impede concluir a etapa

1. **Encerramento do áudio.** Em 6 de 10 combates rápidos com som, a Godot acusou 2 ou 4 instâncias de áudio ainda vivas ao sair. As dez execuções terminaram com vitória e 94 PV. O resultado diverge das dez saídas limpas registradas na entrega. Isso não demonstra crescimento contínuo de memória durante o jogo. [Extrato das dez execuções](arte54/revisao/encerramento.txt). Repetir com o [roteiro rápido](refino53/verificacao/rapido.gd.txt) copiado para um .gd temporário, perfis APPDATA e LOCALAPPDATA descartáveis e Godot de console com --headless --verbose --main-pack build/Arte54/NocturneCovenant.exe --qa-profile --fixed-fps 60 --quit-after 2000 --script seguido do caminho do roteiro. Inspecionar o log depois que o processo terminar. A contagem de nós órfãos no autoteste não detecta essas referências.
2. **Produção artística.** Os três materiais de interface estão presentes. Faltam as 20 poses, as camadas articuladas dos quatro personagens, a folha da Suprema de Rinne e as cinco folhas de efeitos de cartas. O [relatório de entrega](ARTE_ANIMACOES_54.md) atribui a pendência às limitações das ferramentas de geração. A [Suprema](../scripts/ui/BattleView.gd#L2608) continua usando aegis enquanto ego_rinne.webp estiver ausente.
3. **Integração das artes futuras.** [CharacterExpressions](../scripts/ui/CharacterExpressions.gd#L480) define caminhos, pivôs e funções de carga. As telas ainda não usam essas funções para exibir as novas camadas e poses. [card54_dispatch](../scripts/ui/BattleView.gd#L167) aparece no registro de efeitos, sem chamada na trajetória. Copiar os arquivos para as pastas não basta.
4. **Teste incompatível com a entrega futura.** [SelfTestRunner](../scripts/core/SelfTestRunner.gd#L1662) exige que a Rinne não tenha camadas nem poses completas. O teste falhará ao instalar o conjunto. Simular ausência de recursos de forma controlada e criar outro teste com os arquivos presentes. Conferir a identidade da folha usada, além do número de efeitos e do ganho de escudo.

## Validação

O [projeto](arte54/revisao/fonte.json) e o [executável](arte54/revisao/windows.json) passaram nos 73 autotestes por ambiente. Os [29 cenários de reinício](arte54/revisao/reinicios.json) passaram com 150 verificações. A falha em backup_promote_fail foi deliberada. No [teste de áudio](arte54/revisao/audio.txt), as quatro compras com som alternado produziram a mesma sequência [7, 3, 1, 0, 5]. A correção de aleatoriedade foi confirmada.

Os hashes dos dois pacotes conferem com o relatório. O APK passou na verificação v2/v3. O ADB não listou aparelhos. Inspecionei amostras dos quatro vídeos e confirmei a presença de faixas de áudio. A vitória aparece na gravação da batalha. As amostras não cobrem todas as trajetórias possíveis de descarte.

## Próxima entrega

Corrigir o encerramento e o teste de ausência em paralelo à produção artística. Validar uma sequência completa da Rinne com as cinco poses e a Suprema própria antes de replicar a integração nos demais personagens. Manter a versão 5.3 disponível para comparação.
