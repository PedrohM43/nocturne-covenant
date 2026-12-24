extends RefCounted
## Capítulo I, cena III. Uma ordem do Vigia e um segredo de Nina.
## Plano, voz, fala, segundos de leitura, ação. Zero espera uma intervenção.
const PAGES := {
	"brief": [
		["inn", "Maren", "Se vai reunir o conselho, leva esse dominó. Era do Alden.", 3.7],
		["tiles", "Maren", "Toda quarta ele ia jantar na casa da Lívia.\nSe o pescador voltava cedo, os dois jogavam até de manhã.", 0, "Virar as pedras"],
		["score", "Maren", "Na última vez foi quarenta e três a doze.", 3.3],
		["winner", "Vigia", "Quem ganhou?", 2.0],
		["ache", "Maren", "Foi o…\nPuxa a cadeira pra mim, meu bem. A minha cabeça…", 0, "Levar o dominó"],
		["table", "Kaelen", "Essa linha chegava até a escada da Cisterna.\nOlha onde ela acaba agora.", 4.6],
		["stroke", "Kaelen", "Daqui a pouco a gente perde o caminho. Eu vou na frente.", 3.8],
		["table", "Rinne", "", 4.6],
		["table", "Vex", "E enquanto a cidade inteira olha pra água,\nquem é que fica de olho na Ordem?", 0, "Ouvir Sera"],
		["stay", "Sera", "Eu fico. Quero ver como a tinta se comporta longe do Farol.", 3.9],
		["volunteer", "Vex", "Vai roubar o Registro?", 2.3],
		["volunteer", "Sera", "Vou comparar duas edições.", 2.6],
		["volunteer", "Vex", "Entra pela janela da despensa. A do alto range.", 0, "Decidir pelo cais"]
	],
	"order": [
		["plans", "Nono Vigia", "A maré está subindo. Como vamos proteger as famílias do cais\nenquanto o trio procura a entrada da Cisterna?", 0]
	],
	"escort": [
		["bridge", "Vigia", "Kenji, leve a Guarda à ponte. Chame cada família pelo nome.\nMaren, abra a taverna.", 4.8],
		["seat", "Maren", "Menina, já contei todo mundo. Tá sobrando uma cadeira.", 3.7],
		["seat", "Nina", "Não tá, não. É pra quem chegar depois.", 3.1],
		["cup", "Maren", "Então vou deixar a água no fogo.", 0, "Voltar à sala"]
	],
	"windows": [
		["street", "Vigia", "Inês, forme duplas de vizinhos. Uma luz pede resposta da outra.\nSe uma apagar, a Guarda bate à porta.", 5.3],
		["lantern", "Lívia", "Nina, a dona da casa da frente já respondeu.\nPode vir dormir.", 4.0],
		["lantern", "Nina", "E se ela acordar no escuro e quiser saber se eu tô aqui?", 3.8],
		["light", "Lívia", "Chega pra lá, então. Eu fico com você.", 0, "Voltar à sala"]
	],
	"note": [
		["palm", "Sera", "Vigia. Antes que você vá… pode me deixar uma palavra?", 3.8],
		["palm", "Vigia", "Qual?", 1.8],
		["palm", "Sera", "Qualquer uma. De preferência, uma sem importância.", 0, "Abrir o mapa"],
		["chart", "Vigia", "Na margem da praia, o caranguejo de três pernas da Nina.", 0, "Escrever Almirante"],
		["ink", "", "", 2.85],
		["written", "Vigia", "Almirante.", 0, "Entregar a Sera"]
	],
	"sealed": [
		["give", "", "", 1.42],
		["fold", "Sera", "Tinta azul. Ainda bem.", 2.8],
		["cuff", "Vigia", "Por quê?", 2.1],
		["cuff", "Sera", "Se amanhã eu te pedir a mesma coisa, me pergunta\no que eu tenho na manga.", 0, "Seguir o trio"],
		["gate", "Vigia", "A rua termina num degrau. A marca de sal continua descendo.", 0, "Voltar ao mapa"]
	]
}
const ANSWERS := {
	"guard": "Uma voz aprendeu o pregão do Kenji. E se ela chamar as crianças?\nTem que ficar alguém com as famílias.",
	"archive": "Alguém sabe onde entregar o pão da Lúcia. Sabe onde a Nina mora.\nTem que ficar alguém com as famílias.",
	"touch": "Tinha uma mão do outro lado do vidro. Pensa se fosse a Nina\ncom a mão ali. Quem vai ficar com as famílias?"
}
const PLANS := {
	"escort": "Todos juntos na taverna. A Guarda vai com as famílias.\nAs casas ficam vazias até a maré baixar.",
	"windows": "Cada família fica em casa, de olho na janela em frente.\nA Guarda vai ter de cobrir o cais inteiro."
}
const COMMANDS := {"escort": "Enviar a escolta", "windows": "Iniciar a vigília"}
const TITLES := {"escort": "A cadeira a mais", "windows": "Janelas de vigília"}
const LOG := {
	"escort": "Mandei a Guarda levar as famílias à taverna. Maren contou todos os lugares. Nina puxou mais uma cadeira.",
	"windows": "Pus os vizinhos de vigília, de dois em dois. Nina e Lívia ficaram à janela para que a vizinha pudesse dormir."
}
const CITY := {
	"escort": "Maren guarda a cadeira de Nina pra quem chegar depois.",
	"windows": "Da janela de Lívia, uma luz ainda responde à vizinha."
}
const AMBIENCE := {
	"inn": "tavern", "table": "rain", "plans": "city", "bridge": "sea", "seat": "tavern",
	"street": "rain", "lantern": "rain", "palm": "rain", "chart": "rain", "cuff": "rain", "gate": "sea"
}
