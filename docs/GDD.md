# Nocturne Covenant — Game Design Document (MVP)

**Gênero:** Roguelike Deckbuilder + Date Sim Sombrio (Dark Anime)  
**Referências principais:** *Slay the Spire* (estrutura de mapa, salas, economia de cartas/energia) e *Chaos Zero Nightmare* (esquadrão anime, estética sombria, estresse/colapso mental, cidade-refúgio).  
**Engine:** Godot 4.7.2 (GDScript)  
**Plataformas:** PC (Windows) primeiro → Port para Android (interface adaptada para toque/clique único).

---

## 1. Premissa e Atmosfera Sombria

Após o colapso causado pela **Maré Zero**, o mundo foi engolido por fendas chamadas **Espirais do Pesadelo**, onde memórias humanas ganham forma monstruosa. Os sobreviventes se abrigam em **Kurogane (A Cidade-Farol)**, protegida por uma chama instável.

Você é **O Vigia (The Anchor)** — alguém incapaz de lutar diretamente na linha de frente, mas capaz de ancorar a mente de três **Ressonadores** durante incursões suicidas na Espiral.  
Na Cidade-Farol, longe do campo de batalha, esses personagens convivem, se apoiam, se apaixonam ou entram em colapso uns contra os outros. Cada laço construído (ou quebrado) molda o destino sombrio da cidade e o poder do esquadrão dentro da Espiral.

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

| Personagem | Arquétipo Dark Anime | Estilo de Cartas | Gosta / Odeia (Presentes) |
|---|---|---|---|
| **Kaelen Vance** | Carrasco Silencioso | Dano físico pesado, Execução, bônus sob Estresse | Gosta: *Café Preto Frio*, *Pedra de Amolar* / Odeia: *Lírio Cinzento* |
| **Seraphina "Sera" Noctis** | Herege do Véu | Magia sombria, compra de cartas, alto dano que gera Estresse | Gosta: *Grimório Lacrado*, *Vinho Carmesim* / Odeia: *Selos da Ordem* |
| **Rinne Tachibana** | Sentinela de Cinzas | Escudo, proteção de grupo, redução de Estresse | Gosta: *Chá de Ervas*, *Fita Escarlate* / Odeia: *Dado Viciado* |
| **Vespera "Vex" Kurosawa** | Sombra Risonha | Cartas custo 0, combos, Vulnerável e Corrosão (veneno) | Gosta: *Dado Viciado*, *Doce Amargo* / Odeia: *Diário da Vigília* |

---

## 4. Sistema de Relacionamentos (Town / Date Sim)

Cada personagem possui dois medidores em relação ao jogador (0 a 100):
- **Afeição (`affection`):** evolui de *Distante* → *Amizade* → *Confidente* → *Romance / Pacto Íntimo*.
- **Inimizade (`rivalry`):** evolui de *Desconfiança* → *Atrito* → *Rivalidade Sombria / Ruptura*.

Além disso, os pares entre si possuem um **Vínculo de Dupla (`pair_bond`)** de `-100` (Inimizade) a `+100` (Amizade/Romance):
- **Cenas entre Personagens:** a cada ciclo na Town, um evento entre dois personagens aparece na praça. O jogador pode conciliar, tomar partido ou incentivar o conflito.
- **Reflexo nas Runs (Estilo Hades/CZN):**
  - **Vínculo Positivo no Trio:** ativa bônus de *Harmonia* (ex: bônus inicial de Escudo, redução de Estresse inicial ou carta de Sinergia).
  - **Vínculo Negativo / Inimizade:** ativa traço de *Tensão* (ex: ataques ganham +2 de dano, mas jogar cartas de rivais em sequência aumenta o Estresse).
  - **Inimizade alta com o Vigia:** altera diálogos na Town para tons hostis/cínicos e reduz o custo de cartas sombrias amaldiçoadas em combate.

---

## 5. Mecânicas de Combate e Mapa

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

### Distritos de Kurogane (Cinzas de Memória `✦`)
- **Taverna das Cinzas:** habilita **Encontros Noturnos (Dates)** individuais a cada ciclo, concedendo a *Bênção do Encontro* (+Dano/Escudo nas cartas do parceiro e +1 compra no Turno 1).
- **Torre do Farol:** +14 PV Máx por nível para o esquadrão e +8% de Esperança.
- **Forja de Memórias:** +20 Estilhaços iniciais por nível e aprimora (`+`) automaticamente cartas do baralho no início de cada run.
- **Jardim do Véu:** -8% de Estresse recebido por nível e gera 1 Presente grátis por Ciclo.

### Ato 2 — Abismo do Eclipse
- Ao derrotar *O Arauto da Maré Zero* no Andar 8 do Ato 1, o jogador conquista a Relíquia de Chefe **Coroa do Eclipse** (+1 PA máximo por turno) e pode descer por mais 8 andares ramificados até o verdadeiro chefe final: **Soberano do Eclipse**.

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
