# Rinne Tachibana • expressões e reações

13 de dezembro de 2026 · Godot 4.7.2 · Projeto p1 · Base 1170dbf com alterações locais, incluindo as etapas de [combate](PALCO_COMBATE.md) e [formação](FORMACAO_ESQUADRAO.md).

## Como avaliar

Use a versão em [Windows](../build/Rinne/NocturneCovenant.exe) ou o [APK de depuração](../build/Rinne/NocturneCovenant.apk). A [demonstração de 17 segundos](../build/Rinne/Rinne.mp4) usa ações programadas em uma cena temporária com perfil descartável. As capturas mostram o jogo renderizado. Os pacotes e o vídeo ficam em build/Rinne, diretório local ignorado pelo Git. O pacote anterior em build/Formacao antecede esta etapa.

| Situação | Resultado a conferir |
| --- | --- |
| Cidade | Com inimizade alta, abrir [Conversar](expressoes-rinne/angry.png). Escolher uma resposta e conferir a fala, a expressão e a variação efetiva do vínculo. Continuar deve voltar às ações sem reaplicar o efeito. |
| Presentes e encontro | Comparar [chá](expressoes-rinne/happy.png) e [Fita Escarlate](expressoes-rinne/surprise.png) em ciclos separados. No [encontro](expressoes-rinne/date_after.png), agradecer e conferir a bênção de Rinne. |
| Formação e combate | Selecionar Rinne na formação. Comparar [determinação](expressoes-rinne/determined.png), [dor](expressoes-rinne/hurt.png) e [tristeza](expressoes-rinne/sad.png) a partir de 80 de Estresse. |
| Colapso | Conferir a [instrução dos Ecos](expressoes-rinne/break.png) sem interferência dos números flutuantes. O [Colapso](expressoes-rinne/collapse.png) prevalece sobre o dano. Jogar dois Ecos e conferir a [recuperação](expressoes-rinne/recover.png). |

## Implementação

- [Atlas 4 × 2](../assets/portraits/rinne_faces.png) em ordem de leitura, com neutral, happy, angry, sad, surprised, determined, hurt e collapse. A arte original continua disponível. Somente Rinne recebeu as variações.
- [ThemeUI](../scripts/ui/ThemeUI.gd) seleciona a região e mantém o retrato original dos demais. O [shader](../assets/fx/hero_fade.gdshader) combina olhos e boca com o recorte do palco. O alinhamento foi calibrado para o rosto da Rinne.
- [TownDB](../scripts/core/TownDB.gd) associa falas e presentes às reações. [TownScene](../scripts/ui/TownScene.gd) faz a transição em 0,15 s, bloqueia a repetição da escolha e calcula a diferença após aplicar os limites dos medidores.
- [SquadFormation](../scripts/ui/SquadFormation.gd) mostra determinação na seleção. [BattleView](../scripts/ui/BattleView.gd) trata dano por 0,55 s, foco, Estresse, Colapso e recuperação.

## Verificação

Passaram 40 de 40 testes no [projeto](expressoes-rinne/fonte.json) e 40 de 40 no [executável Windows](expressoes-rinne/windows.json). Os [29 cenários de reinício](expressoes-rinne/reinicios.json) passaram com 150 verificações. O cenário backup_promote_fail simula falha de gravação e gerou o aviso e o erro esperados. O apksigner verificou as assinaturas v2 e v3. Sem aparelho conectado ao ADB, a execução Android permanece pendente.

Para repetir, abra uma sessão PowerShell na raiz, defina $g com o caminho do Godot de console e use um perfil temporário exclusivo.

```powershell
$q = Join-Path $env:TEMP ("RinneQA-" + [guid]::NewGuid())
New-Item -ItemType Directory -Path $q | Out-Null
$anterior = $env:APPDATA
try {
    $env:APPDATA = $q
    & $g --headless --path . --self-test "$q/test.json"
} finally {
    $env:APPDATA = $anterior
}
& ./tools/qa_restart.ps1 -Godot $g -ProfileDir "$q/restarts"
```

Em [SelfTestRunner](../scripts/core/SelfTestRunner.gd), rinne_atlas verifica oito regiões distintas e a arte dos demais. rinne_city cobre 15 respostas em cinco variantes, quatro presentes, repetição de clique e limite de inimizade. rinne_battle cobre a sequência de combate. A avaliação de identidade facial exige inspeção visual.

## Para o próximo agente

1. Repetir o roteiro em Android físico. Conferir toque duplo, legibilidade do texto mais longo, recortes laterais e transições em 16:9 e em tela larga.
2. Antes de ampliar o elenco, comparar a Rinne neutra com as outras expressões no mesmo enquadramento. Observar pupilas, contorno da boca, franja e fita durante a troca.
3. Sugiro continuar com Sera. Separar por personagem o caminho do atlas e a posição das máscaras. Calibrar pelo retrato de Sera, preservar o retorno à arte original e associar as reações ao texto dela. Repetir as três famílias de testes e capturar os mesmos estados para comparação.
