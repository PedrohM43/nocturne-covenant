extends RefCounted
## Capítulo I, V. As duas leituras só convergem depois de o Vigia examinar os dois livros.
const TITLES := {
	"table": "A testemunha", "score": "Quarta-feira", "receipt": "O livro de rações",
	"match": "A mesma letra", "people": "A filha do pescador", "cuff": "Na manga de Sera",
	"blue": "A testemunha"
}
const WAIT := ["turn", "unfold", "appear"]
const PASSES := {
	"table": "Ir aos dois livros? Você ainda escolhe qual examinar primeiro.",
	"score": "Ir à última anotação de Maren?",
	"receipt": "Ir à assinatura no recibo?",
	"match": "Ir à última página do registro?",
	"people": "Seguir até a pergunta de Sera?",
	"cuff": "Abrir o bilhete de Sera agora?",
	"blue": "Ir até a porta da taverna? O bilhete fica no caderno."
}
# Plano, pessoa, fala, segundos. Zero espera uma ação, inclusive no automático.
const PAGES := {
	"table": [
		["home", "Vigia", "Na volta a Véspera, encontro os quatro na taverna.\nMaren serve o mesmo chá pela segunda vez.", 5.0],
		["source", "Sera", "Consegui o livro de rações. A janela de cima range mesmo.", 3.9],
		["maren", "Maren", "O vermelho é meu. Olha só a quarta-feira, meu bem.\nO resto é dívida de gente que ainda vem aqui.", 4.8],
		["choose", "Sera", "Vigia, olhe os dois. Depois me diga se vê o que eu vi.", 0]
	],
	"score": [
		["score", "Vigia", "Quarta-feira. Quarenta e três a doze.\nAlden ganhou.", 3.8],
		["last", "Maren", "Olha a pedra que o Bento guardou. Podia ter batido\ntrês jogadas antes. Perdeu de propósito.", 5.0],
		["supper", "Maren", "Alden nunca aceitava um prato de graça.\nMas, se fosse prêmio de aposta, até repetia.", 0]
	],
	"receipt": [
		["receipt", "Sera", "Vire a folha contra a luz.", 0, "Examinar a data"],
		["scratch", "Vigia", "Rasparam a data. A ponta da faca quase atravessou o papel.", 3.8],
		["name", "Sera", "E deixaram a assinatura. Repare na volta do B.", 0]
	],
	"match": [
		["compare", "Vigia", "A mesma volta no B. A conta do jantar e o recibo da Ordem.\nBento assinou os dois.", 0, "Folhear o registro"],
		["turn", "", "", 2.35],
		["counted", "Sera", "Vigia, o que o Bento pediu pra você anotar?", 0, "Abrir o caderno"],
		["promise", "Vigia", "“E escreve aí que foi só por uma noite.”", 0, "Ouvir Sera"],
		["twelve", "Sera", "A assinatura é dele. A data foi raspada.\nO mesmo recibo em doze páginas.", 0, "Mostrar ao grupo"]
	],
	"people": [
		["kaelen", "Kaelen", "Doze pessoas?", 2.3],
		["nights", "Sera", "Doze noites. Pediram uma. Continuaram cobrando.", 4.4],
		["father", "Vigia", "Ele era pai da Lívia.", 2.9],
		["vex", "Vex", "Espera. Ela precisa saber disso sentada.\nE com o Caio do lado.", 4.0],
		["rinne", "Rinne", "Eu busco os dois. Kaelen, puxa mais uma cadeira.", 3.6],
		["seam", "Kaelen", "Essa aqui, não. Tem um prego solto. Dá um instante.", 3.2],
		["ask", "Sera", "Vigia. O que foi que eu pedi pra você me perguntar?", 0, "E a sua manga?"]
	],
	"cuff": [
		["cuff", "Vigia", "O que você tem na manga, Sera?", 2.6],
		["open", "Sera", "Uma palavra sem importância.", 0, "Desdobrar o papel"],
		["unfold", "", "", 1.12],
		["admiral", "Vigia", "Almirante. É a minha letra.", 0, "Olhar mais de perto"]
	],
	"blue": [
		["appear", "", "", 2.7],
		["word", "Vigia", "Solto.\nEssa eu não escrevi.", 0, "Olhar para Sera"],
		["gaze", "Sera", "É a mesma tinta azul dos recibos.", 3.0],
		["explain", "Sera", "Ela guarda a última coisa que a pessoa cobrada\ntentou contar a alguém.", 4.4],
		["door", "Vigia", "A maçaneta gira. Água escorre por baixo da porta.", 0, "Abrir a porta"]
	]
}
const CITY := "Bento perdeu de propósito no dominó. Alden repetiu o jantar."
const LOG := "Alden aceitava o jantar se ganhasse no dominó. Bento deixava a pedra certa na mão e perdia de propósito."
const COST := "Bento aceitou uma noite. A Ordem cobrou doze. O mesmo recibo se repete, com a data raspada."
const BLUE := "Escrevi “Almirante”. Embaixo apareceu “Solto.” A tinta guarda o que a pessoa cobrada tentou dizer a alguém."
