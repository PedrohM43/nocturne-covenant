# Revisão independente da integração 5.5

15/12/2026 · Godot 4.7.2 · Windows · RTX 3060

**Parecer** — Os testes funcionais passaram. Recomendo uma rodada curta de correção visual antes da fase 6. Esta revisão acrescentou apenas documentação e evidências.

## Prioridades para o próximo agente

1. **Sera em repouso.** Na [captura do pacote Windows](revisao55/repouso.png), o cenário atravessa quase todo o tronco abaixo dos ombros. Comparar o retrato original com a soma das camadas. Conferir a opção restore_cloak habilitada em CharacterExpressions.gd e desabilitada nos materiais das camadas em CharacterPresentation.gd, linha 91. É uma hipótese a testar. Ver também [revisão das artes](REVISAO_ARTES_54.md). Preservar a continuidade do manto no repouso e na volta da última pose, sem duplicar o rosto.
2. **Suprema da Rinne.** A cúpula dourada prejudica a leitura de “Bastião” e do subtítulo. Ver [gravação em quadros](revisao55/ego.png) e [reprodução independente](revisao55/suprema.png). O roteiro rinne_check.gd da entrega capturava o quadro 18. Repeti com o pacote Windows via --main-pack, --fixed-fps 60 e espera de 42 quadros (0,70 s). Em BattleView.gd, separar no tempo a faixa e o brilho máximo da cúpula, preservando a aplicação de escudo. Conferir quadros 18, 42 e saída a 960×540 e 1280×720.
3. **Desempenho.** Repetir com perfilador no primeiro uso e em repetições com recursos carregados. Isolar carregamento de texturas, shaders e desenho das camadas. Não atribuir os picos a uma causa sem medição.

## Comparação de desempenho

Pacotes Windows com o mesmo roteiro de ações, seed 52053, 1280×720, 240 quadros por execução, sem VSync. Tempos em ms. A ordem alternada permite comparar as duas versões em condições próximas.

| Execução | Versão | Média | P95 | Máximo | Texturas |
|---|---|---:|---:|---:|---:|
| [1](revisao55/perf1.json) | 5.4 | 4,90 | 5,81 | 103,85 | 122 MB |
| [2](revisao55/perf2.json) | 5.5 | 5,30 | 7,59 | 50,53 | 146 MB |
| [3](revisao55/perf3.json) | 5.5 | 5,09 | 6,04 | 44,92 | 146 MB |
| [4](revisao55/perf4.json) | 5.4 | 5,00 | 7,77 | 51,65 | 122 MB |

O P95 de 49,92 ms da [entrega](INTEGRACAO_55.md) não se repetiu. Há picos acima dos 16,67 ms disponíveis a 60 FPS em ambas as versões. As duas amostras por versão não permitem garantir estabilidade. As texturas consumiram mais 24 MB na 5.5.

## Cobertura

- 76/76 no [projeto](revisao55/fonte.json) e 76/76 no [executável Windows](revisao55/windows.json). Inclui cinco poses por herói, quatro heróis, efeitos das cartas e escudo da Rinne de 0 para 28.
- [29 reinícios](revisao55/reinicios.json), 150 verificações. [Dez combates rápidos](revisao55/encerramento.txt) com vitória e 94 PV no mesmo cenário, sem aviso de áudio. [Controle de aleatoriedade](revisao55/audio.log).
- 54 arquivos visuais conferidos byte a byte com a origem. APK com integridade, referências de importação e assinatura v2/v3 verificadas. Sem dispositivo ADB para testar a execução no Android.
- As 14 skills citadas na conversa estão instaladas no Codex. O histórico registra godot-control-layout, godot-verify e imagegen. Nesta revisão usei godot-verify. A entrega não comprova quais skills o Antigravity executou.
