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

A prioridade de produção é apresentar o primeiro ato com o prólogo jogável e a história integrada aos combates. A abertura narrativa ainda está em planejamento. A recuperação após falha de gravação na transição do primeiro chefe permanece pendente.

Este repositório contém os arquivos-fonte do jogo. Caches de importação, executáveis, perfis pessoais, backups e acervos de produção externos ficam fora dele.
