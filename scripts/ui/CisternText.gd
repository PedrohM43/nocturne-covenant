extends RefCounted
## Capítulo I · IV. O vidro devolve uma noite. Não confirma o paradeiro do pescador.
## Plano, quem fala, legenda, tempo de leitura (0 espera o jogador), ação opcional.
const PAGES := {
	"glass": [
		["trace", "Vigia", "", 4.4],
		["salt", "Vex", "Olha a altura desse risco no sal. A Nina ia conseguir\nespiar sem ficar na ponta dos pés.", 0, "Limpar o vidro"]
	],
	"supper": [
		["wipe", "", "", 1.45],
		["four", "Vigia", "Caio reparte o pão. Lívia puxa a linha com os dentes.\nE a Nina ainda não deixou cair a colher.", 5.4],
		["watch", "Vigia", "Quatro lugares ocupados.\nEu conheço o que vem depois.", 0, "Seguir a mão"],
		["blue", "Vigia", "É o pescador da escada. Ele solta a xícara.\nA mão esquerda desce por baixo da mesa.", 4.6]
	],
	"signal": [
		["wood", "Sob a mesa", "Duas batidas.", 2.25],
		["reply", "Kaelen", "Duas antes do primeiro gole. Igual ao Alden.", 0, "Bater no vidro"],
		["listen", "Do outro lado", "O pescador vira o rosto.", 1.35]
	],
	"voice": [
		["face", "Pescador", "Alguém vai ter que contar pra minha filha que eu aceitei.", 0, "Perguntar o nome"],
		["ask", "Vigia", "Como o senhor se chama?", 2.5]
	],
	"name": [
		["bento", "Pescador", "Bento.", 2.05],
		["once", "Bento", "E escreve aí que foi só por uma noite.", 3.3],
		["gone", "Bento", "E escreve aí que foi só por uma noite.", 2.3],
		["cup", "Vigia", "A xícara continua quente.", 0, "Anotar a promessa"],
		["ink", "", "", 3.8],
		["paper", "Vigia", "Bento. Só por uma noite.", 0, "Guardar a folha"]
	],
	"flood": [
		["rush", "Cisterna dos Ecos", "A água rompe a junta dos canos.", 2.8],
		["pipe", "Entre os canos", "Um assobio curto. Outro, mais comprido.", 3.25],
		["yuna", "Rinne", "Yuna?", 2.3],
		["bath", "Rinne", "Minha irmã fazia assim quando a água do banho tava quente.", 4.15],
		["pause", "Vigia", "Rinne, na volta, me lembra de passar na taverna.\nAinda falta perguntar uma coisa à Maren.", 4.3],
		["still", "Vigia", "Pela primeira vez, ela me deixa terminar a frase.\nAinda está com o ouvido no cano.", 0, "Voltar ao mapa"]
	]
}
const TRACE := {
	"escort": "Ouço uma cadeira arrastar no andar de cima.\nIgual à que Nina puxou na taverna.",
	"windows": "Uma luz acende no fundo da água. Outra responde.\nComo na janela da vizinha de Lívia."
}
const QUIET := "O risco no sal está à altura dos olhos de Nina.\nTem luz por trás do vidro."
const SPOON := "Ela olha de canto pro pescador. Quer que ele veja\nquanto tempo consegue equilibrar a colher."
const HINTS := {
	"guard": "Lembrei da voz que completou o pregão de Kenji.",
	"archive": "Lembrei da voz que pediu o pão na janela.",
	"touch": "Lembrei da mão que tocou a minha pelo vidro."
}
const TITLES := {
	"glass": "A Cisterna dos Ecos", "supper": "Quatro lugares", "signal": "Sob a mesa",
	"voice": "Do outro lado", "name": "Uma noite", "flood": "Entre os canos"
}
const WAIT := ["wipe", "wood", "listen", "gone", "ink", "rush", "pipe"]
const NOTE := "“E escreve aí que foi só por uma noite.”"
const CITY := "Risquei o nome de Bento no sal. A água levou o B primeiro. No caderno, a tinta já secou."
