# Nocturne Covenant

RPG de fantasia sombria e construção de baralho. Em Véspera, o Vigia reúne três heróis entre Kaelen, Rinne, Vex e Sera para enfrentar a Fenda de Obsidiana.

## Abrir o jogo

1. Use o Godot 4.7.2, edição padrão. A versão de trabalho foi testada no Windows com o renderizador de compatibilidade.
2. No gerenciador do Godot, escolha **Importar** e selecione [project.godot](project.godot).
3. Aguarde a primeira importação de texturas e fontes. Pressione **F5** para iniciar pelo menu.

Se o comando `godot` estiver no PATH, também é possível executar a partir da raiz do projeto.

```shell
godot --headless --path . --import
godot --path .
```

O arquivo Jogar.bat aponta para a instalação da máquina de desenvolvimento. Em outro computador, use o editor ou os comandos acima. O progresso do jogador fica em `user://` e não acompanha o repositório.

## Prólogo e Capítulo I jogáveis

**Ecos da Maré Zero** abre com os quatro companheiros diante do Farol. Use o mouse ou as setas e Enter. **Continuar** indica o trecho salvo. Em **Opções → Como jogar**, leia o guia com as setas ou Page Up e Page Down. Esc volta às opções. O movimento reduzido também se aplica à tela de título e à entrada na cozinha.

Selecione **Novo Jogo** para iniciar [A última chama](docs/PROLOGO.md). Depois da Sentinela Oca, anote o nome de Lúcia, assuma o posto de Vigia e dê sua primeira ordem a Véspera. A Guarda e o Arquivo trazem pistas diferentes. Nina deixa sua marca no mapa antes do segundo andar. **Continuar** preserva o caminho das campanhas anteriores.

No Capítulo I, leve a lanterna de Alden a Bram e examine a alça. Depois do Jardim, cada carta jogada no próximo combate acende uma das quatro vidraças. A vitória completa a luz. Quando a janela aparecer, escolha entre tocar o vidro ou usar a pista da primeira ordem.

Em [Quem fica](docs/PROLOGO.md#quem-fica), reúna o conselho e decida como proteger o cais. Depois da resposta da cidade, escreva uma palavra para Sera. O **Caderno do Vigia** no mapa guarda as duas pistas e a ordem dada às famílias. Campanhas que já tinham revelado a janela podem abrir **Reunir conselho** entre salas do Ato 1.

Após o quarto andar e o conselho, entre na [Cisterna dos Ecos](docs/PROLOGO.md#a-cisterna-dos-ecos). Limpe o sal do vidro, procure o quarto lugar à mesa e responda às batidas. A cena acompanha o seu caminho, mesmo se a expedição passar longe do evento do canal. A anotação fica no caderno do mapa e na Cisterna do Leste, em Véspera.

Após o quinto andar e a Cisterna, entre na Taverna das Cinzas para jogar [A testemunha](docs/PROLOGO.md#a-testemunha). Examine os dois livros em qualquer ordem. Quando a maçaneta girar, abra a porta.

Em [O sapato esquerdo](docs/PROLOGO.md#o-sapato-esquerdo), investigue o que Lívia trouxe e escolha como responder. O Caderno do Vigia guarda o que aconteceu na taverna. No oitavo andar, enfrente o Arauto da Maré Zero. Preste atenção ao sino.

Depois da vitória, siga as pegadas em [Uma coisa que aconteceu depois](docs/PROLOGO.md#uma-coisa-que-aconteceu-depois). O mapa do cais é a chave para a última pergunta. Ao fim do capítulo, decida entre voltar a Véspera e descer ao Abismo do Eclipse.

O [guia de personagens](docs/PERSONAGENS.md) apresenta as vozes do Vigia, de Kaelen, Sera, Rinne e Vex. Em Véspera, aproxime-se dos companheiros nas conversas e nos encontros. No combate, observe o que o trio diz entre um golpe e outro.

## Estrutura

| Pasta | Conteúdo |
| --- | --- |
| [scenes](scenes) | Menu, cidade e expedições |
| [scripts/core](scripts/core) | Estado da campanha, mapas, personagens e cartas |
| [scripts/ui](scripts/ui) | Telas e fluxo do jogo |
| [scripts/d1](scripts/d1) | Palco de combate e animações |
| [assets](assets) | Ilustrações, sprites, fontes e shaders |
| [tools](tools) | Ferramentas de criação e verificação |
| [docs](docs) | Documentação de desenvolvimento e revisões anteriores |

## Revisão D11.1

O Golpe de Ferro usa 20 poses. A cena de [ensaio do trio](build/594D11/verificacao_2212/ensaio_trio.gd) cobre o golpe de Kaelen, a defesa de Rinne e o salto de Vex. Rode testes que gravam dados em um perfil de teste isolado.

O prólogo e as sete cenas do Capítulo I estão integrados à expedição. A compreensão da história e o ritmo da primeira partida ainda precisam de avaliação com jogadores novos. A recuperação entre os dois pontos de gravação da vitória sobre o primeiro chefe segue pendente.

Este repositório contém os arquivos-fonte do jogo. Caches de importação, executáveis, perfis pessoais, backups e acervos de produção externos ficam fora dele.
