# Nocturne Covenant • etapa 2 • 13/12/2026

A versão mais recente está em [Windows](../build/Formacao/NocturneCovenant.exe) e [Android de depuração](../build/Formacao/NocturneCovenant.apk). Os binários e a [demonstração](../build/Formacao/Formacao.mp4) ficam em build/Formacao, ignorada pelo Git. O executável da raiz e as exportações anteriores foram preservados. A pasta de trabalho contém as mudanças desta rodada e das anteriores sobre o commit 1170dbf. Conferir git status antes de editar, inclusive o novo SquadFormation.gd e seu .uid.

## Como testar a seleção

1. Abra a aba Expedição em Kurogane. [O trio aparece sobre a cidade](formacao/formacao.png). Os lugares, da esquerda para a direita, correspondem à ordem das Supremas. A posição central recebe o foco inicial.
2. Escolha um integrante e pressione Trocar. [A prévia](formacao/preview.png) coloca a reserva na posição escolhida e mostra a diferença de PV, vínculo, carta de sinergia e bênção, quando aplicável. É possível mudar quem sai antes de confirmar.
3. [Inspecione as cartas](formacao/cards.png). Cópias idênticas são agrupadas. A lista apresenta as cartas iniciais antes dos aprimoramentos aleatórios da Forja. Cancelar ou sair da aba mantém a composição anterior.
4. [Confirme](formacao/confirmed.png). A gravação ocorre aqui. Se a escrita falhar, o trio anterior volta à memória e a tela mantém a proposta para nova tentativa. O comando Entrar na Espiral fica bloqueado por 450 ms para evitar um segundo toque acidental.

## Código alterado

- scripts/ui/SquadFormation.gd concentra arte, transições, seleção, reserva, vínculos, resumo e inspeção. TownScene.gd instancia essa tela no lugar da grade antiga. O mapa e a navegação da cidade continuam disponíveis.
- scripts/ui/ThemeUI.gd fornece o material de retrato para a formação e BattleView.gd. A etapa reutiliza as artes e as máscaras da [etapa 1](PALCO_COMBATE.md).
- scripts/core/GameState.gd aceita um trio opcional no cálculo dos vínculos e dos PV. A prévia não escreve no save, não cria cartas com IDs aleatórios e não altera a lista ativa. A estrutura do save permanece a mesma.
- scripts/core/SelfTestRunner.gd adiciona trio_preview_cancel, trio_swap_persistence e trio_preview_matches_run.

## Validação

[Fonte](formacao/fonte.json) e [EXE exportado](formacao/windows.json) passaram em 37/37 testes cada. Os [29 testes de reinício](formacao/reinicios.json) passaram. O caso backup_promote_fail provoca deliberadamente a falha de gravação no log. O menu rodou 300 frames em modo headless. A assinatura do APK passou nas verificações v2 e v3.

A cena temporária de demonstração usou cliques simulados, uma bênção de Sera e +55 de vínculo entre Sera e Vex sobre o valor inicial. Os valores pertencem ao perfil descartável. A troca de Rinne por Sera levou de 117 a 116 PV e de 15 a 16 cartas. Em [1600×720](formacao/panoramica.png), o clique de entrada gerou uma expedição com Kaelen, Sera, Vex, 116 PV, Eclipse Duplo e a bênção esperada. A gravação em 1280×720 termina após confirmar a troca. O pacote não inclui a cena temporária.

## Continuidade

Repetir a suíte descrita em [CONTINUIDADE_NOCTURNE.md](CONTINUIDADE_NOCTURNE.md). Para capturar a seleção diretamente, usar o parâmetro de captura `--screenshot "town4:$q/formacao.png"` com perfil isolado. Conferir no celular o toque nas extremidades, a rolagem com vários bônus e a legibilidade com recorte de câmera. Não havia dispositivo conectado ao ADB. Verificar também combinações de bônus simultâneos e falha de escrita durante uma troca, ainda sem teste dedicado nessa tela.

A próxima etapa proposta é testar expressões faciais na Rinne e reutilizá-las nas conversas. Esta rodada tratou da formação e preservou o sistema de diálogos.
