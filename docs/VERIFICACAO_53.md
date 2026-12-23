# Revisão da etapa 5.3 · 14/12/2026

## Prioridade alta — som altera embaralhamento

Com semente 52052, oito instâncias numeradas da mesma carta e cinco compras, obtive [7, 3, 1, 0, 5] sem som e [5, 7, 4, 1, 6] após uma chamada a AudioManager.play("card_play"). As duas repetições por condição coincidiram no pacote Windows. [Teste](refino53/verificacao/audio.gd.txt) e [resultado](refino53/verificacao/audio.log).

[AudioManager.gd](../scripts/core/AudioManager.gd#L60) usa randf_range global para variar a altura do som quando há um canal disponível. A quantidade de chamadas depende da disponibilidade dos canais. O [embaralhamento](../scripts/ui/BattleView.gd#L2368) usa a mesma sequência aleatória. O isolamento anterior de partículas continua funcionando. Usar um RandomNumberGenerator privado no áudio, incluindo a síntese de ruído, e integrar o teste à suíte. Repetir com som ativo, mudo e canais ocupados.

## Encerramento com áudio

As oito repetições isoladas de preview_iron passaram sem aviso. Um [combate acelerado](refino53/verificacao/rapido.gd.txt) em Godot headless com --fixed-fps 60 e --verbose reproduziu o [aviso de saída](refino53/verificacao/saida.txt) com duas instâncias AudioStreamWAV e três AudioStreamPlaybackWAV. Três repetições com os efeitos silenciados terminaram sem aviso e com as mesmas mãos nos turnos 2 a 4. Isso não comprova aumento contínuo de memória durante o jogo. Investigar a liberação dos canais antes de encerrar o processo de teste.

Para repetir, copiar os roteiros .gd.txt para arquivos .gd em pasta temporária, redirecionar APPDATA e LOCALAPPDATA para perfis descartáveis e usar Godot 4.7.2 na raiz com --headless --verbose --qa-profile --fixed-fps 60 --script seguido do caminho do roteiro. Para o teste do som no pacote, usar --main-pack build/Refino53/NocturneCovenant.exe sem --fixed-fps.

## Demais verificações

O projeto e o executável passaram em 68/68 testes cada. Os 29 cenários de reinício passaram com 150 verificações. O único erro dessa suíte foi o induzido em backup_promote_fail. Na [partida com cliques rápidos](refino53/verificacao/rapid.log), 11 cliques produziram 11 ações, com vitória no quarto turno e 94 PV. Os dois MP4 foram decodificados sem erro. Nos [quadros da Vex](refino53/verificacao/impact.png), a vida caiu de 140 para 135 no impacto e o verso da carta passou brevemente sobre o número de PV ao seguir para o descarte. O APK passou na verificação v2/v3, sem dispositivo conectado ao ADB.
