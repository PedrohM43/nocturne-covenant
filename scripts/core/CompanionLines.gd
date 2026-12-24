extends RefCounted
## Conversas de Véspera. Os índices preservam os efeitos anteriores de cada resposta.
## Cena = [título, observação, fala, três pares de escolha e resposta].
const LINES := {
	"kaelen": {
		"talk": [
			"O punho da camisa", "Kaelen enrola linha vermelha no indicador.", "Tira o casaco, Vigia. A costura abriu de novo.",
			["Você remenda o meu. Eu faço o café.", "«Aceito.» Ele empurra o bule na sua direção. «E vê se desta vez a colher afunda.»"],
			["Me ensina esse ponto?", "«Por dentro do forro. Assim.» Ele desmancha três pontos perfeitos pra você ver de perto."],
			["É só um rasgo. Tenho gente esperando.", "«Vai.» Ele corta o fio com os dentes. «Na chuva você vai lembrar de mim.»"]
		],
		"other": [
			"De guarda", "A caneca de Kaelen esfria no parapeito.", "Daqui dá pra ver as portas do cais. A verde costuma abrir primeiro.",
			["Qual delas serve o café que você gosta?", "«A azul. Como é que você sabe?» Pela primeira vez na ronda, ele vira as costas pro cais."],
			["Quantas ainda estão fechadas?", "«Duas. Uma é a escola. A outra a gente devia visitar.»"],
			["Você está de folga. Pare de espiar.", "«E você está aqui, conferindo se eu descanso.»"]
		],
		"trust": [
			"Uma cadeira a mais", "Há uma cadeira vazia ao lado da dele, virada para o mar.", "Tive que trocar uma perna. Experimenta.",
			["Sento. Hoje o silêncio fica por minha conta.", "Ele encosta a bota na sua cadeira pra ela parar de balançar. Ficam assim até o café acabar."],
			["Quer que eu leia as cartas da Guarda pra nós dois?", "«Pula as patentes. Gosto de ouvir os nomes.»"],
			["Você podia ter me chamado pra ajudar.", "«Podia.» Ele vira a cadeira de volta pra parede."]
		],
		"rift": [
			"Ordem por escrito", "Kaelen dobra o papel da ronda sem olhar para você.", "O que eu faço se a última família ainda estiver na ponte?",
			["Você espera. Eu assino embaixo.", "Ele estende o papel. «Escreve isso exatamente como acabou de falar.»"],
			["Decida na hora e responda pelo que fizer.", "«Então assina a parte em que me deixa sozinho.»"],
			["Cumpra a ordem. É pra isso que serve a Guarda.", "«Sei muito bem pra que serve.» O papel fica sobre a mesa."]
		],
		"night": [
			"Café da madrugada", "Ele põe duas canecas sobre o pano de costura.", "Maren disse que, se eu fizer o café, tenho que avisar antes. Estou avisando.",
			["Dá a caneca aqui. Vim pelo cozinheiro.", "«Péssima escolha.» Kaelen esconde o sorriso na borda da caneca. O café é mesmo horrível."],
			["Tem pão? A gente pode molhar nele.", "«Pode. Só tira rápido.» Ele parte o último pão ao meio."],
			["Vamos aproveitar a hora pra rever a escala.", "«Claro, Vigia.» A segunda caneca fica cheia."]
		],
		"close": [
			"O lado de dentro", "No avesso do seu punho, Kaelen bordou um ponto azul.", "Meu irmão fazia isso. Se eu sentisse o nó na pele, a manga tava do avesso.",
			["Me dá a agulha. Falta um na sua.", "Ele oferece o pulso e espera, imóvel. «Um pouco torto.» Olha de novo. «Deixa assim.»"],
			["O que mais ele te ensinou?", "«A fazer uma bainha. E a mentir sobre a qualidade do café.»"],
			["Quem foi seu irmão? Quero os detalhes pra ficha.", "«Hoje eu só ia te mostrar o ponto.» Ele guarda a linha."]
		]
	},
	"sera": {
		"talk": [
			"A décima oitava maneira", "Um gato vigia a pena de Sera.", "Dezessete maneiras de chamar um gato. Testei todas. Ele continua aí.",
			["Experimente abrir a lata de peixe.", "«Método de enorme rigor científico.» Ela abre a lata. O gato pisa na tinta. «Resultado registrado.»"],
			["Quem deu nome a ele?", "«Ninguém que tenha recebido uma resposta. É por isso que a pesquisa prossegue.»"],
			["A Ordem tem razão sobre como você gasta papel.", "Sera fecha o tinteiro. «A Ordem já tem copistas suficientes. Boa noite.»"]
		],
		"other": [
			"Uma casa ao acordar", "Sera risca pela terceira vez a palavra «rangido».", "Como se escreve o som de alguém que sai da cama sem acordar a casa?",
			["«Pé de meia». Alden me ouvia mesmo assim.", "«Pé de meia…» Ela experimenta a expressão em voz baixa. «Está aí um verbete inteiro.»"],
			["Primeiro, descubra qual tábua ele evita.", "«A quarta. Você também pula essa quando vem aqui.»"],
			["Escreva só o que aconteceu.", "«Foi exatamente o que eu perguntei.» A ponta da pena parte."]
		],
		"trust": [
			"Na margem", "Sera põe o caderno aberto diante de você.", "A segunda metade dessa frase é minha. A primeira também deve ser. A letra mudou de novo.",
			["Posso pôr a data na margem? Com a minha letra.", "«Na de dentro, por favor.» Ela mantém a página aberta enquanto você escreve."],
			["Quer que eu leia as duas em voz alta?", "«Bem devagar.» No meio da segunda, ela termina a frase com você."],
			["Talvez seja melhor eu ficar com o caderno.", "«Eu já tive um arquivo inteiro cuidando das minhas coisas.» Ela recolhe o livro."]
		],
		"rift": [
			"Direito de rasura", "O polegar dela cobre uma linha no caderno.", "Você leu até onde eu pedi ou até onde conseguiu?",
			["Passei uma linha. Foi erro meu.", "Por um instante a mão dela relaxa. «Obrigada por não me obrigar a provar.»"],
			["Se houver risco pra cidade, preciso saber.", "«Pergunte. Se tiver coragem, eu também terei.»"],
			["Como Vigia, tenho direito de ler tudo.", "«Que alívio. Por um momento achei que a Ordem fosse sentir sua falta.»"]
		],
		"night": [
			"O livro das coisas pequenas", "Sera separa uma folha limpa. É a última do caderno.", "Diga uma coisa que valha uma página. Tem de caber em Véspera e não pode ter salvado o mundo.",
			["O barulho da colher de Maren procurando o açúcar.", "«…quando o pote já está vazio.» Sera ri. «Você também percebeu.»"],
			["Amanhã vão trocar a placa torta do cais.", "«Uma injustiça. Era o único jeito de achar o norte na neblina.» Ela escreve depressa."],
			["Guarde a folha. Pode fazer falta numa emergência.", "«Vai fazer. Acaba de acontecer uma.» Ela escreve a data no alto."]
		],
		"close": [
			"A letra de outra pessoa", "Ela empurra a pena na sua direção.", "Hoje quero ser a pessoa que dita. Posso confiar na sua pontuação?",
			["Prometo respeitar até os silêncios.", "«Nesse caso…» Ela espera. Você deixa uma linha em branco. «Perfeito.»"],
			["Só se eu puder discordar na margem.", "«Ficaria ofendida se não discordasse.» Ela tira o gato de cima da página."],
			["Se a sua letra mudou de novo, preciso examinar.", "«Minha letra está ótima. Meu pulso está cansado.» Ela pega a pena de volta."]
		]
	},
	"rinne": {
		"talk": [
			"A porta estreita", "Rinne abre o mapa no parapeito.", "Vigia, tem um degrau aqui. Com uma cadeira de rodas, como é que você desce?",
			["Pelo quintal da vizinha. Ela empresta uma rampa.", "«A de gerânios? Eu devia ter perguntado.» Ela desenha uma flor bem pequena ao lado da porta."],
			["Com dois guardas. Um segura de cada lado.", "«Dois por cadeira. Vou contar de novo antes de tocar o sino.»"],
			["Na hora a gente resolve.", "«Na hora, eu vou estar lá embaixo. Com a cadeira.»"]
		],
		"other": [
			"A lista de Rinne", "Rinne sopra o chá. Um soldado troca de turno lá embaixo.", "Já contei os homens. Já conferi o portão. O que é que eu esqueci?",
			["De beber o chá antes que esfrie.", "Rinne olha pra caneca como se ela tivesse acabado de aparecer. «Isso. Eu sabia que era grave.»"],
			["Quem vai render a sentinela do cais?", "«A Hanae. E ela vai mandar nós dois pra casa se nos encontrar aqui.»"],
			["Se nem você sabe, como vou confiar na ronda?", "Ela recolhe o mapa. «Vou começar do princípio.»"]
		],
		"trust": [
			"A chave", "Rinne desaperta o nó de uma fita presa à chave de casa.", "Se eu te der isso, você rega as plantas amanhã? Dizem que a praia fica bonita na maré baixa.",
			["Claro. De quanto tempo você precisa?", "«Eu ia pedir uma hora.» A chave cai na sua palma. «Posso pedir a tarde inteira?»"],
			["As da janela também?", "«Principalmente as da janela.» Ela já vinha ensaiando uma lista de instruções."],
			["A praia pode esperar. Tem gente precisando de você.", "O nó aperta outra vez. «Sempre tem.»"]
		],
		"rift": [
			"Na frente da Guarda", "Ela guarda o mapa assim que você chega.", "Você mudou minha rota no meio da ronda. Quer me explicar por quê?",
			["Devia ter ouvido você antes de dar a ordem.", "«Devia.» Ela abre o mapa de novo. «Vem. Vou te mostrar onde a rua alaga.»"],
			["Você responde a mim, Rinne.", "«Eu respondo pelas pessoas que passam por esse portão. Inclusive você.»"],
			["Mostre onde a minha rota falha.", "«Traga uma cadeira. Isso vai levar um tempo.»"]
		],
		"night": [
			"Cinco minutos", "O sino da troca de turno acaba de tocar.", "Maren fez chá pra dois. Se a gente dividir a ronda, dá tempo de…",
			["A Guarda já trocou, Rinne. Senta aqui.", "Ela olha para a muralha. Depois, para o banco. «Ah. Então era pra beber junto.»"],
			["Posso ficar até você terminar a caneca.", "«Nesse caso vou beber bem devagar.»"],
			["Faça a sua ronda. Fico com o chá.", "«Entendido.» Ela leva as duas canecas de volta pra cozinha."]
		],
		"close": [
			"Uma tarde inteira", "O cadarço da bota dela está solto. Rinne deixa como está.", "Descobri uma coisa muito séria ontem. Eu não sei passear. Fico contando portas.",
			["Vamos contar as azuis. Eu aposto em sete.", "«Nove.» Ela começa a rir. «Desculpa, eu já tinha contado.»"],
			["Na próxima, você escolhe o caminho e eu conto.", "«Se você se perder, eu prometo esperar um pouco antes de avisar.»"],
			["Ótimo. Aproveite e anote as saídas.", "Ela se abaixa pra amarrar a bota. «Sabia que era melhor levar o mapa.»"]
		]
	},
	"vex": {
		"talk": [
			"Objeto de procedência duvidosa", "Vex mostra um dado com duas faces de seis.", "Eu ia pôr no Museu. Mas a etiqueta diz que ele dá sorte. A gente testa?",
			["Claro. Eu fico com o seis.", "«Ah, Vigia…» Ela vira o dado. A terceira face também é um seis. «Que sorte a sua.»"],
			["Quem te vendeu isso?", "«O mesmo sujeito que vendeu a fechadura da Ordem. Quer ver como é fácil abrir?»"],
			["Devolva o que roubou.", "«Paguei três moedas nele.» Ela fecha a mão. «Gostei da parte em que você perguntou.»"]
		],
		"other": [
			"Destinatária ausente", "Há uma carta da Catedral no fundo da vitrine.", "Quando me pediam endereço eu dava o da Catedral. Chegava tudo. Até a conta do conserto do telhado.",
			["Quanto ficou sua parte?", "«Duas goteiras e um santo. Negociei o santo.»"],
			["E se entregassem as cartas no Museu?", "«Aí teriam meu endereço, Vigia. Acompanhe o raciocínio.»"],
			["Vou corrigir seu registro.", "«Vai ter que achar primeiro.» Ela tranca a vitrine."]
		],
		"trust": [
			"A história curta", "Vex vira uma etiqueta em branco para a parede.", "Eu tinha uma história ótima pra essa chave. Com um duque e dois enterros. Quer a de verdade?",
			["Quero. Pode deixar o final como ele é.", "«Achei no bolso de um casaco. Ainda tinha um pedaço de pão.» Ela vira a etiqueta e começa a escrever."],
			["Posso ficar com a do duque também?", "«Você tem bom gosto. O duque é o segundo enterro.»"],
			["Isso vai demorar?", "«O tempo de virar uma chave. Pronto. Acabou.»"]
		],
		"rift": [
			"O beco sem nome", "Ela tira um alfinete do seu mapa.", "Diz pra mim que esse pontinho vai levar pão pro beco. Só pão.",
			["Vamos perguntar a quem mora lá antes de marcar.", "«Tem uma senhora na primeira porta que vai querer ouvir isso de você.» Vex devolve o alfinete."],
			["A Guarda também precisa passar por ali.", "«E logo atrás vêm os cobradores. Que fila bonita.»"],
			["O que você está escondendo?", "«Uma rua cheia de gente. Achei que esse fosse o seu trabalho.»"]
		],
		"night": [
			"A aposta", "Vex deixa o dado parado nos dedos.", "Aposto uma sobremesa que faço você rir antes da próxima badalada.",
			["Só se você contar aquela do Kaelen e do bule.", "«Como é que…?» Vex cai na risada primeiro. «Droga. Vamos dividir a sobremesa.»"],
			["Se eu perder, escolho o sabor.", "«A regra mais honesta que eu já ouvi. Você vai durar pouco por aqui.»"],
			["Prefiro ouvir o relatório da patrulha.", "«Um furto no mercado. Roubaram minha sobremesa. Suspeito presente.»"]
		],
		"close": [
			"Um minuto sem apostar", "Ela larga o dado. O sino toca uma vez.", "Se eu ficar quieta até a próxima badalada, você ainda vai estar aqui?",
			["Vou. Se quiser, fico até a outra também.", "Vex ensaia uma piada e desiste. Quando o sino toca, ela nem olha pra porta."],
			["Posso tentar uma piada enquanto isso?", "«Só uma.» A sua é tão ruim que ela pede outra."],
			["Se isso é outro teste, eu passo.", "«Passou.» Ela recolhe o dado sem olhar o resultado."]
		]
	}
}

# Os valores da conversa e do encontro são compartilhados entre as variações do texto.
# Cada linha é [variação de afeição, variação de inimizade, expressão da resposta].
const EFFECTS := {
	"kaelen": {
		"rift": [[8,-6,"surprised"], [2,10,"determined"], [-4,14,"angry"]],
		"trust": [[14,0,"happy"], [10,0,"determined"], [0,10,"sad"]],
		"talk": [[10,0,"happy"], [7,2,"determined"], [-2,12,"angry"]],
		"night": [[20,-4,"happy"], [15,0,"happy"], [4,16,"determined"]]
	},
	"sera": {
		"rift": [[9,-5,"surprised"], [2,10,"determined"], [-4,14,"angry"]],
		"trust": [[14,0,"happy"], [10,0,"happy"], [-2,12,"sad"]],
		"talk": [[10,0,"happy"], [8,2,"determined"], [-2,11,"angry"]],
		"night": [[20,-4,"surprised"], [15,0,"happy"], [4,16,"determined"]]
	},
	"rinne": {
		"rift": [[10,-6,"happy"], [-4,14,"angry"], [2,10,"determined"]],
		"trust": [[15,0,"surprised"], [10,0,"happy"], [-2,10,"sad"]],
		"talk": [[10,0,"happy"], [7,2,"determined"], [-3,11,"sad"]],
		"night": [[20,-4,"happy"], [15,0,"happy"], [-2,16,"determined"]]
	},
	"vex": {
		"rift": [[9,-6,"surprised"], [2,10,"determined"], [-4,14,"angry"]],
		"trust": [[15,0,"surprised"], [10,0,"happy"], [0,10,"sad"]],
		"talk": [[10,0,"happy"], [7,3,"determined"], [-2,11,"angry"]],
		"night": [[20,-4,"surprised"], [15,0,"happy"], [5,16,"determined"]]
	}
}
const PLACES := {"kaelen":"Arsenal da Guarda", "sera":"Biblioteca", "rinne":"Muralha do cais", "vex":"Museu dos Esquecidos"}

static func scene_for(id: String, affection: int, rivalry: int, cycle: int, evening := false) -> Dictionary:
	if not LINES.has(id):
		return {}
	var tense := rivalry >= 50 and rivalry > affection
	var cue := "talk" if cycle % 2 == 1 else "other"
	var mood := "neutral"
	var group := "talk"
	if evening:
		var close := affection >= 45 and not tense
		cue = "close" if close else "night"
		group = "night"
		mood = "happy" if close else str({"rinne":"surprised","vex":"determined"}.get(id,"neutral"))
	elif tense:
		cue = "rift"
		group = cue
		mood = "angry"
	elif affection >= 50:
		cue = "trust"
		group = cue
		mood = str({"sera":"sad","vex":"neutral"}.get(id,"happy"))
	var page: Array = LINES[id][cue]
	var choices := []
	for i in 3:
		var effect: Array = EFFECTS[id][group][i]
		choices.append({"label":page[3+i][0], "reply":page[3+i][1], "aff":effect[0], "riv":effect[1], "mood":effect[2]})
	return {"cue":cue, "title":page[0], "place":PLACES[id], "action":page[1], "prompt":page[2], "mood":mood, "choices":choices}
