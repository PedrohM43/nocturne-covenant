extends Node

const CompanionLines := preload("res://scripts/core/CompanionLines.gd")

const CHARACTERS := {
	"kaelen": {
		"id": "kaelen",
		"name": "Kaelen Vance",
		"short": "Kaelen",
		"title": "Carrasco Silencioso",
		"role": "Dano Físico e Execução",
		"accent": Color(0.86, 0.28, 0.34),
		"portrait": "res://assets/portraits/kaelen.webp",
		"bio": "Kaelen abre caminho na linha de frente. Ao fim da ronda, conserta os uniformes da Guarda ponto por ponto.",
		"secret": "Ele ainda escuta os nomes dos condenados sempre que a chama do farol oscila.",
		"likes": ["cafe_preto", "pedra_amolar"],
		"hates": ["lirio_cinzento"],
		"stance_icon": "◆",
		"ego_skill": {
			"name": "Sentença da Maré Zero",
			"cost_ep": 5,
			"kind": "attack",
			"damage": 34,
			"tenacity_dmg": 4,
			"heal": 10,
			"desc": "Destrói 4 de Tenacidade do alvo e causa 34 + 3 por Postura de dano (+14 se o alvo já estiver QUEBRADO ou com ≤50% do PV). Cura 10 PV do esquadrão. Supremas não recebem o bônus de EXPOSTO."
		},
		"potentials": [
			{"name": "Fio do Carrasco", "cost": 20, "desc": "+2 de Dano por golpe em todas as cartas de Kaelen."},
			{"name": "Ego Desperto", "cost": 35, "desc": "Reduz em 1 EP o custo da Suprema 'Sentença da Maré Zero'."},
			{"name": "Postura da Névoa Negra", "cost": 50, "desc": "Inicia combates com 2 acúmulos de Postura (+4 Dano no 1º ataque)."}
		]
	},
	"sera": {
		"id": "sera",
		"name": "Seraphina \"Sera\" Noctis",
		"short": "Sera",
		"title": "Herege do Véu",
		"role": "Magia Sombria e Compra",
		"accent": Color(0.68, 0.42, 0.94),
		"portrait": "res://assets/portraits/sera.webp",
		"bio": "Expulsa dos arquivos da Ordem, Sera coleciona as pequenas coisas que os registros oficiais deixam de fora.",
		"secret": "Metade da sua memória foi trocada por um pacto com o Véu para impedir o apagamento da cidade.",
		"likes": ["grimorio_lacrado", "vinho_carmim"],
		"hates": ["selos_ordem"],
		"stance_icon": "✦",
		"ego_skill": {
			"name": "Réquiem do Véu Abissal",
			"cost_ep": 5,
			"kind": "aoe_attack",
			"damage": 25,
			"vulnerable": 3,
			"tenacity_dmg": 3,
			"draw": 2,
			"desc": "Aplica 3 de Vulnerável e destrói 3 de Tenacidade em TODOS os inimigos, causa 25 + 2 por Postura de dano em todos e compra 2 cartas. Supremas não recebem o bônus de EXPOSTO."
		},
		"potentials": [
			{"name": "Tinta Proibida", "cost": 20, "desc": "+2 de Dano por golpe e +2 de Escudo nas cartas de Sera."},
			{"name": "Ego do Eclipse", "cost": 35, "desc": "Reduz em 1 EP o custo da Suprema 'Réquiem do Véu Abissal'."},
			{"name": "Epifania Sombria", "cost": 50, "desc": "+20% de chance extra de despertar Epifania (0 PA) a cada turno."}
		]
	},
	"rinne": {
		"id": "rinne",
		"name": "Rinne Tachibana",
		"short": "Rinne",
		"title": "Sentinela de Cinzas",
		"role": "Escudo e Controle de Estresse",
		"accent": Color(0.28, 0.78, 0.88),
		"portrait": "res://assets/portraits/rinne.webp",
		"bio": "Guardiã das muralhas de Véspera. Conhece cada saída do cais e conta os moradores antes de fechar o portão.",
		"secret": "A fita escarlate em seu cabelo pertenceu à sua irmã desaparecida na Terceira Fenda.",
		"likes": ["cha_ervas", "fita_escarlate"],
		"hates": ["dado_viciado"],
		"stance_icon": "❖",
		"ego_skill": {
			"name": "Bastião Eterno de Véspera",
			"cost_ep": 4,
			"kind": "support",
			"shield": 28,
			"stress_heal": 35,
			"heal": 8,
			"desc": "Concede 28 + 3 por Postura de Escudo, cura 8 PV, reduz 35 de Estresse de todos e encerra o Colapso dos aliados. Indisponível se Rinne estiver em Colapso."
		},
		"potentials": [
			{"name": "Aço Temperado", "cost": 20, "desc": "+3 de Escudo permanente em todas as habilidades de Rinne."},
			{"name": "Âncora Radiante", "cost": 35, "desc": "Reduz em 1 EP o custo da Suprema 'Bastião Eterno de Véspera'."},
			{"name": "Juramento da Vigília", "cost": 50, "desc": "Inicia todo combate com +2 EP (Pontos de Ego) carregados."}
		]
	},
	"vex": {
		"id": "vex",
		"name": "Vespera \"Vex\" Kurosawa",
		"short": "Vex",
		"title": "Sombra Risonha",
		"role": "Combos Custo 0 e Corrosão",
		"accent": Color(0.88, 0.34, 0.72),
		"portrait": "res://assets/portraits/vex.webp",
		"bio": "Vex aprendeu a ler os becos antes dos mapas. No Museu, inventa histórias para os objetos que perderam o dono.",
		"secret": "Ela ri alto na frente do horror porque percebeu que o silêncio da Espiral devora quem hesita.",
		"likes": ["dado_viciado", "doce_amargo"],
		"hates": ["diario_vigilia"],
		"stance_icon": "♪",
		"ego_skill": {
			"name": "Dança das Mil Sombras",
			"cost_ep": 4,
			"kind": "multi_attack",
			"damage": 7,
			"hits": 4,
			"corrosion": 6,
			"tenacity_dmg": 4,
			"ap_gain": 1,
			"desc": "Destrói 4 de Tenacidade do alvo e golpeia 4 vezes, causando 7 + 1 por Postura de dano em cada golpe. Se o alvo sobreviver, aplica 6 de Corrosão. Ganha +1 PA. Supremas não recebem o bônus de EXPOSTO."
		},
		"potentials": [
			{"name": "Veneno Destilado", "cost": 20, "desc": "+2 de Dano e +1 Corrosão extra nas cartas de Vex."},
			{"name": "Truque de Ego", "cost": 35, "desc": "Reduz em 1 EP o custo da Suprema 'Dança das Mil Sombras'."},
			{"name": "Passo Fantasma", "cost": 50, "desc": "Jogar cartas custo 0 concede +2 Escudo automático."}
		]
	}
}

const CHAR_ORDER: Array[String] = ["kaelen", "sera", "rinne", "vex"]

const GIFTS := {
	"cafe_preto": {"id": "cafe_preto", "name": "Café Preto Frio", "rarity": "Comum", "price": 35, "desc": "Amargo e forte, servido sem açúcar nas rondas da madrugada."},
	"pedra_amolar": {"id": "pedra_amolar", "name": "Pedra de Amolar Antiga", "rarity": "Comum", "price": 35, "desc": "Pedra cinzenta marcada por décadas de aço e sangue seco."},
	"lirio_cinzento": {"id": "lirio_cinzento", "name": "Lírio Cinzento", "rarity": "Incomum", "price": 45, "desc": "Flor pálida que só brota sobre sepulturas próximas à névoa."},
	"grimorio_lacrado": {"id": "grimorio_lacrado", "name": "Grimório Lacrado", "rarity": "Raro", "price": 60, "desc": "Tratado proibido cujas páginas sussurram quando abertas à meia-noite."},
	"vinho_carmim": {"id": "vinho_carmim", "name": "Vinho Carmesim", "rarity": "Incomum", "price": 45, "desc": "Taça escura reservada para brindes antes de missões sem volta."},
	"selos_ordem": {"id": "selos_ordem", "name": "Selos da Ordem", "rarity": "Comum", "price": 35, "desc": "Pergaminhos burocráticos da antiga igreja que ruiu na Maré Zero."},
	"cha_ervas": {"id": "cha_ervas", "name": "Chá de Ervas Calmante", "rarity": "Comum", "price": 35, "desc": "Infusão quente que silencia tremores e pesadelos recorrentes."},
	"fita_escarlate": {"id": "fita_escarlate", "name": "Fita Escarlate", "rarity": "Raro", "price": 60, "desc": "Tecido delicado preservado intacto apesar das cinzas da cidade."},
	"dado_viciado": {"id": "dado_viciado", "name": "Dado Viciado de Osso", "rarity": "Incomum", "price": 45, "desc": "Sempre cai do lado mais cruel — ou mais lucrativo."},
	"doce_amargo": {"id": "doce_amargo", "name": "Doce Amargo de Cinzas", "rarity": "Comum", "price": 35, "desc": "Confeito escuro vendido nos becos do porto de Véspera."},
	"diario_vigilia": {"id": "diario_vigilia", "name": "Diário da Vigília", "rarity": "Raro", "price": 60, "desc": "Registro rígido de regras e culpas que ninguém quer lembrar."}
}

const RELICS := {
	"lantern_shard": {
		"id": "lantern_shard",
		"name": "Estilhaço do Farol",
		"price": 110,
		"desc": "Cura 10 PV do esquadrão ao vencer cada combate."
	},
	"cold_compass": {
		"id": "cold_compass",
		"name": "Bússola Fria",
		"price": 130,
		"desc": "+1 Energia (PA) no Turno 1 de todo combate."
	},
	"velvet_blindfold": {
		"id": "velvet_blindfold",
		"name": "Venda de Veludo",
		"price": 115,
		"desc": "Reduz em 25% todo Estresse ganho pelo esquadrão."
	},
	"obsidian_fang": {
		"id": "obsidian_fang",
		"name": "Presa de Obsidiana",
		"price": 125,
		"desc": "Todas as cartas de Ataque causam +2 de dano adicional por golpe."
	},
	"cracked_hourglass": {
		"id": "cracked_hourglass",
		"name": "Ampulheta Rachada",
		"price": 105,
		"desc": "Compra +1 carta no Turno 1 de cada combate."
	},
	"ash_rosary": {
		"id": "ash_rosary",
		"name": "Rosário de Cinzas",
		"price": 120,
		"desc": "Inicia todo turno do jogador com +4 de Escudo."
	},
	"salt_seal": {
		"id": "salt_seal",
		"name": "Selo de Sal",
		"price": 110,
		"desc": "Concede +3 de Escudo no início de cada turno (acumula com o Rosário de Cinzas)."
	},
	"withered_heart": {
		"id": "withered_heart",
		"name": "Coração Seco",
		"price": 105,
		"desc": "Ao ser obtido, concede +6 PV Máximo ao esquadrão na incursão."
	},
	"mirror_shard": {
		"id": "mirror_shard",
		"name": "Estilhaço de Espelho",
		"price": 125,
		"desc": "Compra +1 carta no início de cada turno."
	},
	"grave_lantern": {
		"id": "grave_lantern",
		"name": "Lanterna do Túmulo",
		"price": 130,
		"desc": "A primeira carta de Ataque de cada combate causa +8 de dano por golpe."
	},
	"salt_tears": {
		"id": "salt_tears",
		"name": "Lágrimas de Sal",
		"price": 115,
		"desc": "Cura 8 PV do esquadrão ao vencer cada combate (acumula com o Estilhaço do Farol)."
	},
	"glass_tooth": {
		"id": "glass_tooth",
		"name": "Dente de Vidro",
		"price": 125,
		"desc": "Cartas de custo 0 causam +4 de dano por golpe."
	},
	"cracked_chalice": {
		"id": "cracked_chalice",
		"name": "Cálice Rachado",
		"price": 120,
		"desc": "A primeira carta de Ataque de cada turno causa +4 de dano por golpe."
	},
	"thorn_crown": {
		"id": "thorn_crown",
		"name": "Coroa de Espinhos",
		"price": 135,
		"desc": "+1 de dano nas cartas de Ataque por 15 de Estresse médio do esquadrão (máximo +4)."
	},
	"veil_mantle": {
		"id": "veil_mantle",
		"name": "Manto de Névoa",
		"price": 140,
		"desc": "+1 de Escudo no início de cada turno por 20 de Estresse médio do esquadrão (máximo +5)."
	},
	"eclipse_crown": {
		"id": "eclipse_crown",
		"name": "Coroa do Eclipse",
		"price": 165,
		"desc": "[Chefe] +1 Energia (PA) máxima todo turno. Inicia combates com +6 Estresse."
	},
	"covenant_ring": {
		"id": "covenant_ring",
		"name": "Anel do Pacto",
		"price": 145,
		"desc": "No início de todo combate, ganha +10 Escudo e reduz 12 de Estresse."
	}
}

# Peso no sorteio do mercador: reliquias de chefe aparecem com menos frequencia.
const RELIC_WEIGHTS := {
	"eclipse_crown": 1,
	"covenant_ring": 2
}


static func relic_weight(relic_id: String) -> int:
	return int(RELIC_WEIGHTS.get(relic_id, 3))

const BUILDINGS := {
	"beacon_tower": {
		"id": "beacon_tower",
		"name": "Torre do Farol",
		"icon": "🔥",
		"max_level": 3,
		"costs": [35, 60, 90],
		"desc": "Fortalece a chama protetora de Véspera: +14 PV Máx para o esquadrão por nível e +8 pontos de Esperança ao evoluir (máx. 100)."
	},
	"ash_tavern": {
		"id": "ash_tavern",
		"name": "Taverna das Cinzas",
		"icon": "🍷",
		"max_level": 3,
		"costs": [30, 55, 85],
		"desc": "Encontros Noturnos a sós com personagens, já disponíveis no Nível 1. A Bênção do Encontro dá +3/+4/+5 Dano/Escudo conforme o nível e +1 carta no primeiro turno."
	},
	"memory_forge": {
		"id": "memory_forge",
		"name": "Forja de Memórias",
		"icon": "⚒",
		"max_level": 3,
		"costs": [35, 60, 90],
		"desc": "+20 Estilhaços iniciais por nível e aprimora (+) automaticamente 1 carta por nível ao iniciar cada incursão."
	},
	"veil_garden": {
		"id": "veil_garden",
		"name": "Jardim do Véu",
		"icon": "🌙",
		"max_level": 3,
		"costs": [30, 55, 85],
		"desc": "Reduz todo Estresse sofrido em 8% por nível e colhe 1 Presente grátis para a mochila ao avançar o ciclo (qualquer nível)."
	}
}

const BUILDING_ORDER: Array[String] = ["ash_tavern", "beacon_tower", "memory_forge", "veil_garden"]

const PAIR_EVENTS := [
	{
		"id": "pair_kaelen_sera_veil",
		"char_a": "kaelen",
		"char_b": "sera",
		"title": "Cinzas sob o Farol",
		"scene": "Na mureta do cais, Sera folheia um pergaminho do Véu enquanto a chama azulada treme. Kaelen segura o punho da espada com força.",
		"lines": "Kaelen: \"Cada ritual seu abre mais uma rachadura na mente do esquadrão.\"\nSera: \"E cada corte seu sem entender a Maré só adia o inevitável, carrasco.\"",
		"choices": [
			{
				"label": "Aproximar os dois: \"Sem o aço do Kaelen e o Véu da Sera, nenhum de nós volta vivo.\"",
				"bond_delta": 22,
				"aff_a": 6,
				"aff_b": 6,
				"riv_a": 0,
				"riv_b": 0,
				"result": "Ambos desviam o olhar em silêncio, mas a hostilidade cede lugar a um respeito sombrio."
			},
			{
				"label": "Defender Kaelen: \"A segurança da mente do grupo vem antes dos seus experimentos.\"",
				"bond_delta": -15,
				"aff_a": 10,
				"aff_b": -4,
				"riv_a": 0,
				"riv_b": 12,
				"result": "Kaelen assente em aprovação fria. Sera fecha o grimório com um sorriso gélido."
			},
			{
				"label": "Incentivar a tensão: \"Usem essa raiva dentro da Espiral. Não quero paciência, quero resultados.\"",
				"bond_delta": -25,
				"aff_a": 0,
				"aff_b": 0,
				"riv_a": 10,
				"riv_b": 10,
				"result": "O ar entre os dois fica cortante como vidro. Ambos prometem provar seu valor à força."
			}
		]
	},
	{
		"id": "pair_rinne_vex_dice",
		"char_a": "rinne",
		"char_b": "vex",
		"title": "Aposta na Névoa",
		"scene": "No pátio interno de Véspera, Vex equilibra seu dado de osso entre os dedos enquanto Rinne verifica as bandagens das sentinelas.",
		"lines": "Vex: \"Se ficar séria demais, Rinne, a Espiral mastiga você inteira na primeira curva.\"\nRinne: \"E se você continuar apostando a vida do time por diversão, não haverá segunda curva.\"",
		"choices": [
			{
				"label": "Conciliar: \"O humor da Vex nos mantém acordados; a firmeza da Rinne nos mantém inteiros.\"",
				"bond_delta": 22,
				"aff_a": 6,
				"aff_b": 6,
				"riv_a": 0,
				"riv_b": 0,
				"result": "Vex ri baixo e guarda o dado; Rinne solta um suspiro mais leve."
			},
			{
				"label": "Apoiar Vex: \"Às vezes um golpe ousado salva mais vidas do que um escudo.\"",
				"bond_delta": -14,
				"aff_a": -4,
				"aff_b": 10,
				"riv_a": 12,
				"riv_b": 0,
				"result": "Vex pisca satisfeita. Rinne aperta os punhos, decepcionada com sua imprudência."
			},
			{
				"label": "Pressionar ambas: \"Briguem lá fora se quiserem — na Fenda, só o mais letal sobrevive.\"",
				"bond_delta": -25,
				"aff_a": 0,
				"aff_b": 0,
				"riv_a": 10,
				"riv_b": 10,
				"result": "As duas se encaram com frieza calculista antes de se afastarem em direções opostas."
			}
		]
	},
	{
		"id": "pair_kaelen_rinne_past",
		"char_a": "kaelen",
		"char_b": "rinne",
		"title": "Vigilantes da Muralha",
		"scene": "Sob a chuva fina do farol, Rinne entrega um pano seco a Kaelen para limpar a lâmina marcada por cinzas negras.",
		"lines": "Rinne: \"Você não dormiu de novo depois da última incursão.\"\nKaelen: \"Dormir traz os rostos de volta. Prefiro montar guarda.\"",
		"choices": [
			{
				"label": "Incentivar o apoio mútuo: \"Dividam o peso da vigília. Ninguém precisa sangrar sozinho.\"",
				"bond_delta": 24,
				"aff_a": 7,
				"aff_b": 7,
				"riv_a": 0,
				"riv_b": 0,
				"result": "Kaelen aceita o pano em silêncio e permanece ao lado de Rinne diante do fogo."
			},
			{
				"label": "Tomar partido de Rinne: \"Obedeça à sentinela e descanse, Kaelen. É uma ordem.\"",
				"bond_delta": -10,
				"aff_a": -2,
				"aff_b": 10,
				"riv_a": 10,
				"riv_b": 0,
				"result": "Rinne agradece, mas Kaelen lhe lança um olhar distante e ressentido."
			},
			{
				"label": "Desprezar o sentimentalismo: \"Compaixão é luxo de quem não conhece o fundo da Espiral.\"",
				"bond_delta": -22,
				"aff_a": 0,
				"aff_b": 0,
				"riv_a": 12,
				"riv_b": 12,
				"result": "Ambos endurecem o semblante. A cidade parece ainda mais fria esta noite."
			}
		]
	},
	{
		"id": "pair_sera_vex_secrets",
		"char_a": "sera",
		"char_b": "vex",
		"title": "Sussurros de Meia-Noite",
		"scene": "Nos arquivos apagados de Véspera, Vex surge das sombras segurando um selo roubado enquanto Sera observa um círculo arcano.",
		"lines": "Vex: \"Que gracinha, bruxinha. Escondendo segredos até do nosso Vigia?\"\nSera: \"Devolva isso antes que o eco devore seus dedos, ladra.\"",
		"choices": [
			{
				"label": "Mediar com calma: \"Troquem informações em vez de ameaças. As duas enxergam além da névoa.\"",
				"bond_delta": 22,
				"aff_a": 6,
				"aff_b": 6,
				"riv_a": 0,
				"riv_b": 0,
				"result": "Vex joga o selo para Sera com uma reverência sarcástica e passa a cooperar."
			},
			{
				"label": "Apoiar Sera: \"Devolva o selo agora, Vex. Isso não é brinquedo.\"",
				"bond_delta": -15,
				"aff_a": 10,
				"aff_b": -3,
				"riv_a": 0,
				"riv_b": 12,
				"result": "Sera agradece com um aceno elegante. Vex estreita os olhos com um sorriso venenoso."
			},
			{
				"label": "Incitar a rivalidade: \"Vamos ver quem descobre os segredos da Espiral primeiro.\"",
				"bond_delta": -25,
				"aff_a": 0,
				"aff_b": 0,
				"riv_a": 10,
				"riv_b": 10,
				"result": "Um pacto silencioso de competição perigosa nasce entre as duas."
			}
		]
	},
	{
		"id": "pair_kaelen_vex_coin",
		"char_a": "kaelen", "char_b": "vex",
		"title": "A moeda no degrau",
		"scene": "Vex empilha moedas na escada do Farol. Kaelen tira uma da pilha. No verso, alguém gravou o nome do irmão dele.",
		"lines": "Kaelen: Onde encontrou isso?\nVex: Na última balsa. Eu apostei com ele que voltava antes da maré. Vim pagar.",
		"choices": [
			{
				"label": "Pedir que Vex conte a Kaelen como foi a travessia.",
				"bond_delta": 22, "aff_a": 6, "aff_b": 6, "riv_a": 0, "riv_b": 0,
				"result": "Vex conta a história sem uma piada sequer. Ao amanhecer, Kaelen deixa a moeda na mão dela."
			},
			{
				"label": "Devolver a moeda a Kaelen e dispensar Vex.",
				"bond_delta": -15, "aff_a": 10, "aff_b": -4, "riv_a": 0, "riv_b": 12,
				"result": "Kaelen guarda a moeda junto ao peito. Vex recolhe as outras antes que o silêncio cobre juros."
			},
			{
				"label": "Propor outra aposta. Quem hesitar na Espiral perde a moeda.",
				"bond_delta": -25, "aff_a": 0, "aff_b": 0, "riv_a": 10, "riv_b": 10,
				"result": "Os dois aceitam. Kaelen passa a noite no pátio. Vex observa da janela, contando cada golpe."
			}
		]
	},
	{
		"id": "pair_rinne_sera_bell",
		"char_a": "rinne", "char_b": "sera",
		"title": "O sino debaixo da água",
		"scene": "Um sino toca no fundo da cisterna. A cada badalada uma lembrança de Rinne desaparece. Sera já molhou as mangas até os cotovelos.",
		"lines": "Rinne: Ontem eu sabia a voz da minha mãe.\nSera: Posso puxar o sino. Preciso que alguém se lembre de mim até eu voltar.",
		"choices": [
			{
				"label": "Segurar a lanterna enquanto Rinne repete o nome de Sera.",
				"bond_delta": 22, "aff_a": 6, "aff_b": 6, "riv_a": 0, "riv_b": 0,
				"result": "Sera emerge com um sino mudo. Rinne a abraça e, por um segundo, reconhece a voz que cantarolava para ela."
			},
			{
				"label": "Confiar no ritual de Sera e mandar Rinne embora.",
				"bond_delta": -15, "aff_a": -4, "aff_b": 10, "riv_a": 12, "riv_b": 0,
				"result": "O sino se cala. Rinne tranca a cisterna e guarda a única chave."
			},
			{
				"label": "Deixar que decidam qual das duas deve arriscar uma memória.",
				"bond_delta": -25, "aff_a": 0, "aff_b": 0, "riv_a": 10, "riv_b": 10,
				"result": "As duas falam ao mesmo tempo. Quando o eco termina, nenhuma se lembra da primeira vez que se conheceram."
			}
		]
	}
]


func get_character(char_id: String) -> Dictionary:
	return CHARACTERS.get(char_id, {})


func get_gift(gift_id: String) -> Dictionary:
	return GIFTS.get(gift_id, {})


func get_affection_rank(val: int) -> String:
	if val >= 80:
		return "Confiança plena"
	if val >= 50:
		return "Confidente"
	if val >= 20:
		return "Amizade"
	return "Distante"


func get_rivalry_rank(val: int) -> String:
	if val >= 75:
		return "Ruptura Sombria"
	if val >= 45:
		return "Rivalidade"
	if val >= 20:
		return "Atrito"
	return "Neutro"


func get_pair_bond_label(val: int) -> String:
	if val >= 70:
		return "Vínculo Profundo (+)"
	if val >= 30:
		return "Harmonia (+)"
	if val <= -30:
		return "Inimizade (-)"
	return "Neutro"


func get_dialogue_for(char_id: String, affection: int, rivalry: int, cycle: int) -> Dictionary:
	return CompanionLines.scene_for(char_id, affection, rivalry, cycle)


func get_gift_reaction(char_id: String, gift_id: String) -> Dictionary:
	var reaction := _gift_effect(char_id, gift_id)
	match char_id:
		"rinne":
			match gift_id:
				"fita_escarlate":
					reaction.mood = "surprised"
					reaction.text = "Rinne prende a respiração. «Onde você achou isso? Minha irmã fazia esse mesmo nó. Posso guardar a fita?»"
				"cha_ervas":
					reaction.mood = "happy"
					reaction.text = "«Você lembrou.» Rinne abre espaço no banco da muralha. «Ainda está quente. Senta aqui um pouco.»"
				"dado_viciado":
					reaction.mood = "angry"
					reaction.text = "Rinne devolve o dado. «Os guardas confiam em mim. O que eu faria com um dado desses?»"
				_:
					reaction.mood = "neutral"
					reaction.text = "«Obrigada por lembrar de mim, Vigia.»"
		"kaelen":
			match gift_id:
				"pedra_amolar":
					reaction.mood = "surprised"
					reaction.text = "Kaelen passa o polegar pela pedra gasta. «Esta marca... é da antiga guarda. Onde encontrou isto, Vigia?»"
				"cafe_preto":
					reaction.mood = "happy"
					reaction.text = "«Sem açúcar. Exatamente como nas rondas.» Os ombros de Kaelen relaxam por um instante quase imperceptível."
				"lirio_cinzento":
					reaction.mood = "angry"
					reaction.text = "Kaelen recua a mão antes de tocar a flor pálida. «Não me traga lembranças de sepulturas. Já carrego mortos suficientes.»"
				_:
					reaction.mood = "neutral"
					reaction.text = "«Aceito sua oferta, Vigia. Será útil antes da descida.»"
		"sera":
			match gift_id:
				"grimorio_lacrado":
					reaction.mood = "surprised"
					reaction.text = "Sera aproxima os dedos do selo antigo com fascínio contido. «Um tratado intacto dos arquivos proibidos... Como conseguiu abrir caminho até ele?»"
				"vinho_carmim":
					reaction.mood = "happy"
					reaction.text = "«Um brinde antes da maré?» Sera ergue a taça com um sorriso discreto e enigmático. «Ao menos não beberemos sozinhos esta noite.»"
				"selos_ordem":
					reaction.mood = "angry"
					reaction.text = "Os olhos carmesins de Sera ficam gélidos. «Os papéis de quem me baniu? Queime isso longe dos meus olhos.»"
				_:
					reaction.mood = "neutral"
					reaction.text = "«Agradeço o gesto, Vigia. Poucos se lembram de quem caminha no Véu.»"
		"vex":
			match gift_id:
				"dado_viciado":
					reaction.mood = "surprised"
					reaction.text = "Vex arregala os olhos e pega o dado no ar. «Espera... o peso desse osso está perfeito! Onde você roubou uma relíquia dessas?!»"
				"doce_amargo":
					reaction.mood = "happy"
					reaction.text = "«Aha! Doce de cinzas do porto!» Vex abre um sorriso travesso. «Você sabe mesmo como subornar uma ladra, chefia~»"
				"diario_vigilia":
					reaction.mood = "angry"
					reaction.text = "O sorriso de Vex desaparece na hora. «Regras, culpas e lições de moral? Fica com esse sermão pra você.»"
				_:
					reaction.mood = "neutral"
					reaction.text = "«Olha só, um mimo pro meu bolso~ Valeu, Vigia!»"
	return reaction


func _gift_effect(char_id: String, gift_id: String) -> Dictionary:
	var c := get_character(char_id)
	var likes: Array = c.get("likes", [])
	var hates: Array = c.get("hates", [])
	if likes.has(gift_id):
		return {
			"tier": "loved",
			"aff": 15,
			"riv": -5,
			"text": "%s segura o presente com expressão genuinamente tocada. (+15 Afeição)" % c["short"]
		}
	if hates.has(gift_id):
		return {
			"tier": "hated",
			"aff": -5,
			"riv": 12,
			"text": "%s franze o cenho ao ver o presente e o afasta devagar. (+12 Inimizade)" % c["short"]
		}
	return {
		"tier": "neutral",
		"aff": 6,
		"riv": 0,
		"text": "%s agradece o gesto com um aceno discreto. (+6 Afeição)" % c["short"]
	}


func get_date_scene_for(char_id: String, affection: int, rivalry: int) -> Dictionary:
	return CompanionLines.scene_for(char_id, affection, rivalry, 0, true)
