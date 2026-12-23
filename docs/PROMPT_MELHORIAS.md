# Prompt para a próxima rodada de Nocturne Covenant

Trabalhe em C:\Users\King\Downloads\p1 com Godot 4.7.2. Leia a segunda verificação de docs/ANALISE_NOCTURNE.md, baseada em f975a34. Confira o HEAD e mudanças locais. A seção de ce0017e é histórica. Preserve as melhorias já entregues, o trabalho de outros agentes, os saves v2/v3, as artes, as poses e o idioma. Quero implementação, testes e evidências. Priorize integridade do progresso antes de redesenho ou conteúdo.

## 1. Criar testes que atravessem reinícios reais

Use um perfil de aplicativo descartável, separado do jogador. Confirme o caminho de user:// antes de qualquer escrita. Para cada cenário, encerre a engine e abra outro processo usando o mesmo perfil de teste. Registre o JSON, os valores relevantes e o log antes e depois. Não dependa só de recarregar o singleton na mesma sessão. Reproduza primeiro as divergências descritas abaixo.

## 2. Corrigir os quatro problemas de progressão

- Opções no menu. Inicie uma sala, feche, reabra e salve volume ou velocidade antes de Continuar. Feche de novo. A expedição precisa continuar com o mesmo mapa, nó, seed, PV, deck e inventário. MainMenu.gd chama save_game quando run_active ainda é falso. Preserve o run_resume pendente. Confira também primeiro acesso sem campanha e Novo Jogo intencional.
- Backup persistente. Em GameState.gd, recupere um backup válido inclusive se o principal estiver ausente. Preserve o arquivo inválido e restaure o principal com segurança sem substituir a única cópia boa. Teste duas reaberturas seguidas sem interação, JSON truncado, objeto vazio, tipos e IDs inválidos, arquivo temporário e falha ao promover a gravação. Mantenha compatibilidade com campanhas antigas. Mostre ao jogador falhas de gravação.
- Eventos. Corrija _apply_run_dict na linha 876 da base analisada. EventView usa índices inteiros, inclusive na busca por eventos já vistos. Valide e normalize os dados do JSON. Não declare sucesso nem apague o checkpoint quando a restauração for parcial. Teste histórico com vários eventos, contagem de salas e mortes e escolha de Ato 2 após evento.
- Recompensas. Evite que add_gift, modify_relation ou outro método auxiliar grave a expedição parcialmente resolvida. Separe estado em memória do último checkpoint confirmado. Antes de concluir uma sala, retomar deve restaurar o início dela com sorteios estáveis. Depois, deve restaurar os créditos e o avanço juntos, uma única vez. Cubra Elite com presente antes da escolha de carta, evento loot, mercador, chefe, retorno vitorioso, retirada e derrota. Na Elite da reprodução, o estado inicial de 117 PV, 65 Estilhaços e 45 Cinzas deve voltar integralmente se interrompido antes da decisão. Após conclusão, conferir também relíquia, carta, presente e resumo. Garanta que a finalização da incursão faça uma única transição persistente.

## 3. Fazer a previsão corresponder à execução

Use um cálculo compartilhado e sem efeitos colaterais para inspecionar e executar cartas. Não consuma aleatoriedade na inspeção. Teste Golpe de Ferro sem bônus contra inimigo sem escudo, com mais de 22 PV, Tenacidade 1 e contador 1. A prévia deve explicar 10 de Quebra + 12 do golpe e prever que não há reação imediata. Após executar, o contador deve estar em 2. Cubra múltiplos alvos, escudo, mitigação, tensão, estresse individual, limite de mão e alvos derrotados. Confira a leitura por mouse, teclado e toque longo com oito cartas em 16:9 e 20:9. Evite esconder custos, nomes e efeitos ao inspecionar.

## 4. Entregar evidência

Execute os 25 testes existentes e as novas regressões. Rode também o menu por 300 frames em modo headless. Investigue avisos ObjectDB e diferencie o erro de JSON intencional de erros reais. Nenhum SCRIPT ERROR pode passar como sucesso. Entregue tabela de resultado antes/depois, arquivos alterados, capturas comparáveis e o que ficou sem testar. Não publique nem substitua os builds distribuídos. Preserve o perfil real do jogador durante toda a execução.
