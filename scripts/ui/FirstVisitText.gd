extends RefCounted
## O roteiro da visita usa o mesmo formato do prólogo.
## Plano, voz, fala, leitura automática em segundos, interação obrigatória (opcional).
const TITLES := {
	"tavern": "Um lugar à mesa", "tower": "A posse", "order": "A primeira ordem",
	"guard": "O pregão do cais", "archive": "A margem da lista", "nina": "O mapa errado",
	"forge": "A Forja de Bram", "garden": "Jardim do Véu", "passage": "A quarta vidraça"
}
const AMBIENCE := {
	"tavern": "tavern", "tower": "wind", "order": "city",
	"guard": "sea", "archive": "rain", "nina": "sea",
	"forge": "forge", "garden": "rain", "passage": "sea"
}
const LINES := {
	"tavern": [
		["tea", "Maren", "Você faz igualzinho a ele.", 2.6],
		["tea", "Vigia", "Ao Alden?", 2.1],
		["tea", "Maren", "Duas batidas na mesa, antes do primeiro gole.\nUma vez perguntei pra quem.", 4.9],
		["tap", "Maren", "“É educação”, ele disse.", 0, "Bater na mesa"],
		["again", "Maren", "Mais uma.", 0, "Bater de novo"],
		["silence", "", "", 1.95],
		["answer", "Debaixo da mesa", "Duas batidas respondem.", 2.8],
		["answer", "Vigia", "Maren… o que tem debaixo da mesa?", 3.2],
		["answer", "Maren", "Até hoje, só os nossos pés.", 0, "Subir à Torre"]
	],
	"tower": [
		["room", "Vigia", "Alden marcou no mapa a casa de cada pessoa que me deu bom-dia.", 4.3],
		["room", "Vigia", "A última casa é a do pescador canhoto.\nA tinta está sumindo.", 0, "Aproximar a lanterna"],
		["vow", "Fiadora", "Nono Vigia. Houve uma despesa durante a sua posse.", 3.9],
		["vow", "Vigia", "Você estava na cozinha.", 2.5],
		["vow", "Fiadora", "Estive em todas.", 2.7],
		["vow", "Vigia", "O que aconteceu com o homem da cadeira?", 3.4],
		["vow", "Fiadora", "Você passou por ele na escada.", 0, "Dar a primeira ordem"]
	],
	"order": [
		["city", "Vigia", "Ainda lembro o nome da filha do padeiro.\nPreciso de alguém que se lembre comigo.", 0]
	],
	"guard": [
		["docks", "Rinne", "A Guarda ouviu todo mundo no cais. Ninguém conhece uma Lúcia.", 4.3],
		["docks", "Rinne", "Aí eu pedi ao velho Kenji que chamasse a freguesia do forno.\nChegue mais perto.", 0, "Ouvir o pregão"],
		["call", "Kenji", "Pão quente! As pontas queimadas…", 0, "Completar a frase"],
		["call", "Vigia", "…saem pela metade!", 2.3],
		["call", "Kenji", "Que susto. Por um instante eu achei que fosse ela.", 3.5],
		["call", "Vigia", "Ela quem, Kenji?", 2.4],
		["call", "Kenji", "Eu… Acabei de saber.", 2.9],
		["docks", "Rinne", "Ele deixou um pedaço de pão no banco das redes.\nDisse que é lá que ela espera.", 0, "Ir até o banco"]
	],
	"archive": [
		["archive", "Inês", "O padeiro recebeu duas rações. Só tem um nome na lista.\nRasparam a segunda linha.", 5.0],
		["archive", "Vigia", "E essas tirinhas de papel?", 2.5],
		["archive", "Inês", "A Ordem me manda aparar as margens toda sexta-feira.\nNunca me mandou jogar fora.", 0, "Juntar as aparas"],
		["scraps", "Vigia", "Lúcia. Cortaram o nome bem pelo meio.", 3.6],
		["scraps", "Inês", "E aqui sobrou o endereço da entrega.\nBanco das redes, Cais Baixo.", 0, "Ir até o banco"]
	],
	"nina": [
		["bench", "Vigia", "A rede do pescador. O pão ainda está seco.\nChoveu a noite inteira.", 4.1],
		["nina", "Menina", "Você é a pessoa que sabe onde ficam as coisas?", 3.3],
		["nina", "Vigia", "Depende da coisa.", 2.2],
		["nina", "Nina", "É o Almirante. O Kenji vendeu ele duas vezes.\nEle voltou as duas.", 4.2],
		["nina", "Nina", "Agora vai vender pra alguém com panela.", 3.3],
		["nina", "Vigia", "E você quer que eu esconda o Almirante?", 3.0],
		["nina", "Nina", "Quero que você conserte a praia.", 0, "Mostrar o mapa"],
		["chart", "Nina", "Tá vendo? Aqui tem uma poça funda. Ele cabe lá.\nMas no seu desenho é chão.", 0, "Emprestar o lápis"],
		["ink", "Vigia", "Faltaram umas pernas.", 3.8],
		["ink", "Nina", "As outras estão molhadas.", 2.7],
		["nina", "Lívia", "Nina! Vem provar os sapatos!", 2.6],
		["nina", "Nina", "Se alguém perguntar, você não sabe de poça nenhuma.", 0, "Virar o cartaz"],
		["back", "Vigia", "Uma lista de compras, na letra do Caio.\nPor que será que ele sublinhou “anis” duas vezes?", 0, "Recolher a lanterna"],
		["rattle", "Vigia", "Duas batidas, como na taverna.\nDesta vez vieram da alça. O Bram precisa ouvir isso.", 0, "Ir à Forja"]
	],
	"forge": [
		["smith", "Bram", "Onde foi que você achou a lanterna do Alden?", 3.4],
		["smith", "Vigia", "Na praia. A chama ainda estava acesa.", 3.0],
		["smith", "Bram", "Ele vinha aqui toda quarta apertar essa alça.\nNunca esteve frouxa.", 0, "Examinar a alça"],
		["copper", "Bram", "Chegue mais perto. Escute o que acontece\nquando eu bato neste rebite.", 0, "Bater no rebite"],
		["strike", "", "", 1.45],
		["ringing", "Vigia", "Dois sons. O segundo veio de dentro.", 3.3],
		["ringing", "Bram", "Tem outra chapa por baixo.", 0, "Soltar a chapa"],
		["open_plate", "", "", 2.12],
		["etching", "Vigia", "Uma janela… Alguém gravou quatro vidros no cobre.", 3.9],
		["return_smith", "Bram", "Conheço o serviço. Fui eu que fiz.", 3.1],
		["return_smith", "Vigia", "Pra quem?", 1.9],
		["return_smith", "Bram", "Se eu soubesse, tinha mandado a conta.", 0, "Mostrar a Sera"]
	],
	"garden": [
		["iris", "Rinne", "Conhece essa janela?", 2.5],
		["iris", "Sera", "É uma marca de passagem. A gente usava na Terceira Fenda.\nQuatro vidros, quatro pessoas esperando retirada.", 5.8],
		["iris", "Rinne", "Na casa junto ao cais moram três.", 3.1],
		["iris", "Sera", "Hoje.", 2.4],
		["raise", "Vigia", "Na escada, a lanterna mostrou qual rua era verdadeira.\nDesta vez, vou perguntar a ela quem falta.", 0, "Erguer a lanterna"]
	],
	"passage": [
		["glass", "Vigia", "A luz atravessou a parede.", 2.8],
		["glass", "Vigia", "", 4.2],
		["touch", "Vigia", "O vidro está embaçado por dentro.\nSerá que alguém me ouve?", 0, "1    Tocar o vidro"],
		["signal", "Vigia", "", 2.9],
		["palm", "", "", 1.85],
		["echo", "", "", 2.95],
		["hand", "Vigia", "A mão esquerda. Como a do pescador da escada.", 3.9],
		["hand", "Rinne", "Olhe a faixa de sal na parede.\nFica bem na altura dos olhos da Nina.", 4.3],
		["hand", "Vigia", "A rua do cais continua por baixo da cidade.\nLeva à Cisterna dos Ecos.", 0, "Reunir o conselho"]
	]
}
const GLASS_MEMORY := {
	"guard": "Foi assim com o Kenji. Por um instante,\nele esperou que a Lúcia terminasse o pregão.",
	"archive": "A janela dá para o banco das redes.\nÉ o endereço que a Inês achou na lista."
}
const GLASS_ACTION := {"guard": "2    Repetir o pregão", "archive": "2    Ler o endereço"}
const SIGNAL := {
	"touch": "Se estiver me ouvindo, encoste a mão na minha.",
	"guard": "Pão quente! As pontas queimadas…",
	"archive": "Entrega para Lúcia. Banco das redes, Cais Baixo."
}
const ECHO := {
	"touch": ["Rinne", "Vigia… tire a mão. Devagar."],
	"guard": ["Do outro lado", "…saem pela metade!"],
	"archive": ["Do outro lado", "Deixe o pão na janela. Ela já vem."]
}
const TESTIMONY := {
	"touch": "Encostei a mão no vidro. Alguém me respondeu com a esquerda.",
	"guard": "Uma voz atrás do vidro completou o pregão de Kenji.",
	"archive": "Li o endereço da lista. Alguém pediu que eu deixasse o pão na janela."
}
const BRIEF := {
	"guard": "Rinne, leve a Guarda ao Cais Baixo. Pergunte a quem comprava pão\nse ainda se lembra de Lúcia.",
	"archive": "Inês, procure Lúcia nas listas de rações do Arquivo.\nConfira também o que a Ordem mandou apagar."
}
const ORDERS := {"guard": "Enviar a Guarda", "archive": "Consultar o Arquivo"}
const EVIDENCE := {
	"guard": "Kenji completou o pregão até a metade. Por um instante, esperou ouvir a voz de Lúcia.",
	"archive": "Inês juntou as aparas da lista de rações. O nome de Lúcia sobreviveu na margem."
}
const BENCH := {
	"guard": "O pão que o Kenji deixou, ao lado da rede do pescador.\nEstá seco. Choveu a noite inteira.",
	"archive": "O banco que a Inês encontrou na lista. Pão e uma rede dobrada.\nO pão está seco. Choveu a noite inteira."
}
