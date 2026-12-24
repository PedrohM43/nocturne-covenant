# As vozes de Véspera

Guia de diálogo de Nocturne Covenant · Ato 1 · 24/12/2026

Um bom teste para o elenco é imaginar o que cada pessoa faria ao ver uma cadeira vazia na taverna. O Vigia pede o nome de quem falta. Kaelen examina se ela aguenta o peso. Rinne abre caminho até a porta. Vex segura o lugar com o casaco. Sera procura a hora em que aquele nome sumiu da lista.

Essa situação é um exercício de direção. As falas em destaque abaixo já estão no jogo. A última seção contém revelações do Capítulo I.

## O Nono Vigia

Antes da posse, o Vigia traçava rotas de evacuação com Alden. Conhece Véspera pela maneira como os moradores a atravessam. A rampa que falta, a porta estreita e a pessoa que não voltou pra casa importam tanto quanto as muralhas. A autoridade é nova. O hábito de ouvir antes de riscar o mapa é antigo.

> “O que você tem na manga, Sera?”

Quando assume o comando, dá uma instrução que alguém pode cumprir. Na intimidade, o jogador decide se pergunta, faz uma oferta ou sustenta o silêncio. O Vigia ocupa um lugar próprio na história. As três vagas de combate continuam com os Ressonadores. O efeito do especial de apoio segue em aberto.

## Kaelen Vance

**Reservado, paciente com as mãos, duro consigo mesmo.** Conserta o que alcança porque ainda se culpa pelas pessoas que ficaram do outro lado do cais. Aprendeu a costurar com Ren. Se é difícil falar do irmão, é mais fácil mostrar a alguém o ponto que ele ensinou.

> “Essa aqui, não. Tem um prego solto. Dá um instante.”

Kaelen oferece ajuda em frases curtas. Seu humor vem da seriedade com que trata um desastre doméstico, especialmente o próprio café. Quando confia no Vigia, deixa a outra pessoa cuidar dele também. Em conflito, pede que uma ordem seja dita por inteiro, inclusive quem vai pagar por ela.

**Para ver em jogo**, procure *O punho da camisa* e *O lado de dentro*. No combate, repare na resposta quando Rinne pergunta pelo assobio.

## Seraphina “Sera” Noctis

**Curiosa, precisa e dona de um humor seco.** Perdeu lembranças pessoais para preservar outras. Investiga detalhes que todos aceitariam esquecer. Uma palavra banal pode ser a última prova de que alguma coisa aconteceu. Quando testa uma hipótese que a assusta, a pergunta costuma soar perfeitamente casual.

> “Dezessete maneiras de chamar um gato. Testei todas. Ele continua aí.”

Sera brinca pela precisão. Desconfia de quem decide por ela o que merece ser lembrado. A intimidade aparece quando permite que outra pessoa escolha as palavras ou escreva enquanto ela dita. Dê tempo para que o jogador note o detalhe antes de Sera dar a resposta.

**Para ver em jogo**, procure *A décima oitava maneira*, o papel entregue em *Quem fica* e o retorno à taverna. O cabelo branco prateado, os olhos vermelhos e a rosa escura continuam sendo as referências visuais.

## Rinne Tachibana

**Atenta, franca e protetora ao ponto de se antecipar à vontade alheia.** Conta portas, calcula quem cabe nelas e distribui tarefas para que ninguém fique para trás. Desde que perdeu contato com Yuna, é difícil admitir que alguém pode escolher ficar. Uma folga sem uma obrigação concreta quase a deixa sem assunto.

> “Descobri uma coisa muito séria ontem. Eu não sei passear. Fico contando portas.”

Rinne costuma terminar a frase dos outros. A pausa depois do assobio na Cisterna vale mais que um discurso. Com o Vigia, a confiança aparece quando entrega a chave, pede um favor ou permite que outra pessoa escolha o caminho.

**Para ver em jogo**, procure *A porta estreita*, *Uma tarde inteira* e a conversa logo depois de sair da Cisterna com Rinne e Kaelen.

## Vespera “Vex” Kurosawa

**Inventiva, irreverente e muito sensível a quem ficou de fora.** A Espiral termina frases de quem se cala. Vex procura na resposta a uma piada a certeza de que alguém ainda consegue ouvi-la. No Museu dos Esquecidos, transforma coisas sem valor em perguntas sobre seus donos. Sua graça pode desaparecer no instante em que percebe que alguém vai sofrer.

> “Espera. Ela precisa saber disso sentada. E com o Caio do lado.”

Vex desvia uma pergunta com outra. Quando confia, oferece a história curta, sem o duque nem os dois enterros. Deixe a piada falhar de vez em quando. O sinal importante é se o Vigia permanece ali quando o sino termina de tocar.

**Para ver em jogo**, procure *A história curta* e *A aposta*. Compare a resposta de Vex à ideia de Kaelen ir na frente com a maneira como ela interrompe o grupo na taverna.

## Como testar a escrita

Em [Véspera](../scripts/ui/CompanionVisit.gd), cada companheiro tem duas conversas comuns, uma de confiança, uma de conflito e dois encontros. O [roteiro das visitas](../scripts/core/CompanionLines.gd) usa o ciclo e as pontuações já existentes. Com afeição a partir de 50, a conversa mostra confiança. Rivalidade a partir de 50 e maior que a afeição abre o conflito. Um encontro mais próximo requer 45 de afeição e ausência desse conflito. Afeição alta permite uma amizade profunda. A decisão explícita sobre romance e a barra única continuam para uma etapa futura.

Em [combate](../scripts/ui/CompanionCue.gd), pode haver uma troca entre dois integrantes do trio e uma reação a um contato posterior. Não há fala para um integrante ausente ou em Colapso. A luta do prólogo e o combate da lanterna preservam a atenção nos respectivos gestos. As falas são escritas e não exigem pausa.

Em [A testemunha](PROLOGO.md#a-testemunha), o que liga as cenas é uma ação pequena. Bento perdeu para que Alden pudesse aceitar o jantar. O jogador reconhece a assinatura dele e compara as doze cobranças com a promessa de uma única noite. Vex pensa em como dar a notícia. Rinne chama a família. Kaelen cuida da cadeira. Sera, que vinha verificando tudo, precisa que alguém lhe lembre da própria manga. A cena termina à porta.

Na [visita de Lívia e na praia](PROLOGO.md#o-sapato-esquerdo), compare os gestos. Kaelen oferece uma cadeira ou empresta o casaco. Rinne se põe de guarda para que a mãe tenha tempo. Vex, que fala depressa, olha debaixo da pedra antes dos outros. Sera aponta o chá imóvel e sugere uma pergunta. O Vigia é quem escolhe como falar com a mãe e qual pergunta fazer primeiro. O riso de Lívia tem um sentido na taverna e outro na areia. Observe quando o jogador percebe a mudança.

Na leitura com uma pessoa nova, pergunte quem ganhou a partida, por que Bento perdeu e qual das duas palavras foi escrita pelo Vigia. Em seguida, tire os nomes de quatro falas e peça para atribuí-las. Registre quais vozes se confundem antes de reescrever ou criar mais cenas.
