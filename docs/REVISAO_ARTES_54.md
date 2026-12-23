# Revisão da produção visual • 15/12/2026

Pasta conferida em [ProducaoGemini](../build/ProducaoGemini/). O material está em build/, ignorado pelo Git. Preserve uma cópia antes de limpar builds ou mudar de máquina. O jogo ainda usa os recursos anteriores.

## Inventário e qualidade

- 6 bases e 36 quadros RGB 2048 × 2048. Os 36 quadros têm conteúdo distinto. São variações das artes-base obtidas com máscaras, partículas e fragmentação, conforme o registro de produção. A observação de quadros pendentes na entrada inicial de ego_rinne está desatualizada.
- 6 [folhas WebP](../build/ProducaoGemini/spritesheets/) sem perdas, de 3072 × 512. Conferi as 36 células contra os PNG reduzidos com Lanczos para 512 × 512. Todas coincidem. Em draw_glint, a borda de célula chega a 6/255. Verificar se o brilho residual aparece na composição aditiva. Nas outras cinco folhas a borda é preta.
- 20 poses e 28 camadas com alfa. Rinne usa 600 × 804, os demais 600 × 800. Os 48 PNG têm conteúdo distinto. Os nomes de poses correspondem aos nomes definidos em CharacterExpressions.gd. Copiar apenas as imagens selecionadas, sem incluir os scripts Python das pastas de camadas.

## Recomposição de repouso

Comparei os valores RGBA de cada conjunto com assets/portraits/cut/<id>.webp. Ordem de baixo para cima usada no cálculo de composição alfa sobre preto — back_hair, cloth, torso, arm, accessory, head, bangs. A porcentagem mede a fração da tela com diferença superior a 30/255 em pelo menos um canal RGB. A última coluna conta pixels cuja opacidade caiu de mais de 80% para menos de 20%.

| Personagem | Diferença na tela | Pixels com perda de opacidade |
|---|---:|---:|
| Rinne | 1,11% | 0 |
| Kaelen | 0,67% | 2.801 |
| Vex | 3,49% | 1.999 |
| Sera | 8,78% | 8.989 |

A diferença inclui decisões artísticas, como a retirada da magia junto à mão de Sera. No registro dela há duas ordens sugeridas para torso e cloth. A ordem acima ficou mais próxima do recorte. Revisar o véu e a mão de Sera, as junções de Vex e a capa de Kaelen sobre fundo claro. Movimentos amplos podem expor áreas reconstruídas. Começar a validação pela Rinne, conferindo a troca de lado da fita e a continuidade entre as poses 02 e 03.

## Para a integração

1. Ver os [quadros](../build/ProducaoGemini/previews/quadros_efeitos_painel.jpg) em tempo real. A cúpula ainda está visível no último quadro da Suprema. Avaliar uma redução gradual de opacidade na saída.
2. Conectar card54_dispatch ao voo e manter o efeito alternativo da Suprema. O teste art54_missing_assets_safe deve simular a ausência dos arquivos, pois hoje exige que as poses e as camadas da Rinne estejam ausentes.
3. Testar as poses e camadas separadamente. Conferir pivôs, escala da cabeça, retorno ao repouso e legibilidade dos PV antes de aplicar ao elenco inteiro. Esta revisão é estática e não altera o jogo.
