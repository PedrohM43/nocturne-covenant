# 5.94B • Apresentação da Sera no combate

A cópia de trabalho `p1_VISUAL_594B` parte da versão `d92e3a9` do jogo. A referência visual é o pacote `NC_ASSETS_594A8_VISUAL_LAB` V2. Os retratos do grupo usam enquadramento de busto. O shader `assets/sera594b/portrait.gdshader` recorta o corpo e suaviza a transição com o painel. A posição e o gesto vêm dos quadros originais.

## Como funciona

- `scripts/ui/BattleView.gd` continua dono da mão, da validação de PA, da seleção de alvo, do dano, das pilhas e dos resultados. O estágio recebe a carta aceita e uma referência ao voo. O alvo fica registrado no lançamento para manter o efeito correto quando há cliques rápidos.
- `scripts/ui/SeraStage594B.gd` encaixa a fase de preparação no intervalo até a liberação da magia. A fase de voo vai até o quadro de impacto. O cruzamento para descarte ou exaustão apresenta esse quadro antes de `_present_contact`. O efeito usa a posição da palma no quadro de liberação. A animação reage à perda de vida do grupo e retorna ao repouso.
- O jogador pode lançar outra carta durante a recuperação. A nova ação tem prioridade visual. Cada voo mantém seus próprios efeitos e resultados. A lógica da batalha permanece no projeto principal.
- O perfil de movimento reduzido preserva a apresentação anterior. Se faltar uma textura ou o clique acontecer antes da carga do clipe, a carta continua pelo caminho anterior. Há uma solicitação de textura por vez, com prioridade para repouso e cartas da mão. As páginas h512 são importadas pelo Godot com compressão de GPU. A memória é liberada ao sair do combate.
- Os arquivos `assets/sera594b` contêm as páginas aprovadas, os selos, orbes e o índice `clips.json`. Este índice deve continuar incluído nos dois presets de exportação.

## Reprodução dos testes

Execute Godot 4.7.2 na raiz da cópia de trabalho com APPDATA e LOCALAPPDATA isolados. O cenário abaixo exige `--qa-profile` e cria uma partida de teste dentro da RunScene. Escolha uma pasta nova para cada execução. Exemplo em PowerShell, com caminho do Godot já definido em $godot.

```powershell
$saida = Join-Path $env:TEMP ("nc-594b-" + [guid]::NewGuid())
$env:APPDATA = Join-Path $saida "Roaming"
$env:LOCALAPPDATA = Join-Path $saida "Local"
New-Item -ItemType Directory -Path $env:APPDATA,$env:LOCALAPPDATA -Force | Out-Null
& $godot --path . --windowed --resolution 1280x720 res://tools/qa_sera594b.tscn -- --qa-profile "--out-dir=$saida" --input --shots
```

- `--input` passa a tecla 3 ao viewport da cena. A bateria de cartas valida a preparação, impacto e resultado. `--shots` salva as capturas de Chama do Véu. Remova a captura para medir intervalos de quadro.
- `--chain` testa as oito cartas em sequência com energia suficiente, incluindo a chegada a 100 de estresse, a exaustão e uma reação à perda de vida. Acrescente `--fast` para 1,8×.
- `--before` é para testar a versão anterior sem exigir o nó animado. Compare os arquivos `cases.json` entre execuções equivalentes. A assinatura do arquivo é uma comparação do estado registrado, não de toda a campanha.
- `--film --all` é o roteiro da demonstração. Cada jogada começa em condições controladas e usa os métodos do jogo. A gravação tem tempo fixo e não mede FPS.
- `tools/import_sera594b.py` recebe a pasta `01_godot_project/assets/atlases_594A7/h512` da entrega A8. Recria o índice e copia as páginas após verificar SHA-256. As seis texturas de efeito vêm de `01_godot_project/assets/vfx` e já estão no repositório. O jogo funciona sem a pasta do laboratório.

## Como ampliar para outro herói

1. Manter o mesmo contrato visual de `prioritize(hand)`, `begin(id, flight)`, `place(...)`, `release_position()` e `advance(dt)`. O único nó com esse contrato na 5.94B é o da Sera.
2. Para o segundo personagem, extrair o leitor das páginas e o cálculo de tempo para um componente compartilhado. Selecionar a apresentação por dono no palco. Manter separados o enquadramento, os selos, as cores e o mapeamento de cartas de cada personagem.
3. Exigir na arte uma sequência de repouso em loop, uma de reação e um clipe por gesto. Registrar pivô constante, posição da mão por quadro e instantes de liberação e contato. Testar uma carta de cada vez com a formação completa.
4. Repetir os testes com usuário sem o herói no trio, movimento reduzido, cliques sucessivos, 1× e 1,8×. Medir o custo agregado antes de manter vários conjuntos em memória. Validar um aparelho Android real antes de decidir sobre compressão e resolução móvel.
