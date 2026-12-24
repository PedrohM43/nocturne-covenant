# Nocturne Covenant — Game Design Document (MVP)

**Gênero:** Roguelike Deckbuilder + Date Sim Sombrio (Dark Anime)  
**Referências principais:** *Slay the Spire* (estrutura de mapa, salas, economia de cartas/energia) e *Chaos Zero Nightmare* (esquadrão anime, estética sombria, estresse/colapso mental, cidade-refúgio).  
**Engine:** Godot 4.7.2 (GDScript)  
**Plataformas:** PC (Windows) primeiro → Port para Android (interface adaptada para toque/clique único).

---

## 1. Premissa e Atmosfera Sombria

Após o colapso causado pela **Maré Zero**, fendas chamadas **Espirais do Pesadelo** se abriram em Orvela. Nelas, memórias humanas ganham forma monstruosa. Os sobreviventes se abrigam em **Véspera, a Cidade-Farol**, protegida por uma chama instável.

Você é **o Nono Vigia**. Antes da posse, desenhava rotas de evacuação com Alden. Agora comanda Véspera e orienta três Ressonadores na Espiral. O Vigia tem história, voz e decisões próprias. Ocupa o posto de comando fora das três vagas do esquadrão.

**Direção aprovada para os capítulos.** O jogador decide como o Vigia responde aos acontecimentos e que ordens dá à cidade. Os moradores e companheiros devem reconhecer as consequências dessas escolhas. Em Véspera, os encontros também mostram quem o Vigia é quando está fora de serviço.

**Primeira ordem jogável no Ato 1.** Depois de registrar “Lúcia, do forno”, o jogador assume o posto do Vigia e escolhe como investigar. A Guarda ouve Kenji no cais. No Arquivo, Inês junta as aparas de uma lista de rações. O encontro com Nina começa com uma fala diferente conforme a prova encontrada. A pista fica no caderno e o distrito visitado reconhece a decisão. O custo da sala, o trio e a recompensa permanecem os mesmos nas duas rotas. Ver [A última chama](PROLOGO.md).

**A janela de Bram.** O som da lanterna conduz o Vigia à Forja. Sera reconhece uma marca de retirada no cobre. Quatro pessoas aguardavam resgate em uma casa onde hoje moram três. Na próxima luta, as primeiras quatro cartas iluminam a janela. A vitória garante a cena mesmo em um combate curto. O Vigia pode tocar o vidro ou usar o que aprendeu em Véspera. Cada resposta deixa uma lembrança no caderno e na Forja. Essa sequência narrativa funciona sem consumir PA extras, carregar o especial do Vigia ou alterar afinidade.

**Quem fica.** Maren lembra o placar do dominó de Alden e esquece quem venceu. O caminho até a Cisterna começa a sumir do mapa. Sera se oferece para investigar o Registro da Ordem. O Nono Vigia decide entre concentrar as famílias na Taverna das Cinzas ou manter os vizinhos de vigília em casa, aos pares. A ordem determina a cena de Nina, uma página do caderno, uma lembrança pública em Véspera e o eco que poderá surgir no canal. A investigação anterior pela Guarda ou pelo Arquivo continua independente. Se o jogador já incluiu Sera em outro trio, Inês assume a vigilância da Ordem quando ela parte.

Sera pede uma palavra que não tenha importância. O Vigia escreve em azul o nome do caranguejo de Nina. O bilhete na manga prepara um reencontro posterior. A cena termina à entrada da Cisterna. A formação, as recompensas, os vínculos e o especial do Vigia permanecem como estavam.

**A Cisterna dos Ecos.** A cadeira que Nina arrastou na taverna ou a luz de uma janela conduz o Vigia à cozinha vista de outro ângulo. A ação de responder a duas batidas volta com os papéis invertidos. O pescador canhoto pede que sua condição seja registrada. Escrevemos “Bento” e “só por uma noite” na mesma folha. A visão pode ser um eco. O jogador ainda não tem como saber se o homem continua vivo. O assobio que Rinne associa à irmã também fica sem resposta.

A cena IV ocorre uma vez por campanha, assim que o Vigia termina o conselho e o trio supera o quarto andar do Ato 1. As duas etapas podem acontecer em qualquer ordem. O canal continua opcional. [Controles, variações de elenco e retomada](PROLOGO.md#a-cisterna-dos-ecos).

**A testemunha.** Depois do quinto andar e da Cisterna, os quatro companheiros encontram o Vigia na Taverna das Cinzas. O jogador escolhe qual livro abrir primeiro, compara duas assinaturas e confere a promessa de Bento à luz dos recibos. Se Sera desceu com o trio, Inês trouxe o registro. O bilhete volta à cena antes de alguém chegar à porta. Uma lembrança fica na taverna e a pista pode ser relida no caderno do mapa.

**O sapato esquerdo.** A maçaneta gira. Lívia ainda sabe qual pé da filha dói, mas precisa que alguém lhe diga o nome dela. Se o Vigia escoltou as famílias, Kaelen oferece a cadeira que Nina arrastou. Se manteve a vigília nas janelas, Rinne reconhece a luz. Dizer o nome e mostrar primeiro o mapa deixam lembranças diferentes. O jogador observa o chá imóvel e a água que vibra dentro do sapato. O próximo encontro com aquele som será na Fenda.

**O Arauto da Maré Zero.** Antes da primeira mão, o chefe devolve ao grupo uma frase da cozinha. As cartas fazem o sino reagir na nave inundada. As fissuras acompanham a vida do chefe. Quando a última se abre, a água cede lugar à praia. A vida, a intenção e as recompensas vêm do combate da expedição.

**Uma coisa que aconteceu depois.** A pergunta sobre o Almirante permite ouvir uma frase que qualquer eco conseguiria repetir. O jogador também pode ir direto ao desenho novo. A correção de Nina só faz sentido porque a mãe acaba de desenhá-lo. Ela consegue ouvir o Vigia e Lívia. A promessa de trazê-la de volta fica em aberto, assim como o destino de Bento. O Vigia escolhe entre regressar a Véspera e descer ao Abismo. [Percurso, controles e retomada](PROLOGO.md#o-sapato-esquerdo).

---

## 2. Loop Principal do Jogo

```
[ Town: Cidade-Farol ]
  ├─ Conversas e Eventos de História Sombria (escolhas de diálogo)
  ├─ Sistema de Presentes (itens ganhos nas runs)
  ├─ Dinâmica entre Personagens (cenas entre pares com intervenção do jogador)
  └─ Montagem do Esquadrão (escolher 3 de 4 personagens → ver Sinergias & Conflitos)
          │
          ▼
[ Run na Espiral (Estilo Slay the Spire + Chaos Zero Nightmare) ]
  ├─ Mapa Ramificado (8 andares: Combate, Elite, Evento Sombrio, Fogueira, Mercador, Chefe)
  ├─ Combate por Turnos em Esquadrão:
  │    • PV Compartilhado do Esquadrão + Escudo
  │    • 3 Pontos de Energia (PA) por turno, compra de 5 cartas
  │    • Baralho unificado formado pelas cartas dos 3 membros escolhidos
  │    • Estresse Individual (0–100) por personagem → Colapso (Breakdown) aos 100
  └─ Recompensas: Cartas, Relíquias, Estilhaços (ouro) e Presentes para a Town
          │
          ▼ (Vitória contra o Chefe ou Derrota/Retirada)
[ Retorno à Town ]
  └─ Avança o Ciclo da Cidade → novos diálogos, evolução de amizade/romance/inimizade e desbloqueios
```

---

## 3. Personagens (Elenco Inicial do MVP)

O [guia de personagens](PERSONAGENS.md) descreve a personalidade do Vigia e de cada companheiro, com exemplos das conversas na cidade e das reações do trio em combate.

| Personagem | Arquétipo Dark Anime | Estilo de Cartas | Gosta / Odeia (Presentes) |
|---|---|---|---|
| **Kaelen Vance** | Carrasco Silencioso | Dano físico pesado, Execução, bônus sob Estresse | Gosta: *Café Preto Frio*, *Pedra de Amolar* / Odeia: *Lírio Cinzento* |
| **Seraphina "Sera" Noctis** | Herege do Véu | Magia sombria, compra de cartas, alto dano que gera Estresse | Gosta: *Grimório Lacrado*, *Vinho Carmesim* / Odeia: *Selos da Ordem* |
| **Rinne Tachibana** | Sentinela de Cinzas | Escudo, proteção de grupo, redução de Estresse | Gosta: *Chá de Ervas*, *Fita Escarlate* / Odeia: *Dado Viciado* |
| **Vespera "Vex" Kurosawa** | Sombra Risonha | Cartas custo 0, combos, Vulnerável e Corrosão (veneno) | Gosta: *Dado Viciado*, *Doce Amargo* / Odeia: *Diário da Vigília* |

---

## 4. Sistema de Relacionamentos (Town / Date Sim)

**Direção aprovada, pendente de implementação.** Cada companheiro tem **uma única barra de vínculo com o Vigia**. Conversas, encontros na cidade e escolhas nos capítulos desenvolvem a relação. Mais tarde, uma cena pessoal permite ao jogador escolher explicitamente entre aprofundar a amizade e iniciar um romance. A barra representa proximidade. Mesmo no valor máximo, a amizade continua válida sem uma declaração romântica.

As duas rotas podem revelar segredos importantes da história. A diferença aparece nos gestos, nas falas e nos encontros seguintes. A escolha é individual por companheiro. O momento da decisão e o tratamento de conflitos ainda estão em aberto.

**Versão atual.** Afeição e rivalidade continuam separadas. Aos 80 pontos de afeição, [TownDB](../scripts/core/TownDB.gd) indica “Confiança plena”. As [conversas e os encontros](../scripts/core/CompanionLines.gd) permitem proximidade sem presumir uma escolha amorosa. A barra única e a cena de decisão continuam pendentes.

O **Vínculo de Dupla** (`pair_bond`) entre dois Ressonadores é independente da relação pessoal de cada um com o Vigia. Vai de `-100` a `+100`.
- **Cenas entre Personagens:** a cada ciclo na Town, um evento entre dois personagens aparece na praça. O jogador pode conciliar, tomar partido ou incentivar o conflito.
- **Reflexo nas Runs (Estilo Hades/CZN):**
  - **Vínculo Positivo no Trio:** ativa bônus de *Harmonia* (ex: bônus inicial de Escudo, redução de Estresse inicial ou carta de Sinergia).
  - **Vínculo Negativo / Inimizade:** ativa traço de *Tensão* (ex: ataques ganham +2 de dano, mas jogar cartas de rivais em sequência aumenta o Estresse).
  - **Inimizade alta com o Vigia:** altera diálogos na Town para tons hostis/cínicos e reduz o custo de cartas sombrias amaldiçoadas em combate.

---

## 5. Mecânicas de Combate e Mapa

**Comando do Vigia · direção aprovada, pendente de implementação.** O jogador escolhe o momento de usar **uma única habilidade de apoio, uma vez por combate**, para fortalecer o trio enquanto os três Ressonadores carregam suas Supremas. O Vigia continua fora da linha de frente. Cada herói conserva sua própria Suprema.

O efeito, os valores, a duração, o nome e a apresentação do comando permanecem em aberto. [BattleView.gd](../scripts/ui/BattleView.gd) usa hoje uma reserva de EP compartilhada pelo trio. A decisão sobre o Vigia mantém em aberto qualquer mudança nessa reserva.

### Mapa (Slay the Spire)
- 8 andares (7 linhas ramificadas + Andar 8 Chefe).
- Tipos de sala:
  - **Combate:** inimigos da Espiral com intenções visíveis (Ataque, Multi-ataque, Defesa, Estresse, Debuff).
  - **Elite:** inimigos mais perigosos; garantem Relíquia + Presente raro + mais Estilhaços.
  - **Evento Sombrio:** encontros narrativos com escolhas morais (ganhar cartas sombrias, presentes, curar ou arriscar Estresse).
  - **Fogueira (Refúgio):** escolher entre *Curar PV do Esquadrão*, *Acalmar Mentes (reduz Estresse e remove Colapso)* ou *Aprimorar 1 Carta*.
  - **Mercador:** gastar Estilhaços em Cartas, Relíquias, Presentes para a Town ou Remoção de carta do baralho.
  - **Chefe:** confronto climático do Ato 1 (*O Arauto da Maré Zero*).

### Estresse e Colapso (Chaos Zero Nightmare)
- Cada um dos 3 membros do esquadrão possui uma barra de **Estresse (0–100)**.
- Ataques mentais de inimigos e certas cartas poderosas adicionam Estresse ao dono da carta.
- Ao atingir **100 de Estresse**, o personagem entra em **Colapso (Breakdown)**:
  - Insere uma carta de trauma (**Eco do Pesadelo**) no baralho/mão.
  - Enquanto estiver em Colapso, suas cartas perdem eficiência defensiva, mas podem ativar fúria desesperada se o jogador arriscar.
  - Pode ser estabilizado em **Fogueiras** ou ao término da batalha (reduz parcialmente), mantendo a tensão contínua pela run.
  - Jogar 2 Ecos do Pesadelo abre a **Reconstrução Mental** (+12 PV e -2 EP na Ego Skill). Os Ecos são repostos no início da próxima batalha, contando o que já está em mão, compra, descarte e exaustão.
  - **Precedência:** se o Eco não jogado causar dano letal no fim do turno, a derrota vem antes de Corrosão, cura ou vitória. PV zero nunca concede prêmio.

---

## 6. Construção da Cidade-Farol, Dates e Ato 2

### Distritos de Véspera (Cinzas de Memória `✦`)
- **Taverna das Cinzas:** habilita **Encontros Noturnos (Dates)** individuais a cada ciclo, concedendo a *Bênção do Encontro* (+Dano/Escudo nas cartas do parceiro e +1 compra no Turno 1).
- **Torre do Farol:** +14 PV Máx por nível para o esquadrão e +8% de Esperança.
- **Forja de Memórias:** +20 Estilhaços iniciais por nível e aprimora (`+`) automaticamente cartas do baralho no início de cada run.
- **Jardim do Véu:** -8% de Estresse recebido por nível e gera 1 Presente grátis por Ciclo.

### Ato 2 — Abismo do Eclipse
- Após a vitória sobre o Arauto no oitavo andar, o Vigia pode encerrar a expedição com vitória ou descer mais oito andares até o **Soberano do Eclipse**. Na descida, o grupo recupera 35% dos PV máximos. Os aliados perdem 30 de Estresse e saem de Colapso. A **Coroa do Eclipse** concede +1 PA máximo por turno e cobra 6 de Estresse no início de cada combate. Se o grupo já a tiver, a tela mostra o Anel do Pacto ou informa que as duas relíquias já foram obtidas.

---

## 7. Roadmap PC → Android

1. **Fase 1 & 2 (Concluídas — PC & Executável `.exe`):**
   - Arquitetura modular em Godot 4.7.2 (`AudioManager`, `GameState`, `CardDB`, `TownDB`, `MapGenerator`, `BattleView`).
   - Artes dark anime integradas (Muse AI) para os 4 personagens, criaturas com canal alfa e cenários dedicados (Town, Espiral, Fogueira e Mercador).
   - Executável standalone `NocturneCovenant.exe` gerado com recursos embutidos.
2. **Fase 3 (Port Android):**
   - Toda a interface já opera por clique/toque único (`1280x720`, `gl_compatibility`, `emulate_mouse_from_touch=true`).
   - Preset `Android` configurado e APK de depuração assinado gerado em `build/NocturneCovenant.apk` (arm64-v8a, minSdk 24, targetSdk 36).
   - Seguir o passo a passo em `docs/ANDROID_PORT.md` para testar em aparelho e evoluir para `.aab` de loja com assinatura de release.

## Decisões de design

| Data | Decisão | Motivo | Estado |
|---|---|---|---|
| 23/12/2026 | O Nono Vigia comanda a cidade e o trio. Ver seções 1 e 5. | Dar ao protagonista decisões próprias e manter os três heróis como combatentes. | Direção aprovada. Efeito do especial em aberto. |
| 23/12/2026 | Uma barra por companheiro e escolha posterior entre amizade e romance. Ver seção 4. | Permitir amizade profunda sem converter afinidade em romance automaticamente. | Direção aprovada. Implementação futura. |
| 23/12/2026 | Primeira ordem entre a posse e o encontro com Nina. | Mostrar a responsabilidade do Vigia em uma decisão com consequências visíveis. | Jogável localmente. Aguardando avaliação de texto e ritmo. |
| 23/12/2026 | Marca de quatro vidros na alça, na próxima luta e na janela. | Usar a informação da primeira ordem em uma escolha do capítulo. | Jogável localmente. Ritmo e legibilidade aguardam avaliação do jogador. |
| 23/12/2026 | Conselho, segunda ordem do Vigia e bilhete de Sera. | Mostrar como uma ordem afeta as famílias e ligar o desenho de Nina à investigação. | Jogável localmente. Alternativas narrativas para avaliação. |
| 24/12/2026 | A Cisterna e A testemunha levam a promessa do pescador à mesa de Maren. | Deixar que o jogador confronte a palavra de Bento com a cobrança. | Jogáveis localmente. A revisão de leitura com jogadores continua pendente. |
| 24/12/2026 | O sapato esquerdo, o Arauto e a praia concluem o capítulo. | Fazer o jogador distinguir uma lembrança repetida de uma resposta nova. | Jogável localmente. Falta observar a primeira partida de pessoas sem contato com o roteiro. |
| 24/12/2026 | As vozes dos quatro acompanham a cidade e o combate. | Mostrar confiança e conflito pelo comportamento de cada personagem. | 24 cenas pessoais. O efeito do especial e a definição da relação continuam em aberto. |
