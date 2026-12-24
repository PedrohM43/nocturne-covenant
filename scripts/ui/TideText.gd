extends RefCounted
## Capítulo I, cenas VI e VII. Só as ações sem fala usam espera obrigatória.
## Plano, pessoa, texto, duração automática, rótulo opcional. Zero espera pelo jogador.
const TITLES := {
	"arrival": "O sapato esquerdo", "thread": "O sapato esquerdo",
	"name": "Como eu chamo ela?", "ring": "O nome dela",
	"sand": "Uma coisa que aconteceu depois", "star": "A estrela torta",
	"question": "O Almirante", "answer": "Uma coisa que aconteceu depois"
}
const SKIPS := {
	"arrival": "Ir até o sapato que Lívia trouxe?",
	"thread": "Ir até a pausa de Lívia? Você ainda escolhe como responder.",
	"ring": "Lívia ouviu o nome de Nina. Ir até o toque do sino?",
	"sand": "Ir até a descoberta na praia?",
	"star": "Ir à ideia de Lívia?",
	"question": "Ir até a pergunta para Nina?",
	"answer": "Ver o encerramento do capítulo?"
}
const WAIT := ["open","tug","toll","pencil","ink","listen"]
const PAGES := {
	"arrival": [
		["open","","",1.55],
		["entry","Lívia","Você fez um desenho com a minha filha hoje cedo.",3.9],
		["hello","Vigia","Fiz.",1.8],
		["seat","Kaelen","Aqui. Pode sentar.",2.6],
		["place","Vigia","Lívia põe um sapato vermelho sobre a mesa.\nComeça a rir. Tenta parar.",4.8],
		["laugh","Lívia","Desculpa. O Caio chegou da oficina e perguntou\npra quem era o sapato.",4.6],
		["news","Lívia","Eu disse que era da nossa menina. Ele achou que eu\nestava querendo dar uma notícia boa.",5.4],
		["happy","Lívia","Olha o que fizeram com ele. Ficou tão contente.",0,"Chegar mais perto"]
	],
	"thread": [
		["maren","Vigia","Maren abre a boca pra chamar alguém da cozinha.\nEsquece o que ia dizer.",4.6],
		["knot","Lívia","Eu sei que é o esquerdo. Tem que soltar o laço aqui,\nsenão machuca.",0,"Olhar o laço"],
		["tug","","",1.08],
		["loose","Lívia","Sei que ela mente muito mal.\nSei que fica brava quando a gente ri.",4.4],
		["pause","Vigia","Ela continua com o cordão entre os dedos.",0,"Ouvir Lívia"]
	],
	"name": [
		["choice","Lívia","Como é que eu chamo ela pra vir pra casa?",0]
	],
	"ring": [
		["first","Vigia","Nina.",2.3],
		["twice","Lívia","Ni… na.",2.5],
		["mother","Lívia","Nina.",2.3],
		["come","Lívia","E ela vem?",0,"Esperar com Lívia"],
		["toll","","",3.65],
		["tea","Sera","Olhe o meu chá. Nem uma onda.",0,"Examinar a água"],
		["ripple","Vigia","Dentro do sapato, a janela se parte em círculos.",3.6],
		["hear","Rinne","O toque veio debaixo da cidade.",3.0],
		["echo","Sera","Se ouvirmos a voz dela, espere. Um eco sabe\nrepetir tudo que a Nina já disse.",4.8],
		["leave","Vigia","Guardo o mapa. A estrela que Nina desenhou\nestá molhada.",0,"Seguir até a Fenda"]
	],
	"sand": [
		["shore","Vigia","Quando o sino para de tocar, já dá pra ouvir o mar.",4.1],
		["tracks","Vigia","Na praia, pegadas pequenas rodeiam a poça\nque faltava no mapa.",0,"Seguir as pegadas"],
		["clue","Vex","Olha o que eu achei debaixo da pedra.\nMetade do cartaz do Almirante. E tá seco.",4.8],
		["coat","Vigia","Kaelen põe o casaco nos ombros de Lívia.",3.4],
		["wait","Rinne","Eu fico de olho na maré. Vocês têm tempo.",3.5],
		["test","Sera","Um eco sabe repetir. Pergunte alguma coisa\nque ela ainda não sabia quando sumiu.",0,"Abrir o mapa"]
	],
	"star": [
		["chart","Vigia","O Almirante escapou. A gente já sabe disso.",0,"Procurar a estrela"],
		["scratch","Lívia","Esse risco torto… Foi ela que fez?",3.7],
		["lend","Lívia","Me empresta o lápis.",0,"Entregar o lápis"]
	],
	"question": [
		["pencil","","",2.59],
		["hat","Vigia","Lívia acrescenta um chapéu enorme ao desenho\ndo caranguejo.",3.9],
		["ready","Lívia","Pronto. Agora pergunta.",0,"Pôr o mapa na água"],
		["ink","","",3.24],
		["ask","Vigia","A estrela desaparece na água. O que pergunto à Nina?",0],
		["call","Vigia","Nina? O que você achou do chapéu do Almirante?",0,"Escutar"]
	],
	"answer": [
		["listen","","",2.22],
		["nina","Nina","Mãe. Isso é um balde.",0,"Olhar para Lívia"],
		["relief","Vigia","Lívia cai sentada na areia. Desta vez, quando ri,\nnão pede desculpas.",5.2],
		["end","","Fim do Capítulo I     ·     Ecos da Maré Zero",0,"Decidir o próximo ato"]
	]
}

const MAP_LOG := "Lívia sabe que o laço esquerdo machuca o pé da filha. Precisou que eu lembrasse o nome dela."
const TOLL_LOG := "O sino não mexeu no chá de Sera. Só na água dentro do sapato. O som vinha da Fenda."
const SHORE_LOG := "Na areia, Lívia inventou um chapéu pro Almirante. Nina corrigiu a mãe. Um eco não saberia o que acabamos de desenhar."
const CITY := "Ao lado da poça, guardei o desenho de Lívia. Ouvi Nina chamar pela mãe. Ainda não sei como trazê-la pra casa."
const ECHO := [
	["old","Vigia","Nina, como se chama o caranguejo?",2.8],
	["repeat","Voz na água","É o Almirante. O Kenji vendeu ele duas vezes.\nEle voltou as duas.",4.3],
	["same","Vigia","Palavra por palavra. Já ouvi isso no cais.",0,"Perguntar pelo chapéu"]
]
const REPLY_LOG := {
	"say": "Eu disse “Nina”. Lívia repetiu o nome duas vezes.",
	"show": "Mostrei a estrela torta antes de dizer “Nina”. Lívia a seguiu com a unha."
}

static func lines(step: String, reply: String, plan: String, late: bool) -> Array:
	var rows: Array = PAGES[step].duplicate(true)
	# As decisões mudam gestos e falas. O nome e a pergunta nova sempre chegam à praia.
	if step == "arrival":
		rows[2] = ["hello","Vigia","Fiz. Ela me ajudou a pôr uma poça no mapa.",3.5]
		if plan == "escort":
			rows[3][2] = "Aqui. Foi ela que arrastou essa cadeira."
			rows[3][3] = 3.3
		else:
			rows[3] = ["window","Rinne","Vi sua luz na janela. Senta aqui. Eu fico na porta.",3.9]
	elif step == "ring":
		if reply == "show":
			rows.push_front(["show","Vigia","Abro o mapa. Lívia segue a estrela com a unha.",3.6])
			rows[1][2] = "Nina. Ela quis desenhar a estrela sozinha."
			rows[1][3] = 3.7
		if late:
			rows[-3][2] = "Esse som… A água ainda lembra do sino."
			rows[-1][2] = "A estrela está molhada. Lívia pega o mapa e sai comigo."
			rows[-1][4] = "Seguir para a praia"
	elif step == "star":
		if reply == "show":
			rows[1][2] = "É a mesma estrela que você me mostrou na taverna."
	return rows
